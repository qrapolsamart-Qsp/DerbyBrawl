"""Give every character the same dark one-pixel outline, whichever sheet he was cut from.

usage: python3 -I tools/unify_outline.py <godot/assets> [--dry]     (run last, after the cutters; running it again changes nothing)
Light specks the white paper left along the edge take the colour of the cloth next to them, then every pixel on the
rim is darkened to the same depth, keeping its hue. Sizes and anchors stay as they are.
"""
import glob, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

A = sys.argv[1]
DRY = "--dry" in sys.argv
RIM = 34  # brightness of the outline
INK = np.array([22, 16, 20])


def lum(c):
    return c[..., :3] @ np.array([.3, .59, .11])


def rim(m):
    return m & ~ndimage.binary_erosion(np.pad(m, 1))[1:-1, 1:-1]


def fix(a):
    o = a.astype(float)
    m = a[..., 3] > 0
    H, W = m.shape
    depth = ndimage.distance_transform_cdt(np.pad(m, 1), "taxicab")[1:-1, 1:-1]
    L = lum(o)
    sat = o[..., :3].max(2) - o[..., :3].min(2)
    dirt = m & (depth <= 2) & (L > 140) & (sat < 60)
    src = o.copy()
    for y, x in zip(*np.nonzero(dirt)):
        y0, y1, x0, x1 = max(0, y - 2), min(H, y + 3), max(0, x - 2), min(W, x + 3)
        s = m[y0:y1, x0:x1] & (depth[y0:y1, x0:x1] > depth[y, x])
        if s.sum() < 3: continue
        c = np.median(src[y0:y1, x0:x1][s], 0)
        if L[y, x] - lum(c) > 60: o[y, x, :3] = c[:3]
    e = rim(m)
    L = lum(o)
    k = np.where(L > RIM + 6, RIM / np.maximum(L, 1), 1)[..., None]
    o[..., :3] = np.where((e & (L > RIM + 6))[..., None], o[..., :3] * k * .8 + INK * .2, o[..., :3])
    o[~m] = 0
    return np.clip(o.round(), 0, 255).astype(np.uint8)


if __name__ == "__main__":
    n = 0
    before, after = {}, {}
    moves = {os.path.basename(f) for f in glob.glob(f"{A}/kits/1/*.png") + glob.glob(f"{A}/tum/*.png")}  # not the close-ups of a transformation
    hero = [f for f in glob.glob(f"{A}/kits/*/*.png") + glob.glob(f"{A}/kits/*/form/*.png") + glob.glob(f"{A}/tum/*.png") if os.path.basename(f) in moves]
    foes = [f for f in glob.glob(f"{A}/foes/*/*.png") if f.split("/")[-2] not in ("std", "tv")]  # those two are a hologram and a television
    for f in sorted(foes + glob.glob(f"{A}/boss1/*.png") + hero):
        a = np.array(Image.open(f).convert("RGBA"))
        b = fix(a)
        k = f.split("/")[-2]
        k = "hero" + f.split("/kits/")[-1][0] + k if "/kits/" in f else k
        e = rim(a[..., 3] > 0)
        before.setdefault(k, []).append(lum(a.astype(float))[e].mean())
        after.setdefault(k, []).append(lum(b.astype(float))[e].mean())
        if (a[..., 3] % 255).any(): continue  # a glow, not a cut-out
        if not DRY and (a != b).any():
            Image.fromarray(b, "RGBA").save(f)
            n += 1
    print(n, "changed")
    print(" ".join(f"{k}:{np.mean(before[k]):.0f}>{np.mean(after[k]):.0f}" for k in before))
