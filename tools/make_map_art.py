"""Finish the painted map: add the London magnifier, built from the map tile sheet, and cut the clouds.

usage: python3 -I tools/make_map_art.py <art/map> <godot/assets>

The painting keeps the framing of tools/make_map.py, so the pins in Game.gd (MAP_PIN) fit both.
Writes map_england.jpg (1920x1080, the game shows it at half that) and map_cloud1/2.png.
"""
import math
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

CX, CY, R = 1052, 352, 184  # the magnifier, in 1920x1080 pixels
LON, LAT = 1577 / 2, 1532 / 2  # central London on the map
S = 2304 / 2212  # the boxes below were measured on a 2212 px wide view of the sheet
TOWNS = [(72, 992, 178, 1097), (196, 992, 302, 1097), (322, 990, 428, 1097), (446, 975, 550, 1097),
         (72, 1114, 178, 1216), (196, 1114, 302, 1216), (322, 1114, 428, 1216), (446, 1108, 550, 1216)]
EXTRA = [(614, 975, 716, 1097), (1142, 990, 1240, 1092), (1514, 988, 1596, 1096), (1514, 1112, 1596, 1214)]
TREES = [(448, 142, 550, 248)]
CLOUDS = [(1912, 1380, 2046, 1452), (1784, 1506, 1890, 1562)]


def cut(sheet, box, soft=False):
    """One picture off the sheet's slate background."""
    im = sheet.crop([round(v * S) for v in box])
    a = np.asarray(im).astype(int)
    if soft:  # clouds: how far each pixel is above the background is how solid it is
        al = np.clip((a.mean(2) - 92) / 90, 0, 1)
        return Image.fromarray(np.dstack([np.clip(a + 20, 0, 255), al * 255]).astype(np.uint8), "RGBA")
    bg = np.abs(a - np.array([67, 80, 90])).max(2) < 24
    m = Image.fromarray(np.where(bg, 255, 0).astype(np.uint8)).copy()
    w, h = m.size
    for x in range(0, w, 3):
        for y in (0, h - 1):
            if m.getpixel((x, y)) == 255:
                ImageDraw.floodfill(m, (x, y), 128)
    for y in range(0, h, 3):
        for x in (0, w - 1):
            if m.getpixel((x, y)) == 255:
                ImageDraw.floodfill(m, (x, y), 128)
    al = Image.fromarray(np.where(np.asarray(m) == 128, 0, 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))
    im.putalpha(al)
    return im


def main(art, out):
    pic = Image.open(f"{art}/map_england.jpg").convert("RGB").resize((1920, 1080), Image.LANCZOS)
    sheet = Image.open(f"{art}/map_tiles_sheet.jpg").convert("RGB")
    rng = np.random.default_rng(12)
    # ---- the town inside the glass
    n = 2 * R + 8
    town = Image.new("RGB", (n, n), (104, 142, 62))
    d = ImageDraw.Draw(town)
    for _ in range(260):
        x, y = rng.integers(0, n, 2)
        d.rectangle([x, y, x + rng.integers(4, 22), y + rng.integers(2, 8)], fill=[(112, 152, 66), (96, 132, 58), (122, 158, 74)][rng.integers(3)])

    def at(lon, lat):  # same scale as make_map.py's magnifier, times four
        return n / 2 + (lon + .145) * 180 / .105 * .62, n / 2 - (lat - 51.515) * 180 / .105

    th = [at(*p) for p in [(-.40, 51.44), (-.31, 51.455), (-.29, 51.485), (-.25, 51.487), (-.225, 51.47), (-.19, 51.463),
                           (-.15, 51.484), (-.123, 51.49), (-.12, 51.507), (-.09, 51.508), (-.06, 51.503), (-.03, 51.51),
                           (-.025, 51.488), (0, 51.485), (.01, 51.505), (.1, 51.505)]]
    for a, b in ((((-.4, 51.56), (.1, 51.53))), ((-.2, 51.7), (-.13, 51.3)), ((-.3, 51.40), (.05, 51.6)), ((-.02, 51.7), (-.06, 51.3))):
        d.line([at(*a), at(*b)], fill=(150, 128, 92), width=9)
        d.line([at(*a), at(*b)], fill=(200, 176, 128), width=5)
    for c, w in (((64, 74, 52), 34), ((214, 196, 140), 30), ((42, 110, 142), 25), ((64, 146, 176), 15)):
        d.line(th, fill=c, width=w, joint="curve")
        for x, y in th:
            d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=c)
    dense = []
    for i in range(len(th) - 1):
        for q in np.linspace(0, 1, 12):
            dense.append((th[i][0] + (th[i + 1][0] - th[i][0]) * q, th[i][1] + (th[i + 1][1] - th[i][1]) * q))
    dense = np.array(dense)
    homes = [cut(sheet, b) for b in TOWNS]
    extra = [cut(sheet, b) for b in EXTRA]
    trees = [cut(sheet, b) for b in TREES]
    grounds = [(1092 - CX + n / 2, 284 - CY + n / 2), (1004 - CX + n / 2, 408 - CY + n / 2)]
    spots = []
    for y in range(10, n + 40, 34):
        for x in range(-10 + (y // 34 % 2) * 27, n + 20, 54):
            spots.append((x + rng.integers(-5, 6), y + rng.integers(-4, 5)))
    k = 0
    for x, y in sorted(spots, key=lambda p: p[1]):
        if np.hypot(dense[:, 0] - x, (dense[:, 1] - y + 16) * 1.0).min() < 41:
            continue
        if min(math.hypot(x - a, (y - 12 - b)) for a, b in grounds) < 30:
            continue
        k += 1
        src = extra[(k // 6) % len(extra)] if k % 6 == 0 else homes[rng.integers(len(homes))]
        w = 44 if k % 6 == 0 else 56
        h = round(src.height * w / src.width)
        t = src.resize((w, h), Image.LANCZOS)
        town.paste(t, (round(x - w / 2), round(y - h)), t)
    # ---- the glass itself
    d = ImageDraw.Draw(pic)
    lx, ly = LON, LAT
    ang = math.atan2(CY - ly, CX - lx)
    beam = Image.new("L", pic.size)
    side = [(math.cos(ang + s * math.pi / 2), math.sin(ang + s * math.pi / 2)) for s in (-1, 1)]
    q = [(lx + 26 * side[0][0], ly + 26 * side[0][1]), (CX + R * side[0][0], CY + R * side[0][1]),
         (CX + R * side[1][0], CY + R * side[1][1]), (lx + 26 * side[1][0], ly + 26 * side[1][1])]
    ImageDraw.Draw(beam).polygon(q, fill=60)
    pic.paste((255, 226, 130), (0, 0), beam)
    d.line([q[0], q[1]], fill=(255, 210, 63), width=3)
    d.line([q[2], q[3]], fill=(255, 210, 63), width=3)
    d.ellipse([lx - 26, ly - 26, lx + 26, ly + 26], outline=(255, 210, 63), width=4)
    sh = Image.new("L", pic.size)
    ImageDraw.Draw(sh).ellipse([CX - R - 8, CY - R + 4, CX + R + 16, CY + R + 26], fill=130)
    pic.paste((4, 10, 20), (0, 0), sh.filter(ImageFilter.GaussianBlur(9)))
    d.ellipse([CX - R - 13, CY - R - 13, CX + R + 13, CY + R + 13], fill=(60, 38, 14))
    d.ellipse([CX - R - 10, CY - R - 10, CX + R + 10, CY + R + 10], fill=(255, 210, 63))
    d.ellipse([CX - R - 4, CY - R - 4, CX + R + 4, CY + R + 4], fill=(150, 104, 28))
    disc = Image.new("L", (n * 2, n * 2))
    ImageDraw.Draw(disc).ellipse([8, 8, n * 2 - 8, n * 2 - 8], fill=255)
    disc = disc.resize((n, n), Image.LANCZOS)
    pic.paste(town, (CX - n // 2, CY - n // 2), disc)
    pic.save(f"{out}/map_england.jpg", quality=93, subsampling=0)
    for i, b in enumerate(CLOUDS):
        cut(sheet, b, True).save(f"{out}/map_cloud{i + 1}.png")


if __name__ == "__main__":
    main(*sys.argv[1:3])
