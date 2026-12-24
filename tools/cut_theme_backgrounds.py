"""Cut the themed stage paintings (art/stages/theme) into the game's 1672x540 rooms.

usage: python3 -I tools/cut_theme_backgrounds.py art/stages/theme godot/assets/stages
The wide paintings (about 3.1:1) already fit. The taller ones (21:9) lose some of their top, so that their
floor starts where the characters can walk (y 390). FLOOR is the painting's own row, in its own pixels, that
should land on y 382. LIFT moves a wide painting up by so many px (its floor starts too low) and stretches the nearest
floor to fill the bottom. DIM darkens a floor that is brighter than the characters on it. DROP slides what stands behind the stand down, so a tower or a bird on top is not cut off:
the polygon is the part of the painting that lies behind the stand.
"""
import sys
import numpy as np
from PIL import Image, ImageDraw

W, H, LINE = 1672, 540, 382
OUT = {"manu_1": "stage1_bg", "manu_2": "stage1_tunnel", "manu_3": "stage1_goal",
       "liverpool_1": "stage2_bg1", "liverpool_2": "stage2_bg2", "liverpool_3": "stage2_bg3",
       "newcastle_1": "stage5_bg1", "newcastle_2": "stage5_bg2", "newcastle_3": "stage5_bg3",
       "everton_1": "stage7_bg1", "everton_2": "stage7_bg2", "everton_3": "stage7_bg3"}
FLOOR = {"manu_1": 482, "liverpool_3": 496, "newcastle_2": 474, "newcastle_3": 490, "everton_3": 490}
LIFT = {"newcastle_1": 24}
DIM = {"everton_2": .66}
DROP = {"newcastle_3": (92, [(0, 0), (1493, 0), (1493, 280), (0, 280)]),
        "everton_3": (92, [(0, 0), (1493, 0), (1493, 134), (946, 134), (912, 235), (905, 322), (590, 322), (583, 235), (552, 134), (0, 134)])}


def cut(src, name):
    im = Image.open(f"{src}/{name}.jpg").convert("RGB")
    if name in DROP:
        d, poly = DROP[name]
        low = Image.new("RGB", im.size)
        low.paste(im, (0, d))
        mask = Image.new("L", im.size, 0)
        ImageDraw.Draw(mask).polygon(poly, fill=255)
        im.paste(low, (0, 0), mask)
    if name in FLOOR:  # 21:9: height kept as painted, width stretched a little to fill the room
        top = FLOOR[name] - LINE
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
        im = Image.fromarray((a * k[:, None, None]).astype(np.uint8))
    return im


src, dst = sys.argv[1:3]
for name, out in OUT.items():
    cut(src, name).save(f"{dst}/{out}.jpg", quality=88)
print(len(OUT), "rooms")
