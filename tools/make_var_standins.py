"""Stand-in art for the VAR room (stage 11) until the painted sheets arrive: Mr Preed, his two helpers and the room.

usage: python3 -I tools/make_var_standins.py <godot/assets>
Writes foes/b11 (from b3), foes/g11 (from g4c), foes/g11b (from gnews), their anchors in meta.json, and
stages/stage11_bg1.jpg. The frame names are the ones cut_team_sheet.py will give the real sheets, so those
simply take the place of these files.
"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

A = sys.argv[1]
meta = json.load(open(f"{A}/meta.json"))
RED, YEL, INK = (226, 44, 40, 255), (255, 210, 63, 255), (18, 18, 24, 255)
PAD = (70, 40)  # room to the left of and above every picture for cards and flags


def load(key, name):
    s = Image.open(f"{A}/foes/{key}/{name}.png").convert("RGBA")
    out = Image.new("RGBA", (s.width + PAD[0], s.height + PAD[1]))
    out.paste(s, PAD)
    return out


def save(new, name, im, src, src_name):
    x0, y0, x1, y1 = im.getbbox()
    im.crop((x0, y0, x1, y1)).save(f"{A}/foes/{new}/{name}.png")
    m = meta["foes"].setdefault(new, {"base": {}, "anchor": {}})
    m["anchor"][name] = meta["foes"][src]["anchor"][src_name] + PAD[0] - x0
    m["base"][name] = meta["foes"][src]["base"][src_name] + PAD[1] - y0


def at(*p):
    return [(x + PAD[0], y + PAD[1]) for x, y in p]


def tone(im, mask, col, base):
    a = np.asarray(im).copy()
    v = a[..., :3].astype(float)
    t = np.clip(v.max(-1) / base, 0, 1.2)[..., None]
    v[mask] = np.clip(np.array(col, float) * t, 0, 255)[mask]
    a[..., :3] = v.astype(np.uint8)
    return Image.fromarray(a, "RGBA")


def card(d, c, w=15, h=21, tilt=.3, col=RED):
    ca, sa = np.cos(tilt), np.sin(tilt)
    for o, k in ((1.6, INK), (0, col)):
        d.polygon(at(*[(c[0] + x * ca - y * sa, c[1] + x * sa + y * ca) for x, y in
                       ((-w / 2 - o, -h / 2 - o), (w / 2 + o, -h / 2 - o), (w / 2 + o, h / 2 + o), (-w / 2 - o, h / 2 + o))]), fill=k)


# ---- Mr Preed: head box (left, right, how far down the crown goes), glasses, mouth, collar box
HEAD = {"stance": ((13, 36, 11), (19, 15), (29, 15), (20, 24), (16, 27, 37, 36)), "walk": ((21, 44, 11), (26, 15), (36, 15), (26, 24), (24, 26, 43, 36)),
        "wind": ((21, 45, 9), (26, 14), (36, 14), (27, 24), (24, 27, 44, 36)), "atk": ((36, 59, 9), (42, 14), (52, 13), (43, 22), (45, 20, 62, 35)),
        "taunt": ((20, 42, 11), (24, 14), (34, 14), (25, 23), (28, 26, 42, 36)), "hurt": ((52, 76, 9), (59, 11), (68, 13), None, (46, 24, 68, 36)),
        "dive": ((87, 112, 9), (90, 11), (99, 13), None, (82, 24, 102, 36)), "lie": (None, (123, 16), None, None, (102, 10, 112, 32))}


def preed(src, name, extra=None, cracked=False, whistle=True):
    head, e1, e2, mouth, neck = HEAD[src]
    im = load("b3", src)
    a = np.asarray(im).copy()
    if head:  # the hair goes; two tufts over the ears stay
        x0, x1, y1 = head[0] + PAD[0], head[1] + PAD[0], head[2] + PAD[1]
        op = a[..., 3] > 0
        inner = op & np.roll(op, 1, 0) & np.roll(op, 1, 1) & np.roll(op, -1, 1)
        for y in range(PAD[1], y1 + 1):
            for x in range(x0, x1):
                if inner[y, x] and a[y, x, :3].max() < 110:
                    lit = 1 - .22 * (x - x0) / (x1 - x0) - (.0 if y > PAD[1] + 2 else -.06)
                    a[y, x, :3] = np.clip(np.array((236, 184, 142)) * lit, 0, 255)
    else:
        a[8 + PAD[1]:33 + PAD[1], 127 + PAD[0]:134 + PAD[0]][a[8 + PAD[1]:33 + PAD[1], 127 + PAD[0]:134 + PAD[0], 3] > 0] = (222, 170, 130, 255)
    nx0, ny0, nx1, ny1 = neck[0] + PAD[0], neck[1] + PAD[1], neck[2] + PAD[0], neck[3] + PAD[1]
    reg = a[ny0:ny1, nx0:nx1]
    lit = (reg[..., 3] > 0) & (reg[..., 0] > 130)
    if head:
        lit[: (ny1 - ny0) * 2 // 5] = False
    reg[lit] = YEL
    im = Image.fromarray(a, "RGBA")
    d = ImageDraw.Draw(im)
    for e in (e1, e2):
        if e is None:
            continue
        (cx, cy), = at(e)
        d.ellipse((cx - 5, cy - 5, cx + 5, cy + 5), fill=(214, 240, 255, 255), outline=INK, width=2)
        d.point((cx - 1, cy + 1), INK)
        d.point((cx, cy + 1), INK)
        if cracked:
            d.line((cx - 3, cy - 3, cx + 1, cy, cx - 1, cy + 3), fill=INK)
    if e1 and e2:
        d.line(at((e1[0] + 5, e1[1]), (e2[0] - 5, e2[1])), fill=INK, width=2)
    if mouth and whistle:
        (mx, my), = at(mouth)
        d.rectangle((mx - 11, my - 3, mx + 1, my + 1), fill=(220, 224, 232, 255), outline=INK)
        d.ellipse((mx - 5, my - 3, mx + 4, my + 6), fill=(220, 224, 232, 255), outline=INK)
    if extra:
        extra(d)
    save("b11", name, im, "b3", src)


os.makedirs(f"{A}/foes/b11", exist_ok=True)
meta["foes"].pop("b11", None)
preed("stance", "stance")
preed("walk", "walk")
preed("walk", "walk2")
preed("atk", "atk", lambda d: card(d, (-6, 30), 13, 26, 1.2))
preed("taunt", "taunt")
preed("hurt", "hurt")
preed("dive", "dive")
preed("lie", "lie")
preed("wind", "prep", lambda d: [card(d, (4 + i * 6, 36 - i * 2), 11, 19, -.7 + i * .45) for i in range(4)])
preed("atk", "throw")
preed("wind", "blow")
preed("wind", "rage", lambda d: (card(d, (5, 32), tilt=-.25), card(d, (52, 36), tilt=.3, col=YEL)), cracked=True, whistle=False)


# ---- the assistant referee with his flag
def flag(d, a, b, side):
    (x0, y0), (x1, y1) = a, b
    d.line(at(a, b), fill=INK, width=5)
    d.line(at(a, b), fill=(214, 176, 120, 255), width=2)
    n = np.hypot(x1 - x0, y1 - y0)
    u, v = np.array([(x1 - x0) / n, (y1 - y0) / n]), np.array(side, float)
    c = np.array(b, float)
    d.polygon(at(*[tuple(c + p) for p in (u * 2 - v, u * 2 + v * 25, -u * 20 + v * 25, -u * 20 - v)]), fill=INK)
    for i in range(3):
        for j in range(4):
            q = c - u * (i * 6) + v * (j * 6)
            d.polygon(at(*[tuple(q + p) for p in (0 * u, v * 6, v * 6 - u * 6, -u * 6)]), fill=RED if (i + j) % 2 else YEL)


os.makedirs(f"{A}/foes/g11", exist_ok=True)
meta["foes"].pop("g11", None)
for new, src in [(n, n) for n in meta["foes"]["g4c"]["base"] if n not in ("slide", "rise")] + [("prep", "stance"), ("smash", "atk")]:
    im = load("g4c", src)
    v = np.asarray(im)[..., :3].astype(int)
    blue = (v[..., 2] > 70) & (v[..., 2] > v[..., 0] * 1.45)
    im = tone(im, blue, (62, 62, 72), 190.)
    white = (v.min(-1) > 120) & (v.max(-1) - v.min(-1) < 44)
    keep = np.zeros(white.shape, bool)
    h, w = white.shape
    keep[PAD[1]:PAD[1] + (h - PAD[1]) * 45 // 100] = True  # his eyes and teeth
    if src not in ("lie", "dive", "getup"):
        keep[PAD[1] + (h - PAD[1]) * 82 // 100:] = True  # white boots
    else:  # off his feet: the boots are the bit furthest left, or lowest
        yy, xx = np.mgrid[0:h, 0:w]
        keep = (yy > PAD[1] + 78 * (h - PAD[1]) // 100) if src == "getup" else (xx < PAD[0] + 27) | (xx > PAD[0] + 85)
        if src == "dive":
            keep |= yy > PAD[1] + 78 * (h - PAD[1]) // 100
    im = tone(im, white & ~keep, (44, 44, 52), 240.)
    d = ImageDraw.Draw(im)
    if new == "prep":
        flag(d, (8, 46), (8, -30), (1, 0))
    if new == "smash":
        flag(d, (12, 41), (-52, 34), (0, 1))
    save("g11", new, im, "g4c", src)

# ---- the video room technician with his cable
os.makedirs(f"{A}/foes/g11b", exist_ok=True)
meta["foes"].pop("g11b", None)
NM = {"shout": "prep", "whip": "smash"}
for src in meta["foes"]["gnews"]["base"]:
    if src in ("prep", "throw"):
        continue
    im = load("gnews", src)
    v = np.asarray(im)[..., :3].astype(int)
    teal = (v[..., 1] > 60) & (v[..., 1] > v[..., 0] * 1.3) & (v[..., 2] > v[..., 0] * 1.3)
    im = tone(im, teal, (128, 132, 140), 200.)
    orange = (v[..., 0] > 120) & (v[..., 1] < v[..., 0] * .62) & (v[..., 2] < v[..., 0] * .3)
    im = tone(im, orange, (52, 54, 64), 235.)
    save("g11b", NM.get(src, src), im, "gnews", src)
json.dump(meta, open(f"{A}/meta.json", "w"))

# ---- the room: a wall of screens over a control desk, steel doors at both ends
W, H, FLOOR = 1672, 540, 352
rng = np.random.default_rng(7)
wall = Image.new("RGB", (W, H), (13, 17, 27))
d = ImageDraw.Draw(wall)
for x in range(0, W, 76):
    d.rectangle((x, 0, x + 73, FLOOR), fill=(17, 22, 34))
grounds = [Image.open(f"{A}/stages/{n}.jpg").convert("RGB") for n in
           ("stage7_bg1", "stage2_bg1", "stage5_bg1", "stage8_bg1", "stage6_bg1", "stage9_bg1", "stage10_bg1", "stage1_bg", "stage3_bg1", "stage4_bg1")]


def screen(x, y, w, h, i):
    """one monitor: a ground, a pitch with a drawn line, or snow"""
    d.rectangle((x - 5, y - 5, x + w + 5, y + h + 5), fill=(34, 40, 52), outline=(6, 8, 13), width=2)
    kind = i % 5
    if kind in (0, 2, 3):
        g = grounds[i % len(grounds)]
        p = g.crop((330, 40, 330 + 420, 40 + int(420 * h / w))).resize((w, h))
        p = Image.fromarray(np.clip(np.asarray(p).astype(np.int16) * np.array([90, 150, 185]) // 200, 0, 255).astype(np.uint8))
    elif kind == 1:
        p = Image.new("RGB", (w, h), (24, 84, 62))
        q = ImageDraw.Draw(p)
        for k in range(0, w, 24):
            q.rectangle((k, 0, k + 11, h), fill=(28, 96, 70))
        q.rectangle((w * .62, h * .2, w + 4, h * .8), outline=(190, 230, 220), width=2)
        q.line((w * .45, 0, w * .45, h), fill=(240, 60, 60), width=3)
        q.line((w * .52, 0, w * .52, h), fill=(80, 160, 255), width=3)
        for k in range(4):
            q.ellipse((w * (.3 + .12 * k) - 3, h * (.3 + .14 * k) - 3, w * (.3 + .12 * k) + 3, h * (.3 + .14 * k) + 3), fill=(240, 240, 240))
    else:
        s = rng.integers(30, 120, (h // 3 + 1, w // 3 + 1), dtype=np.uint8)
        p = Image.fromarray(s).resize((w, h), 0).convert("RGB")
    wall.paste(p, (x, y))
    for k in range(y, y + h, 4):
        d.line((x, k, x + w - 1, k), fill=(12, 22, 34))


i = 0
for x in list(range(190, 560, 122)) + list(range(1006, 1400, 122)):
    for y in (24, 112, 200):
        screen(x, y, 108, 74, i)
        i += 1
screen(588, 24, 390, 236, 1)
d.rectangle((668, 64, 898, 220), outline=(255, 60, 60), width=7)
for x in (24, W - 24 - 124):  # steel doors
    d.rectangle((x - 8, 92, x + 132, FLOOR), fill=(9, 12, 18))
    d.rectangle((x, 100, x + 124, FLOOR), fill=(58, 66, 80))
    d.rectangle((x + 60, 100, x + 64, FLOOR), fill=(20, 24, 32))
    for k in range(6):
        d.polygon([(x + k * 22, 316), (x + 11 + k * 22, 316), (x + k * 22, 332), (x - 0 + max(0, k * 22 - 11), 332)], fill=(214, 168, 44))
# the desk, its lamps, cups and paper
d.rectangle((176, 292, 1496, FLOOR), fill=(30, 36, 48))
d.rectangle((168, 282, 1504, 298), fill=(74, 84, 102))
d.rectangle((168, 282, 1504, 285), fill=(118, 132, 154))
for k, x in enumerate(range(200, 1480, 17)):
    d.rectangle((x, 304, x + 9, 311), fill=[(230, 60, 56), (255, 206, 70), (86, 196, 255), (70, 82, 100), (90, 210, 130)][int(rng.integers(0, 5))])
for x in range(196, 1490, 108):
    d.rectangle((x, 320, x + 92, 346), fill=(23, 28, 38), outline=(48, 56, 72))
for x in (262, 520, 1080, 1322):
    d.rectangle((x, 268, x + 13, 282), fill=(236, 236, 228))
    d.rectangle((x + 13, 272, x + 17, 278), outline=(236, 236, 228))
for x in (398, 1190):  # cards in glass tubes
    d.rectangle((x, 236, x + 26, 282), fill=(40, 70, 88), outline=(150, 210, 230))
    for k in range(5):
        d.rectangle((x + 6, 274 - k * 8, x + 20, 278 - k * 8), fill=RED[:3] if k % 2 else YEL[:3])
# the floor: dull steel plates
for y in range(FLOOR, H):
    t = (y - FLOOR) / (H - FLOOR)
    d.line((0, y, W, y), fill=(int(50 + 20 * t), int(56 + 22 * t), int(66 + 24 * t)))
for n, y in enumerate((FLOOR, 372, 404, 450, 510)):
    d.line((0, y, W, y), fill=(36, 41, 50), width=2)
    d.line((0, y + 2, W, y + 2), fill=(84, 92, 106))
for k in range(-14, 15):
    d.line((W / 2 + k * 96, FLOOR, W / 2 + k * 172, H), fill=(40, 45, 55), width=2)
# light of the screens, at quarter size
q = Image.new("RGB", (W // 4, H // 4))
g = ImageDraw.Draw(q)
g.rectangle((46, 4, 374, 62), fill=(26, 70, 96))
g.rectangle((160, 12, 230, 58), fill=(96, 40, 56))
g.ellipse((40, 84, 378, 124), fill=(10, 26, 36))
glow = np.asarray(q.filter(ImageFilter.GaussianBlur(14)).resize((W, H), Image.BILINEAR)).astype(np.int16)
out = np.clip(np.asarray(wall).astype(np.int16) + glow * 2 // 3, 0, 255).astype(np.uint8)
Image.fromarray(out).save(f"{A}/stages/stage11_bg1.jpg", quality=92)
