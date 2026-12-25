"""Give every frame of the blue-lion kit the golden, standing hair of its transformed look.

usage: python3 -I tools/make_gold_hair.py
Writes godot/assets/kits/3/form/<frame>.png and meta.json ({frame: [anchor x, base y]}).
The hair is found as the dark grey patch touching the red headband.
"""
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage as nd

SRC = "godot/assets/kits/3"
OUT = SRC + "/form"
PAD = 16  # room added above for the taller hair
RAMP = np.array([[70, 34, 4], [168, 92, 10], [236, 164, 24], [255, 214, 64], [255, 246, 170]], float)  # dark to light


def hair_mask(a):
    r, g, b, al = [a[..., i].astype(int) for i in range(4)]
    hi, lo = np.maximum(np.maximum(r, g), b), np.minimum(np.minimum(r, g), b)
    solid = al > 100
    red = solid & (r > 120) & (r - g > 70) & (r - b > 60) & (g < 100)  # headband
    dark = solid & (hi < 135) & (hi - lo < 26)
    inside = dark & (hi > 38)  # leaves the black outlines out
    lab, n = nd.label(inside, np.ones((3, 3)))
    near = nd.binary_dilation(red, iterations=4)
    best, touch = 0, 3
    for i in range(1, n + 1):
        m = lab == i
        if m.sum() >= 60 and (m & near).sum() > touch:  # the patch that touches the headband most, never the steel pipe
            best, touch = i, (m & near).sum()
    if not best:
        return None
    return nd.binary_dilation(lab == best, iterations=2) & dark


def main():
    os.makedirs(OUT, exist_ok=True)
    meta, out, missed = json.load(open(SRC + "/meta.json")), {}, []
    for k, (ax, by) in ((k, v[:2]) for k, v in meta.items()):
        p = f"{SRC}/{k}.png"
        if not os.path.exists(p):
            continue
        a = np.array(Image.open(p).convert("RGBA"))
        a = np.pad(a, ((PAD, 0), (0, 0), (0, 0)))
        m = hair_mask(a)
        if m is None:
            missed.append(k)
            continue
        if k == "p_wind":  # the raised pipe crosses the hair
            m[:np.where(m)[0].max() - 26] = False
        v = a[..., :3].max(2) / 125.0
        t = np.clip(v * 1.35, 0, 1) * (len(RAMP) - 1)
        i = np.minimum(t.astype(int), len(RAMP) - 2)
        gold = RAMP[i] + (RAMP[i + 1] - RAMP[i]) * (t - i)[..., None]
        a[m, :3] = gold[m]
        if k not in ("lie", "fall"):  # the locks stand straight up: each column of the crown is pulled into a spike
            ys, xs = np.where(m)
            x0, x1, src = xs.min(), xs.max(), a.copy()
            for x in range(x0, x1 + 1):
                col = np.where(m[:, x])[0]
                if len(col) < 4:
                    continue
                top, u = col.min(), (x - x0) / max(1, x1 - x0)
                saw = 1 - abs((u * 4.5) % 1 - .5) * 2
                h = int((3 + 13 * saw) * np.sin(np.pi * min(1, max(0, u * .9 + .08))) ** .6)
                body = src[top:col.max() + 1, x][:14]
                n = len(body) + h
                y0 = max(0, top - h)
                a[y0:top + len(body), x] = body[np.minimum((np.arange(top + len(body) - y0) * len(body) / n).astype(int), len(body) - 1)]
        Image.fromarray(a).save(f"{OUT}/{k}.png")
        out[k] = [ax, by + PAD]
    json.dump(out, open(OUT + "/meta.json", "w"))
    print(len(out), "frames, no hair found in:", missed)


main()
