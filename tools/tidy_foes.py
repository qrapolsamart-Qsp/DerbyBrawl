"""Last touches on the Villa, Spurs and City foes, after cut_team_sheet.py and make_foe_walk.py: the butler's coat tails and
trouser stripes in his walk, and the paper left between limbs.

usage: python3 -I tools/tidy_foes.py <godot/assets> [key ...: only the paper of these]
"""
import json, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

POCKETS = {"gnews": ["walk2", "whip"], "gex": ["getup"], "gcel": ["slap"], "g8": ["kick"], "g8b": ["getup"], "b8": ["raise"], "g9": ["getup"], "g9b": ["dive", "getup", "lie"], "g10b": ["getup", "prep"], "b10": ["hurt"]}


def pockets(d, keys):
    for k, fs in POCKETS.items():
        if k not in keys:
            continue
        for f in fs:
            q = np.array(Image.open(f"{d}/{k}/{f}.png").convert("RGBA"))
            pale = q[..., :3].min(2)
            lab, n = nd.label((pale > 238) & (q[..., 3] > 0))
            for i in range(1, n + 1):
                m = lab == i
                if m.sum() > 12 and np.median(pale[m]) > 250:
                    q[nd.binary_dilation(m) & (pale > 170)] = 0
            Image.fromarray(q).save(f"{d}/{k}/{f}.png")


def main(assets, *only):
    path = f"{assets}/meta.json"
    meta = json.load(open(path))
    d = f"{assets}/foes"
    if only:
        return pockets(d, only)
    for k in ("g6", "g6b"):
        q = np.array(Image.open(f"{d}/{k}/getup.png").convert("RGBA"))
        lab, n = nd.label((q[..., :3].min(2) > 228) & (q[..., 3] > 0))
        for i in range(1, n + 1):  # paper is whiter than his gloves and shirt
            m = lab == i
            if (q[..., :3].min(2) > 250)[m].sum() > 40 and np.nonzero(m)[0].mean() > q.shape[0] * .4:
                q[nd.binary_dilation(m) & (q[..., :3].min(2) > 170)] = 0
        Image.fromarray(q).save(f"{d}/{k}/getup.png")
    pockets(d, POCKETS)
    src = np.array(Image.open(f"{d}/g6b/walk1.png").convert("RGBA"))
    a = src.astype(int)
    waist = 76
    tail = (a[..., 3] > 0) & (a[..., 0] > a[..., 1] + 22) & (a[..., 0] > a[..., 2] + 5)
    tail[:waist] = False
    tail = nd.binary_dilation(nd.binary_opening(tail), iterations=1) & (a[..., 3] > 0)
    tail[:waist] = False
    for i in range(6):
        n = f"walk6_{i}"
        w = np.array(Image.open(f"{d}/g6b/{n}.png").convert("RGBA"))
        head = src[:50]
        big = np.pad(w, ((8, 8), (30, 30), (0, 0)))
        _, x, y = min((np.abs(big[v:v + 50, u:u + src.shape[1]].astype(int) - head).sum(), u, v)
                      for u in range(0, big.shape[1] - src.shape[1] + 1) for v in range(17))
        flat = (big[..., 3] > 0) & (np.ptp(big[..., :3].astype(int), 2) < 6) & (big[..., 0] > 60) & (big[..., 0] < 100)
        flat[:y + waist] = False
        flat[y + 112:] = False
        cols = np.arange(big.shape[1]) % 4 == 0
        big[flat & cols[None]] = np.clip(big[flat & cols[None]].astype(int) + (34, 34, 36, 0), 0, 255)
        t = np.zeros_like(big)
        h = min(src.shape[0], big.shape[0] - y)
        t[y:y + h, x:x + src.shape[1]][tail[:h]] = src[:h][tail[:h]]
        big = np.where((big[..., 3:] == 0), t, big)
        x1 = np.nonzero(big[..., 3].any(0))[0].max() + 1
        Image.fromarray(big[8:-8, 30:x1]).save(f"{d}/g6b/{n}.png")
    for i in range(6):  # the cat fan's tail was cut off at the shorts: a root joins it to him again
        p = f"{d}/g8/walk6_{i}.png"
        im = Image.open(p).convert("RGBA")
        lab, n = nd.label(np.array(im)[..., 3] > 0, np.ones((3, 3)))
        if n < 2:
            continue
        l = min(range(1, n + 1), key=lambda l: abs((lab == l).sum() - 250) + 900 * (np.nonzero(lab == l)[1].mean() < im.width * .7))
        ys, xs = np.nonzero(lab == l)
        x, y = xs.min() + 3, round(ys[xs < xs.min() + 4].mean())
        dr = ImageDraw.Draw(im)
        for w, c in ((8, (16, 16, 18, 255)), (5, (52, 52, 54, 255))):
            dr.line([x - 20, y - 12, x - 9, y - 5, x, y], fill=c, width=w, joint="curve")
        im.save(p)
    # the cat lady throws a cat: the one that sits on her shoulder in the pan pose
    a = np.array(Image.open("art/foe_g8b_sheet.jpg").convert("RGB")).astype(int)[556:632, 545:632]
    m = (a.max(2) < 96) & (np.ptp(a, 2) < 40)
    lab, _ = nd.label(nd.binary_closing(m, iterations=2))
    m = nd.binary_fill_holes(lab == np.argmax(np.bincount(lab.ravel())[1:]) + 1)
    ys, xs = np.nonzero(m)
    c = Image.fromarray(np.dstack([a, m * 255]).astype(np.uint8)[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
    c = c.convert("RGBa").resize((round(c.width * .62), round(c.height * .62)), Image.LANCZOS).convert("RGBA")
    q = np.array(c)
    q[..., 3] = np.where(q[..., 3] > 110, 255, 0)
    Image.fromarray(q).save(f"{d}/g8b/cat.png")
    meta["foes"]["g8b"]["base"]["cat"], meta["foes"]["g8b"]["anchor"]["cat"] = c.height, c.width // 2
    json.dump(meta, open(path, "w"))


main(*sys.argv[1:])
