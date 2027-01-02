"""Soft light, smoke and feather pictures for the transformation scene and the rider's super move.

usage: python3 -I tools/make_morph_fx.py
Writes godot/assets/morph/*.png. All of them are white or grey and get their colour in the game, except the
wing and the feathers.
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd

OUT = "godot/assets/morph"
R = np.random.default_rng(7)


def grid(n, m=None):
    m = m or n
    y, x = np.mgrid[:m, :n]
    return (x + .5) / n * 2 - 1, (y + .5) / m * 2 - 1


def light(name, a):
    """White, with a as its strength."""
    a = np.clip(a, 0, 1)
    dither = (R.random(a.shape) - .5) / 255
    q = np.full((*a.shape, 4), 255, np.uint8)
    q[..., 3] = np.clip((a + dither * (a > .002)) * 255 + .5, 0, 255)
    Image.fromarray(q).save(f"{OUT}/{name}.png")


def noise(n, cells, octaves=5):
    """Cloudy noise that repeats at the edges."""
    out = np.zeros((n, n))
    for o in range(octaves):
        c = cells * 2 ** o
        g = R.random((c, c))
        g = np.pad(g, 3, mode="wrap")
        big = nd.zoom(g, n / c, order=3, mode="grid-wrap", grid_mode=True)
        k = round(3 * n / c)
        out += big[k:k + n, k:k + n] / 2 ** o
    return (out - out.min()) / (out.max() - out.min())


def feather(d, o, an, ln, wd, body, edge, rib):
    """A curved blade from o along an."""
    ts = np.linspace(0, 1, 26)
    c, s = np.cos(an), np.sin(an)
    bend = .1 * ln * ts ** 2
    px, py = o[0] + c * ln * ts - s * bend, o[1] + s * ln * ts + c * bend
    w = wd * np.minimum(1, ts * 5 + .25) * np.sqrt(np.clip(1 - ts ** 5, 0, 1))
    up = [(x + s * k, y - c * k) for x, y, k in zip(px, py, w * .62)]
    dn = [(x - s * k, y + c * k) for x, y, k in zip(px, py, w)]
    d.polygon(up + dn[::-1], fill=edge)
    up = [(x + s * k, y - c * k) for x, y, k in zip(px, py, np.maximum(0, w * .62 - 5))]
    dn = [(x - s * k, y + c * k) for x, y, k in zip(px, py, np.maximum(0, w - 5))]
    d.polygon(up + dn[::-1], fill=body)
    dn2 = [(x - s * k, y + c * k) for x, y, k in zip(px, py, w * .42)]
    d.polygon(dn2 + dn[::-1], fill=tuple(int(v * .8) for v in body[:3]) + (255,))  # the shaded lower vane
    d.line(list(zip(px, py)), fill=rib, width=5)


def wing():
    """The right wing, open, its shoulder at the lower left corner."""
    n = 1560
    im = Image.new("RGBA", (n, n))
    d = ImageDraw.Draw(im)
    o = (90, n - 330)
    ink = (16, 20, 30, 255)
    for i in range(11):  # long black flight feathers, a green sheen on every other one
        k = i / 10
        an = np.radians(-74 + 96 * k)
        root = (o[0] + 200 * (1 - k) + 30, o[1] - 190 * (1 - k))
        body = (40, 46, 60, 255) if i % 2 else (30, 58, 58, 255)
        feather(d, root, an, 1040 - 520 * k, 62, body, (112, 240, 176, 255), (96, 108, 126, 255))
    for i in range(10):  # white ones over them
        k = i / 9
        an = np.radians(-70 + 98 * k)
        root = (o[0] + 160 * (1 - k) + 20, o[1] - 160 * (1 - k))
        feather(d, root, an, 740 - 380 * k, 56, (232, 237, 246, 255), ink, (170, 182, 200, 255))
    for i in range(8):  # small ones at the shoulder
        k = i / 7
        an = np.radians(-66 + 100 * k)
        root = (o[0] + 90 * (1 - k), o[1] - 90 * (1 - k))
        feather(d, root, an, 400 - 170 * k, 50, (252, 253, 255, 255), (70, 80, 100, 255), (200, 208, 222, 255))
    im = im.convert("RGBa").resize((n // 3, n // 3), Image.LANCZOS).convert("RGBA")
    im.save(f"{OUT}/wing.png")
    a = np.array(im)[..., 3] / 255
    halo = np.pad(a, 40)
    light("wing_glow", nd.gaussian_filter(halo, 13) * .9)


def main():
    os.makedirs(OUT, exist_ok=True)
    x, y = grid(256)
    r = np.hypot(x, y)
    light("glow", np.clip(1 - r, 0, 1) ** 2.4)
    x, y = grid(768, 256)
    core = np.exp(-(np.hypot(x * 3, y) / .1) ** 1.2)
    level = np.exp(-np.abs(y) / .018) * np.clip(1 - np.abs(x), 0, 1) ** 2.2
    halo = np.exp(-(np.hypot(x * 3, y) / .33) ** 1.5) * .3
    upright = np.exp(-np.abs(x * 3) / .02) * np.clip(1 - np.abs(y), 0, 1) ** 3 * .7
    light("flare", core + level + halo + upright)
    # shafts of light from the middle
    n = 1024
    x, y = grid(n)
    r = np.hypot(x, y)
    an = np.arctan2(y, x)
    a = np.zeros((n, n))
    for i in range(46):
        c, w = R.random() * 2 * np.pi, R.uniform(.012, .075)
        dist = np.abs((an - c + np.pi) % (2 * np.pi) - np.pi)
        a += np.exp(-(dist / w) ** 2) * R.uniform(.25, .9)
    light("rays", a * np.clip(1 - r, 0, 1) ** 1.1 * np.clip(r * 6, 0, 1) * .75)
    x, y = grid(512)
    r = np.hypot(x, y)
    light("ring", np.exp(-((r - .82) / .012) ** 2) + np.exp(-np.abs(r - .82) / .05) * .45 + np.where(r < .82, np.clip(r - .45, 0, 1) * .5, 0))
    x, y = grid(512, 32)
    light("streak", np.exp(-(y / .22) ** 2) * np.clip((x + 1) / 2, 0, 1) ** 1.6 * np.clip((1 - x) * 14, 0, 1) + np.exp(-(y / .6) ** 2) * np.clip((x + 1) / 2, 0, 1) ** 2 * np.clip((1 - x) * 8, 0, 1) * .3)
    s = noise(512, 3)
    light("smoke", np.clip((s - .42) * 2.1, 0, 1) ** 1.5)
    x, y = grid(480, 270)
    v = np.clip(np.hypot(x * .8, y * .95) - .42, 0, 1) * 1.5
    q = np.zeros((270, 480, 4), np.uint8)
    q[..., 3] = np.clip(v + (R.random(v.shape) - .5) / 255, 0, .96) * 255
    Image.fromarray(q).save(f"{OUT}/vignette.png")
    # the emblem that turns behind him: fine rings, marks and a circle of feathers
    n = 2048
    im = Image.new("L", (n, n))
    d = ImageDraw.Draw(im)
    c = n / 2

    def ring(rr, w, v=255):
        d.ellipse((c - rr, c - rr, c + rr, c + rr), outline=v, width=w)
    for rr, w, v in ((960, 10, 255), (930, 4, 150), (780, 5, 190), (560, 8, 235), (536, 3, 140)):
        ring(rr, w, v)
    for i in range(120):
        t = i * np.pi / 60
        a0, a1 = (872, 920) if i % 10 == 0 else (900, 920)
        d.line([(c + np.cos(t) * a0, c + np.sin(t) * a0), (c + np.cos(t) * a1, c + np.sin(t) * a1)], fill=230, width=9 if i % 10 == 0 else 4)
    for i in range(24):
        t = i * np.pi / 12
        L = Image.new("RGBA", (n, n))
        root = (c + np.cos(t) * 575, c + np.sin(t) * 575)
        feather(ImageDraw.Draw(L), root, t + .5, 205, 30, (70, 70, 70, 255), (225, 225, 225, 255), (200, 200, 200, 255))
        im.paste(L.convert("L"), (0, 0), L.split()[3])
    a = np.array(im.resize((n // 2, n // 2), Image.LANCZOS)) / 255
    light("crest", a * .85 + nd.gaussian_filter(a, 5) * .9)
    for k, (body, edge, rib) in enumerate((((240, 244, 250, 255), (120, 134, 158, 255), (176, 188, 206, 255)), ((38, 44, 58, 255), (104, 214, 160, 255), (92, 104, 122, 255)))):
        L = Image.new("RGBA", (520, 200))
        feather(ImageDraw.Draw(L), (20, 80), 0, 470, 52, body, edge, rib)
        L.convert("RGBa").resize((104, 40), Image.LANCZOS).convert("RGBA").save(f"{OUT}/feather_{k}.png")
    wing()
    print(sorted(os.listdir(OUT)))


main()
