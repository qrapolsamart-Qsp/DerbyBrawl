"""Cut the steel-suit sheets into frames for the white-sleeved kit's transformed look.

usage: python3 -I tools/cut_form_iron.py
Reads  art/form/iron_{a,b,d,super,down,e,f,g}.jpg (small sheets are doubled first)
Writes godot/assets/kits/8/form/<frame>.png + meta.json ({frame: [anchor x, base y]})
and    godot/assets/kits/8/form/{e_1-8,arm_0-1,cannon,pad_0,remote,part_*,close_0-1}.png, the large pictures of the scene (IronMorph.gd).
Half the sheets came with white legs and shoulders; iron_match.py brings them into line with the first two.
"""
import json
import os
import sys
import tempfile

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cut_form_bio import cut, paper, soft
from cut_form_cat import CYC, closeup, leg, pocket
from cut_form_rider import STEP_FR, cells, crop, shrink
from iron_match import match

OUT = "godot/assets/kits/8/form"
S, D, E = .19, .209, .216  # game pixels per sheet pixel; the d and e sheets were drawn smaller
SHEETS = {
    "a": (3, S, [("c_guard", 393), ("c_jab", 1199), ("c_cross", 2029), ("c_upper", 430), ("knee", 1188), ("kick_ext", 1984)]),
    "b": (3, S, [("super", 393), ("release", 1199), ("block", 2021), ("jump", 430), ("jumpkick", 1231), ("hurt", 2080)]),
    "d": (4, D, [("", 0), ("", 0), ("pose", 1680), ("beckon", 2372), ("run_0", 343), ("slide", 994), ("flykick", 1693), ("win", 2379)]),
    "super": (3, S, [("x_0", 399), ("x_1", 1248), ("x_2", 2034), ("x_3", 430), ("x_4", 1335), ("x_5", 2109)]),
    "down": (3, S, [("hurt_hi", 443), ("fall", 1229), ("lie", 2059), ("getup", 424), ("hover", 1260), ("land", 2022)]),
    "e": (4, E, [("e_1", 325), ("e_2", 1008), ("e_3", 1680), ("e_4", 2369), ("e_5", 363), ("e_6", 1017), ("e_7", 1680), ("e_8", 2339)])}
BORROW = {"land4": "land", "rise": "getup", "fall_low": "fall"}
CHANGE = {"e_1": ("sbelt_1", "sbelt_2"), "e_2": ("sbelt_3",), "e_3": ("sbelt_5", "sstep_0"), "e_4": ("sstep_1",), "e_5": ("sstep_2", "sstep_3"),
          "e_6": ("sstep_4",), "e_8": ("sstep_5",)}
# paper shut in between his limbs: a point inside each
POCKET = {"c_guard": [(307, 215)], "super": [(317, 219)], "c_jab": [(1124, 215)], "release": [(1130, 219)], "c_cross": [(1930, 213)], "block": [(1953, 219)],
          "c_upper": [(297, 1060)], "jump": [(307, 1060)], "knee": [(1104, 1022)], "kick_ext": [(1809, 1044)], "jumpkick": [(1034, 1044)], "hurt": [(1882, 1088)],
          "e_6": [(944, 981)], "e_7": [(1605, 931)], "e_8": [(2251, 1000)], "run_0": [(310, 942)], "x_5": [(2001, 1305)], "hurt_hi": [(280, 458)], "lie": [(2230, 656)]}
JOINTS = (318, 515), (268, 598), (520, 590)  # hip and knee of the back leg, whose thigh is used for both; knee of the front one, whose shin is
THIGH = [(283, 478), (318, 482), (350, 505), (362, 535), (345, 570), (318, 600), (298, 612), (290, 628), (268, 638), (245, 626), (238, 600), (235, 575), (240, 540), (255, 510), (270, 487)]
SHIN = [(472, 592), (500, 562), (518, 543), (545, 543), (554, 580), (552, 690), (570, 704), (612, 732), (612, 768), (474, 768), (474, 715), (484, 700), (482, 660), (463, 640), (463, 600)]
PELVIS = [(0, 0), (900, 0), (900, 455), (450, 462), (430, 482), (415, 500), (403, 535), (393, 541), (360, 541), (352, 515), (340, 497), (318, 483), (285, 480), (0, 480)]
SEAT = [(292, 478), (446, 470), (436, 520), (402, 545), (350, 545), (310, 520)]


def main():
    os.makedirs(OUT, exist_ok=True)
    tmp = tempfile.mkdtemp()
    meta, whole = {}, {}

    def sheet(k):
        im = Image.open(f"art/form/iron_{k}.jpg")
        if im.width < 2000:
            im = im.resize((im.width * 2, im.height * 2), Image.LANCZOS)
        im.save(f"{tmp}/{k}.png")
        return f"{tmp}/{k}.png"

    def save(n, im, belt, s):
        f = shrink(im, s)
        f.save(f"{OUT}/{n}.png")
        meta[n] = [round(belt * s), f.height]

    def tight(im):
        ys, xs = np.nonzero(np.array(im)[..., 3])
        return slice(int(ys.min()), int(ys.max()) + 1), slice(int(xs.min()), int(xs.max()) + 1)

    def big(n, im, box, x=None):
        p = soft(im.crop((box[1].start, box[0].start, box[1].stop, box[0].stop)))
        p.save(f"{OUT}/{n}.png")
        meta[n] = [p.width // 2 if x is None else x - box[1].start, p.height]

    for k, (cols, s, names) in SHEETS.items():
        for i, ((im, box), (n, belt)) in enumerate(zip(cells(sheet(k), cols, len(names), 300), names)):
            if not n:
                continue
            im = match(pocket(im, POCKET.get(n, [])), k, i)
            if n == "e_5":  # drawn with bare legs again: he keeps the armoured ones of the picture before
                old, low = whole["e_4"][0], Image.new("RGBA", im.size)
                for x0, x1, y0 in ((2235, 2505, 412), (2170, 2570, 500)):
                    low.paste(old.crop((x0, y0, x1, 730)), (363 - 2369 + x0, y0 + 757))
                q = np.array(im)
                xx = np.arange(im.width)
                q[1172:, (xx > 205) & (xx < 525)] = 0
                q[1290:] = 0
                low.alpha_composite(Image.fromarray(q))
                im, box = low, tight(low)
            whole[n] = im, box
            for f in ([] if k == "e" else [n]) + list(CHANGE.get(n, ())) + [b for b, o in BORROW.items() if o == n]:
                save(f, *crop(im, box, belt), s)
            if k == "e":
                big(n, im, box, belt)

    # the workshop: robot arms, cannon, platform, remote control, and the loose suit
    names = ["arm_0", "arm_1", "cannon", "pad_0", "remote", "part_body"]
    for im, box in cells(sheet("f"), 3, 10, 300):
        x, y = (box[1].start + box[1].stop) / 2, (box[0].start + box[0].stop) / 2
        if box[1].stop - box[1].start < 60:
            continue
        n = names[int(x // 832) + (3 if y > 832 else 0)]
        if n == "part_body" and box[1].stop - box[1].start < 300:
            n = ("part_gun" if y < 1200 else "part_leg") + ("_l" if x < 2080 else "_r")
        assert n not in meta, n
        big(n, paper(im) if n in ("arm_0", "arm_1", "cannon") else im, box)

    guard = whole["c_guard"][0]
    thigh, lower = cut(guard, THIGH), cut(guard, SHIN)
    for pose, kind, order, dx, dy in (("c_guard", "walk6", range(6), 0, 0), ("c_upper", "cwalk", STEP_FR, 40, 816)):
        up = cut(whole[pose][0], [(x if x in (0, 900) else x + dx, y + dy if y else (dy and 700)) for x, y in PELVIS])
        for i, w in enumerate(order):
            size, cx, bx = (1100, 1100), 550, 393
            c = Image.new("RGBA", size)
            seat = Image.new("RGBA", size)  # dark cloth between the plates
            ImageDraw.Draw(seat).polygon([(x - bx + cx, y + 200) for x, y in SEAT], fill=(52, 54, 64, 255))
            c.alpha_composite(seat)
            for j, sd in ((1, .7), (0, 1)):  # far leg, near leg
                c.alpha_composite(leg(thigh, lower, size, (cx + (22, -26)[j], JOINTS[0][1] + 188), *CYC[(w + 3 * j) % 6], sd, JOINTS))
            c.alpha_composite(up.crop((bx + dx - cx, dy - 200, bx + dx - cx + 1100, dy + 900)))
            y, x = tight(c)
            save(f"{kind}_{i}", c.crop((x.start, y.start, x.stop, y.stop)), cx - x.start, S)

    im = Image.open("art/form/iron_g.jpg").convert("RGB")
    for n, y0, y1 in (("close_0", 29, 363), ("close_1", 393, 727)):
        p = im.crop((29, y0, 1315, y1)).resize((1440, 374), Image.LANCZOS)
        closeup(p).save(f"{OUT}/{n}.png")
        meta[n] = [720, 187]
    json.dump(meta, open(f"{OUT}/meta.json", "w"))
    print(len(meta), "pictures")


if __name__ == "__main__":
    main()
