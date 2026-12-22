"""Cut the hero grab / run pose sheets (3x2 grid, facing right) into kit frames.

usage: python3 -I tools/cut_grab_sheets.py <godot/assets> <kit>=<sheet.jpg> ... (or <kit>run=<2-pose run sheet>)
Frames: g_hold (both hands on a collar), g_knee (knee while holding), g_throw (over-the-shoulder
throw), caught (struggling in a bear hug), run_0 / run_1 (dash). Sized so the upright "caught"
pose is as tall as the kit's c_guard frame; anchor = between the feet, base = feet.
"""
import json, sys
import numpy as np
from PIL import Image
from scipy import ndimage
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from cut_kit_sheets import bg_mask, main_component, despeckle
from cut_carry_sheets import feet_x, body_x

NAMES = ["g_hold", "g_knee", "g_throw", "caught", "run_0", "run_1"]


def cells(sheet):
    W, H = sheet.size
    cw, ch = W / 3, H / 2
    out = []
    for i in range(6):
        c, r = i % 3, i // 3
        cell = np.asarray(sheet.crop((int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch))).convert("RGB"))
        fg = main_component(~bg_mask(cell))
        ys, xs = np.nonzero(fg)
        out.append(np.dstack([cell, (fg * 255).astype(np.uint8)])[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
    return out


def run(assets, kit, path, names=NAMES):
    sheet = Image.open(path)
    cs = cells(sheet) if names == NAMES else run_cells(sheet)
    src = f"{assets}/tum" if kit == 0 else f"{assets}/kits/{kit}"
    target = Image.open(f"{src}/c_guard.png").height
    if names == NAMES:
        s = target / cs[NAMES.index("caught")].shape[0]
    else:  # a run-only sheet: match the height of the run frames already in the game
        s = Image.open(f"{assets}/kits/{kit}/run_0.png").height / cs[0].shape[0]
    meta = json.load(open(f"{assets}/kits/{kit}/meta.json"))
    for name, rgba in zip(names, cs):
        im = Image.fromarray(rgba, "RGBA")
        nw, nh = max(1, round(im.width * s)), max(1, round(im.height * s))
        a = np.asarray(im.convert("RGBa").resize((nw, nh), Image.LANCZOS).convert("RGBA")).copy()
        a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
        a = despeckle(a)
        Image.fromarray(a, "RGBA").save(f"{assets}/kits/{kit}/{name}.png")
        # running poses: one foot is off the ground, so pin them on the torso, not the feet
        meta[name] = [int(round(body_x(a) if name.startswith("run") else feet_x(a))), int(nh)]
    json.dump(meta, open(f"{assets}/kits/{kit}/meta.json", "w"))
    print(kit, "scale %.3f" % s, {n: meta[n] for n in names})


def run_cells(sheet):
    """a 2x1 sheet with just the two dash poses"""
    W, H = sheet.size
    out = []
    for c in range(2):
        cell = np.asarray(sheet.crop((int(c * W / 2), 0, int((c + 1) * W / 2), H)).convert("RGB"))
        fg = main_component(~bg_mask(cell))
        ys, xs = np.nonzero(fg)
        out.append(np.dstack([cell, (fg * 255).astype(np.uint8)])[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
    return out


if __name__ == "__main__":
    for arg in sys.argv[2:]:
        k, p = arg.split("=", 1)
        if k.endswith("run"):  # "<kit>run=<sheet>" re-cuts only the two run poses
            run(sys.argv[1], int(k[:-3]), p, ["run_0", "run_1"])
        else:
            run(sys.argv[1], int(k), p)
