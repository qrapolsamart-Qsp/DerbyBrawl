"""Make the paper-white gaps left inside some hero frames see-through.

usage: python3 tools/clear_hero_gaps.py <godot/assets>
GAPS: frame -> (x, y) near the gap, found by eye. The near-white patch closest to it is cleared.
"""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

GAPS = {f"kits/{k}/getup": (55, 44) for k in (1, 2, 3, 4)}
GAPS |= {"tum/getup": (55, 44)}
GAPS |= {"kits/4/walk6_5": (36, 113), "kits/4/walk6_2": (38, 114), "kits/2/walk6_2": (36, 114),
         "kits/2/walk6_5": (36, 114), "kits/1/walk6_5": (40, 107)}
for name, (x, y) in GAPS.items():
    p = f"{sys.argv[1]}/{name}.png"
    if not os.path.exists(p):
        continue
    a = np.asarray(Image.open(p).convert("RGBA")).copy()
    white = (a[..., :3].min(2) > 236) & (a[..., 3] > 0)
    lab, n = ndimage.label(white)
    best = [i for i in range(1, n + 1) if (lab == i).sum() >= 10
            and np.hypot(*(np.mean(np.nonzero(lab == i), axis=1) - (y, x))) < 9]
    if not best:
        print(name, "nothing to clear")
        continue
    l = max(best, key=lambda i: (lab == i).sum())
    soft = ndimage.binary_dilation(lab == l) & (a[..., :3].min(2) > 170)  # its soft edge too
    a[(lab == l) | soft, 3] = 0
    Image.fromarray(a, "RGBA").save(p)
    print(name, int((lab == l).sum()), "px")
