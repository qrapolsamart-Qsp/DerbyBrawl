"""Cut the green-screen pose sheets of the first four bosses (art/newboss/b?a.jpg, b?b.jpg; 4 x 2, facing left).

usage: python3 -I tools/cut_newboss.py <godot/assets>     (then make_foe_stride.py <assets> boss1:walk b2:walk b3:walk b4:walk)
All poses of a boss share one scale: his stance becomes HEIGHT px tall. A pose stands on the middle of its feet;
where a foot is off the ground (BODY) it hangs from the middle of its body instead, so that he does not jump sideways.
"""
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

A = sys.argv[1]
ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "newboss")
FIRST = ["stance", "walk", "walk2", "atk", "taunt", "hurt", "dive", "lie", "getup", "dizzy", "rage", "block"]
WHO = {"b1": (146, ["run", "shot", "slide", "ache"]), "b2": (152, ["leap", "land", "header", "point"]),
       "b3": (164, ["raise", "point", "hop", "cower"]), "b4": (154, ["prep", "blow", "wind", "slide"])}
BODY = {"hurt", "dive", "lie", "run", "leap", "header", "hop", "slide", "wind"}
UP = {"dive": 14, "leap": 0, "hop": 0, "header": 8}


def poses(path):
    a = np.asarray(Image.open(path).convert("RGB")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    over = g - np.maximum(r, b)
    fg = over < 60
    lab, n = ndimage.label(fg)
    size = ndimage.sum(fg, lab, range(1, n + 1))
    H, W = fg.shape
    main = [i + 1 for i in np.argsort(-size)[:8]]
    cen = {i: ndimage.center_of_mass(lab == i) for i in main}
    order = sorted(main, key=lambda i: (cen[i][0] > H / 2, cen[i][1]))
    out = []
    for i in order:
        m = lab == i  # the smoke, tears and specks round him are left out
        m &= ndimage.binary_erosion(np.pad(m, 1), iterations=1)[1:-1, 1:-1]  # the ring where green bleeds in
        ys, xs = np.nonzero(m)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        c = a[y0:y1, x0:x1].copy()
        c[..., 1] = np.minimum(c[..., 1], np.maximum(c[..., 0], c[..., 2]) + 4)
        out.append(np.dstack([c, m[y0:y1, x0:x1] * 255]).astype(np.uint8))
    return out


def small(p, s):
    im = Image.fromarray(p, "RGBA").convert("RGBa")
    im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS).convert("RGBA")
    o = np.array(im)
    o[..., 3] = np.where(o[..., 3] > 110, 255, 0)
    lab, n = ndimage.label(o[..., 3] > 0, np.ones((3, 3)))
    sz = ndimage.sum(o[..., 3] > 0, lab, range(1, n + 1))
    o[~np.isin(lab, np.nonzero(sz >= 12)[0] + 1)] = 0
    ys, xs = np.nonzero(o[..., 3])
    return o[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


meta = json.load(open(f"{A}/meta.json"))
for k, (ht, own) in WHO.items():
    ps = poses(f"{ART}/{k}a.jpg") + poses(f"{ART}/{k}b.jpg")
    s = ht / ps[0].shape[0]
    d = f"{A}/boss1" if k == "b1" else f"{A}/foes/{k}"
    M = {"base": {}, "anchor": {}}
    for nm, p in zip(FIRST + own, ps):
        o = small(p, s)
        Image.fromarray(o, "RGBA").save(f"{d}/{nm}.png")
        m = o[..., 3] > 0
        rows = m[int(m.shape[0] * .9):] if nm not in BODY else m
        xs = np.nonzero(rows)[1]
        M["anchor"][nm] = int(round((xs.min() + xs.max()) / 2 if nm not in BODY or nm in ("dive", "lie") else xs.mean()))
        M["base"][nm] = m.shape[0] + UP.get(nm, 0)
    if k == "b1": meta["boss1"] = M
    else: meta["foes"][k] = M
json.dump(meta, open(f"{A}/meta.json", "w"))
