"""Cut the themed stage paintings (art/stages/theme) into the game's 1672x540 rooms.

usage: python3 -I tools/cut_theme_backgrounds.py art/stages/theme godot/assets/stages
The wide paintings (about 3.1:1) already fit. The taller ones (21:9) lose some of their top, so that their
floor starts where the characters can walk (y 390). FLOOR is the painting's own row, in its own pixels, that
should land on y 382. LIFT moves a wide painting up by so many px (its floor starts too low) and stretches the nearest
floor to fill the bottom. DIM darkens a floor that is brighter than the characters on it. DROP slides what stands behind the stand down, so a tower or a bird on top is not cut off:
the polygon is the part of the painting that lies behind the stand.
SQUASH = (first row kept, row): what is above the row is pressed together so that the first row kept lands on the top edge.
PATCH paints a box over with the same box taken dx px to the side (fake signatures, scribbles, a real-looking portrait).
perch() takes the Spurs rooster off its ball and stands it on the front railing (it would not fit otherwise).
"""
import sys
import numpy as np
from PIL import Image, ImageDraw

W, H, LINE = 1672, 540, 382
OUT = {"manu_1": "stage1_bg", "manu_2": "stage1_tunnel", "manu_3": "stage1_goal",
       "liverpool_1": "stage2_bg1", "liverpool_2": "stage2_bg2", "liverpool_3": "stage2_bg3",
       "newcastle_1": "stage5_bg1", "newcastle_2": "stage5_bg2", "newcastle_3": "stage5_bg3",
       "everton_1": "stage7_bg1", "everton_2": "stage7_bg2", "everton_3": "stage7_bg3"}
for t, n in {"arsenal": 3, "chelsea": 4, "villa": 6, "sunderland": 8, "spurs": 9, "city": 10}.items():
    OUT.update({f"{t}_{r}": f"stage{n}_bg{r}" for r in (1, 2, 3)})
OUT["var_1"] = "stage11_bg1"
FLOOR = {"chelsea_2": 456, "manu_1": 482, "liverpool_3": 496, "newcastle_2": 474, "newcastle_3": 490, "everton_3": 490,
         "sunderland_3": 522, "villa_1": 548, "spurs_3": 526, "city_1": 522, "city_2": 504, "city_3": 528}
LIFT = {"newcastle_1": 26, "arsenal_3": 16}
DIM = {"arsenal_2": .72, "everton_2": .66, "villa_2": .72, "city_1": .8, "var_1": 1.4}  # over 1: lit up, for men in black
SQUASH = {"villa_1": (112, 340), "city_3": (100, 470)}
PATCH = {"chelsea_3": [((12, 550, 90, 576), 90)], "sunderland_1": [((1056, 368, 1096, 385), 62), ((1134, 348, 1164, 372), -28)],
         "villa_3": [((8, 530, 80, 557), 90)], "city_3": [((6, 656, 76, 679), 160)], "spurs_3": [((6, 656, 76, 679), 160)]}
DROP = {"newcastle_3": (92, [(0, 0), (1493, 0), (1493, 280), (0, 280)]),
        "everton_3": (92, [(0, 0), (1493, 0), (1493, 134), (946, 134), (912, 235), (905, 322), (590, 322), (583, 235), (552, 134), (0, 134)]),
        "sunderland_3": (90, [(641, 0), (946, 0), (946, 130), (912, 225), (912, 340), (676, 340), (676, 225), (641, 130)]),
        "city_1": (92, [(0, 0), (1584, 0), (1584, 414), (0, 414)])}
ROOSTER = [(720, 80), (731, 68), (732, 50), (762, 31), (781, 33), (795, 50), (792, 68), (778, 74), (790, 95), (795, 130),
           (804, 150), (820, 161), (832, 159), (834, 130), (860, 95), (905, 81), (945, 105), (960, 150), (958, 164),
           (945, 160), (944, 199), (940, 198), (936, 180), (928, 205), (923, 224), (919, 214), (911, 200), (905, 232), (899, 245),
           (895, 241), (893, 225), (885, 243), (881, 241), (880, 228), (870, 240), (865, 246), (855, 247), (848, 254), (836, 258),
           (833, 274), (826, 280), (826, 300), (837, 292), (836, 299), (826, 306), (828, 316), (827, 346), (822, 347), (818, 322),
           (802, 338), (800, 348), (796, 344), (798, 332), (789, 326), (786, 332), (785, 324), (792, 319), (814, 312), (816, 280),
           (806, 272), (796, 262), (790, 276), (784, 282), (780, 295), (790, 296), (781, 300), (780, 306), (788, 312), (775, 312),
           (757, 322), (755, 335), (751, 332), (752, 321), (742, 325), (738, 336), (735, 333), (738, 320), (736, 317), (745, 310),
           (762, 305), (772, 282), (771, 276), (760, 262), (751, 244), (730, 228), (712, 205), (707, 180), (715, 163), (716, 145),
           (724, 130), (732, 118), (725, 108), (733, 85)]


def perch(im, drop=118):
    a = np.asarray(im).astype(np.int16)
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).polygon(ROOSTER, fill=255)
    m = np.asarray(mask) > 0
    m &= ~((a[..., 2] > a[..., 0] + 12) & (np.arange(im.height)[:, None] < 192))  # sky between the feathers
    bird = Image.fromarray((m * 255).astype(np.uint8))
    out = a.copy()
    t = np.linspace(0, 1, 962 - 704)[None, :, None]
    out[25:258, 704:962] = a[25:258, 702:703] * (1 - t) + a[25:258, 963:964] * t  # sky and planks run level
    gone = Image.new("L", im.size, 0)
    ImageDraw.Draw(gone).polygon([(735, 258), (840, 258), (866, 345), (866, 457), (715, 457), (715, 345)], fill=255)
    side = a.copy()
    side[:, 708:790] = a[:, 620:702]
    side[:, 790:868] = a[:, 868:946]
    g = np.asarray(gone) > 0
    out[g] = side[g]
    out[457:492, 720:866] = a[457:492, 868:1014]  # railing in front of the ball's foot
    out = Image.fromarray(out.astype(np.uint8))
    out.paste(im, (0, drop), bird)
    return out


def cut(src, name):
    im = Image.open(f"{src}/{name}.jpg").convert("RGB")
    for (x0, y0, x1, y1), dx in PATCH.get(name, []):
        im.paste(im.crop((x0 + dx, y0, x1 + dx, y1)), (x0, y0))
    if name == "arsenal_2":  # no shields with a cannon on them: too close to a real badge
        a = np.asarray(im).astype(np.float32).copy()
        for x0, x1 in ((318, 372), (1358, 1412)):
            t = np.linspace(0, 1, 262 - 188)[:, None, None]
            a[188:262, x0:x1] = a[182:188, x0:x1].mean(0) * (1 - t) + a[262:268, x0:x1].mean(0) * t
        im = Image.fromarray(a.astype(np.uint8))
    if name == "spurs_3":
        im = perch(im)
    if name == "villa_2":  # the small portrait is of a man: another lion hangs there instead
        k = im.width / W
        im.paste(im.crop([round(v * k) for v in (1184, 154, 1246, 228)]).resize((round(29 * k), round(37 * k)), Image.LANCZOS), (round(1326 * k), round(198 * k)))
    if name in DROP:
        d, poly = DROP[name]
        low = Image.new("RGB", im.size)
        low.paste(im, (0, d))
        mask = Image.new("L", im.size, 0)
        ImageDraw.Draw(mask).polygon(poly, fill=255)
        im.paste(low, (0, 0), mask)
    if name in FLOOR:  # 21:9: height kept as painted, width stretched a little to fill the room
        top = FLOOR[name] - LINE
        if name in SQUASH:
            a, b = SQUASH[name]
            im.paste(im.crop((0, a, im.width, b)).resize((im.width, b - top), Image.LANCZOS), (0, top))
        return im.crop((0, top, im.width, min(im.height, top + H))).resize((W, H), Image.LANCZOS)
    h = round(im.height * W / im.width)
    im = im.resize((W, max(H, h)), Image.LANCZOS)
    im = im.crop((0, im.height - H, W, im.height))
    if name in LIFT:
        d = LIFT[name]
        up = im.crop((0, d, W, H))
        floor = im.crop((0, 440, W, H)).resize((W, H - 440 + d), Image.LANCZOS)
        im.paste(up, (0, 0))
        im.paste(floor, (0, 440 - d))
    if name in DIM:
        a = np.asarray(im).astype(np.float32)
        k = 1 - (1 - DIM[name]) * np.clip((np.arange(H) - 345) / 60, 0, 1)
        im = Image.fromarray(np.clip(a * k[:, None, None], 0, 255).astype(np.uint8))
    return im


src, dst = sys.argv[1:3]
for name, out in OUT.items():
    cut(src, name).save(f"{dst}/{out}.jpg", quality=88)
print(len(OUT), "rooms")
