"""Last touches on the Villa, Spurs and City foes, after cut_team_sheet.py and make_foe_walk.py: the butler's coat tails and
trouser stripes in his walk, and the paper left between limbs.

usage: python3 -I tools/tidy_foes.py <godot/assets>
"""
import json, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

POCKETS = {"g9": ["getup"], "g9b": ["dive", "getup", "lie"], "g10b": ["getup", "prep"], "b10": ["hurt"]}


def main(assets):
    path = f"{assets}/meta.json"
    meta = json.load(open(path))
    d = f"{assets}/foes"
    for k in ("g6", "g6b"):
        q = np.array(Image.open(f"{d}/{k}/getup.png").convert("RGBA"))
        lab, n = nd.label((q[..., :3].min(2) > 228) & (q[..., 3] > 0))
        for i in range(1, n + 1):  # paper is whiter than his gloves and shirt
            m = lab == i
            if (q[..., :3].min(2) > 250)[m].sum() > 40 and np.nonzero(m)[0].mean() > q.shape[0] * .4:
                q[nd.binary_dilation(m) & (q[..., :3].min(2) > 170)] = 0
        Image.fromarray(q).save(f"{d}/{k}/getup.png")
    for k, fs in POCKETS.items():
        for f in fs:
            q = np.array(Image.open(f"{d}/{k}/{f}.png").convert("RGBA"))
            pale = q[..., :3].min(2)
            lab, n = nd.label((pale > 238) & (q[..., 3] > 0))
            for i in range(1, n + 1):
                m = lab == i
                if m.sum() > 12 and np.median(pale[m]) > 250:
                    q[nd.binary_dilation(m) & (pale > 170)] = 0
            Image.fromarray(q).save(f"{d}/{k}/{f}.png")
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
    json.dump(meta, open(path, "w"))


main(sys.argv[1])
