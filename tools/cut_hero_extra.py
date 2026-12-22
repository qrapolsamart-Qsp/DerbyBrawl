"""Cut the hero's extra pose sheets (3x2 grid, facing right) into kit frames.

usage: python3 -I tools/cut_hero_extra.py <godot/assets> <kit>:walk=<sheet.jpg> <kit>:extra=<sheet.jpg> ...
walk:  walk6_0..5, a six-step walking cycle; sized so the first step matches the kit's gwk_1.
extra: hurt_hi (hit in the face), hurt_back (hit from behind), land (jump landing crouch),
       win_0..2 (victory poses); sized so the upright thumbs-up (win_1) matches the kit's win frame.
Anchors sit between the feet, except the walk cycle (kept steady on the torso) and the knocked-off-balance hurt poses.
"""
import json, sys
import numpy as np
from PIL import Image
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from cut_kit_sheets import despeckle
from cut_carry_sheets import feet_x, body_x
from cut_grab_sheets import cells

SETS = {
    "walk": (["walk6_%d" % i for i in range(6)], 0, "gwk_1"),
    "extra": (["hurt_hi", "hurt_back", "land", "win_0", "win_1", "win_2"], 4, "win"),
}
TORSO = {"hurt_hi", "hurt_back"} | {"walk6_%d" % i for i in range(6)}  # walk: keep the body steady


def run(assets, kit, kind, path):
    names, ref_i, ref_frame = SETS[kind]
    cs = cells(Image.open(path))
    target = Image.open(f"{assets}/kits/{kit}/{ref_frame}.png").height
    s = target / cs[ref_i].shape[0]
    meta = json.load(open(f"{assets}/kits/{kit}/meta.json"))
    for name, rgba in zip(names, cs):
        im = Image.fromarray(rgba, "RGBA")
        nw, nh = max(1, round(im.width * s)), max(1, round(im.height * s))
        a = np.asarray(im.convert("RGBa").resize((nw, nh), Image.LANCZOS).convert("RGBA")).copy()
        a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
        a = despeckle(a)
        Image.fromarray(a, "RGBA").save(f"{assets}/kits/{kit}/{name}.png")
        meta[name] = [int(round(body_x(a) if name in TORSO else feet_x(a))), int(nh)]
    json.dump(meta, open(f"{assets}/kits/{kit}/meta.json", "w"))
    print(kit, kind, "scale %.3f" % s, {n: meta[n] for n in names})


if __name__ == "__main__":
    for arg in sys.argv[2:]:
        k, p = arg.split("=", 1)
        kit, kind = k.split(":")
        run(sys.argv[1], int(kit), kind, p)
