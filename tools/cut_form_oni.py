"""Cut the horned-armour sheets into frames for the red kit's transformed look.

usage: python3 -I tools/cut_form_oni.py
Reads  art/form/oni_{a,b,d,down}.jpg
Writes godot/assets/kits/1/form/<frame>.png + meta.json ({frame: [anchor x, base y]})
The walk (walk6_*, cwalk_*) is built here: the armour's upper body over two jointed legs, the shin and boot cut from
the guard, the thigh painted as black cloth under the skirt plates.
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cut_form_rider import STEP_FR, cells, crop, shrink

OUT = "godot/assets/kits/1/form"
# sheet: (columns, game pixels per sheet pixel, [(frame, x of the knot of the belt)])
SHEETS = {
    "a": (3, .36, [("c_guard", 218), ("c_jab", 612), ("c_cross", 1022), ("c_upper", 227), ("knee", 608), ("kick_ext", 992)]),
    "b": (3, .36, [("super", 215), ("release", 610), ("block", 1040), ("jump", 225), ("jumpkick", 605), ("hurt", 1042)]),
    "down": (3, .36, [("hurt_hi", 228), ("fall", 640), ("fall_low", 1035), ("lie", 215), ("getup", 625), ("rise", 1055)]),
    "d": (4, .4, [("_a", 160), ("_b", 432), ("pose", 715), ("beckon", 1015), ("run_0", 185), ("slide", 428),
                  ("flykick", 690), ("win", 1017)])}
# the change on the pitch (QUICK in Game.gd): his ordinary clothes, half armoured, the whole armour
CHANGE = {"_a": ("sbelt_1", "sbelt_2", "sbelt_3", "sbelt_5", "sstep_0"), "_b": ("sstep_1", "sstep_2", "sstep_3"),
          "super": ("sstep_4",), "pose": ("sstep_5",)}
# (thigh, shin) in degrees over one stride; + is forward, to the right
CYC = [(32, 10), (18, 2), (0, -6), (-22, -28), (-6, -54), (24, -24)]
KNEE, SOLE = (272, 292), 390  # of the front leg, on the guard
THIGH = 50
HIP = 252  # row of the hips on the guard, behind the skirt plates


def shin(guard):
    """The front leg from the knee plate down, on the sheet's canvas."""
    q = np.array(guard)
    y, x = np.mgrid[:q.shape[0], :q.shape[1]]
    keep = (y > 278) & (y < SOLE + 8) & (x > 238) & (x < 330)
    a = q[..., :3].astype(int)
    plate = a[..., 0] - a[..., 2] > 40
    # above the knee's middle only the plate itself, not the cloth behind it
    near = nd.binary_dilation(plate & (y > 274) & (x > 262), iterations=3)
    keep &= (y > 300) | near
    q[~keep] = 0
    return Image.fromarray(q)


def torso(im, dy):
    """Head to skirt plates; dy: how much lower this pose stands on its sheet than the guard."""
    q = np.array(im)
    y, x = np.mgrid[:q.shape[0], :q.shape[1]]
    y = y - dy
    a = q[..., :3].astype(int)
    plate = (q[..., 3] > 0) & (a[..., 0] - a[..., 2] > 36) & (y > 225) & (y < 297)
    lab, n = nd.label(nd.binary_closing(plate, iterations=2))
    size = nd.sum(plate, lab, range(1, n + 1))
    skirt = np.zeros(plate.shape, bool)
    for i in np.where(size > 300)[0]:
        m = lab == i + 1
        if np.nonzero(m)[0].min() - dy < 268:  # the knee plates start lower
            skirt |= m
    skirt = nd.binary_dilation(skirt, iterations=3)
    q[~((y < 238) | (skirt & (y < 299)))] = 0
    return Image.fromarray(q)


def leg(lower, size, hip, th, sh, shade):
    im = Image.new("RGBA", size)
    a = math.radians(th)
    kx, ky = hip[0] + math.sin(a) * THIGH, hip[1] + math.cos(a) * THIGH
    d = ImageDraw.Draw(im)
    for w, c in ((25, (16, 14, 16)), (21, (52, 50, 54)), (11, (70, 68, 72))):  # outline, cloth, a lighter fold
        for i in range(13):
            t = i / 12
            r = w * (1 - .2 * t)
            x, y = hip[0] + (kx - hip[0]) * t + (6 if w == 11 else 0), hip[1] + (ky - hip[1]) * t
            d.ellipse([x - r, y - r, x + r, y + r], fill=c + (255,))
    lay = Image.new("RGBA", size)
    lay.paste(lower, (round(kx - KNEE[0]), round(ky - KNEE[1])), lower)
    im.alpha_composite(lay.rotate(sh, Image.BICUBIC, center=(kx, ky)))
    if shade != 1:
        n = np.array(im)
        n[..., :3] = n[..., :3] * shade
        im = Image.fromarray(n)
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    meta, whole = {}, {}

    def save(n, im, belt, s):
        f = shrink(im, s)
        f.save(f"{OUT}/{n}.png")
        meta[n] = [round(belt * s), f.height]

    for k, (cols, s, names) in SHEETS.items():
        path = f"art/form/oni_{k}.jpg"
        figs = cells(path, cols, len(names), 250, 40)
        if k == "d":  # the armoured ones have small gaps at the elbows; the first two wear white shoes and shorts
            figs[2:] = cells(path, cols, len(names), 244, 15)[2:]
        for (im, box), (n, belt) in zip(figs, names):
            whole[n] = im, box
            for f in ([] if n[0] == "_" else [n]) + list(CHANGE.get(n, ())):
                save(f, *crop(im, box, belt), s)
    f = Image.open(f"{OUT}/lie.png")  # drawn with his head on the right; every other kit falls on its back, head left
    f.transpose(Image.FLIP_LEFT_RIGHT).save(f"{OUT}/lie.png")
    meta["lie"][0] = f.width - meta["lie"][0] - 12
    lower = shin(whole["c_guard"][0])
    s = SHEETS["a"][1]
    for pose, kind, order, belt in (("c_guard", "walk6", range(6), 218), ("c_upper", "cwalk", STEP_FR, 227)):
        im, box = whole[pose]
        dy = box[0].stop - whole["c_guard"][1][0].stop
        up = torso(im, dy)
        for i, w in enumerate(order):
            size = (560, 560)
            cx = 280
            c = Image.new("RGBA", size)
            for j, sd in ((1, .66), (0, 1)):  # far leg, near leg
                c.alpha_composite(leg(lower, size, (cx + (-13, 13)[j], HIP + 100), *CYC[(w + 3 * j) % 6], sd))
            c.alpha_composite(up.crop((belt - cx, dy - 100, belt - cx + 560, dy + 460)))
            a = np.array(c)[..., 3] > 110
            ys, xs = np.nonzero(a)
            save(f"{kind}_{i}", c.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)), cx - xs.min(), s)
    json.dump(meta, open(f"{OUT}/meta.json", "w"))
    print(len(meta), "frames")


if __name__ == "__main__":
    main()
