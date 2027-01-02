"""Cut the living-armour sheets into frames for the sky-blue kit's transformed look.

usage: python3 -I tools/cut_form_bio.py
Reads  art/form/bio_{a,b,d,down,super,t,beast,close}.jpg
Writes godot/assets/kits/2/form/<frame>.png + meta.json ({frame: [anchor x, base y]})
and    godot/assets/kits/2/form/{t_1-7,beast_*,open,last,close_*}.png, the large pictures of the transformation scene (BioMorph.gd).
The walk (walk6_*, cwalk_*) is built here: the upper body over two jointed legs cut from the guard.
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

OUT = "godot/assets/kits/2/form"
S = .19
# sheet: (columns, game pixels per sheet pixel, [(frame, x of the middle of his hips)])
SHEETS = {
    "a": (3, S, [("c_guard", 390), ("c_jab", 1166), ("c_cross", 2007), ("c_upper", 420), ("knee", 1195), ("kick_ext", 1975)]),
    "b": (3, S, [("super", 390), ("release", 1163), ("block", 2007), ("jump", 409), ("jumpkick", 1190), ("hurt", 2090)]),
    "down": (3, S, [("hurt_hi", 435), ("fall", 1205), ("fall_low", 2060), ("lie", 425), ("getup", 1264), ("rise", 2080)]),
    "d": (4, .206, [("_0", 339), ("_1", 1007), ("pose", 1690), ("beckon", 2360), ("run_0", 344), ("slide", 991), ("flykick", 1628), ("win", 2374)]),
    "super": (3, S, [("x_0", 444), ("x_1", 1275), ("x_2", 2114), ("x_3", 483), ("x_4", 1285), ("x_5", 2114)]),
    "t": (4, .208, [("_1", 334), ("_2", 1028), ("_3", 1670), ("_4", 2311), ("_5", 344), ("_6", 1017), ("_7", 1628), ("", 0)])}  # the last one has another helmet
# the change on the pitch (QUICK in Game.gd), from the eight pictures of the transformation
CHANGE = {"_1": ("sbelt_1", "sbelt_2"), "_2": ("sbelt_3", "sbelt_5"), "_3": ("sstep_0",), "_4": ("sstep_1",), "_5": ("sstep_2",), "_6": ("sstep_3",),
          "_7": ("sstep_4",), "x_0": ("sstep_5",)}
# bone-white fins on one picture, blue on every other: boxes on the sheet
BONE = {"_7": [(1440, 1040, 1502, 1172), (1475, 1262, 1530, 1382), (1850, 1085, 1922, 1185)]}
# (thigh, shin) in degrees over one stride; + is forward, to the right
CYC = [(26, 8), (15, 1), (0, -6), (-20, -26), (-4, -50), (21, -20)]
HIP, KNEE0 = (302, 488), (272, 592)  # of the back leg, whose thigh is used for both
KNEE = (520, 590)  # of the front leg, whose shin is
THIGH = [(262, 478), (300, 466), (338, 482), (340, 560), (324, 598), (300, 612), (288, 630), (262, 634), (248, 616), (246, 552)]
SHIN = [(522, 546), (556, 548), (572, 590), (566, 700), (640, 740), (640, 790), (470, 790), (478, 690), (460, 640), (478, 594), (512, 590)]
PELVIS = [(0, 0), (900, 0), (900, 462), (448, 462), (424, 500), (416, 537), (372, 537), (362, 500), (336, 466), (0, 462)]
PELVIS_UP = PELVIS[:-1] + [(296, 466), (290, 484), (0, 484)]  # his lowered fist hangs below the belt


def cut(im, poly):
    m = Image.new("L", im.size)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    q = np.array(im)
    q[np.array(m) == 0] = 0
    return Image.fromarray(q)


def leg(thigh, lower, size, hip, th, sh, shade):
    im = Image.new("RGBA", size)
    a = math.radians(th)
    n = math.dist(HIP, KNEE0)
    kx, ky = hip[0] + math.sin(a) * n, hip[1] + math.cos(a) * n
    own = math.degrees(math.atan2(KNEE0[0] - HIP[0], KNEE0[1] - HIP[1]))
    for pic, p, at, turn in ((lower, KNEE, (kx, ky), sh), (thigh, HIP, hip, th - own)):
        lay = Image.new("RGBA", size)
        lay.paste(pic, (round(at[0] - p[0]), round(at[1] - p[1])), pic)
        im.alpha_composite(lay.rotate(turn, Image.BICUBIC, center=at))
    q = np.array(im)
    q[..., :3] = q[..., :3] * shade
    return Image.fromarray(q)


def paper(im, clothes=False):
    """Take out the bits of paper closed in between the limbs and the cords. Nothing of the armour is white and the
    scarf is cream; in his own clothes (clothes) his face and his shoes are left alone."""
    q = np.array(im)
    white = (q[..., 3] > 0) & (q[..., :3].min(2) > 226)
    lab, n = nd.label(white)
    if n and clothes:
        ys = np.nonzero(q[..., 3])[0]
        y = np.array(nd.center_of_mass(white, lab, range(1, n + 1)))[:, 0]
        white = np.isin(lab, 1 + np.nonzero((y > ys.min() + .36 * np.ptp(ys)) & (y < ys.min() + .8 * np.ptp(ys)))[0])
    q[nd.binary_dilation(nd.binary_opening(white, iterations=1), iterations=3) & (q[..., :3].min(2) > 120) & (np.ptp(q[..., :3].astype(int), 2) < 50), 3] = 0
    return Image.fromarray(q)


def soft(im):
    """A clean soft edge and no paper white at the rim."""
    q = np.array(im)
    m = nd.binary_erosion(np.pad(q[..., 3] > 0, 1), iterations=2)[1:-1, 1:-1]
    near = nd.distance_transform_edt(~nd.binary_erosion(m, iterations=1), return_distances=False, return_indices=True)
    q[..., :3] = q[..., :3][near[0], near[1]]
    q[..., 3] = np.clip(nd.gaussian_filter(m.astype(float), .8) * 255, 0, 255)
    return Image.fromarray(q)


def shell(im, boxes):
    """Bone-white fins in the blue of the shell."""
    q = np.array(im)
    for x0, y0, x1, y1 in boxes:
        a = q[y0:y1, x0:x1]
        r, g, b = [a[..., i].astype(int) for i in range(3)]
        v = np.clip((a[..., :3].mean(2) - 60) / 180, 0, 1)[..., None]
        bone = (a[..., 3] > 0) & (r >= b - 6) & (g >= b - 6) & (a[..., :3].max(2) > 60)
        a[..., :3][bone] = (np.array([34, 56, 96]) * (1 - v) + np.array([134, 194, 232]) * v)[bone]
    return Image.fromarray(q)


def main():
    os.makedirs(OUT, exist_ok=True)
    meta, whole = {}, {}

    def save(n, im, belt, s):
        f = shrink(im, s)
        f.save(f"{OUT}/{n}.png")
        meta[n] = [round(belt * s), f.height]

    def big(n, im, box, x):
        p = soft(im.crop((box[1].start, box[0].start, box[1].stop, box[0].stop)))
        p.save(f"{OUT}/{n}.png")
        meta[n] = [x - box[1].start, p.height]

    for k, (cols, s, names) in SHEETS.items():
        for (im, box), (n, belt) in zip(cells(f"art/form/bio_{k}.jpg", cols, len(names), 248, 60), names):
            if not n:
                continue
            if k + n != "t_7":  # bone-white fins there
                im = paper(im, k + n in ("t_1", "t_2", "t_3", "t_4", "d_0", "d_1"))
            if k == "t" and n in BONE:
                im = shell(im, BONE[n])
            whole[k + n] = im, box
            for f in ([] if n[0] == "_" else [n]) + (list(CHANGE.get(n, ())) if k in ("t", "super") else []):
                save(f, *crop(im, box, belt), s)
            if k == "t":
                big("t" + n, im, box, belt)
            if n in ("x_0", "x_2"):
                big("last" if n == "x_0" else "open", im, box, belt)
    for (im, box), n in zip(cells("art/form/bio_beast.jpg", 3, 6, 248, 60), ("egg", "crawl", "lunge", "spread", "cords", "")):
        if n:
            big("beast_" + n, im if n in ("egg", "crawl") else paper(im), box, (box[1].start + box[1].stop) // 2)

    im = Image.open("art/form/bio_close.jpg").convert("RGB")
    for n, y0, y1 in (("close_0", 0, 812), ("close_1", 852, 1664)):
        p = im.crop((0, y0, im.width, y1)).resize((1440, round((y1 - y0) * 1440 / im.width)), Image.LANCZOS)
        a = np.array(p).astype(int)
        lab, _ = nd.label(a.max(2) < 20)
        rim = set(np.unique(np.concatenate([lab[:, 0], lab[:, -1], lab[0], lab[-1]]))) - {0}
        bg = np.isin(lab, [i for i in rim if (lab == i).sum() > 3000])
        al = np.clip(1 - nd.gaussian_filter(nd.binary_dilation(bg, iterations=1).astype(float), 1.2), 0, 1)
        Image.fromarray(np.dstack([a, al * 255]).astype(np.uint8)).save(f"{OUT}/{n}.png")
        meta[n] = [720, p.height // 2]

    guard, gbox = whole["ac_guard"]
    thigh, lower = cut(guard, THIGH), cut(guard, SHIN)
    for pose, kind, order, belt, poly in (("c_guard", "walk6", range(6), 390, PELVIS), ("c_upper", "cwalk", STEP_FR, 420, PELVIS_UP)):
        im, box = whole["a" + pose]
        dy = box[0].stop - gbox[0].stop
        up = cut(im, [(x if x in (0, 900) else x + belt - 390, max(0, y + dy) if y else 0) for x, y in poly])
        for i, w in enumerate(order):
            size, cx = (1100, 1100), 550
            c = Image.new("RGBA", size)
            for j, sd in ((1, .7), (0, 1)):  # far leg, near leg
                c.alpha_composite(leg(thigh, lower, size, (cx + (24, -20)[j], HIP[1] + 200), *CYC[(w + 3 * j) % 6], sd))
            c.alpha_composite(up.crop((belt - cx, dy - 200, belt - cx + 1100, dy + 900)))
            a = np.array(c)[..., 3] > 110
            ys, xs = np.nonzero(a)
            save(f"{kind}_{i}", c.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)), cx - xs.min(), S)
    json.dump(meta, open(f"{OUT}/meta.json", "w"))
    print(len(meta), "frames")


if __name__ == "__main__":
    main()
