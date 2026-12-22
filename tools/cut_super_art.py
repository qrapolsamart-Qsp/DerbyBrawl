"""Cut the super-move art: effect strips (1 row x 6 frames on black) and hero super poses
(3 poses on white, facing right).

usage:
  python3 -I tools/cut_super_art.py fx <godot/assets> <name>=<strip.jpg> ...
  python3 -I tools/cut_super_art.py pose <godot/assets> <kit>=<sheet.jpg> ...

fx:   writes assets/fx/<name>_0..5.png. Black becomes transparent (alpha = brightness), all six
      frames share one box so they line up; fx/meta.json keeps [anchor_x, anchor_y] per strip
      (bottom centre for things that stand on the ground, middle for bursts).
pose: writes assets/kits/<kit>/sup_0..2.png (wind-up, lunge, release) plus their
      [anchor, base] in the kit's meta.json. Each sheet is drawn at its own size, so it is
      scaled by STAND: how tall the character would stand in that sheet's pixels.
"""
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from cut_kit_sheets import bg_mask, despeckle
from cut_carry_sheets import feet_x, body_x

# game height of the shared frame box, and where the effect is pinned
FX = {
    "fire": (190, "bottom"), "bolt": (470, "bottom"), "ice": (130, "bottom"),
    "storm": (260, "bottom"), "sun": (300, "middle"), "gold": (260, "middle"),
}
# standing height of the hero in each pose sheet (source pixels), measured by eye
STAND = {0: 960, 1: 1000, 2: 900, 3: 1045, 4: 960, 5: 1020}
HERO_H = 135  # standing height in game pixels (matches the "win" frame)
# poses drawn in mid-air: anchored on the torso instead of the feet
AIR = {(1, 1), (4, 2)}


def split6(bright):
    """x cut points between six frames: the emptiest column near each expected boundary"""
    W = bright.shape[1]
    prof = ndimage.uniform_filter1d((bright > 40).sum(0).astype(float), 25)
    cuts = [0]
    for k in range(1, 6):
        lo, hi = int(W * k / 6 - 150), int(W * k / 6 + 150)
        cuts.append(lo + int(np.argmin(prof[lo:hi])))
    cuts.append(W)
    return cuts


def fx(assets, name, path):
    rgb = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    bright = rgb.max(2)
    cuts = split6(bright)
    on = bright > 28
    ys = np.nonzero(on.any(1))[0]
    y0, y1 = ys.min(), ys.max() + 1
    boxes = []
    for i in range(6):
        cx = np.nonzero(on[:, cuts[i]:cuts[i + 1]].any(0))[0]
        boxes.append((cuts[i] + cx.min(), cuts[i] + cx.max() + 1))
    w = max(b - a for a, b in boxes)
    hgt, pin = FX[name]
    s = hgt / (y1 - y0)
    os.makedirs(f"{assets}/fx", exist_ok=True)
    for i, (a, b) in enumerate(boxes):
        c = (a + b) // 2
        lo = max(0, c - w // 2)
        crop = rgb[y0:y1, lo:lo + w]
        al = np.clip((crop.max(2) - 10) * 1.35, 0, 255)
        al[al < 10] = 0
        col = np.where(al[..., None] > 0, np.clip(crop * 255 / np.maximum(crop.max(2, keepdims=True), 1), 0, 255), 0)
        rgba = np.dstack([col, al]).astype(np.uint8)
        im = Image.fromarray(rgba, "RGBA").convert("RGBa")
        im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS).convert("RGBA")
        im.save(f"{assets}/fx/{name}_{i}.png")
    fw, fh = round(w * s), round((y1 - y0) * s)
    mp = f"{assets}/fx/meta.json"
    meta = json.load(open(mp)) if os.path.exists(mp) else {}
    meta[name] = [fw // 2, fh if pin == "bottom" else fh // 2]
    json.dump(meta, open(mp, "w"))
    print(name, "frames %dx%d" % (fw, fh), "cuts", cuts)


def pose(assets, kit, path):
    sheet = np.asarray(Image.open(path).convert("RGB"))
    fg = ~bg_mask(sheet)
    fg = ndimage.binary_opening(fg, iterations=1)
    lab, n = ndimage.label(fg)
    sizes = ndimage.sum(fg, lab, range(1, n + 1))
    big = [i + 1 for i in range(n) if sizes[i] > 4000]
    # the three biggest blobs are the poses; smaller nearby bits (loose scarf ends) join the closest
    order = sorted(big, key=lambda i: -sizes[i - 1])[:3]
    sl = {i: ndimage.find_objects((lab == i).astype(int))[0] for i in order}
    order.sort(key=lambda i: sl[i][1].start)
    groups = {i: (lab == i) for i in order}
    for j in big:
        if j in order:
            continue
        cx = ndimage.center_of_mass(lab == j)[1]
        best = min(order, key=lambda i: abs((sl[i][1].start + sl[i][1].stop) / 2 - cx))
        groups[best] |= lab == j
    s = HERO_H / STAND[kit]
    meta = json.load(open(f"{assets}/kits/{kit}/meta.json"))
    for k, i in enumerate(order):
        m = groups[i]
        ys, xs = np.nonzero(m)
        rgba = np.dstack([sheet, (m * 255).astype(np.uint8)])[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        im = Image.fromarray(rgba, "RGBA")
        nw, nh = max(1, round(im.width * s)), max(1, round(im.height * s))
        a = np.asarray(im.convert("RGBa").resize((nw, nh), Image.LANCZOS).convert("RGBA")).copy()
        a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
        a = despeckle(a)
        Image.fromarray(a, "RGBA").save(f"{assets}/kits/{kit}/sup_{k}.png")
        meta[f"sup_{k}"] = [int(round(body_x(a) if (kit, k) in AIR else feet_x(a))), int(nh)]
    json.dump(meta, open(f"{assets}/kits/{kit}/meta.json", "w"))
    print(kit, "scale %.3f" % s, {f"sup_{k}": meta[f"sup_{k}"] for k in range(3)})


if __name__ == "__main__":
    mode, assets = sys.argv[1], sys.argv[2]
    for arg in sys.argv[3:]:
        k, p = arg.split("=", 1)
        fx(assets, k, p) if mode == "fx" else pose(assets, int(k), p)
