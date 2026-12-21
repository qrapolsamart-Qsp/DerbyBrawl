"""Cut the hero carry / steel-pipe pose sheets (4x2 grid) into kit frames.

usage: python3 -I tools/cut_carry_sheets.py <godot/assets> <kit>=<sheet.jpg> ...
Frames: lift, cwalk1, cwalk2, othrow (hands empty; the game draws the object) and
p_ready, p_wind, p_swing, p_smash (holding the pipe). Sized so the hero matches the kit's
c_guard height; anchor = between the feet, base = feet. Adds them to kits/<n>/meta.json.
"""
import json, sys
import numpy as np
from PIL import Image
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from cut_kit_sheets import bg_mask, main_component, despeckle

NAMES = ["lift", "cwalk1", "cwalk2", "othrow", "p_ready", "p_wind", "p_swing", "p_smash"]


def cells(sheet):
    W, H = sheet.size
    cw, ch = W / 4, H / 2
    out = []
    for i in range(8):
        c, r = i % 4, i // 4
        cell = np.asarray(sheet.crop((int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch))).convert("RGB"))
        fg = main_component(~bg_mask(cell))
        # white background trapped between the legs: big pure-white patches go too
        from scipy import ndimage
        c16 = cell.astype(np.int16)
        white = fg & (c16.min(2) > 225) & (c16.max(2) - c16.min(2) < 25)
        rows = np.nonzero(fg.any(1))[0]
        white[:rows.min() + int((rows.max() - rows.min()) * .62)] = False  # only between the legs: shirts can be white
        lab, n = ndimage.label(white)
        if n:
            sz = ndimage.sum(white, lab, range(1, n + 1))
            fg &= ~np.isin(lab, [i + 1 for i, v in enumerate(sz) if v > 150])
        ys, xs = np.nonzero(fg)
        rgba = np.dstack([cell, (fg * 255).astype(np.uint8)])[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        out.append(rgba)
    return out


def feet_mid(alpha):
    ys = np.nonzero(alpha.any(1))[0]
    b = alpha[int(ys.max() * .9):]
    xs = np.nonzero(b.any(0))[0]
    return (xs.min() + xs.max()) / 2


def feet_x(a):
    """middle between the feet (bottom 10% of rows), ignoring the grey pipe"""
    rgb = a[..., :3].astype(int)
    grey = (rgb.max(2) - rgb.min(2) < 25) & (rgb.mean(2) > 70) & (rgb.mean(2) < 185)
    m = (a[..., 3] > 0) & ~grey
    ys = np.nonzero(m.any(1))[0]
    b = m[int(ys.max() * .9):]
    xs = np.nonzero(b.any(0))[0]
    return (xs.min() + xs.max()) / 2


def body_x(a):
    """median x of the torso (rows 30-65% down), ignoring the grey pipe"""
    h = a.shape[0]
    rgb = a[..., :3].astype(int)
    grey = (rgb.max(2) - rgb.min(2) < 25) & (rgb.mean(2) > 70) & (rgb.mean(2) < 200)
    m = (a[..., 3] > 0) & ~grey
    m[:int(h * .3)] = False
    m[int(h * .65):] = False
    return float(np.median(np.nonzero(m)[1]))


def stand_height(rgba):
    """head top to feet in the lift pose: topmost pixel near the body centre line"""
    a = rgba[..., 3] > 0
    h, w = a.shape
    cx = int(feet_mid(a))
    band = a[:, max(0, cx - w // 14):cx + w // 14]
    # arms reach higher than the head at the sides; the head is in the middle band below the hands' gap
    rows = np.nonzero(band.any(1))[0]
    # skip hands that cross the band: first row from top where band is filled after an empty run
    top = rows[0]
    gaps = np.nonzero(np.diff(rows) > 3)[0]
    if len(gaps):
        top = rows[gaps[-1] + 1]
    return h - top


def run(assets, kit, path):
    sheet = Image.open(path)
    cs = cells(sheet)
    src = f"{assets}/tum" if kit == 0 else f"{assets}/kits/{kit}"  # kit 0 = the old yellow frames
    ref = np.asarray(Image.open(f"{src}/c_guard.png"))[..., 3] > 0
    target = ref.shape[0]
    s = target / stand_height(cs[1])  # walking-with-arms-up frame: straightest body
    meta = json.load(open(f"{assets}/kits/{kit}/meta.json"))
    for name, rgba in zip(NAMES, cs):
        im = Image.fromarray(rgba, "RGBA")
        nw, nh = max(1, round(im.width * s)), max(1, round(im.height * s))
        out = im.convert("RGBa").resize((nw, nh), Image.LANCZOS).convert("RGBA")
        a = np.asarray(out).copy()
        a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
        a = despeckle(a)
        Image.fromarray(a, "RGBA").save(f"{assets}/kits/{kit}/{name}.png")
        al = a[..., 3] > 0
        meta[name] = [int(round(feet_x(a) - 3)), int(nh)]
    json.dump(meta, open(f"{assets}/kits/{kit}/meta.json", "w"))
    print(kit, "scale %.3f" % s, {n: meta[n] for n in NAMES})


if __name__ == "__main__":
    for arg in sys.argv[2:]:
        k, p = arg.split("=", 1)
        run(sys.argv[1], int(k), p)
