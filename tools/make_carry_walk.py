"""Walk cycles while carrying something or holding the pipe: the upper body of the carry/pipe
pose on the legs of the kit's normal 4-frame walk, so the legs really step.

usage: python3 -I tools/make_carry_walk.py <godot/assets> <kit> ...
Writes kits/<n>/cwalk_0-3.png (from cwalk1) and pwalk_0-3.png (from p_ready) + meta entries.
"""
import json, sys
import numpy as np
from PIL import Image

LEGS = ["gwk_1", "gwk_pass", "gwk_2", "gwk_pass"]
CUT = 50  # px above the feet where the body is joined (middle of the shorts)
BLEND = 4


def hip_x(a, row):
    xs = np.nonzero(a[row, :, 3] > 0)[0]
    return (xs.min() + xs.max()) / 2 if len(xs) else a.shape[1] / 2


def splice(up, uab, lo, lab, CUT=CUT):
    """up/lo RGBA arrays with [anchor, base]; returns RGBA + [anchor, base]"""
    ur, lr = uab[1] - CUT, lab[1] - CUT  # cut rows in each image
    dx = hip_x(lo, lr) - hip_x(up, ur)  # shift of the upper body to sit on these hips
    # canvas in leg-frame coordinates, extended up/left/right for the upper body
    top = min(0, lr - ur)
    left = int(np.floor(min(0, dx)))
    right = int(np.ceil(max(lo.shape[1], up.shape[1] + dx)))
    H, W = lo.shape[0] - top, right - left
    out = np.zeros((H, W, 4), np.uint8)
    # legs: rows from the cut down
    oy, ox = -top, -left
    out[oy + lr - BLEND: oy + lo.shape[0], ox: ox + lo.shape[1]] = lo[lr - BLEND:]
    # upper body: rows above the cut (and a few blended rows below)
    ux = int(round(ox + dx))
    uy = oy + lr - ur
    seg = up[:ur + BLEND]
    for r in range(seg.shape[0]):
        row = seg[r]
        tgt = out[uy + r, ux: ux + row.shape[0]]
        m = row[:, 3] > 0
        if r >= ur:  # blend zone: keep the leg pixels where they exist
            m = m & (tgt[:, 3] == 0)
        tgt[m] = row[m]
    return out, [int(lab[0] + ox), int(lab[1] + oy)]


def run(assets, kit):
    d = f"{assets}/kits/{kit}"
    meta = json.load(open(f"{d}/meta.json"))
    for src, pre, cut in (("cwalk1", "cwalk_", 50), ("p_ready", "pwalk_", 64)):
        up = np.asarray(Image.open(f"{d}/{src}.png").convert("RGBA"))
        for i, lg in enumerate(LEGS):
            lo = np.asarray(Image.open(f"{assets}/tum/{lg}.png" if kit == 0 else f"{d}/{lg}.png").convert("RGBA"))
            img, ab = splice(up, meta[src], lo, meta[lg], cut)
            Image.fromarray(img).save(f"{d}/{pre}{i}.png")
            meta[f"{pre}{i}"] = ab
    json.dump(meta, open(f"{d}/meta.json", "w"))
    print(kit, "ok")


if __name__ == "__main__":
    for k in sys.argv[2:]:
        run(sys.argv[1], int(k))
