"""Cut the odd things to pick up, the cat and the rooster.

usage: python3 -I tools/cut_items.py
Reads  art/items/{things,animals}.jpg
Writes godot/assets/props/<thing>.png and godot/assets/props/{cat,cock}_<pose>.png; feet or base on the bottom row
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cut_form_rider import shrink

OUT = "godot/assets/props"
# (name, height in the game, degrees turned so that it lies along the ground or stands straight)
THINGS = [("redcard", 34, -14), ("whistle", 30, 0), ("flipflop", 24, 0), ("durian", 42, 0),
          ("toffee", 44, 0), ("guitar", 0, -44), ("coal", 36, 0), ("bomb", 42, 0),
          ("cannonball", 36, 0), ("snowball", 38, 0), ("gold", 48, 0), ("trident", 0, -46)]
LONG = {"guitar": 84, "trident": 108}  # these by their length
ANIMALS = ["cat_0", "cat_1", "cat_2", "cat_3", "cock_0", "cock_1", "cock_2", "cock_3", "cat_leap", "cat_sit", "cock_peck", "cock_sit"]
SIZE = {"cat": 58 / 490, "cock": 54 / 400}  # game pixels per sheet pixel


def grid(path):
    """The figure of each cell of four by three, loose crumbs and coins with it."""
    im = Image.open(path).convert("RGB")
    a = np.array(im)
    pale = (a.min(2) > 226) & (np.ptp(a.astype(int), 2) < 16)
    lab, _ = nd.label(pale)
    fig = nd.binary_opening(lab != lab[2, 2], iterations=1)
    lab, n = nd.label(fig, np.ones((3, 3)))
    size = nd.sum(fig, lab, range(1, n + 1))
    mid = nd.center_of_mass(fig, lab, range(1, n + 1))
    out = []
    for i in range(12):
        y, x = divmod(i, 4)
        m = np.isin(lab, [j + 1 for j in range(n) if size[j] > 150 and int(mid[j][0] * 3 / im.height) == y and int(mid[j][1] * 4 / im.width) == x])
        out.append(np.dstack([a, nd.binary_erosion(m) * 255]).astype(np.uint8))
    return out


def holes(q, least):
    """Paper seen through a handle, a cord or a tail."""
    lab, n = nd.label((q[..., 3] > 0) & (q[..., :3].min(2) > 247))
    for j, s in enumerate(nd.sum(lab > 0, lab, range(1, n + 1))):
        if s > least:
            q[nd.binary_dilation(lab == j + 1, iterations=2), 3] = 0
    return q


def trim(im):
    return im.crop(im.getchannel("A").getbbox())


def main():
    for q, (n, h, turn) in zip(grid("art/items/things.jpg"), THINGS):
        im = trim(Image.fromarray(holes(q, 300) if n in ("whistle", "toffee", "trident") else q))
        if turn:
            im = trim(im.rotate(turn, Image.BICUBIC, expand=True))
        trim(shrink(im, LONG[n] / im.width if n in LONG else h / im.height)).save(f"{OUT}/{n}.png")
    for q, n in zip(grid("art/items/animals.jpg"), ANIMALS):
        trim(shrink(trim(Image.fromarray(holes(q, 300))), SIZE[n.split("_")[0]])).save(f"{OUT}/{n}.png")


if __name__ == "__main__":
    main()
