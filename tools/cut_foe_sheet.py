"""Cut a free-layout foe sheet (8+ poses in rows, white background) into foe frames.

usage: python3 -I tools/cut_foe_sheet.py <godot/assets> <sheet.jpg> <new_key> <ref_key> name1,name2,...
Poses are found as blobs (read row by row, left to right) and named in that order.
All poses share one scale so the stance is as tall as the reference foe's stance;
each frame is then placed to match the reference foe's frame of the same name.
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy import ndimage
from cut_kit_sheets import bg_mask, despeckle, align

REFN = {"prep": "stance", "butt": "atk"}

assets, path, key, ref, names = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5].split(",")
a = np.asarray(Image.open(path).convert("RGB"))
fg = ~bg_mask(a)
lab, n = ndimage.label(ndimage.binary_dilation(fg, iterations=6))
sizes = ndimage.sum(fg, lab, range(1, n + 1))
blobs = [i + 1 for i in np.argsort(sizes)[::-1][:len(names)]]
info = []
for l in blobs:
    ys, xs = np.nonzero(lab == l)
    info.append((ys.mean(), xs.mean(), l))
# group poses into rows: a new row starts where the blob centres jump down by more than 12% of the sheet
info.sort(key=lambda t: t[0])
row, rows, last = 0, [], None
for t in info:
    if last is not None and t[0] - last > a.shape[0] * .12:
        row += 1
    rows.append(row)
    last = t[0]
info = [t for _, t in sorted(zip(rows, info), key=lambda rt: (rt[0], rt[1][1]))]
meta = json.load(open(f"{assets}/meta.json"))
R = meta["foes"][ref]
crops = []
for _, _, l in info:
    m = (lab == l) & fg
    ys, xs = np.nonzero(m)
    crops.append(Image.fromarray(np.dstack([a, (m * 255).astype(np.uint8)])[ys.min():ys.max() + 1, xs.min():xs.max() + 1], "RGBA"))
ref_h = Image.open(f"{assets}/foes/{ref}/stance.png").height
f = ref_h / crops[names.index("stance")].height
os.makedirs(f"{assets}/foes/{key}", exist_ok=True)
M = {"base": {}, "anchor": {}}
for name, im in zip(names, crops):
    out = im.convert("RGBa").resize((max(1, round(im.width * f)), max(1, round(im.height * f))), Image.LANCZOS).convert("RGBA")
    q = np.asarray(out).copy()
    q[..., 3] = np.where(q[..., 3] > 110, 255, 0)
    new = Image.fromarray(despeckle(q), "RGBA")
    rn = REFN.get(name, name)  # extra poses borrow a reference frame for placement
    rim = Image.open(f"{assets}/foes/{ref}/{rn}.png")
    ox, oy = align(new, rim)
    if rn in ("stance", "walk1", "walk2", "atk", "hurt"):  # standing: feet exactly on the ground line
        oy = R["base"][rn] - new.height
    new.save(f"{assets}/foes/{key}/{name}.png")
    M["anchor"][name] = int(R["anchor"][rn] - ox)
    M["base"][name] = int(R["base"][rn] - oy)
    if name == "butt":  # horizontal lunge: centred, held a little off the ground
        M["anchor"][name] = new.width // 2
        M["base"][name] = new.height + 26
meta["foes"][key] = M
json.dump(meta, open(f"{assets}/meta.json", "w"))
print(key, "ok, scale", round(f, 3))
