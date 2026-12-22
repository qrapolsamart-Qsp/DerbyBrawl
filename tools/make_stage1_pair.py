"""Stage 1's two extra opponents, made from fan sprites already in the game (stage 4's g4c and g4b).

usage: python3 tools/make_stage1_pair.py <godot/assets>
gdl (โล่น้องรัก): red shirt with white trim, darker hair, stubble.
gha (คิงแฮรี่):   red shirt, light brown hair, and a very big head.
Replace them with drawn sheets later by running cut_foe_sheet.py with the same key.
"""
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

A = sys.argv[1]
PAD = 40


def recolour(a):
    r, g, b = [a[..., i].astype(float) for i in range(3)]
    blue = (b > r + 22) & (b > g + 8)
    v = np.clip(b / 178, 0, 1.12)
    yellow = (r > 120) & (g > .66 * r) & (b < .5 * r)
    o = a.copy()
    o[blue, :3] = np.stack([v * 216, v * 40, v * 36], -1).clip(0, 255)[blue]
    lum = (r * .5 + g * .5)
    o[yellow, :3] = np.stack([lum * 1.06] * 3, -1).clip(0, 245)[yellow]
    return o


def head(a):
    """(hair mask, face-skin mask, unit vector hair -> chin, head centre)"""
    r, g, b = [a[..., i].astype(int) for i in range(3)]
    op = a[..., 3] > 0
    hair = op & (r > g + 5) & (g >= b) & (r > 34) & (r < 125) & (r - b > 9) & (r - b < 62)
    lab, n = nd.label(nd.binary_closing(hair, iterations=2))
    size = nd.sum(hair, lab, range(1, n + 1))
    hair &= lab == 1 + int(np.argmax(size))
    hy, hx = [q.mean() for q in np.nonzero(hair)]
    yy, xx = np.mgrid[:a.shape[0], :a.shape[1]]
    skin = op & (r > 150) & (r - b > 40) & (g > b) & (g > .5 * r)
    lab, n = nd.label(skin)
    best, bs = None, 0
    for i in range(1, n + 1):  # the skin patch touching the hair most
        m = lab == i
        s = (nd.binary_dilation(m, iterations=4) & hair).sum()
        if s > bs:
            best, bs = m, s
    face = skin & (np.hypot(yy - hy, xx - hx) < 34) & nd.binary_dilation(best, iterations=3)
    fy, fx = [q.mean() for q in np.nonzero(face)]
    d = np.array([fy - hy, fx - hx])
    d /= np.hypot(*d)
    return hair, face, d, (hy, hx), (fy, fx)


def run(src, dst, big):
    meta = json.load(open(f"{A}/meta.json"))
    M = meta["foes"][src]
    N = {"base": {}, "anchor": {}}
    os.makedirs(f"{A}/foes/{dst}", exist_ok=True)
    for k in M["base"]:
        a = np.asarray(Image.open(f"{A}/foes/{src}/{k}.png").convert("RGBA"))
        a = np.pad(a, ((PAD, PAD), (PAD, PAD), (0, 0)))
        hair, face, d, hc, fc = head(a)
        o = recolour(a)
        yy, xx = np.mgrid[:a.shape[0], :a.shape[1]]
        along = (yy - hc[0]) * d[0] + (xx - hc[1]) * d[1]
        f = o.astype(float)
        if big:
            f[hair, :3] = (f[hair, :3] * [1.75, 1.6, 1.35] + [14, 8, 2]).clip(0, 255)
        else:
            f[hair, :3] *= .62
            t = along[face]
            lo = face & (along > np.percentile(t, 62))
            f[lo, :3] = f[lo, :3] * .56 + np.array([52, 36, 28]) * .44
        o = f.astype(np.uint8)
        if big:
            chin = np.percentile(along[face], 97)
            c = (hc[0] + d[0] * chin * .5, hc[1] + d[1] * chin * .5)
            m = (np.hypot(yy - c[0], xx - c[1]) < 31) & (along < chin + 1) & (o[..., 3] > 0)
            q = a.astype(int)
            shirt = (q[..., 2] > q[..., 0] + 22) & (q[..., 3] > 0)
            back = (xx - hc[1]) * -d[0] + (yy - hc[0]) * d[1]  # sideways from the head's own axis
            m &= ~nd.binary_dilation(shirt, iterations=2) & (np.abs(back) < 27)
            lab, _ = nd.label(m)
            m = lab == np.bincount(lab[hair & m]).argmax()
            hd = np.where(m[..., None], o, 0).astype(np.uint8)
            s, piv = 1.27, (hc[1] + d[1] * chin, hc[0] + d[0] * chin)  # grow from the chin
            im = Image.fromarray(hd, "RGBA").convert("RGBa").transform((a.shape[1], a.shape[0]), Image.AFFINE,
                (1 / s, 0, piv[0] * (1 - 1 / s), 0, 1 / s, piv[1] * (1 - 1 / s)), Image.BICUBIC).convert("RGBA")
            h2 = np.asarray(im).copy()
            on = h2[..., 3] > 120
            o[on] = h2[on]
            o[on, 3] = 255
        ys, xs = np.nonzero(o[..., 3])
        Image.fromarray(o[ys.min():ys.max() + 1, xs.min():xs.max() + 1], "RGBA").save(f"{A}/foes/{dst}/{k}.png")
        N["anchor"][k] = int(M["anchor"][k] + PAD - xs.min())
        N["base"][k] = int(M["base"][k] + PAD - ys.min())
    meta["foes"][dst] = N
    json.dump(meta, open(f"{A}/meta.json", "w"))
    print(dst, "ok")


run("g4c", "gdl", False)
run("g4b", "gha", True)
