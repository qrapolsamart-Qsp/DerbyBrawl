"""Build a real 6-step walk (walk6_0-5) for the foes whose sheet only had one stride and one sprint pose.

usage: python3 tools/make_foe_walk.py <godot/assets> <key>=<sheet.jpg>[=<head extra>[=long|=slim|=thin|=RRGGBB]] ...
<head extra>: stance height over that of a normal foe with the same body (1.1 for a very big head).
RRGGBB: colour of the shorts, when something hangs over them and the sampled colour is wrong.
slim: long trousers on thin legs.
thin: shorts on thin legs.
long: he wears long trousers, so the thigh runs into a trouser knee instead of ending in a hem.
Keeps the walk1 upper body and swings two jointed legs under it: the lower leg (knee, sock, shoe) is cut
from the stance pose, the thigh is painted in the shorts' own colour. The far leg is a little darker.
Coordinates are for a 486 px tall pose, the size of the g1b sheet; other sheets are scaled to it.
"""
import json, math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage
from cut_kit_sheets import bg_mask, despeckle

HT = 486
HIP_Y, KNEE = 296, (84, 342)
HIPS = (196, 168)  # near leg, far leg
THIGH = 58
# (thigh, shin) in degrees over one stride; + is forward (these sprites face left)
CYC = [(36, 14), (20, 4), (0, -6), (-24, -30), (-6, -58), (26, -26)]


def poses(path, extra):
    a = np.asarray(Image.open(path).convert("RGB"))
    fg = ~bg_mask(a)
    lab, n = ndimage.label(ndimage.binary_dilation(fg, iterations=6))
    size = ndimage.sum(fg, lab, range(1, n + 1))
    big = np.nonzero(size > size.max() * .3)[0] + 1  # every pose, however many the sheet has
    top = []
    for l in big:
        m = fg & (lab == l)
        ys, xs = np.nonzero(m)
        im = np.dstack([a, (m * 255).astype(np.uint8)])[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        top.append((ys.min(), xs.min(), Image.fromarray(im, "RGBA")))
    first = min(t[0] for t in top)
    row = sorted((t for t in top if t[0] < first + a.shape[0] * .12), key=lambda t: t[1])
    out = []
    for t in row[:2]:  # stance, walk1
        im = t[2]
        out.append(im.convert("RGBa").resize((round(im.width * HT * extra / row[0][2].height), round(im.height * HT * extra / row[0][2].height)), Image.LANCZOS).convert("RGBA"))
    return out


def foot_x(im):
    """left edge of the front foot"""
    return int(np.nonzero((np.asarray(im)[-48:, :, 3] > 0).any(0))[0][0])


INK = (18, 16, 16, 255)
INK_PALE = (74, 70, 78, 255)  # round white cloth


def leg(lower, col, hip, th, sh, size, shade, long=False, slim=0):
    ink = INK_PALE if min(col) > 190 else INK
    im = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    a = math.radians(th)
    kx, ky = hip[0] - math.sin(a) * THIGH, hip[1] + math.cos(a) * THIGH
    # lower leg, turned about the knee
    lay = Image.new("RGBA", size, (0, 0, 0, 0))
    lay.paste(lower, (round(kx - KNEE[0]), round(ky - KNEE[1])), lower)
    im.alpha_composite(lay.rotate(-sh, Image.BICUBIC, center=(kx, ky)))
    # thigh in shorts: tapers to a hem just above the knee
    ux, uy = -math.sin(a), math.cos(a)
    px, py = uy, -ux
    if long:  # trouser leg over the knee and the top of the shin
        b = a + math.radians(sh - th)
        ex, ey = kx - math.sin(b) * 34, ky + math.cos(b) * 34
        caps = [(kx + (ex - kx) * t / 10, ky + (ey - ky) * t / 10, t * .25) for t in range(11)]
    end = 33 - slim if long else 42 - slim  # half the width of the hem
    hx, hy = hip[0] + ux * (THIGH - 8), hip[1] + uy * (THIGH - 8)
    def quad(g):
        return [(hip[0] - px * (52 - slim - g), hip[1] - 20), (hip[0] + px * (52 - slim - g), hip[1] - 20),
                (hx + px * (end - g) - ux * g, hy + py * (end - g) - uy * g), (hx - px * (end - g) - ux * g, hy - py * (end - g) - uy * g)]
    d.polygon(quad(0), fill=ink)
    if long:  # both outlines first, then both fills, so no line crosses the knee
        for w, c in ((33 - slim, ink), (27 - slim, tuple(col) + (255,))):
            for x, y, k in caps:
                d.ellipse([x - w + k, y - w + k, x + w - k, y + w - k], fill=c)
    d.polygon(quad(6), fill=tuple(col) + (255,))
    q = quad(6)
    d.polygon([q[1], q[2], (q[2][0] - px * 24, q[2][1] - py * 24), (q[1][0] - px * 14, q[1][1])], fill=tuple(int(c * .72) for c in col) + (255,))
    if shade != 1:
        n = np.asarray(im).copy()
        n[..., :3] = (n[..., :3] * shade).astype(np.uint8)
        im = Image.fromarray(n, "RGBA")
    return im


def run(assets, key, sheet, extra=1.0, long=False, dye="", slim=0):
    st, w1 = poses(sheet, extra)
    up = st.height - HT  # the part of a big head that sticks out above the normal height
    st = st.crop((foot_x(st) - 10, up, st.width, st.height))
    up1, dx = max(0, w1.height - HT - 2), foot_x(w1) - 30  # same for the walk pose (a hat may stick out further)
    s = np.asarray(st).copy()
    yy, xx = np.mgrid[:s.shape[0], :s.shape[1]]
    skin = (s[..., 0] > 120) & (s[..., 0].astype(int) - s[..., 2] > 45)
    box = (xx > 40) & (xx < 118) & (yy > 316)
    box |= (xx <= 40) & (yy > 400)
    keep = box & ((yy > 362) | ndimage.binary_dilation(skin & box, iterations=6))
    s[..., 3] = np.where(keep, s[..., 3], 0)
    lower = Image.fromarray(s, "RGBA")
    t = np.asarray(st)[292:318, 110:230]
    t = t[t[..., 3] > 0][:, :3]
    col = np.percentile(t, 60, axis=0).astype(int)
    if dye: col = np.array([int(dye[i:i + 2], 16) for i in (0, 2, 4)])
    u = np.asarray(w1).copy()
    yy, xx = np.mgrid[:u.shape[0], :u.shape[1]]
    yy, xx = yy - up1, xx - dx
    shorts = (yy > 292) & (xx > 58) & (xx < 258)
    shorts |= yy > 350  # hands hang to about here at the sides
    u[..., 3] = np.where(shorts, 0, u[..., 3])
    PAD = 60 + up1
    size = (w1.width + 2 * PAD, HT + 2 * PAD)
    meta = json.load(open(f"{assets}/meta.json"))
    M = meta["foes"][key]
    f = Image.open(f"{assets}/foes/{key}/stance.png").height / (HT * extra)
    cx = PAD + sum(HIPS) / 2
    for i in range(6):
        im = Image.new("RGBA", size, (0, 0, 0, 0))
        for j, sh in ((1, .74), (0, 1)):
            th, kn = CYC[(i + 3 * j) % 6]
            im.alpha_composite(leg(lower, col, (PAD + HIPS[j], PAD + HIP_Y), th, kn, size, sh, long, slim))
        im.alpha_composite(Image.fromarray(u, "RGBA"), (PAD - dx, PAD - up1))
        out = im.convert("RGBa").resize((round(size[0] * f), round(size[1] * f)), Image.LANCZOS).convert("RGBA")
        q = np.asarray(out).copy()
        q[..., 3] = np.where(q[..., 3] > 110, 255, 0)
        q = despeckle(q)
        ys, xs = np.nonzero(q[..., 3])
        Image.fromarray(q[ys.min():ys.max() + 1, xs.min():xs.max() + 1], "RGBA").save(f"{assets}/foes/{key}/walk6_{i}.png")
        M["anchor"][f"walk6_{i}"] = int(round(cx * f - xs.min()))
        M["base"][f"walk6_{i}"] = int(ys.max() + 1 - ys.min())
    json.dump(meta, open(f"{assets}/meta.json", "w"))
    print(key, "shorts", col, "ok")


for arg in sys.argv[2:]:
    k, p, *x = arg.split("=")
    run(sys.argv[1], k, p, float(x[0]) if x else 1.0, "long" in x or "slim" in x, next((c for c in x[1:] if len(c) == 6), ""), 10 if "slim" in x else 15 if "thin" in x else 0)
