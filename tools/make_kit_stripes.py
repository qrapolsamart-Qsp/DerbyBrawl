"""Kit 6, red and white stripes: kit 4 (black and white stripes) with the black stripes in the red of kit 1.

usage: python3 -I tools/make_kit_stripes.py <godot/assets>
Kits 1 and 4 are the same drawings in other clothes, so the red shirt of kit 1 shows where the shirt is.
"""
import glob, os, shutil, sys
import numpy as np
from PIL import Image
from scipy import ndimage

A = sys.argv[1] + "/kits"
os.makedirs(f"{A}/6", exist_ok=True)


def red(a):
    r, g, b = (a[..., i].astype(int) for i in range(3))
    return (a[..., 3] > 0) & (r > 70) & (r > g * 2.2) & (r > b * 2.2)


def line_up(k1, k4):
    """kit 1's picture moved onto kit 4's when its box is a pixel or two off, else None"""
    if k1 is None or max(abs(k1.shape[0] - k4.shape[0]), abs(k1.shape[1] - k4.shape[1])) > 2:
        return None
    if k1.shape == k4.shape:
        return k1
    h, w = k4.shape[:2]
    best = None
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            m = np.zeros_like(k4)
            src = k1[max(0, -dy):, max(0, -dx):][:h - max(0, dy), :w - max(0, dx)]
            m[max(0, dy):max(0, dy) + src.shape[0], max(0, dx):max(0, dx) + src.shape[1]] = src
            miss = ((m[..., 3] > 0) != (k4[..., 3] > 0)).sum()
            if best is None or miss < best[0]:
                best = (miss, m)
    return best[1]


# sleeves and edges of the three pictures without a twin: x0, y0, x1, y1
SLEEVE = {"sup_0.png": [(44, 24, 72, 46)], "sup_1.png": [(64, 33, 77, 52), (19, 34, 31, 50)], "sup_2.png": [(54, 32, 71, 76), (21, 50, 30, 65)]}


def stripes_only(a, extra):
    """no twin to go by: the shirt is what lies between the white stripes"""
    v = a[..., :3].astype(int)
    lum, grey = v.max(-1), np.ptp(v, -1)
    yy = np.arange(a.shape[0])[:, None]
    low = a.shape[0] * .72  # the shoes are white too
    white = (a[..., 3] > 0) & (lum > 185) & (grey < 16) & (yy < low)
    lab, n = ndimage.label(ndimage.binary_dilation(white, iterations=4))
    if n > 1:
        lab_big = np.argmax(np.bincount(lab[white])[1:]) + 1
        white &= lab == lab_big
    body = ndimage.binary_closing(np.pad(white, 12), iterations=5)[12:-12, 12:-12]
    body = ndimage.binary_dilation(body, iterations=2)
    for x0, y0, x1, y1 in extra:
        body[y0:y1, x0:x1] = True
    return body & (a[..., 3] > 0) & (grey < 40)


own = []
for p in sorted(glob.glob(f"{A}/4/*.png")):
    n = os.path.basename(p)
    k4 = np.asarray(Image.open(p).convert("RGBA"))
    k1 = line_up(np.asarray(Image.open(f"{A}/1/{n}").convert("RGBA")) if os.path.exists(f"{A}/1/{n}") else None, k4)
    v = k4[..., :3].astype(int)
    lum = v.max(-1)
    if k1 is None:
        own.append(n)
        shirt = stripes_only(k4, SLEEVE[n])
        hue = np.clip(np.stack([150 + lum * 1.0, 22 + lum * .25, 20 + lum * .22], -1), 0, 235)
        shirt &= lum > 14  # the drawn outline stays
    else:
        shirt = red(k1) & ~red(k4) & (np.ptp(v, -1) < 45)
        hue = k1[..., :3].astype(float)
    out = k4.copy()
    dark, mid = shirt & (lum < 120), shirt & (lum >= 120) & (lum < 175)  # mid: the soft edge of a stripe
    out[dark, :3] = hue[dark].astype(np.uint8)
    out[mid, :3] = (hue[mid] * .5 + v[mid] * .5).astype(np.uint8)
    if n == "caught.png":  # the shirt under his arms is one flat patch in that drawing
        flat = shirt & (np.arange(k4.shape[0])[:, None] > k4.shape[0] * .5)
        flat[:, [x for x in range(k4.shape[1]) if x < 38 or (x - 38) % 7 < 4]] = False
        out[flat & (lum < 60), :3] = (232, 232, 236)
    Image.fromarray(out).save(f"{A}/6/{n}")
shutil.copy(f"{A}/4/meta.json", f"{A}/6/meta.json")
print("without a twin:", own)
