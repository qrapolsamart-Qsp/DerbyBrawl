"""Cut a small sheet of extra poses (white background, poses side by side) into foe frames.

usage: python3 -I tools/cut_extra_poses.py <godot/assets> <sheet.jpg> <key> name:kind,name:kind [--scale F]
kind is "stand" (feet on the ground: scaled so its height matches the foe's stance, unless --scale is given)
or "low" (crouched/lying: uses the scale found from a stand pose on the same sheet, or --scale).
Frames are written to assets/foes/<key>/ and added to meta.json (base = feet line, anchor = feet centre).
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy import ndimage
from cut_kit_sheets import bg_mask, despeckle

assets, path, key = sys.argv[1], sys.argv[2], sys.argv[3]
poses = [p.split(":") for p in sys.argv[4].split(",")]
scale = float(sys.argv[sys.argv.index("--scale") + 1]) if "--scale" in sys.argv else None
stand_frac = float(sys.argv[sys.argv.index("--stand") + 1]) if "--stand" in sys.argv else 1.0
a = np.asarray(Image.open(path).convert("RGB"))
fg = ~bg_mask(a)
lab, n = ndimage.label(ndimage.binary_dilation(fg, iterations=8))
sizes = ndimage.sum(fg, lab, range(1, n + 1))
blobs = [i + 1 for i in np.argsort(sizes)[::-1][:len(poses)]]
blobs.sort(key=lambda l: np.nonzero(lab == l)[1].mean())
crops = []
for l in blobs:
    m = (lab == l) & fg
    ys, xs = np.nonzero(m)
    crops.append(Image.fromarray(np.dstack([a, (m * 255).astype(np.uint8)])[ys.min():ys.max() + 1, xs.min():xs.max() + 1], "RGBA"))
stance_h = Image.open(f"{assets}/foes/{key}/stance.png").height
if scale is None:
    i = [k for _, k in poses].index("stand")
    scale = stance_h * stand_frac / crops[i].height
meta = json.load(open(f"{assets}/meta.json"))
M = meta["foes"][key]
for (name, kind), im in zip(poses, crops):
    out = im.convert("RGBa").resize((max(1, round(im.width * scale)), max(1, round(im.height * scale))), Image.LANCZOS).convert("RGBA")
    q = np.asarray(out).copy()
    q[..., 3] = np.where(q[..., 3] > 110, 255, 0)
    q = despeckle(q)
    Image.fromarray(q, "RGBA").save(f"{assets}/foes/{key}/{name}.png")
    al = q[..., 3] > 0
    rows = np.nonzero(al.any(1))[0]
    foot = al[max(0, rows.max() - max(4, out.height // 8)):rows.max() + 1]
    fx = np.nonzero(foot.any(0))[0]
    M["anchor"][name] = int(round(fx.mean())) if kind == "stand" else out.width // 2
    M["base"][name] = int(rows.max() + 1)
json.dump(meta, open(f"{assets}/meta.json", "w"))
print(key, "ok, scale", round(scale, 4))
