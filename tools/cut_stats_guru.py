"""Cut the statistics guru (gst) and his spirit (std) into frames: 4 x 3 sheets, white background, facing left.

usage: python3 -I tools/cut_stats_guru.py <godot/assets> <art dir>
Each pose: cell on the sheet, the pose's own middle (px on the sheet, None = middle of the picture) and how far off
the ground it is drawn. Loose bits (a flying laptop) stay with the body in the same cell.
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy import ndimage
from cut_kit_sheets import bg_mask, despeckle

# sheet: (px height of the standing reference pose, wanted height, {name: (cell, middle, lift)})
SHEETS = [
    ("gst", "foe_gst_sheet.jpg", 455, 124, {
        "stance": (0, 295, 0), "walk1": (1, 830, 0), "walk2": (2, 1385, 0), "atk": (3, 1975, 0), "hurt": (4, 280, 0), "dive": (5, None, 18),
        "getup": (6, 1400, 0), "lie": (7, None, 0), "call": (8, 255, 0), "slam": (9, 880, 0), "proof": (10, 1410, 0), "shock": (11, 1950, 0)}),
    ("std", "foe_std_sheet.jpg", 445, 132, {
        "cross": (0, 270, 0), "point": (1, 880, 0), "board": (2, 1410, 0), "punch": (3, 2010, 0), "smug": (4, 270, 0), "shock": (5, 800, 0),
        "thumbs": (6, 1385, 0), "shout": (7, 1990, 0), "gone": (10, 1420, 0)}),
    ("std", "foe_std_extra.jpg", 420, 125, {"laugh": (5, 850, 0), "dive": (7, 1950, 0), "facepalm": (4, 280, 0)})]


def main(assets, art):
    meta = json.load(open(f"{assets}/meta.json"))
    for key in {s[0] for s in SHEETS}:
        meta["foes"][key] = {"base": {}, "anchor": {}}
    for key, sheet, px, height, names in SHEETS:
        a = np.asarray(Image.open(f"{art}/{sheet}").convert("RGB"))
        fg = ~bg_mask(a)
        lab, k = ndimage.label(ndimage.binary_dilation(fg, iterations=3))
        cw, ch = a.shape[1] / 4, a.shape[0] / 3
        cell = {}
        for l, sl in enumerate(ndimage.find_objects(lab), 1):
            if (fg[sl] & (lab[sl] == l)).sum() < 400:
                continue
            cy, cx = (sl[0].start + sl[0].stop) / 2, (sl[1].start + sl[1].stop) / 2
            cell.setdefault(int(cy // ch) * 4 + int(cx // cw), []).append(l)
        f = height / px
        os.makedirs(f"{assets}/foes/{key}", exist_ok=True)
        M = meta["foes"][key]
        for name, (c, mid, lift) in names.items():
            m = np.isin(lab, cell[c]) & fg
            ys, xs = np.nonzero(m)
            im = Image.fromarray(np.dstack([a, (m * 255).astype(np.uint8)])[ys.min():ys.max() + 1, xs.min():xs.max() + 1], "RGBA")
            out = im.convert("RGBa").resize((max(1, round(im.width * f)), max(1, round(im.height * f))), Image.LANCZOS).convert("RGBA")
            q = np.asarray(out).copy()
            q[..., 3] = np.where(q[..., 3] > 110, 255, 0)
            Image.fromarray(despeckle(q), "RGBA").save(f"{assets}/foes/{key}/{name}.png")
            M["anchor"][name] = round((mid - xs.min()) * f) if mid else out.width // 2
            M["base"][name] = out.height + lift
            print(key, name, out.size, len(cell[c]))
    json.dump(meta, open(f"{assets}/meta.json", "w"))


if __name__ == "__main__":
    main(*sys.argv[1:3])
