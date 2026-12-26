"""Cut the horned-armour sheets into frames for the red kit's transformed look.

usage: python3 -I tools/cut_form_oni.py
Reads  art/form/oni_{a,b,d,down,super,t,t_fx,close}.jpg
Writes godot/assets/kits/1/form/<frame>.png + meta.json ({frame: [anchor x, base y]})
and    godot/assets/kits/1/form/{t_0-7,p_*,f_*,close_*}.png, the large pictures of the transformation scene (OniMorph.gd).
The walk (walk6_*, cwalk_*) is built here: the armour's upper body over two jointed legs, the shin and boot cut from
the guard, the thigh painted as black cloth under the skirt plates.
"""
import json
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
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
                  ("flykick", 690), ("win", 1017)]),
    "super": (3, .36, [("x_ready", 218), ("x_draw", 605), ("x_dash", 1040), ("x_slash", 228), ("x_kneel", 690), ("x_sheath", 1040)]),
    "t": (4, .37, [("_0", 160), ("_1", 440), ("_2", 733), ("_3", 1008), ("_4", 176), ("_5", 458), ("_6", 735), ("_7", 1000)])}
# the change on the pitch (QUICK in Game.gd), from the eight pictures of the transformation
CHANGE = {"_0": ("sbelt_1",), "_1": ("sbelt_2", "sbelt_3", "sbelt_5", "sstep_0"), "_2": ("sstep_1", "sstep_2"), "_3": ("sstep_3",),
          "_5": ("sstep_4",), "_7": ("sstep_5",)}
BIG = 2  # the scene's pictures: twice the sheet
# armour that flies in: name, picture it is cut from, box on the sheet
PIECES = [("chest", "_2", (686, 134, 786, 226)), ("shoulder_l", "_2", (630, 104, 698, 174)), ("shoulder_r", "_2", (764, 108, 806, 170)),
          ("skirt", "_2", (646, 214, 806, 282)), ("arm_l", "_2", (586, 168, 652, 242)), ("arm_r", "_2", (786, 164, 866, 240)),
          ("leg_l", "_3", (900, 288, 974, 404)), ("leg_r", "_3", (1000, 270, 1090, 378)), ("helmet", "_7", (944, 448, 1048, 556))]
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


def soft(im):
    """Twice as large, with a clean soft edge and no paper white at the rim."""
    q = np.array(im)
    m = nd.binary_erosion(np.pad(q[..., 3] > 0, 1), iterations=1)[1:-1, 1:-1]
    near = nd.distance_transform_edt(~nd.binary_erosion(m, iterations=1), return_distances=False, return_indices=True)
    q[..., :3] = q[..., :3][near[0], near[1]]
    q[..., 3] = m * 255
    return Image.fromarray(q).convert("RGBa").resize((im.width * BIG, im.height * BIG), Image.LANCZOS).convert("RGBA")


def flames(meta):
    """The painted fire of the effects sheet without the man in it, for adding light: his place stays empty."""
    im = Image.open("art/form/oni_t_fx.jpg").convert("RGB")
    for name, box, foot in (("f_wall", (872, 418, 1130, 846), (998, 836)), ("f_burst", (532, 660, 880, 846), (712, 824)), ("f_aura", (24, 24, 280, 330), (152, 404))):
        a = np.array(im.crop(box)).astype(float)
        dark = np.pad(a.max(2) < 150, 12)
        man = nd.binary_fill_holes(nd.binary_closing(dark, iterations=7))[12:-12, 12:-12]
        man = nd.binary_dilation(nd.binary_opening(man, iterations=2), iterations=3)
        lum = np.clip((250 - a.min(2)) / 250 * 2.3, 0, 1) * ~man
        warm = np.clip((a[..., 0] - a[..., 2] - 12) / 50, 0, 1)
        out = Image.fromarray(np.dstack([a, lum * warm * 255]).astype(np.uint8))
        out.convert("RGBa").resize((out.width * BIG, out.height * BIG), Image.LANCZOS).convert("RGBA").save(f"{OUT}/{name}.png")
        meta[name] = [(foot[0] - box[0]) * BIG, (foot[1] - box[1]) * BIG]


def scene(whole, meta):
    """The eight pictures of the change, the loose pieces of armour, and the two close-ups. The pieces keep the point
    of the body they belong to as their anchor, so drawn at his anchor they lie exactly in place."""
    at = {}
    for n, belt in SHEETS["t"][2]:
        im, (y, x) = whole[n]
        at[n] = belt, y.stop
        soft(im.crop((x.start - 4, y.start - 4, x.stop + 4, y.stop + 4))).save(f"{OUT}/t{n}.png")
        meta[f"t{n}"] = [(belt - x.start + 4) * BIG, (y.stop - y.start + 4) * BIG]
        halo = soft(im.crop((x.start - 30, y.start - 30, x.stop + 30, y.stop + 30))).getchannel("A").filter(ImageFilter.GaussianBlur(16))
        if n in ("_6", "_7"):
            Image.merge("RGBA", [Image.new("L", halo.size, 255)] * 3 + [halo]).save(f"{OUT}/t{n}_h.png")
            meta[f"t{n}_h"] = [(belt - x.start + 30) * BIG, (y.stop - y.start + 30) * BIG]
    for name, n, (x0, y0, x1, y1) in PIECES:
        q = np.array(whole[n][0])[y0:y1, x0:x1]
        a = q[..., :3].astype(int)
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        metal = (r - b > 45) & (r - g > 28) & (r < 235) & (r - g > (r - b) * .56)  # red plates and gold rims, not skin
        metal |= (r - b > 45) & (r < 215) & (g < 150) & (b < 90)
        if name in ("helmet", "leg_l", "leg_r"):
            metal |= (a.max(2) < 110)
        if name == "helmet":
            metal |= (r - b > 30) & (np.mgrid[:a.shape[0], :a.shape[1]][0] < 52)
            py, px = np.mgrid[y0:y1, x0:x1]
            metal &= ~((py > 513) & (px > 974) & (px < 1024))  # his face
        metal &= q[..., 3] > 0
        lab, k = nd.label(nd.binary_closing(metal, iterations=2))
        size = np.bincount(lab.ravel())
        big = np.nonzero(size > (120 if name == "skirt" else size[1:].max() - 1))[0]
        m = np.isin(lab, big[big > 0])
        if name != "helmet":
            m = nd.binary_fill_holes(m)
        m = nd.binary_dilation(m, iterations=2) & (q[..., 3] > 0)
        q[~m] = 0
        soft(Image.fromarray(q)).save(f"{OUT}/p_{name}.png")
        meta[f"p_{name}"] = [(at[n][0] - x0) * BIG, (at[n][1] - y0) * BIG]
    flames(meta)
    im = Image.open("art/form/oni_close.jpg").convert("RGB")
    for n, y0, y1 in (("close_0", 1, 550), ("close_1", 570, 1119)):
        p = im.crop((0, y0, im.width, y1)).resize((1440, round((y1 - y0) * 1440 / im.width)), Image.LANCZOS)
        a = np.array(p).astype(int)
        lab, _ = nd.label(a.max(2) < 20)
        rim = set(np.unique(np.concatenate([lab[:, 0], lab[:, -1], lab[0], lab[-1]]))) - {0}
        bg = np.isin(lab, [i for i in rim if (lab == i).sum() > 3000])
        al = np.clip(1 - nd.gaussian_filter(nd.binary_dilation(bg, iterations=1).astype(float), 1.2), 0, 1)
        Image.fromarray(np.dstack([a, al * 255]).astype(np.uint8)).save(f"{OUT}/{n}.png")
        meta[n] = [720, p.height // 2]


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
    scene(whole, meta)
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
