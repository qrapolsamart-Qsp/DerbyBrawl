"""Give the foes drawn with a single stride a real 6-step walk (walk6_0-5).

usage: python3 tools/make_foe_stride.py <godot/assets> <key>[:<stride frame, walk1 if left out>] ...
Splits the legs of walk1 at the crotch and swings each one from the hip by leaning its pixel rows,
so the legs pass each other and swap sides. The upper body stays as drawn.
Run it before make_foe_variants.py, which recolours the results.
"""
import json, sys
import numpy as np
from PIL import Image

A = sys.argv[1]
# where a leg is over one stride: 1 = in front, -1 = behind; and how far its foot is off the ground
SWING = [(1, 0), (.4, 0), (-.3, 0), (-1, 0), (-.35, 6), (.35, 5)]
BOB = [0, 1, 2, 0, 1, 2]  # px the body rises as the legs pass
meta = json.load(open(f"{A}/meta.json"))


def crotch(m):
    """row and column where the two legs part"""
    H = m.shape[0]
    for y in range(H - 12, H // 2, -1):  # upwards from the ankles while there is a gap
        xs = np.nonzero(m[y])[0]
        g = np.diff(xs)
        if g.max() < 3:
            return y + 1, x
        x = xs[g.argmax()] + g.max() // 2
    raise SystemExit("legs never meet")


for arg in sys.argv[2:]:
    key, _, src = arg.partition(":")
    src = src or "walk1"
    d = f"{A}/boss1" if key == "boss1" else f"{A}/foes/{key}"
    a = np.asarray(Image.open(f"{d}/{src}.png").convert("RGBA"))
    H, W = a.shape[:2]
    m = a[..., 3] > 0
    yc, xc = crotch(m)
    yp = yc - int(H * .1)  # the hip joint, inside the shorts
    side = np.zeros((H, W), int)  # 1 front leg (foes face left), 2 back leg
    for y in range(yp, H):
        if y < yc:
            split = xc
        else:
            xs = np.nonzero(m[y])[0]
            g = np.diff(xs)
            split = xs[g.argmax()] + g.max() // 2 if len(g) and g.max() >= 3 else split
        side[y, :split + 1] = 1
        side[y, split + 1:] = 2
    side[~m] = 0
    foot = [np.nonzero(side[-9:] == s)[1].mean() for s in (1, 2)]
    P = 12
    for i in range(6):
        C = np.zeros((H + BOB[i], W + 2 * P, 4), np.uint8)
        for far in (True, False):  # the far leg first
            pos, lift = SWING[(i + (3 if far else 0)) % 6]
            s = 1 if pos > 0 else 2  # in front he lands on the heel, behind he pushes off the toes
            goal = (foot[0] + foot[1]) / 2 + (foot[0] - foot[1]) / 2 * pos
            for y in range(yp, H):
                q = (y - yp) / (H - 1 - yp)
                dx = round((goal - foot[s - 1]) * q)
                xs = np.nonzero(side[y] == s)[0]
                ty = y + round(BOB[i] * q) - round(lift * q)
                px = a[y, xs].copy()
                if far:
                    px[:, :3] = (px[:, :3] * .8).astype(np.uint8)
                for t in {ty, ty + 1} if BOB[i] and y < H - 1 else {ty}:
                    C[t, xs + P + dx] = px
        for y in range(yp, yc + 1):  # close any gap between the thighs with the shorts as drawn
            xs = np.nonzero(C[y, :, 3])[0]
            x = np.arange(xs[0], xs[-1] + 1)
            x = x[(C[y, x, 3] == 0) & (x >= P) & (x < P + W)]
            C[y, x] = a[y, x - P]
        k = m[:yp + 1]
        C[:yp + 1, P:P + W][k] = a[:yp + 1][k]
        xs = np.nonzero((C[..., 3] > 0).any(0))[0]
        Image.fromarray(C[:, xs[0]:xs[-1] + 1], "RGBA").save(f"{d}/walk6_{i}.png")
        M = meta["boss1"] if key == "boss1" else meta["foes"][key]
        M["base"][f"walk6_{i}"] = H + BOB[i]
        M["anchor"][f"walk6_{i}"] = int(M["anchor"][src] + P - xs[0])
json.dump(meta, open(f"{A}/meta.json", "w"))
