"""Take the teal tail off the statistics guru's friend (std): the game shows him as a hologram from the waist up.

usage: python3 -I tools/make_stand_hologram.py <godot/assets>   (after cut_stats_guru.py)
Writes foes/std/<pose>_cut.png and its base (hem of the shirt) and anchor to meta.json.
"""
import json, sys
import numpy as np
from PIL import Image
from scipy import ndimage

POSES = ["cross", "point", "board", "smug", "laugh", "facepalm", "shock", "gone", "thumbs"]

def tail(a):
    r, g, b, al = (a[..., i].astype(int) for i in range(4))
    teal = (al > 0) & (g > r + 35) & (b > r + 30) & (abs(g - b) < 45)
    lab, n = ndimage.label(teal)
    teal &= np.isin(lab, 1 + np.flatnonzero(ndimage.sum(teal, lab, range(1, n + 1)) > 60))
    edge = ndimage.binary_dilation(teal, iterations=3) & (al > 0) & (g >= r + 6) & (b >= r + 6)
    return teal, teal | edge


def main(assets):
    meta = json.load(open(f"{assets}/meta.json"))
    M = meta["foes"]["std"]
    for p in POSES:
        a = np.asarray(Image.open(f"{assets}/foes/std/{p}.png").convert("RGBA")).copy()
        teal, gone = tail(a)
        ys, xs = np.nonzero(teal)
        top = ys.min()
        near = xs[ys < top + 12]
        wx, wy = int((near.min() + near.max()) // 2), int(top + 4)
        a[gone] = 0
        lab, n = ndimage.label(a[..., 3] > 0, np.ones((3, 3)))
        for l in 1 + np.flatnonzero(ndimage.sum(a[..., 3] > 0, lab, range(1, n + 1)) < 60):
            a[lab == l] = 0
        body = Image.fromarray(a)
        body.save(f"{assets}/foes/std/{p}_cut.png")
        M["base"][p + "_cut"], M["anchor"][p + "_cut"] = wy + 14, wx
    json.dump(meta, open(f"{assets}/meta.json", "w"))


if __name__ == "__main__":
    main(sys.argv[1])
