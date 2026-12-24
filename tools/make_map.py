"""Draw the stage-select map of England from real outlines (Natural Earth, public domain).

usage: python3 -I tools/make_map.py <ne_10m_admin_0_map_subunits.geojson> <out.png> [reference.png]

out.png is 960x540, drawn at half size for chunky pixels. The game puts its pins on top with the same
projection (see MAP_PIN in Game.gd). reference.png, if asked for, is the same map at 1920x1080 for an artist.
"""
import json
import math
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 480, 270
K, LON, LAT, X0, Y0 = 42.0, -2.0, 55.95, 150.0, 6.0  # pixels per degree, and what sits where
INSET = (263, 88, 45)  # the London magnifier: centre and radius


def px(lon, lat):
    return X0 + (lon - LON) * math.cos(math.radians(53)) * K, Y0 + (LAT - lat) * K


def mask(feats, want):
    im = Image.new("L", (W * 4, H * 4))
    d = ImageDraw.Draw(im)
    for f in feats:
        if not want(f["properties"]):
            continue
        g = f["geometry"]
        for poly in g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]:
            d.polygon([tuple(4 * v for v in px(*p[:2])) for p in poly[0]], fill=255)
    return np.array(im.resize((W, H), Image.BOX)) > 127


def grow(m, n):
    return np.array(Image.fromarray(m.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(2 * n + 1))) > 0


def noise(rng, size):  # soft blobs, 0..1
    a = rng.random((H // size + 3, W // size + 3)).astype(np.float32)
    return np.array(Image.fromarray(a).resize((W, H), Image.BICUBIC))


def tiers(v, cols):  # a value 0..1 to a few flat colours, dithered where two meet
    bayer = np.array([[0, 2], [3, 1]]) / 4 - .375
    v = v * (len(cols) - 1) + np.tile(bayer, (H // 2, W // 2)) * .55
    return np.array(cols, np.uint8)[np.clip(np.round(v), 0, len(cols) - 1).astype(int)]


def main(src, out, ref=None):
    feats = json.load(open(src, encoding="utf8"))["features"]
    eng = mask(feats, lambda p: p["SUBUNIT"] == "England")
    near = mask(feats, lambda p: p["SUBUNIT"] in ("Wales", "Scotland", "Northern Ireland", "Ireland", "Isle of Man")
                or p["ADM0_A3"] in ("FRA", "BEL", "NLD", "DEU", "LUX"))
    land = eng | near
    rng = np.random.default_rng(7)
    yy, xx = np.mgrid[0:H, 0:W]
    # sea: deep navy, lighter toward the coast, with short wave strokes
    shore = np.array(Image.fromarray(land.astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(9))) / 255.0
    im = tiers(np.clip(shore * 1.5 + noise(rng, 40) * .25, 0, 1), [(10, 24, 44), (13, 33, 57), (18, 46, 74), (26, 64, 94)])
    for _ in range(230):
        x, y = rng.integers(4, W - 10), rng.integers(4, H - 4)
        if not land[y - 2:y + 3, x - 2:x + 8].any():
            im[y, x:x + 4] = im[y - 1, x + 4:x + 7] = (36, 78, 108)
    im[grow(land, 2) & ~land] = (38, 92, 122)
    # a drop below the south coasts makes the land stand up from the water
    for i, c in ((3, (20, 26, 30)), (2, (58, 46, 38)), (1, (92, 72, 52))):
        drop = np.zeros_like(land)
        drop[i:] = land[:-i]
        im[drop & ~land] = c
    # neighbours, muted
    n1 = noise(rng, 14) * .6 + noise(rng, 6) * .4
    im[near] = tiers(n1, [(44, 58, 58), (52, 68, 66), (60, 78, 74)])[near]
    # England: fields, and the Pennines and other uplands browner and higher
    hills = np.zeros((H, W))
    for lon, lat, a, b, h in ((-2.3, 54.6, .5, .55, 1), (-1.95, 53.9, .35, .6, 1), (-1.8, 53.2, .3, .35, .9),
                              (-3.1, 54.5, .35, .28, 1.1), (-.95, 54.4, .45, .2, .7), (-3.9, 50.6, .35, .22, .8),
                              (-2.1, 51.8, .3, .4, .4), (-2.1, 55.4, .4, .25, .9)):
        x, y = px(lon, lat)
        hills = np.maximum(hills, h * np.exp(-((xx - x) / (a * .6 * K)) ** 2 - ((yy - y) / (b * K)) ** 2))
    v = np.clip(.12 + .42 * n1 + .5 * hills, 0, 1)
    im[eng] = tiers(v, [(52, 104, 58), (64, 122, 62), (84, 140, 68), (112, 146, 76), (134, 134, 84)])[eng]
    # field patches, copses and hill peaks
    for _ in range(420):
        x, y = rng.integers(2, W - 8), rng.integers(2, H - 6)
        if eng[y - 1:y + 4, x - 1:x + 6].all() and hills[y, x] < .35:
            if rng.random() < .55:
                im[y:y + 2, x:x + 4] = [(98, 156, 74), (150, 158, 82), (58, 112, 60)][rng.integers(3)]
            else:
                im[y, x:x + 2] = im[y - 1, x:x + 2] = (34, 78, 48)
                im[y + 1, x:x + 3] = (28, 62, 42)
    last = []
    for y in range(4, H - 4):
        for x in range(5, W - 5):
            if hills[y, x] > .5 and eng[y - 4:y + 2, x - 5:x + 6].all() and rng.random() < .3 \
                    and all(abs(x - a) > 9 or abs(y - b) > 5 for a, b in last):
                last.append((x, y))
                for r in range(5):
                    im[y - 4 + r, x - r:x] = (168, 160, 122)
                    im[y - 4 + r, x:x + r + 1] = (88, 86, 66)
                im[y - 4, x] = (226, 224, 206)
    # outline and borders
    edge = land & ~(np.roll(land, 1, 0) & np.roll(land, 1, 1) & np.roll(land, -1, 1))
    im[edge & near] = (92, 110, 100)
    im[edge & eng] = (196, 208, 128)
    im[grow(near, 1) & eng & ~grow(~land, 1)] = (36, 64, 44)
    pic = Image.fromarray(im)
    if ref:
        pic.resize((1920, 1080), Image.NEAREST).save(ref)
    d = ImageDraw.Draw(pic)
    # the London magnifier
    cx, cy, r = INSET
    lx, ly = px(-.12, 51.5)
    d.ellipse([lx - 5, ly - 5, lx + 5, ly + 5], outline=(255, 210, 63), width=1)
    ang = math.atan2(cy - ly, cx - lx)
    for s in (-1, 1):
        d.line([lx + 5 * math.cos(ang + s * 1.57), ly + 5 * math.sin(ang + s * 1.57),
                cx + r * math.cos(ang + s * 1.57), cy + r * math.sin(ang + s * 1.57)], fill=(255, 210, 63))
    d.ellipse([cx - r - 3, cy - r - 3, cx + r + 3, cy + r + 3], fill=(16, 20, 24))
    d.ellipse([cx - r - 2, cy - r - 2, cx + r + 2, cy + r + 2], fill=(255, 210, 63))
    disc = Image.new("L", (W, H))
    ImageDraw.Draw(disc).ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    town = np.array(Image.new("RGB", (W, H), (70, 76, 80)))
    for y in range(cy - r - 6, cy + r + 6, 6):  # rows of roofs
        for x in range(cx - r - 8 + (y // 6 % 2) * 4, cx + r + 8, 8):
            c = [(122, 82, 68), (104, 72, 64), (134, 98, 78), (92, 96, 104), (74, 118, 70)][rng.integers(5)]
            town[y:y + 4, x:x + 6] = c
            town[y, x:x + 6] = [min(255, q + 26) for q in c]
    t = Image.fromarray(town)
    td = ImageDraw.Draw(t)
    # the Thames from Kew to the Isle of Dogs
    th = [(-.40, 51.44), (-.31, 51.455), (-.29, 51.485), (-.25, 51.487), (-.225, 51.47), (-.19, 51.463), (-.15, 51.484),
          (-.123, 51.49), (-.12, 51.507), (-.09, 51.508), (-.06, 51.503), (-.03, 51.51), (-.025, 51.488), (0, 51.485), (.01, 51.505), (.1, 51.505)]
    pts = [(cx + (a + .145) * r / .105 * .62, cy - (b - 51.515) * r / .105) for a, b in th]
    td.line(pts, fill=(38, 92, 122), width=7, joint="curve")
    td.line(pts, fill=(58, 128, 160), width=4, joint="curve")
    pic.paste(t, (0, 0), disc)
    pic.resize((W * 2, H * 2), Image.NEAREST).save(out)
    for n, lo, la in (("Man Utd", -2.291, 53.463), ("Liverpool", -2.961, 53.431)):
        print(n, [round(2 * q) for q in px(lo, la)])
    for n, lo, la in (("Arsenal", -.108, 51.555), ("Chelsea", -.191, 51.482)):
        print(n, round(2 * (cx + (lo + .145) * r / .105 * .62)), round(2 * (cy - (la - 51.515) * r / .105)))


if __name__ == "__main__":
    main(*sys.argv[1:4])
