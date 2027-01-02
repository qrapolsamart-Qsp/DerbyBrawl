"""Cut the fire-bird sheets into frames for the all-red kit's transformed look.

usage: python3 -I tools/cut_form_bird.py
Reads  art/form/bird_{a,b,d,super,down,e,f,g}.jpg (small sheets are doubled first)
Writes godot/assets/kits/7/form/<frame>.png + meta.json ({frame: [anchor x, base y]})
and    godot/assets/kits/7/form/{e_1-8,box_0-1,bird_0-1,chain,part_*,close_0-1}.png, the large pictures of the scene (BirdMorph.gd).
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

OUT = "godot/assets/kits/7/form"
S, D, E = .19, .2124, .218  # game pixels per sheet pixel; the d and e sheets were drawn smaller
SHEETS = {
    "a": (3, S, [("c_guard", 424), ("c_jab", 1220), ("c_cross", 2036), ("c_upper", 452), ("knee", 1230), ("kick_ext", 2000)]),
    "b": (3, S, [("super", 424), ("release", 1220), ("block", 2040), ("jump", 440), ("jumpkick", 1240), ("hurt", 2080)]),
    "d": (4, D, [("", 0), ("", 0), ("pose", 1720), ("beckon", 2330), ("run_0", 420), ("slide", 1060), ("flykick", 1700), ("win", 2320)]),
    "super": (3, S, [("x_0", 430), ("x_1", 1230), ("x_2", 2058), ("x_3", 480), ("x_4", 1270), ("x_5", 2080)]),
    "down": (3, S, [("hurt_hi", 410), ("fall", 1230), ("lie", 2080), ("getup", 420), ("egg", 1240), ("hatch", 2085)]),
    "e": (4, E, [("e_1", 360), ("e_2", 1060), ("e_3", 1692), ("e_4", 2360), ("e_5", 336), ("e_6", 1008), ("e_7", 1700), ("e_8", 2350)])}
BORROW = {"land4": "getup", "rise": "getup", "land": "x_5", "fall_low": "fall"}
CHANGE = {"e_2": ("sbelt_1", "sbelt_2"), "e_3": ("sbelt_3",), "e_4": ("sbelt_5", "sstep_0"), "e_5": ("sstep_1",), "e_6": ("sstep_2", "sstep_3"),
          "e_7": ("sstep_4",), "e_8": ("sstep_5",)}
# paper shut in beside his head and above his chest, which paper() leaves alone for fear of his eyes
POCKET = {"lie": [(2274, 626)], "getup": [(544, 1313)], "hatch": [(1933, 1020), (1988, 1067)], "x_1": [(1143, 452)], "x_2": [(1942, 213), (1945, 251)], "x_4": [(1302, 1168), (1422, 1209), (1146, 1290)], "e_2": [(832, 570)],
          "e_3": [(1616, 222), (1648, 241), (1451, 262)], "e_7": [(1765, 975)], "e_8": [(2281, 999)], "c_upper": [(330, 1085), (287, 1094)]}
JOINTS = (345, 510), (285, 618), (568, 604)  # hip and knee of the back leg, whose thigh is used for both; knee of the front one, whose shin is
THIGH = [(318, 535), (345, 505), (372, 492), (388, 540), (386, 580), (352, 618), (325, 648), (282, 655), (248, 630), (244, 585), (268, 552)]
SHIN = [(516, 625), (536, 588), (552, 564), (580, 562), (597, 590), (597, 640), (590, 700), (644, 730), (644, 768), (496, 768), (497, 704), (488, 655), (490, 620)]
PELVIS = [(0, 0), (900, 0), (900, 500), (575, 500), (569, 552), (536, 541), (480, 497), (476, 497), (478, 572), (430, 625), (374, 582), (384, 496), (366, 492),
          (344, 535), (326, 556), (258, 562), (245, 566), (236, 592), (222, 612), (196, 645), (0, 645)]
SEAT = [(340, 490), (520, 490), (532, 545), (478, 580), (380, 580), (330, 550)]


def main():
    os.makedirs(OUT, exist_ok=True)
    tmp = tempfile.mkdtemp()
    meta, whole = {}, {}

    def sheet(k):
        im = Image.open(f"art/form/bird_{k}.jpg")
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
            im = pocket(paper(im, True), POCKET.get(n, []))
            whole[n] = im, box
            for f in ([] if k == "e" else [n]) + list(CHANGE.get(n, ())) + [b for b, o in BORROW.items() if o == n]:
                save(f, *crop(im, box, belt), s)
            if k == "e":
                big(n, im, box, belt)

    # the box, the metal bird, the chain and the loose plates
    names = ["box_0", "box_1", "bird_0", "bird_1", "chain"]
    for im, box in cells(sheet("f"), 3, 11, 300):
        x, y = (box[1].start + box[1].stop) / 2, (box[0].start + box[0].stop) / 2
        if x < 1690 or y < 832:
            n = names[int(x // 832) + (3 if y > 832 else 0)]
        else:
            n = "part_" + ("helmet" if y < 1050 and 1950 < x < 2210 else "body" if 1950 < x < 2210 else
                           ("wing" if box[0].start < 1050 else "arm") + ("_l" if x < 2080 else "_r"))
        assert n not in meta, n
        big(n, paper(im), box)

    guard = whole["c_guard"][0]
    thigh, lower = cut(guard, THIGH), cut(guard, SHIN)
    for pose, kind, order, dx, dy in (("c_guard", "walk6", range(6), 0, 0), ("c_upper", "cwalk", STEP_FR, 28, 806)):
        poly = PELVIS
        if dx:
            poly = [(0, 700), (900, 700), (900, 1310), (590, 1310), (588, 1347), (548, 1338), (500, 1301), (496, 1301), (503, 1372), (461, 1426),
                    (402, 1386), (408, 1300), (394, 1298), (372, 1340), (356, 1364), (284, 1376), (268, 1400), (250, 1446), (225, 1475), (0, 1475)]
        up = cut(whole[pose][0], poly)
        for i, w in enumerate(order):
            size, cx = (1100, 1100), 550
            c = Image.new("RGBA", size)
            for j, sd in ((1, .7), (0, 1)):  # far leg, near leg
                c.alpha_composite(leg(thigh, lower, size, (cx + (26, -22)[j], JOINTS[0][1] + 200), *CYC[(w + 3 * j) % 6], sd, JOINTS))
            seat = Image.new("RGBA", size)  # black cloth between the skirt plates
            ImageDraw.Draw(seat).polygon([(x - 424 + cx, y + 200) for x, y in SEAT], fill=(36, 36, 44, 255))
            c.alpha_composite(seat)
            c.alpha_composite(up.crop((424 + dx - cx, dy - 200, 424 + dx - cx + 1100, dy + 900)))
            a = np.array(c)[..., 3] > 110
            ys, xs = np.nonzero(a)
            save(f"{kind}_{i}", c.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)), cx - xs.min(), S)

    im = Image.open("art/form/bird_g.jpg").convert("RGB")
    for n, y0, y1 in (("close_0", 48, 804), ("close_1", 860, 1616)):
        closeup(im.crop((48, y0, 2448, y1)).resize((1440, 454), Image.LANCZOS), n == "close_0").save(f"{OUT}/{n}.png")
        meta[n] = [720, 227]
    json.dump(meta, open(f"{OUT}/meta.json", "w"))
    print(len(meta), "pictures")


if __name__ == "__main__":
    main()
