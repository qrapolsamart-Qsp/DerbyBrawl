"""Cut the carry-walk / pipe-walk sheets (4x2: row 1 carrying overhead, row 2 pipe on the
shoulder) into kits/<n>/cwalk_0-3.png and pwalk_0-3.png, replacing the spliced ones.

usage: python3 -I tools/cut_walk_sheets.py <godot/assets> <kit>=<sheet.jpg> ...
"""
import json, sys
import numpy as np
from PIL import Image
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from cut_kit_sheets import despeckle
from cut_carry_sheets import cells, stand_height, feet_x

NAMES = ["cwalk_0", "cwalk_1", "cwalk_2", "cwalk_3", "pwalk_0", "pwalk_1", "pwalk_2", "pwalk_3"]


def run(assets, kit, path):
    cs = cells(Image.open(path))
    src = f"{assets}/tum" if kit == 0 else f"{assets}/kits/{kit}"
    target = (np.asarray(Image.open(f"{src}/c_guard.png"))[..., 3] > 0).shape[0]
    s = target / np.median([stand_height(c) for c in cs[:4]])
    meta = json.load(open(f"{assets}/kits/{kit}/meta.json"))
    # one ground line: every frame's base is its own height (feet at the bottom)
    for name, rgba in zip(NAMES, cs):
        im = Image.fromarray(rgba, "RGBA")
        nw, nh = max(1, round(im.width * s)), max(1, round(im.height * s))
        a = np.asarray(im.convert("RGBa").resize((nw, nh), Image.LANCZOS).convert("RGBA")).copy()
        a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
        a = despeckle(a)
        Image.fromarray(a, "RGBA").save(f"{assets}/kits/{kit}/{name}.png")
        meta[name] = [int(round(feet_x(a) - 3)), int(nh)]
    json.dump(meta, open(f"{assets}/kits/{kit}/meta.json", "w"))
    print(kit, "scale %.3f" % s, {n: meta[n] for n in NAMES})


if __name__ == "__main__":
    for arg in sys.argv[2:]:
        k, p = arg.split("=", 1)
        run(sys.argv[1], int(k), p)
