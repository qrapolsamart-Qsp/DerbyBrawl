"""Cut the ninja-cat sheets into frames for the red-and-white kit's transformed look.

usage: python3 -I tools/cut_form_cat.py
Reads  art/form/cat_{a,b,d,super,down,e,f,g}.jpg (the small ones are doubled first)
Writes godot/assets/kits/6/form/<frame>.png + meta.json ({frame: [anchor x, base y]})
and    godot/assets/kits/6/form/{e_1-8,gun_0-2,bell,box,part_*,close_*}.png, the large pictures of the scene (CatMorph.gd).
He was drawn in a plain red shirt with white sleeves; stripe_cat.py puts his stripes on the pictures of the scene.
"""
import json
import math
import os
import sys
import tempfile

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cut_form_bio import cut, soft
from cut_form_rider import STEP_FR, cells, crop, shrink
from stripe_cat import stripe

OUT = "godot/assets/kits/6/form"
S, D, E = .19, .2237, .216  # game pixels per (doubled) sheet pixel; the d and e sheets were drawn smaller
SHEETS = {
    "a": (3, S, [("c_guard", 424), ("c_jab", 1220), ("c_cross", 2036), ("c_upper", 452), ("knee", 1250), ("kick_ext", 2010)]),
    "b": (3, S, [("super", 424), ("release", 1230), ("block", 2030), ("jump", 430), ("jumpkick", 1180), ("hurt", 2080)]),
    "d": (4, D, [("", 0), ("", 0), ("pose", 1758), ("beckon", 2456), ("run_0", 378), ("slide", 1060), ("flykick", 1716), ("win", 2480)]),
    "super": (3, S, [("x_0", 424), ("x_1", 1250), ("x_2", 2100), ("x_3", 424), ("x_4", 1300), ("x_5", 2080)]),
    "down": (3, S, [("hurt_hi", 450), ("fall", 1270), ("fall_low", 2070), ("land4", 440), ("lie", 1260), ("getup", 2100)]),
    "e": (4, E, [("e_1", 348), ("e_2", 1078), ("e_3", 1757), ("e_4", 2482), ("e_5", 340), ("e_6", 1090), ("e_7", 1760), ("e_8", 2500)])}
BORROW = {"rise": "land4", "land": "land4"}
CHANGE = {"e_1": ("sbelt_1", "sbelt_2"), "e_2": ("sbelt_3",), "e_5": ("sbelt_5", "sstep_0", "sstep_1"), "e_6": ("sstep_2", "sstep_3", "sstep_4"), "e_8": ("sstep_5",)}
# paper shut in between his limbs: a point inside each
POCKET = {"slide": [(913, 1233)], "getup": [(2194, 1266)], "e_2": [(1171, 243)], "e_8": [(2579, 1112)]}
CYC = [(26, 8), (15, 1), (0, -6), (-20, -26), (-4, -50), (21, -20)]  # (thigh, shin) over a stride, as in cut_form_bio.py
HIP, KNEE0 = (345, 500), (290, 612)  # of the back leg, whose thigh is used for both
KNEE = (548, 606)  # of the front leg, whose shin is
THIGH = [(305, 500), (330, 480), (380, 490), (388, 540), (382, 582), (352, 615), (335, 645), (290, 652), (252, 625), (246, 590), (262, 552)]
SHIN = [(500, 606), (532, 580), (560, 562), (594, 580), (597, 640), (592, 706), (642, 726), (642, 768), (492, 768), (497, 700), (490, 622)]
PELVIS = [(0, 0), (900, 0), (900, 470), (602, 470), (562, 522), (542, 546), (480, 492), (474, 492), (474, 584), (440, 590), (400, 588), (378, 574),
          (376, 492), (368, 488), (328, 560), (312, 566), (262, 550), (250, 542), (0, 542)]

SEAT = [(340, 484), (510, 484), (512, 528), (478, 566), (380, 566), (346, 532)]


def pocket(im, at):
    q = np.array(im)
    lab, _ = nd.label((q[..., 3] > 0) & (q[..., :3].min(2) > 236))
    for x, y in at:
        near = lab[y - 12:y + 13, x - 12:x + 13]
        for i in set(near[near > 0]):
            q[nd.binary_dilation(lab == i, iterations=3), 3] = 0
    return Image.fromarray(q)


def closeup(p, holes=False):
    """A panel drawn on black, without the black that reaches its edge (and without large black gaps inside, when holes)."""
    a = np.array(p).astype(int)
    lab, _ = nd.label(a.max(2) < 20)
    rim = set(np.unique(np.concatenate([lab[:, 0], lab[:, -1], lab[0], lab[-1]]))) - {0}
    if holes:
        rim = set(range(1, lab.max() + 1))
    bg = np.isin(lab, [i for i in rim if (lab == i).sum() > 3000])
    al = np.clip(1 - nd.gaussian_filter(nd.binary_dilation(bg, iterations=1).astype(float), 1.2), 0, 1)
    return Image.fromarray(np.dstack([a, al * 255]).astype(np.uint8))


def leg(thigh, lower, size, hip, th, sh, shade, joints=(HIP, KNEE0, KNEE)):
    HIP, KNEE0, KNEE = joints
    im = Image.new("RGBA", size)
    n, a = math.dist(HIP, KNEE0), math.radians(th)
    knee = hip[0] + math.sin(a) * n, hip[1] + math.cos(a) * n
    own = math.degrees(math.atan2(KNEE0[0] - HIP[0], KNEE0[1] - HIP[1]))
    for pic, p, at, turn in ((lower, KNEE, knee, sh), (thigh, HIP, hip, th - own)):
        lay = Image.new("RGBA", size)
        lay.paste(pic, (round(at[0] - p[0]), round(at[1] - p[1])), pic)
        im.alpha_composite(lay.rotate(turn, Image.BICUBIC, center=at))
    q = np.array(im)
    q[..., :3] = q[..., :3] * shade
    return Image.fromarray(q)


def main():
    os.makedirs(OUT, exist_ok=True)
    tmp = tempfile.mkdtemp()
    meta, whole = {}, {}

    def sheet(k):
        im = Image.open(f"art/form/cat_{k}.jpg")
        if im.width < 2000:
            im = im.resize((im.width * 2, im.height * 2), Image.LANCZOS)
        im.save(f"{tmp}/{k}.png")
        return f"{tmp}/{k}.png"

    def save(n, im, belt, s):
        f = shrink(im, s)
        f.save(f"{OUT}/{n}.png")
        meta[n] = [round(belt * s), f.height]

    def big(n, im, box, x=None):
        p = soft(im.crop((box[1].start, box[0].start, box[1].stop, box[0].stop)))
        p.save(f"{OUT}/{n}.png")
        meta[n] = [p.width // 2 if x is None else x - box[1].start, p.height]

    for k, (cols, s, names) in SHEETS.items():
        for (im, box), (n, belt) in zip(cells(sheet(k), cols, len(names), 300), names):
            if not n:
                continue
            im = pocket(im, POCKET.get(n, []))
            if k == "e":
                im = stripe(im, n, box[1].start, box[0].start)
            whole[n] = im, box
            for f in ([] if k == "e" else [n]) + list(CHANGE.get(n, ())) + [b for b, o in BORROW.items() if o == n]:
                save(f, *crop(im, box, belt), s)
            if k == "e":
                big(n, im, box, belt)

    # the cannon, the bell, the tiffin box and the loose plates
    things = cells(sheet("f"), 3, 14, 300)
    names = {}
    for im, box in things:
        x, y = (box[1].start + box[1].stop) / 2, (box[0].start + box[0].stop) / 2
        if y < 832:
            n = f"gun_{int(x // 832)}"
            q = np.array(im)
            lab, m = nd.label((q[..., 3] > 0) & (q[..., :3].min(2) > 205) & (np.ptp(q[..., :3].astype(int), 2) < 22) & (np.arange(q.shape[0])[:, None] > 565))
            for i in range(1, m + 1):  # daylight between the spokes
                if (lab == i).sum() > 40:
                    q[nd.binary_dilation(lab == i, iterations=2), 3] = 0
            im = Image.fromarray(q)
        elif x < 832:
            n, im = "bell", pocket(im, [(554, 1160), (412, 1232), (400, 1240)])
        elif x < 1664:
            n, im = "box", pocket(im, [(1220, 1010)])
        else:
            col, row = int((x - 1664) // 1), y
            left = x < 2010
            n = "part_" + ("helmet" if row < 1060 else "chest" if 1900 < x < 2120 and row < 1300 else "arm" if row < 1230 else "claw" if row < 1430 and (x < 1860 or x > 2160) else "tail" if x > 2110 and row > 1400 else "shin")
            if n[5:] in ("arm", "claw", "shin"):
                n += "_l" if left else "_r"
        if n not in names:
            names[n] = box
            big(n, im, box)
    print(sorted(names))

    im = Image.open("art/form/cat_g.jpg").convert("RGB")
    for n, y0, y1 in (("close_0", 0, 367), ("close_1", 389, 756)):
        p = im.crop((0, y0, im.width, y1)).resize((1440, round((y1 - y0) * 1440 / im.width)), Image.LANCZOS)
        closeup(p).save(f"{OUT}/{n}.png")
        meta[n] = [720, p.height // 2]

    guard = whole["c_guard"][0]
    thigh, lower = cut(guard, THIGH), cut(guard, SHIN)
    for pose, kind, order, dx, dy in (("c_guard", "walk6", range(6), 0, 0), ("c_upper", "cwalk", STEP_FR, 28, 812)):
        poly = PELVIS if not dx else PELVIS[:-2] + [(256, 545), (256, 585), (0, 585)]  # there the tail hangs lower
        up = cut(whole[pose][0], [(x if x in (0, 900) else x + dx, max(0, y + dy) if y else (dy and 700)) for x, y in poly])
        for i, w in enumerate(order):
            size, cx = (1100, 1100), 550
            c = Image.new("RGBA", size)
            for j, sd in ((1, .7), (0, 1)):  # far leg, near leg
                c.alpha_composite(leg(thigh, lower, size, (cx + (26, -22)[j], HIP[1] + 200), *CYC[(w + 3 * j) % 6], sd))
            seat = Image.new("RGBA", size)  # black cloth between the skirt plates, which the narrow stride would leave open
            ImageDraw.Draw(seat).polygon([(x - 424 + cx, y + 200) for x, y in SEAT], fill=(36, 36, 44, 255))
            c.alpha_composite(seat)
            c.alpha_composite(up.crop((424 + dx - cx, dy - 200, 424 + dx - cx + 1100, dy + 900)))
            a = np.array(c)[..., 3] > 110
            ys, xs = np.nonzero(a)
            save(f"{kind}_{i}", c.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)), cx - xs.min(), S)
    json.dump(meta, open(f"{OUT}/meta.json", "w"))
    print(len(meta), "frames")


if __name__ == "__main__":
    main()
