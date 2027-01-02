"""Cut the bosses' half-body portraits (green screen, two per picture) into the game.

usage: python3 -I tools/cut_portraits.py [n ...]     art/portraits/bossN.jpg -> godot/assets/portraits/bN_a.png (cocky), bN_b.png (beaten)
Both cuts of a boss keep one scale, are trimmed to the character and stand on the bottom edge.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

OUT = "godot/assets/portraits"
SCALE = 0.4  # of a 2688 px wide picture


def key(im):
    a = np.asarray(im.convert("RGB")).astype(np.int32)
    top = np.maximum(a[..., 0], a[..., 2])
    d = a[..., 1] - top
    alpha = 255 - np.clip((d - 24) * 255 // 110, 0, 255)
    a[..., 1] = np.minimum(a[..., 1], top + 4 * (d < 24))  # no green rim
    return Image.fromarray(np.dstack([a, alpha]).astype(np.uint8), "RGBA")


def cut(n):
    im = key(Image.open(f"art/portraits/boss{n}.jpg"))
    k = SCALE * 2688 / im.width
    im = im.convert("RGBa").resize((round(im.width * k), round(im.height * k)), Image.LANCZOS).convert("RGBA")
    a = np.array(im)
    solid = a[..., 3] > 60
    lab, m = ndimage.label(solid, np.ones((3, 3)))
    size = ndimage.sum(solid, lab, range(1, m + 1))
    a[np.isin(lab, [i + 1 for i in range(m) if size[i] < 6]) | (a[..., 3] < 12)] = 0  # jpeg dust
    col = (a[..., 3] > 60).sum(0)
    w = a.shape[1]
    empty = [x for x in range(w * 2 // 5, w * 3 // 5) if col[x] == 0]
    x = empty[len(empty) // 2]
    for part, tag in ((a[:, :x], "a"), (a[:, x:], "b")):
        o = Image.fromarray(part)
        o = o.crop(Image.fromarray(((part[..., 3] > 60) * 255).astype(np.uint8)).getbbox())
        o.save(f"{OUT}/b{n}_{tag}.png")
        print(n, tag, o.size)


os.makedirs(OUT, exist_ok=True)
for n in [int(i) for i in sys.argv[1:]] or range(1, 12):
    cut(n)
