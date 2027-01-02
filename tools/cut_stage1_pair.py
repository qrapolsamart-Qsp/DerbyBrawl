"""Cut the drawn sheets of stage 1's โล่น้องรัก (gdl) and คิงหัวโต (gha): 4 columns x 3 rows, white background.

usage: python3 tools/cut_stage1_pair.py <godot/assets> <key>=<sheet.jpg>=<stance height px>=<head extra> ...
<head extra>: how much taller than the g1b sheet's stance this one is on the same body (big head), e.g. 1.1.
Both sheets repeat g1b's first 8 poses, so those are placed over g1b's frames; the special poses stand on
their feet (or are centred, when in the air). Also rebuilds walk6_0-5 with make_foe_walk.py.
"""
import glob, json, os, subprocess, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy import ndimage
from cut_kit_sheets import bg_mask, despeckle, align

BASE = ["stance", "walk1", "walk2", "atk", "hurt", "dive", "getup", "lie"]
EXTRA = {"gdl": ["shield", "slide"], "gha": ["prep", "charge", "preen", "scorpion"]}
STAND = ("stance", "walk1", "walk2", "atk", "hurt")
A = sys.argv[1]


def cut(path, n, holes):
    a = np.asarray(Image.open(path).convert("RGB"))
    fg = ~bg_mask(a)
    if holes:  # paper showing through between an arm and the head (only for a kit without white shorts)
        lab, _ = ndimage.label(fg & (a.min(2) > 236))
        size = ndimage.sum(lab > 0, lab, range(1, lab.max() + 1))
        fg &= ~ndimage.binary_dilation(np.isin(lab, np.nonzero(size > 200)[0] + 1), iterations=2)
    lab, _ = ndimage.label(ndimage.binary_dilation(fg, iterations=6))
    size = ndimage.sum(fg, lab, range(1, lab.max() + 1))
    out = {}
    for l in np.argsort(size)[::-1][:n] + 1:
        m = (lab == l) & fg
        ys, xs = np.nonzero(m)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        cell = int((y0 + y1) / 2 / (a.shape[0] / 3)) * 4 + int((x0 + x1) / 2 / (a.shape[1] / 4))
        assert cell not in out, "two poses in one cell"
        for i in np.nonzero(size > 1500)[0] + 1:  # a crown knocked off the head: keep it with the nearest pose
            if i != l and size[i - 1] < size.max() * .2:
                cy, cx = ndimage.center_of_mass(lab == i)
                if y0 - 60 < cy < y1 and x0 - 60 < cx < x1 + 90:
                    m |= (lab == i) & fg
        ys, xs = np.nonzero(m)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        out[cell] = Image.fromarray(np.dstack([a, (m * 255).astype(np.uint8)])[y0:y1, x0:x1], "RGBA")
    return [out[i] for i in range(n)]


def feet(im):
    m = np.asarray(im)[..., 3] > 0
    xs = np.nonzero(m[-max(3, m.shape[0] // 10):].any(0))[0]
    return (xs[0] + xs[-1] + 1) / 2


for arg in sys.argv[2:]:
    key, path, height, extra = arg.split("=")
    height, extra = int(height), float(extra)
    names = BASE + EXTRA[key]
    crops = dict(zip(names, cut(path, len(names), key == "gha")))
    f = height / crops["stance"].height
    meta = json.load(open(f"{A}/meta.json"))
    R, M = meta["foes"]["g1b"], {"base": {}, "anchor": {}}
    k = height / extra / Image.open(f"{A}/foes/g1b/stance.png").height  # body size next to g1b
    os.makedirs(f"{A}/foes/{key}", exist_ok=True)
    for old in glob.glob(f"{A}/foes/{key}/*"):
        os.remove(old)
    foot = 0
    for name in names:
        im = crops[name]
        out = im.convert("RGBa").resize((round(im.width * f), round(im.height * f)), Image.LANCZOS).convert("RGBA")
        q = np.asarray(out).copy()
        q[..., 3] = np.where(q[..., 3] > 110, 255, 0)
        new = Image.fromarray(despeckle(q), "RGBA")
        new.save(f"{A}/foes/{key}/{name}.png")
        if name in BASE:
            rim = Image.open(f"{A}/foes/g1b/{name}.png").convert("RGBA")
            rim = rim.resize((round(rim.width * k), round(rim.height * k)), Image.NEAREST)
            ox, oy = align(new, rim)
            M["anchor"][name] = round(R["anchor"][name] * k - ox)
            M["base"][name] = new.height if name in STAND else round(R["base"][name] * k - oy)
            if name == "stance":
                foot = M["anchor"][name] - feet(new)
        elif name == "scorpion":
            M["anchor"][name], M["base"][name] = new.width // 2, new.height + 8
        elif name == "slide":
            M["anchor"][name], M["base"][name] = new.width // 2, new.height
        else:
            # charge leans over its front foot: hold it by the body, like the other lunges
            M["anchor"][name] = new.width // 2 if name == "charge" else round(feet(new) + foot)
            M["base"][name] = new.height
    meta["foes"][key] = M
    json.dump(meta, open(f"{A}/meta.json", "w"))
    subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "make_foe_walk.py"), A, f"{key}={path}={extra}"], check=True)
    print(key, M)
