"""Build assets/props/*.png at sizes that fit the characters (a standing man is about 138 px, so 0.79 px per cm).

usage: python3 -I tools/size_props.py <art> <godot/assets/props>

HEIGHT is the finished height in pixels. The first six come from the small originals in art/props, the rest from
art/props_sheet2.jpg. The pipe on the ground is drawn here, to look like the one in the hero's hands.
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

HEIGHT = {"cone": 56, "chair": 68, "bin": 80, "crate": 50, "board": 74, "cooler": 138,
          "tyre": 54, "keg": 58, "ballbag": 72, "barrier": 82}
SHEET2 = ["pipe", "tyre", "keg", "ballbag", "barrier"]  # left to right


def epx(a):
    """Double pixel art without blurring it or leaving stairs."""
    p = np.pad(a, ((1, 1), (1, 1), (0, 0)), mode="edge")
    c, up, dn, lf, rt = p[1:-1, 1:-1], p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
    same = lambda x, y: (x == y).all(2)
    out = np.repeat(np.repeat(a, 2, 0), 2, 1)
    for dy, dx, v, h, v2, h2 in ((0, 0, up, lf, dn, rt), (0, 1, up, rt, dn, lf), (1, 0, dn, lf, up, rt), (1, 1, dn, rt, up, lf)):
        m = same(v, h) & ~same(v, h2) & ~same(h, v2)
        out[dy::2, dx::2] = np.where(m[..., None], v, c)
    return out


def shrink(im, h):
    w = max(1, round(im.width * h / im.height))
    s = np.array(im.convert("RGBa").resize((w, h), Image.LANCZOS).convert("RGBA"))
    s[..., 3] = np.where(s[..., 3] > 110, 255, 0)
    return Image.fromarray(s)


def from_sheet(path):
    a = np.array(Image.open(path).convert("RGB")).astype(np.int16)
    mn, mx = a.min(2), a.max(2)
    fg = ndimage.binary_opening(~((mn > 228) & (mx - mn < 26)), iterations=2)
    fg = ndimage.binary_fill_holes(ndimage.binary_closing(fg, iterations=6))
    lab, n = ndimage.label(fg)
    keep = np.argsort(ndimage.sum(fg, lab, range(1, n + 1)))[::-1][:len(SHEET2)] + 1
    boxes = sorted(((ndimage.find_objects((lab == k).astype(int))[0], k) for k in keep), key=lambda b: b[0][1].start)
    for (sl, k), name in zip(boxes, SHEET2):
        c = a[sl]
        white = (c.min(2) > 232) & (c.max(2) - c.min(2) < 20)  # tyre hole, gaps in the barrier and the net
        m = (lab[sl] == k) & ~white
        yield name, Image.fromarray(np.dstack([c, m * 255]).astype(np.uint8), "RGBA")


def pipe():
    """A thin steel pipe with an elbow at one end, lying at a slight angle."""
    k = 4
    w, h = 92, 28
    yy, xx = np.mgrid[0:h * k, 0:w * k] / k
    pts = [(5, 21), (78, 9), (84, 11), (86, 17)]
    d = np.full(xx.shape, 99.)
    s = np.zeros(xx.shape)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        vx, vy = x1 - x0, y1 - y0
        t = np.clip(((xx - x0) * vx + (yy - y0) * vy) / (vx * vx + vy * vy), 0, 1)
        q = np.hypot(xx - x0 - t * vx, yy - y0 - t * vy)
        side = ((yy - y0) * vx - (xx - x0) * vy) / np.hypot(vx, vy)
        s = np.where(q < d, side, s)
        d = np.minimum(d, q)
    collar = (np.hypot(xx - 76, yy - 9.4) < 5.4) | (np.hypot(xx - 86, yy - 18) < 5.2)
    r = np.where(collar, 5.2, 4.2)
    c = np.zeros(xx.shape + (4,), np.uint8)
    for lim, col in ((9, (110, 116, 126)), (1.6, (150, 156, 166)), (-.6, (196, 202, 210)), (-2.2, (150, 156, 166))):
        c[s < lim] = col + (255,)
    c[d > r - 1.1] = (38, 40, 48, 255)
    c[d > r] = 0
    return Image.fromarray(c[::k, ::k].copy() if k == 1 else np.array(Image.fromarray(c).resize((w, h), Image.NEAREST)))


def main(art, out):
    made = {}
    for n in ("cone", "chair", "bin", "crate", "board", "cooler"):
        a = np.array(Image.open(f"{art}/props/{n}.png").convert("RGBA"))
        a[a[..., 3] == 0] = 0
        made[n] = shrink(Image.fromarray(epx(epx(a))), HEIGHT[n])
    for n, im in from_sheet(f"{art}/props_sheet2.jpg"):
        if n in HEIGHT:
            made[n] = shrink(im, HEIGHT[n])
    p = pipe()
    made["pipe"] = p.crop(p.getbbox())
    for n, im in made.items():
        im.save(f"{out}/{n}.png")
        print(n, *im.size)


if __name__ == "__main__":
    main(*sys.argv[1:3])
