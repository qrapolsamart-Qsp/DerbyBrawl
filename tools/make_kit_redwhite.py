"""The two shirts made out of kit 1 (red shirt, white shorts, black socks). Both get red socks.
Kit 6: white sleeves. Kit 7: red shorts, so he is red from head to foot.

usage: python3 -I tools/make_kit_redwhite.py <godot/assets>
SLEEVES holds one outline per sleeve for every drawing; only the red inside an outline changes, so they are drawn loosely.
Drawings that share their upper body share an entry (SAME). The socks are found with kit 2, the same drawings in sky blue socks.
"""
import glob, os, shutil, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

A = sys.argv[1] + "/kits"
for k in (6, 7):
    os.makedirs(f"{A}/{k}", exist_ok=True)


def guard(x):  # fists up; x is the fold between the front sleeve and the chest
    return [[(14, 26), (46, 26), (46, 38), (36, 51), (14, 51)], [(x - 1, 31), (90, 31), (90, 59), (x + 1, 59), (x, 45)]]


SLEEVES = {
    "br2": guard(67), "gwk_1": guard(68), "gwk_2": guard(66), "gwk_pass": guard(69), "jump": guard(66),
    "walk6_1": guard(69), "walk6_3": guard(68), "walk6_4": guard(68), "walk6_5": guard(69),
    "block": [[(24, 28), (42, 28), (52, 44), (41, 55), (28, 46)]],
    "c_cross": [[(12, 25), (44, 25), (44, 34), (34, 47), (12, 47)], [(69, 27), (85, 27), (85, 48), (70, 48)]],
    "c_jab": [[(16, 28), (44, 28), (44, 38), (36, 49), (16, 49)], [(67, 29), (82, 29), (82, 49), (67, 49)]],
    "c_upper": [[(18, 48), (30, 48), (31, 60), (34, 71), (18, 71)], [(60, 30), (78, 30), (78, 50), (64, 58), (61, 47)]],
    "caught": [[(12, 24), (38, 24), (38, 48), (12, 49)], [(58, 24), (76, 24), (76, 52), (62, 50)]],
    "cwalk1": [[(12, 34), (33, 34), (33, 42), (27, 58), (12, 52)], [(61, 28), (80, 28), (80, 46), (64, 57), (60, 46)]],
    "fall": [[(20, 42), (36, 42), (41, 50), (40, 55), (36, 62), (20, 62)], [(61, 26), (72, 26), (72, 42), (68, 42), (62, 35)]],
    "g_hold": [[(26, 30), (40, 30), (53, 41), (46, 53), (40, 51), (30, 47)], [(62, 28), (72, 28), (72, 41), (62, 41)]],
    "g_knee": [[(24, 30), (42, 30), (52, 41), (46, 53), (36, 51), (27, 47)], [(60, 28), (80, 28), (80, 41), (60, 41)]],
    "g_throw": [[(28, 45), (40, 45), (45, 54), (43, 64), (26, 64)], [(60, 28), (76, 28), (73, 48), (65, 44), (60, 40)]],
    "getup": [[(14, 26), (31, 26), (32, 40), (33, 54), (14, 54)], [(57, 24), (75, 24), (75, 50), (60, 47), (55, 42)]],
    "hurt": [[(16, 40), (32, 40), (36, 50), (35, 62), (14, 62)], [(62, 31), (76, 31), (76, 52), (67, 52), (64, 42)]],
    "hurt_back": [[(32, 27), (44, 27), (56, 42), (50, 45), (45, 52), (36, 41), (33, 36)], [(58, 30), (76, 30), (76, 49), (58, 49)]],
    "hurt_hi": [[(16, 40), (31, 40), (36, 48), (36, 56), (33, 62), (14, 62)], [(64, 30), (80, 30), (80, 52), (69, 52), (66, 43)]],
    "jumpkick": [[(14, 30), (34, 30), (38, 43), (36, 50), (25, 54), (14, 45)], [(66, 25), (80, 25), (80, 45), (69, 45), (69, 38)]],
    "kick_ext": [[(12, 28), (38, 28), (38, 38), (33, 49), (12, 49)], [(61, 26), (76, 26), (76, 46), (65, 46), (63, 40)]],
    "knee": [[(15, 30), (34, 30), (37, 43), (36, 47), (31, 54), (15, 50)], [(64, 33), (76, 33), (76, 52), (64, 52)]],
    "land": [[(12, 26), (29, 26), (31, 40), (33, 54), (12, 54)], [(58, 24), (73, 24), (73, 47), (57, 46), (56, 40)]],
    "lie": [[(28, 27), (38, 28), (51, 31), (47, 34), (45, 45), (28, 45)]],
    "othrow": [[(39, 28), (54, 28), (69, 38), (62, 50), (58, 51), (46, 46), (40, 41)], [(72, 28), (84, 28), (84, 42), (72, 42)]],
    "p_ready": [[(14, 30), (34, 30), (37, 43), (31, 53), (14, 46)], [(62, 30), (85, 30), (85, 58), (64, 58), (62, 46)]],
    "p_smash": [[(31, 22), (42, 22), (46, 43), (40, 47), (34, 48), (30, 38)], [(65, 33), (72, 33), (72, 53), (57, 51), (60, 46), (63, 42)]],
    "p_swing": [[(28, 31), (40, 31), (53, 38), (47, 51), (40, 50), (30, 47)], [(58, 27), (74, 27), (74, 41), (58, 41)]],
    "p_wind": [[(46, 54), (52, 48), (68, 46), (68, 64), (60, 66), (47, 67)], [(20, 44), (36, 44), (36, 54), (20, 54)]],
    "release": [[(30, 30), (43, 30), (56, 38), (51, 52), (36, 47), (30, 43)], [(65, 28), (80, 28), (80, 40), (65, 40)]],
    "run_0": [[(28, 23), (46, 23), (47, 33), (45, 41), (28, 42)], [(73, 34), (88, 34), (88, 57), (72, 55), (72, 44)]],
    "run_1": [[(36, 23), (54, 23), (55, 34), (53, 42), (36, 43)], [(81, 34), (95, 34), (95, 58), (78, 55), (80, 44)]],
    "stomp": [[(13, 28), (34, 26), (38, 38), (36, 43), (25, 48), (13, 36)], [(62, 29), (78, 29), (78, 52), (62, 50)]],
    "sup_0": [[(13, 28), (33, 28), (36, 40), (35, 45), (29, 52), (13, 46)], [(61, 30), (76, 30), (76, 53), (60, 51), (62, 44)]],
    "sup_1": [[(16, 46), (29, 46), (30, 56), (31, 68), (16, 68)], [(58, 28), (75, 28), (75, 48), (62, 56), (59, 46)]],
    "win": [[(13, 34), (33, 34), (37, 45), (36, 51), (29, 58), (13, 50)], [(64, 33), (76, 33), (76, 52), (66, 52), (65, 44)]],
    "win_1": [[(20, 34), (29, 34), (31, 44), (30, 50), (24, 53), (20, 52)], [(57, 36), (75, 36), (75, 58), (60, 58), (59, 45)]],
    "win_2": [[(20, 36), (32, 36), (35, 46), (31, 58), (20, 50)], [(61, 36), (78, 36), (78, 51), (64, 50), (62, 44)]],
    "art": [[(48, 64), (90, 64), (103, 83), (80, 115), (48, 115)], [(170, 66), (200, 66), (200, 130), (157, 130), (160, 100)]]}
SAME = {"c_guard": "br2", "throw": "g_throw", "walk6_0": "gwk_1", "walk6_2": "gwk_pass", "sup_2": "land", "super": "sup_0", "lift": "cwalk1", "cwalk2": "cwalk1"}
SAME.update({f"cwalk_{i}": "cwalk1" for i in range(5)})
SAME.update({f"pwalk_{i}": "p_ready" for i in range(5)})
SLEEVES["win_0"] = [[(x, y - 2) for x, y in o] for o in SLEEVES["c_upper"]]


def outline(size, polys):
    m = Image.new("L", size)
    for o in polys:
        ImageDraw.Draw(m).polygon(o, fill=255)
    return np.asarray(m) > 0


for p in sorted(glob.glob(f"{A}/1/*.png")):
    n = os.path.basename(p)[:-4]
    im = Image.open(p).convert("RGBA")
    a = np.asarray(im)
    r, g, b = (a[..., i].astype(int) for i in range(3))
    lum, on = np.maximum(np.maximum(r, g), b), a[..., 3] > 0
    out, all_red = a.copy(), a.copy()
    # sleeves: the light and dark of the red cloth becomes the light and dark of white cloth
    s = outline(im.size, SLEEVES[SAME.get(n, n)]) & on & (r > 105) & (r > g * 2.4) & (r > b * 2.1)
    lab, _ = ndimage.label(s, np.ones((3, 3)))
    s &= np.bincount(lab.ravel())[lab] >= 20  # crumbs: the tails of the headband, the edge of a hand
    v = np.clip(118 + r * .53, 0, 246)
    out[s, :3] = np.stack([v, v, np.clip(v + 5, 0, 250)], -1)[s].astype(np.uint8)
    # socks
    h, w = lum.shape
    dark = on & (lum > 30) & (lum < 105) & (np.ptp(a[..., :3].astype(int), -1) < 26)
    twin = "land" if n == "sup_2" else n
    k2 = np.asarray(Image.open(f"{A}/2/{twin}.png").convert("RGBA")) if os.path.exists(f"{A}/2/{twin}.png") else None
    if n == "art":
        dark = on & (lum < 105) & (np.ptp(a[..., :3].astype(int), -1) < 26)
        dark[:290] = dark[356:] = False
        dark &= ndimage.binary_erosion(on, iterations=2)
    elif k2 is not None and k2.shape == a.shape and twin not in ("sup_0", "sup_1", "super"):
        c = k2.astype(int)
        dark &= (c[..., 2] > 120) & (c[..., 2] > c[..., 0] + 40)
    else:
        dark[:int(h * .66)] = dark[h - 7:] = False
        core = ndimage.binary_opening(dark, np.ones((3, 3)))
        dark &= ndimage.binary_dilation(core)  # not the outlines of the shoes
    k = lum[..., None] / 62.0
    for o in (out, all_red):
        o[dark, :3] = np.clip(np.array([205, 34, 32]) * np.clip(k, .4, 1.25), 0, 240)[dark].astype(np.uint8)
    # shorts: white cloth where kit 2 is navy; without a twin the big white patch at the hips
    white = on & (np.ptp(a[..., :3].astype(int), -1) < 24) & (lum > 95)
    if k2 is not None and k2.shape == a.shape and twin not in ("sup_0", "sup_1", "super") and n != "art":
        c = k2.astype(int)
        white &= (c[..., 2] > c[..., 0] + 22) & (c[..., 2] < 150)
    else:
        lab, _ = ndimage.label(white)
        hips = white.copy()
        hips[:int(h * .42)] = hips[int(h * .84):] = False
        white &= lab == np.argmax(np.bincount(lab[hips]))
    v = lum[..., None] / 235.0
    all_red[white, :3] = np.clip(np.array([226, 44, 36]) * np.clip(v ** 1.5, .25, 1.05), 0, 240)[white].astype(np.uint8)
    Image.fromarray(out).save(f"{A}/6/{n}.png")
    Image.fromarray(all_red).save(f"{A}/7/{n}.png")
for k in (6, 7):
    shutil.copy(f"{A}/1/meta.json", f"{A}/{k}/meta.json")

# plain cut-in portraits until they are painted (art/title): his big picture on dark red rays
W, H = 600, 493
yy, xx = np.mgrid[:H, :W]
ang = np.arctan2(yy - 260, xx - 300)
ray = (np.sin(ang * 14) > 0).astype(float)
far = np.hypot(xx - 300, yy - 260) / 330
bg = np.dstack([60 + 90 * ray, 8 + 10 * ray, 14 + 14 * ray]) * np.clip(1.15 - far * .8, .12, 1)[..., None]
for k in (7,):  # kit 6 has its painting (make_title_kits.py)
    pic = Image.fromarray(np.dstack([bg, np.full((H, W), 255)]).astype(np.uint8), "RGBA")
    him = Image.open(f"{A}/{k}/art.png")  # not turned round: he has a number on his chest
    him = him.resize((him.width * 2, him.height * 2), Image.NEAREST)
    pic.alpha_composite(him.crop((0, 0, him.width, min(him.height, H - 20))), ((W - him.width) // 2, 20))
    q = np.asarray(pic).copy()
    q[..., 3] = (np.clip(np.minimum(xx, W - 1 - xx) / 70, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(q).save(sys.argv[1] + f"/cutin_k{k}.png")
