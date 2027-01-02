"""Cut the armchair coach (gkc) and the keyboard troll (gkt).

usage: python3 -I tools/cut_keyboard_foes.py godot/assets art
       python3 -I tools/make_foe_walk.py godot/assets gkc=art/foe_coach_sheet.jpg=1.0=4F86C6 gkt=art/foe_troll_sheet.jpg=1.0=7C7C7E
       python3 -I tools/cut_keyboard_foes.py godot/assets       (tidies the walks: whole keyboard, checked shorts)
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage as nd
from cut_tv_uncle import cells, pick, shrink

K = 2304 / 2212  # the middles below were read off a picture 2212 wide
SCALE = 116 / 438  # game pixels per sheet pixel
COMMON = {"stance": 0, "walk1": 1, "walk2": 2, "atk": 3, "hurt": 4, "dive": 5, "getup": 6, "lie": 7}
FOES = {
    "gkc": ("foe_coach_sheet.jpg", {"point": 8, "smash": 9, "preen": 10, "despair": 11},
            {0: 288, 1: 845, 2: 1395, 3: 1975, 4: 278, 6: 1405, 8: 310, 9: 900, 10: 1385, 11: 1945}),
    "gkt": ("foe_troll_sheet.jpg", {"type": 8, "swing": 9, "cower": 10, "flee": 11},
            {0: 288, 1: 845, 2: 1390, 3: 1975, 4: 275, 6: 1405, 8: 300, 9: 865, 10: 1400, 11: 1915})}


def pockets(im):
    """Paper left between an arm and the body: small white bits that touch the outside (or are pure white)."""
    q = np.array(im)
    lab, n = nd.label((q[..., :3].min(2) > 228) & (q[..., 3] > 0))
    edge = nd.binary_dilation(q[..., 3] == 0, iterations=1)
    for i in range(1, n + 1):
        m = lab == i
        if (m & (q[..., :3].min(2) > 249)).sum() >= 5 or (m.sum() < 14 and (m & edge).any()):
            q[m] = 0
    return Image.fromarray(q)


def tidy(assets):
    M = json.load(open(f"{assets}/meta.json"))["foes"]
    d = f"{assets}/foes/gkt"
    whole = np.array(Image.open(f"{d}/walk1.png").convert("RGBA"))
    wide = M["gkt"]["anchor"]["walk1"] - 22  # the keyboard and the hand are left of this
    meta = json.load(open(f"{assets}/meta.json"))
    for i in range(6):
        a = np.array(Image.open(f"{d}/walk6_{i}.png").convert("RGBA"))
        body = whole[:60]  # head and shoulders: finds where the walk frame has them
        best = min((np.abs(np.roll(np.roll(np.pad(a, ((9, 9), (60, 60), (0, 0))), -y, 0), -x, 1)[:60, :body.shape[1]].astype(int) - body).sum(), x, y)
                   for x in range(0, 80) for y in range(0, 19))
        x, y = best[1] - 60, best[2] - 9
        left = max(0, -x)
        top = max(0, -y)
        out = np.zeros((a.shape[0] + top, a.shape[1] + left, 4), np.uint8)
        out[top:, left:] = a
        part = whole[:, :wide]
        t = out[y + top:y + top + part.shape[0], x + left:x + left + wide]
        part = part[:t.shape[0]].copy()
        part[95:] = 0  # not the leg
        t[part[..., 3] > 0] = part[part[..., 3] > 0]
        Image.fromarray(out).save(f"{d}/walk6_{i}.png")
        meta["foes"]["gkt"]["anchor"][f"walk6_{i}"] += left
        meta["foes"]["gkt"]["base"][f"walk6_{i}"] += top
        p = f"{assets}/foes/gkc/walk6_{i}.png"
        a = np.array(Image.open(p).convert("RGBA"))
        r, g, b = (a[..., k].astype(int) for k in range(3))
        blue = (b > r + 45) & (b > 90) & (a[..., 3] > 0)
        yy, xx = np.nonzero(blue)
        cross = ((xx + yy // 4) % 6 == 0) | ((yy - xx // 5) % 6 == 0)
        a[yy[cross], xx[cross], :3] = np.clip(a[yy[cross], xx[cross], :3].astype(int) + (62, 58, 40), 0, 255)
        Image.fromarray(a).save(p)
    json.dump(meta, open(f"{assets}/meta.json", "w"))
    for k in FOES:
        for f in os.listdir(f"{assets}/foes/{k}"):
            if f.endswith(".png"):
                pockets(Image.open(f"{assets}/foes/{k}/{f}").convert("RGBA")).save(f"{assets}/foes/{k}/{f}")


def main(assets, art=None):
    if art is None:
        return tidy(assets)
    meta = json.load(open(f"{assets}/meta.json"))
    for key, (sheet, own, mids) in FOES.items():
        M = meta["foes"][key] = {"base": {}, "anchor": {}}
        os.makedirs(f"{assets}/foes/{key}", exist_ok=True)
        a, C = cells(f"{art}/{sheet}", 4, 3, 900)
        for n, c in {**COMMON, **own}.items():
            im, x0, _ = pick(a, C[c])
            out = shrink(im, SCALE)
            mid = round((mids[c] * K - x0) * SCALE) if c in mids else out.width // 2
            if n == "flee":  # drawn facing right; every other picture faces left
                out, mid = ImageOps.mirror(out), out.width - mid
            out.save(f"{assets}/foes/{key}/{n}.png")
            M["anchor"][n], M["base"][n] = mid, out.height + (18 if n == "dive" else 0)
    json.dump(meta, open(f"{assets}/meta.json", "w"))


if __name__ == "__main__":
    main(*sys.argv[1:3])
