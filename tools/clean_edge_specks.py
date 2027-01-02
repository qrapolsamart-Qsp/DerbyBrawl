"""Remove the little white specks that a white sheet leaves along the outline of cut sprites.

usage: python3 -I tools/clean_edge_specks.py <folder of png> [...]
First the light rim: outermost pixels much lighter than what lies just inside them take its colour.
A speck is a small patch of near-white that touches the transparent outside and has darker sprite next to it.
It takes the colour of that sprite; real white (shirts, socks, eyes) is a larger patch or lies inside.
"""
import glob
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

MOST = 14  # pixels in a speck
EIGHT = np.ones((3, 3), bool)

for d in sys.argv[1:]:
    total = 0
    for f in sorted(glob.glob(d + "/*.png")):
        a = np.array(Image.open(f).convert("RGBA"))
        solid = a[..., 3] > 0
        rgb = a[..., :3].astype(int)
        lum = rgb.sum(2) / 3
        out = nd.binary_dilation(~np.pad(solid, 1), EIGHT)[1:-1, 1:-1] & solid
        inner = solid & ~out
        cnt = nd.convolve(inner.astype(float), EIGHT.astype(float), mode="constant")
        light = out & (cnt > 0) & (rgb.max(2) - rgb.min(2) < 40)
        mean = nd.convolve(lum * inner, EIGHT.astype(float), mode="constant") / np.maximum(cnt, 1)
        light &= lum > mean + 45
        for c in range(3):
            m = nd.convolve(rgb[..., c] * inner * 1.0, EIGHT.astype(float), mode="constant") / np.maximum(cnt, 1)
            a[..., c][light] = m[light]
        rgb = a[..., :3].astype(int)
        total += int(light.sum())
        white = solid & (rgb.min(2) > 190) & (rgb.max(2) - rgb.min(2) < 34)
        rim = nd.binary_dilation(~np.pad(solid, 1), EIGHT)[1:-1, 1:-1]
        lab, n = nd.label(white, EIGHT)
        if not n:
            Image.fromarray(a).save(f)
            continue
        size = np.bincount(lab.ravel())
        on_rim = np.bincount(lab.ravel(), (rim & white).ravel())
        bad = np.where((size <= MOST) & (on_rim >= size * .5))[0]
        spot = np.isin(lab, bad[bad > 0])
        good = solid & ~white
        if not spot.any() or not good.any():
            Image.fromarray(a).save(f)
            continue
        iy, ix = nd.distance_transform_edt(~good, return_indices=True)[1]
        a[spot, :3] = a[iy[spot], ix[spot], :3]
        Image.fromarray(a).save(f)
        total += int(spot.sum())
    print(d, total, "pixels")
