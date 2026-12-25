"""Cut the masked-rider transformation sheets into frames for the magpie kit.

usage: python3 -I tools/cut_form_rider.py
Reads  art/form/rider_{a,b,c,t}.jpg
Writes godot/assets/kits/4/form/<frame>.png + meta.json ({frame: [anchor x, base y]})
and    godot/assets/kits/4/form/morph_{0,1,2}.png, the large pictures of the transformation scene.
"""
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage as nd

OUT = "godot/assets/kits/4/form"
# sheet: (columns, game pixels per sheet pixel, [(frame, x of the belt buckle)])
SHEETS = {
    "a": (3, .183, [("c_guard", 386), ("c_jab", 1206), ("c_cross", 2060), ("c_upper", 438), ("knee", 1250), ("kick_ext", 2040)]),
    "b": (3, .183, [("super", 386), ("release", 1206), ("block", 2042), ("jump", 428), ("jumpkick", 1230), ("hurt", 2098)]),
    "c": (3, .183, [(f"walk6_{i}", x) for i, x in enumerate((419, 1268, 2104, 425, 1268, 2103))]),
    "t": (4, .2, [("morph_0", 325), ("morph_1", 1038), ("pose", 1706), ("beckon", 2372), ("run_0", 385), ("slide", 1010),
                  ("flykick", 1690), ("win", 2412)])}


def cells(path, cols, n):
    """The n figures of a sheet, in reading order, as RGBA pictures on the whole sheet's canvas."""
    im = Image.open(path).convert("RGB")
    a = np.array(im).astype(int)
    pale = (a.min(2) > 226) & (a.max(2) - a.min(2) < 16)
    lab, _ = nd.label(pale)
    bg = lab == lab[2, 2]  # only the white that is joined to the border: white feathers stay
    lab, k = nd.label(~bg, np.ones((3, 3)))
    sizes = nd.sum(~bg, lab, range(1, k + 1))
    big = sorted(np.argsort(sizes)[::-1][:n] + 1)
    objs = nd.find_objects(lab)
    boxes = {i: objs[i - 1] for i in big}
    mid = im.height / 2
    big.sort(key=lambda i: ((boxes[i][0].start + boxes[i][0].stop) / 2 > mid, boxes[i][1].start))
    out = []
    for i in big:
        m = lab == i
        # pockets of background closed in by arms and legs: the paper is whiter than any feather
        holes, h = nd.label(m & (a.min(2) > 251))
        size = nd.sum(m, holes, range(1, h + 1))
        for j in np.where(size > 260)[0]:
            m &= ~nd.binary_dilation(holes == j + 1, iterations=2)
        rgba = np.dstack([a.astype(np.uint8), (m * 255).astype(np.uint8)])
        out.append((Image.fromarray(rgba), boxes[i]))
    return out


def shrink(im, s):
    b = im.convert("RGBa").resize((round(im.width * s), round(im.height * s)), Image.LANCZOS).convert("RGBA")
    q = np.array(b)
    solid = q[..., 3] > 110
    lab, k = nd.label(solid, np.ones((3, 3)))
    if k > 1:
        sz = nd.sum(solid, lab, range(1, k + 1))
        for i in range(k):
            if sz[i] < 6:
                solid[lab == i + 1] = False
    q[..., 3] = solid * 255
    return Image.fromarray(q)


def crop(im, box, belt):
    y, x = box
    return im.crop((x.start, y.start, x.stop, y.stop)), belt - x.start


def main():
    os.makedirs(OUT, exist_ok=True)
    pics = {}
    for k, (cols, s, names) in SHEETS.items():
        for (im, box), (n, belt) in zip(cells(f"art/form/rider_{k}.jpg", cols, len(names)), names):
            pics[n] = (*crop(im, box, belt), s)
    meta = {}

    def save(n, im, belt, s):
        f = shrink(im, s)
        f.save(f"{OUT}/{n}.png")
        meta[n] = [round(belt * s), f.height]

    def belt_top(im, bx):
        """Row where the silver belt starts under the scarf, searched beside the buckle."""
        a = np.array(im).astype(int)
        col = a[:, max(0, bx - 60):bx + 60, :3]
        light = ((col.min(2) > 120) & (col.max(2) - col.min(2) < 40)).mean(1)
        rows = [r for r in range(int(im.height * .45), int(im.height * .68)) if light[r] > .3]
        return rows[0]

    # the walk sheet drew the chest and beak a little differently: its legs get the upper body of the guard,
    # and with the raised fists of the uppercut they also carry things
    for torso, kind in (("c_guard", "walk6"), ("c_upper", "cwalk")):
        top, tb, s = pics[torso]
        ty = belt_top(top, tb)
        for i in range(6):
            legs, lb, _ = pics[f"walk6_{i}"]
            if kind == "walk6":
                legs = legs.copy()
            ly = belt_top(legs, lb)
            left = max(tb, lb)
            im = Image.new("RGBA", (left + max(top.width - tb, legs.width - lb), ty + legs.height - ly))
            low = legs.crop((0, ly, legs.width, legs.height))
            up = top.crop((0, 0, top.width, ty + 4))
            im.paste(low, (left - lb, ty), low)
            im.paste(up, (left - tb, 0), up)
            if kind == "walk6":
                pics[f"_w{i}"] = (im, left, s)
            elif i < 5:
                save(f"cwalk_{i}", im, left, s)
    for i in range(6):
        pics[f"walk6_{i}"] = pics.pop(f"_w{i}")
    for n, (im, belt, s) in pics.items():
        if n.startswith("morph_") or n == "pose":
            f = shrink(im, .3)  # drawn at twice this size in the scene
            f.save(f"{OUT}/{n if n != 'pose' else 'morph_2'}.png")
            meta[n if n != "pose" else "morph_2"] = [round(belt * .3), f.height]
        if not n.startswith("morph_"):
            save(n, im, belt, s)
    json.dump(meta, open(f"{OUT}/meta.json", "w"))
    print(len(meta), "frames")


main()
