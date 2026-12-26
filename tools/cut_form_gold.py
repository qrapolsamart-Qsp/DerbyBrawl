"""Cut the golden-hair sheets into frames for the blue kit's transformed look.

usage: python3 -I tools/cut_form_gold.py   (replaces the recoloured frames of the former make_gold_hair.py)
Reads  art/form/gold_{a,b,d,x,down}.jpg and the kit's own frames
Writes godot/assets/kits/3/form/<frame>.png + meta.json ({frame: [anchor x, base y]})
and    godot/assets/kits/3/form/{t_0-4,aura_*}.png, the large pictures of the transformation scene (GoldMorph.gd).
The walk is the new upper body on the legs of the ordinary walk. Poses nobody has drawn yet (carrying, the pipe) are the ordinary frames with the new hair laid on, turned with the head.
"""
import glob
import io
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cut_form_oni import soft
from cut_form_rider import cells, shrink

SRC = "godot/assets/kits/3"
OUT = SRC + "/form"
S = .4  # game pixels per sheet pixel
BIG = 2  # as in cut_form_oni
# sheet: (columns, [(frames, x of the middle of his hips)])
SHEETS = {
    "a": (3, [("c_guard br2", 160), ("c_jab", 575), ("c_cross", 1045), ("c_upper", 175), ("knee g_knee stomp", 605), ("kick_ext", 1012)]),
    "b": (3, [("super", 160), ("release othrow", 575), ("block", 1045), ("jump", 197), ("jumpkick", 615), ("hurt", 1080)]),
    "d": (4, [("_0", 160), ("_1", 487), ("pose", 802), ("beckon", 1172), ("run_0", 182), ("slide", 500), ("flykick", 825), ("win win_1", 1182)]),
    "x": (6, [("", 0), ("", 0), ("", 0), ("", 0), ("", 0), ("", 0),
              ("g_hold", 137), ("run_1", 350), ("", 0), ("", 0), ("win_0 win_2", 1018), ("hurt_back caught", 1228)]),
    # drawn twice as large; read at half size
    "down": (3, [("hurt_hi", 215), ("fall", 588), ("fall_low", 968), ("lie", 215), ("getup land", 590), ("rise", 955)])}
# the scene and the quick change: he screams in his own clothes, the hair turns, the power bursts out, he poses
SCENE = {"_0": "t_0", "_1": "t_1", "super": "t_2", "pose": "t_3", "win": "t_4"}
CHANGE = {"_0": ("sbelt_1", "sbelt_2"), "_1": ("sbelt_3", "sbelt_5"), "super": ("sstep_0", "sstep_1", "sstep_2", "sstep_3"), "pose": ("sstep_4", "sstep_5")}
OLD = ["lift", "throw", "g_throw", "cwalk1", "cwalk2", "p_ready", "p_wind", "p_swing", "p_smash"] \
    + [f"{k}walk_{i}" for k in "cp" for i in range(5)]
# paper closed in between arm and body, too small for cells() to see: (sheet, x, y)
POCKETS = {"win": (1132, 564), "c_guard": (240, 143)}
RAMP = np.array([[70, 34, 4], [168, 92, 10], [236, 164, 24], [255, 214, 64], [255, 246, 170]], float)


def tidy(im, name):
    """No paper at the rim, and his own white shoes instead of the brown ones."""
    q = np.array(im)
    m = q[..., 3] > 0
    if name in POCKETS:
        x, y = POCKETS[name]
        lab, _ = nd.label(q[..., :3].min(2) > 222)
        near = np.unique(lab[y - 8:y + 9, x - 8:x + 9])
        m &= ~nd.binary_dilation(np.isin(lab, near[near > 0]), iterations=1)
    m = nd.binary_erosion(m)
    a = q[..., :3].astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    lum = a.mean(2)
    low = np.nonzero(m)[0]
    low = np.arange(len(m))[:, None] > low.min() + (.6 if name[0] == "_" else 0) * (low.max() - low.min())  # not his dark hair
    brown = m & low & (r - b > 2) & (r - b < 62) & (r >= g - 2) & (lum > 34) & (lum < 142) & (r - g < 34)
    lab, n = nd.label(nd.binary_opening(brown, iterations=2))
    for i in range(1, n + 1):
        p = lab == i
        if p.sum() < 220:
            continue
        ys, xs = np.nonzero(p)
        near = np.zeros(m.shape, bool)
        near[max(0, ys.min() - 6):ys.max() + 9, max(0, xs.min() - 6):xs.max() + 7] = True
        z = near & brown & nd.binary_dilation(p, iterations=9)
        v = np.clip((lum[z] - 40) / 60, 0, 1)[:, None]
        q[z, :3] = np.array([138, 130, 124]) * (1 - v) + np.array([250, 248, 238]) * v
    q[..., 3] = m * 255
    return Image.fromarray(q)


def crop(im):
    x0, y0, x1, y1 = im.getchannel("A").getbbox()
    return im.crop((x0, y0, x1, y1)), x0


def sheet(k):
    path = f"art/form/gold_{k}.jpg"
    if k != "down":
        return path
    im, f = Image.open(path), io.BytesIO()
    im.resize((im.width // 2, im.height // 2), Image.LANCZOS).save(f, "PNG")
    return f


def largest(m):
    lab, n = nd.label(m)
    return lab == 1 + np.argmax(nd.sum(m, lab, range(1, n + 1)))


def masks(q):
    """Dark hair and headband of an ordinary frame."""
    r, g, b, al = [q[..., i].astype(int) for i in range(4)]
    hi, lo = np.maximum(np.maximum(r, g), b), np.minimum(np.minimum(r, g), b)
    red = (al > 100) & (r > 120) & (r - g > 70) & (r - b > 60) & (g < 100)
    dark = (al > 100) & (hi < 135) & (hi - lo < 26)
    lab, n = nd.label(dark & (hi > 38), np.ones((3, 3)))
    near = nd.binary_dilation(red, iterations=4)
    best = max(range(1, n + 1), key=lambda i: ((lab == i) & near).sum() if (lab == i).sum() >= 60 else -1)
    hair = nd.binary_dilation(lab == best, iterations=2) & dark
    return hair, largest(red & nd.binary_dilation(lab == best, iterations=7))


def golden(im, tuft, at, turn, cut):
    """An ordinary frame with the new hair: the old hair turns gold, the new locks go on top of the headband."""
    P = 24
    q = np.pad(np.array(im), ((P, P), (P, P), (0, 0)))
    hair, band = masks(q)
    by, bx = [v.mean() for v in np.nonzero(band)]
    y, x = np.mgrid[:q.shape[0], :q.shape[1]]
    hair &= np.hypot(x - bx, y - by) < (15 if cut else 26)  # not the raised pipe
    if cut:
        hair[:np.nonzero(hair)[0].max() - 26] = False
    t = np.clip(q[..., :3].max(2) / 125 * 1.35, 0, 1) * (len(RAMP) - 1)
    i = np.minimum(t.astype(int), len(RAMP) - 2)
    up = np.radians(turn)  # the crown goes, the hair at his temples stays and turns gold
    crown = hair & ((x - bx) * np.sin(up) + (y - by) * np.cos(up) < -1)
    crown = nd.binary_dilation(crown, iterations=2) & (hair | (q[..., :3].max(2) < 70)) & ((x - bx) * np.sin(up) + (y - by) * np.cos(up) < -1)
    q[hair, :3] = (RAMP[i] + (RAMP[i + 1] - RAMP[i]) * (t - i)[..., None])[hair]
    if not cut:
        q[crown] = 0
    out = Image.fromarray(q)
    lay = Image.new("RGBA", (out.width * 2, out.height * 2))
    cx, cy = out.width, out.height
    lay.paste(tuft, (round(cx - at[0]), round(cy - at[1])))
    lay = lay.rotate(turn, Image.NEAREST, center=(cx, cy))
    top = Image.new("RGBA", out.size)
    top.paste(lay, (round(bx - cx), round(by - cy)))
    out.alpha_composite(top)
    return out, P


def aura(im, name, meta, hip, seed):
    """Eight pictures of a tall flame round the figure, for adding light; they loop."""
    PX, UP, F = 120, 330, 8
    m = np.pad(np.array(im)[..., 3] > 0, ((UP, 24), (PX, PX)))
    m[:, :PX + 60] &= np.arange(len(m))[:, None] > UP + 90  # the flying scarf does not burn
    h, w = m.shape[0] // 2, m.shape[1] // 2
    m = np.array(Image.fromarray((m * 255).astype(np.uint8)).resize((w, h))) / 255.0
    cx = (hip + PX) / 2
    top = UP / 2
    yy, xx = np.mgrid[:h, :w]
    fat = nd.distance_transform_edt(m < .5)
    # how deep inside the flame a point is: near the body, or above it within a cone that closes towards the tip
    tall = np.clip((h - yy) / h, 0, 1)
    cone = 1 - np.abs(xx - cx - 4) / (128 * np.clip(1.0 - tall, 0, 1) ** .75 + 1)
    v0 = np.minimum(np.maximum(1 - fat / 34, np.where(yy < top + 90, cone, -1)), 1)
    v0 = nd.gaussian_filter(v0, 3)
    rng = np.random.default_rng(seed)
    ph = 120
    noise = []
    for sx, sy, k in ((9, 34, .3), (4, 15, .13)):
        z = nd.gaussian_filter(rng.standard_normal((ph, w)), (sy / 3, sx / 2.4), mode="wrap")
        noise.append(z / z.std() * k)
    inside = nd.gaussian_filter(m, 2.5)
    for f in range(F):
        n = sum(z[(yy + round(ph * f / F) * (1 + j)) % ph, xx] for j, z in enumerate(noise))
        v = v0 + n * (.3 + .5 * tall) - .04
        rgb = np.zeros((h, w, 3))
        al = np.zeros((h, w))
        for lo, c, k in ((.02, (255, 130, 10), .38), (.2, (255, 180, 40), .5), (.48, (255, 215, 90), .4), (.86, (255, 244, 180), .3)):
            q = np.clip((v - lo) / .035, 0, 1) * k
            rgb = rgb * (1 - q[..., None]) + np.array(c) * q[..., None]
            al = al + (1 - al) * q
        rgb /= np.maximum(al, .01)[..., None]
        fade = np.clip((h - 4 - yy) / 26, 0, 1) * np.clip(yy / 30, 0, 1) * np.clip(np.minimum(xx, w - 1 - xx) / 10, 0, 1)
        al = al * (1 - .8 * inside) * fade * (.55 + .45 * np.clip(fat / 26, 0, 1))
        Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(al, 0, 1) * 255]).astype(np.uint8)).save(f"{OUT}/{name}_{f}.png")
        meta[f"{name}_{f}"] = [round(cx), round((UP + im.height) / 2)]


def main():
    os.makedirs(OUT, exist_ok=True)
    for f in glob.glob(OUT + "/*.png"):
        os.remove(f)
    old, meta, whole = json.load(open(SRC + "/meta.json")), {}, {}
    for k, (cols, names) in SHEETS.items():
        for (im, box), (n, hip) in zip(cells(sheet(k), cols, len(names), 250, 40), names):
            if not n:
                continue
            first = n.split()[0]
            c, x0 = crop(tidy(im, first))
            whole[first] = c, hip - x0
            f = shrink(c, S)
            for m in ([] if first[0] == "_" else n.split()) + list(CHANGE.get(first, ())):
                f.save(f"{OUT}/{m}.png")
                meta[m] = [round((hip - x0) * S), f.height]
    for n, k in SCENE.items():
        c, hip = whole[n]
        soft(c).save(f"{OUT}/{k}.png")
        meta[k] = [hip * BIG, c.height * BIG]
    aura(*whole["super"][:1], "aura_a", meta, whole["super"][1], 3)
    aura(*whole["pose"][:1], "aura_b", meta, whole["pose"][1], 5)

    guard = Image.open(f"{OUT}/c_guard.png")
    g = np.array(guard)
    a = g[..., :3].astype(int)
    blue = (g[..., 3] > 0) & (a[..., 2] - a[..., 0] > 60)
    HEM_NEW, HEM_OLD = guard.height - 58, 68
    new_x = np.nonzero(blue[HEM_NEW - 2:HEM_NEW + 1])[1].mean()
    for w in ["walk6_%d" % i for i in range(6)]:
        q = np.array(Image.open(f"{SRC}/{w}.png").convert("RGBA"))
        b = q[..., :3].astype(int)
        bl = (q[..., 3] > 0) & (b[..., 2] - b[..., 0] > 60)
        ox = np.nonzero(bl[HEM_OLD - 2:HEM_OLD + 1])[1].mean()
        q[:HEM_OLD] = 0
        P = 30
        c = Image.new("RGBA", (q.shape[1] + 2 * P, q.shape[0] + 40))
        dy = 40
        c.paste(Image.fromarray(q), (P, dy))
        top = g.copy()
        top[HEM_NEW:] = 0
        c.alpha_composite(Image.fromarray(top), (round(P + ox - new_x), dy + HEM_OLD - HEM_NEW))
        x0, y0, x1, y1 = c.getbbox()
        c.crop((x0, y0, x1, y1)).save(f"{OUT}/{w}.png")
        meta[w] = [old[w][0] + P - x0, old[w][1] + dy - y0]
    for a_, b_ in (("gwk_1", "walk6_0"), ("gwk_pass", "walk6_2"), ("gwk_2", "walk6_3")):
        Image.open(f"{OUT}/{b_}.png").save(f"{OUT}/{a_}.png")
        meta[a_] = meta[b_]

    # the locks above the headband of the guard
    r, gg, b = a[..., 0], a[..., 1], a[..., 2]
    band = (g[..., 3] > 0) & (r > 120) & (r - gg > 70) & (r - b > 60) & (gg < 100)
    yel = (g[..., 3] > 0) & (r > 190) & (gg > 120) & (r - b > 110) & (np.arange(g.shape[0])[:, None] < 26)
    lock = nd.binary_dilation(yel, iterations=2) & (g[..., 3] > 0) & ~band
    hx = np.nonzero(yel)[1]
    band = largest(band & (np.arange(g.shape[0])[:, None] < 40))
    band &= (np.arange(g.shape[1])[None] >= hx.min()) & (np.arange(g.shape[1])[None] <= hx.max() + 1)
    lock &= np.arange(g.shape[0])[:, None] <= np.nonzero(band)[0].mean() + 1
    t = g.copy()
    t[~lock] = 0
    at = [np.nonzero(band)[1].mean(), np.nonzero(band)[0].mean()]
    for k in OLD:
        if k not in old:
            continue
        im = Image.open(f"{SRC}/{k}.png").convert("RGBA")
        f, P = golden(im, Image.fromarray(t), at, {"throw": 14, "g_throw": 14}.get(k, 0), k == "p_wind")
        x0, y0, x1, y1 = f.getbbox()
        f.crop((x0, y0, x1, y1)).save(f"{OUT}/{k}.png")
        meta[k] = [old[k][0] + P - x0, old[k][1] + P - y0]
    json.dump(meta, open(OUT + "/meta.json", "w"))
    print(len(meta), "frames")


if __name__ == "__main__":
    main()
