"""Other looks for the statistics guru's friend (std), so that he does not read as a ghost: the teal tail is taken off
(<pose>_cut) and a pair of legs in navy trousers is put on (<pose>_leg, borrowed from the g5b minion).

usage: python3 -I tools/make_stand_looks.py <godot/assets>
Writes the pictures to foes/std and their base/anchor (feet, or the hem of the shirt) to meta.json.
"""
import json, sys
import numpy as np
from PIL import Image
from scipy import ndimage

POSES = ["cross", "point", "board", "smug", "laugh", "facepalm", "shock", "gone"]
BELT = 74  # row of g5b/stance where the trousers start
TILT = {"gone": -24}  # his body leans in this pose, the legs follow


def tail(a):
    r, g, b, al = (a[..., i].astype(int) for i in range(4))
    teal = (al > 0) & (g > r + 35) & (b > r + 30) & (abs(g - b) < 45)
    lab, n = ndimage.label(teal)
    teal &= np.isin(lab, 1 + np.flatnonzero(ndimage.sum(teal, lab, range(1, n + 1)) > 60))
    edge = ndimage.binary_dilation(teal, iterations=3) & (al > 0) & (g >= r + 6) & (b >= r + 6)
    return teal, teal | edge


def legs(assets):
    a = np.asarray(Image.open(f"{assets}/foes/g5b/stance.png").convert("RGBA")).copy()[BELT:]
    k = a[..., :3].max(2).astype(float)
    cloth = (a[..., 3] > 0) & (a[..., :3].min(2) > 90)
    for i, (dark, light) in enumerate(((10, 58), (18, 78), (38, 132))):  # white trousers -> navy
        a[..., i] = np.where(cloth, dark + (light - dark) * np.clip((k - 90) / 165, 0, 1), a[..., i])
    lab, n = ndimage.label(a[..., 3] > 0)
    a[lab != 1 + np.argmax(ndimage.sum(a[..., 3] > 0, lab, range(1, n + 1)))] = 0
    return Image.fromarray(a)


def main(assets):
    meta = json.load(open(f"{assets}/meta.json"))
    M = meta["foes"]["std"]
    low = legs(assets)
    row = np.flatnonzero(np.asarray(low)[2, :, 3])
    hip = (row[0] + row[-1]) // 2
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
        im = Image.new("RGBA", (body.width + 80, wy + low.height + 30))  # 40 px of room on each side
        L = low.rotate(TILT.get(p, 0), Image.NEAREST, expand=False, center=(hip, 0)) if p in TILT else low
        im.alpha_composite(L, (40 + wx - int(hip), wy - 8))
        im.alpha_composite(body, (40, 0))
        im = im.crop((0, 0, im.width, im.getbbox()[3]))
        im.save(f"{assets}/foes/std/{p}_leg.png")
        M["base"][p + "_cut"], M["anchor"][p + "_cut"] = wy + 14, wx
        M["base"][p + "_leg"], M["anchor"][p + "_leg"] = im.height, 40 + wx
    json.dump(meta, open(f"{assets}/meta.json", "w"))


if __name__ == "__main__":
    main(sys.argv[1])
