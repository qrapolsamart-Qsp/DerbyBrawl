"""Cut the masked-rider transformation sheets into frames for the magpie kit.

usage: python3 -I tools/cut_form_rider.py
Reads  art/form/rider_{a,b,t}.jpg and the kit's own walk6 frames (rider_c, the walk sheet, is not used)
Writes godot/assets/kits/4/form/<frame>.png + meta.json ({frame: [anchor x, base y]})
and    godot/assets/kits/4/form/morph_*.png, the large pictures of the transformation scene.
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
    "t": (4, .2, [("morph_0", 325), ("morph_1", 1038), ("pose", 1706), ("beckon", 2372), ("run_0", 385), ("slide", 1010),
                  ("flykick", 1690), ("win", 2412)])}


PAD = 60
STEP_FR = (0, 1, 4, 5, 2)  # as in Game.gd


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


def suit_legs(im):
    """The legs of an ordinary walk frame as the rider's suit; also the row of the shirt's hem."""
    q = np.array(im)
    a = q[..., :3].astype(int)
    on = q[..., 3] > 0
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    lum = a.mean(2)
    skin = on & (r - b > 45) & (lum > 60)
    h = im.height
    rows = np.arange(h)[:, None]
    white = on & (a.min(2) > 150) & (a.max(2) - a.min(2) < 50)
    wide = white[:round(h * .85)].sum(1)
    hem = max(i for i in range(round(h * .45), round(h * .72)) if wide[i] >= 3) + 1
    leg = on & (rows >= hem)
    suit = np.array([[14, 15, 20], [30, 31, 39], [47, 49, 60], [74, 77, 92]])
    out = a.copy()

    def tone(m, lo, hi):
        k = np.clip((lum - lo) / (hi - lo) * 4, 0, 3).astype(int)
        out[m] = suit[k[m]]

    tone(leg & skin, 60, 215)
    cloth = leg & ~skin
    out[cloth] = np.clip(lum[cloth][:, None] * (.97, .98, 1.1) + (2, 2, 4), 0, 255)
    tone(cloth & (rows > h * .72) & (lum > 85), 70, 290)  # the white shoes
    # what is left of the red outline round the skin
    out[leg & (r > b + 18) & (lum < 75)] = suit[0]
    knees, n = nd.label(nd.binary_opening(leg & skin, iterations=1))
    for i in range(1, n + 1):
        m = knees == i
        if m.sum() < 25:
            continue
        cy, cx = nd.center_of_mass(m)
        yy, xx = np.mgrid[:h, :im.width]
        d = np.hypot((xx - cx - 1) / 4.6, (yy - cy) / 5.2)
        far = lum[m].mean() < 128
        pad = leg & (d < 1)
        out[pad] = (150, 156, 170) if far else (206, 212, 222)
        out[pad & (np.hypot((xx - cx) / 4.6, (yy - cy + 1.5) / 5.2) < .62)] = (186, 192, 204) if far else (246, 248, 252)
        out[leg & skin & (d >= 1) & (d < 1.28)] = suit[0]
    q[..., :3] = out
    q[~leg] = 0
    return Image.fromarray(q.astype(np.uint8)), hem


def big(im, belt, name, meta):
    """A picture for the transformation scene: full size, soft clean edge. The last one also gets three pictures of
    light: _e the body as energy, _h its halo (PAD wider on each side), _v the lit visor."""
    q = np.array(im).astype(float)
    m = q[..., 3] > 0
    m = nd.binary_opening(nd.binary_erosion(m, iterations=2), iterations=1)
    # colours at the rim come from just inside it, so no paper white shows
    core = nd.binary_erosion(m, iterations=2)
    near = nd.distance_transform_edt(~core, return_distances=False, return_indices=True)
    rgb = q[..., :3][near[0], near[1]]
    a = np.clip(nd.gaussian_filter(m.astype(float), .9), 0, 1)

    def out(n, c, al):
        Image.fromarray(np.dstack([np.clip(c, 0, 255), np.clip(al, 0, 1) * 255]).astype(np.uint8)).save(f"{OUT}/{n}.png")

    out(name, rgb, a)
    meta[name] = [round(belt), im.height]
    if name != "morph_2":
        return
    lum = rgb.mean(2) / 255
    edge = np.clip(np.hypot(nd.sobel(nd.gaussian_filter(lum, 1.5), 0), nd.sobel(nd.gaussian_filter(lum, 1.5), 1)) * .9, 0, 1)
    rim = np.clip(1 - nd.distance_transform_edt(m) / 16, 0, 1) ** 1.6
    e = np.clip(.2 + .3 * lum + .5 * edge + .7 * rim, 0, 1)[..., None]
    c = np.array([16, 120, 78]) * (1 - e) + np.array([225, 255, 240]) * e  # green light, white where it is strongest
    out("morph_e", c, a)
    meta["morph_e"] = meta[name]
    big_ = np.pad(m.astype(float), PAD)
    out("morph_h", np.full((*big_.shape, 3), 255), nd.gaussian_filter(big_, 9) * .55 + nd.gaussian_filter(big_, 26) * .7)
    meta["morph_h"] = [round(belt) + PAD, im.height + PAD]
    r_, g_, b_ = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    v = m & (g_ > r_ + 30) & (g_ > b_ + 12)
    v[int(im.height * .3):] = False
    out("morph_v", np.array([120, 255, 180]) * .5 + rgb * .9, nd.gaussian_filter(v.astype(float), 1.2))
    meta["morph_v"] = meta[name]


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
        rows = [r for r in range(int(im.height * .45), int(im.height * .7)) if light[r] > .62]
        return rows[0], rows[-1]

    for n, (im, belt, s) in pics.items():
        if n.startswith("morph_") or n == "pose":
            big(im, belt, n if n != "pose" else "morph_2", meta)
        if not n.startswith("morph_"):
            save(n, im, belt, s)
    # The walk sheet keeps the same foot on the ground in every picture, which looks like limping. So the steps
    # come from his ordinary walk, dressed in the suit, under the upper body of the guard (or raised fists, to carry).
    base = json.load(open("godot/assets/kits/4/meta.json"))
    for torso, kind, order in (("c_guard", "walk6", range(6)), ("c_upper", "cwalk", STEP_FR)):
        top, tb, s = pics[torso]
        ty = belt_top(top, tb)[1] + 6
        up = shrink(top.crop((0, 0, top.width, ty)), s)  # down to the lower edge of the belt
        for i, w in enumerate(order):
            legs, hem = suit_legs(Image.open(f"godot/assets/kits/4/walk6_{w}.png").convert("RGBA"))
            lb = base[f"walk6_{w}"][0]
            ub = round(tb * s)
            left = max(ub, lb)
            dy = up.height - 3  # the belt covers the seam
            im = Image.new("RGBA", (left + max(up.width - ub, legs.width - lb), dy + legs.height - hem))
            low = legs.crop((0, hem, legs.width, legs.height))
            im.paste(low, (left - lb, dy), low)
            im.paste(up, (left - ub, 0), up)
            im.save(f"{OUT}/{kind}_{i}.png")
            meta[f"{kind}_{i}"] = [left, im.height]
    json.dump(meta, open(f"{OUT}/meta.json", "w"))
    print(len(meta), "frames")


main()
