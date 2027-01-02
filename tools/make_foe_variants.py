"""Recolour the stage 2 and 3 grunts into the fans with a job of their own.

usage: python3 tools/make_foe_variants.py <godot/assets>
Writes foes/<new>/*.png and copies the source's anchors in meta.json.
Cloth is picked by colour (strong red; for stage 3 also plain white), skin and hair are left alone.
"""
import json, os, sys
import numpy as np
from PIL import Image

A = sys.argv[1]
# new look: (source, colour for the red cloth, colour for the white cloth or None)
LOOKS = {
    "g2b": ("g2", (244, 196, 48), None),            # sliding tackler: yellow away kit
    "g2c": ("g2", (38, 128, 84), None),             # cheer leader with the megaphone: green
    "g3b": ("g3", (246, 206, 60), (44, 58, 112)),   # goalkeeper who punches balls: yellow and navy
    "g3c": ("g3", (58, 62, 78), (96, 102, 120)),    # coach with the tactics board: dark tracksuit
}


def paint(v, mask, tone, base):
    t = np.clip(v.max(-1) / base, 0, 1.15)[..., None]
    v[mask] = np.clip(np.array(tone, float) * t, 0, 255)[mask]


meta = json.load(open(f"{A}/meta.json"))
for new, (src, red, white) in LOOKS.items():
    os.makedirs(f"{A}/foes/{new}", exist_ok=True)
    for name in meta["foes"][src]["base"]:
        a = np.asarray(Image.open(f"{A}/foes/{src}/{name}.png").convert("RGBA")).copy()
        v = a[..., :3].astype(float)
        r, g, b = v[..., 0], v[..., 1], v[..., 2]
        is_red = (r > 70) & (g < r * .36) & (b < r * .42)
        is_white = (v.min(-1) > 135) & (v.max(-1) - v.min(-1) < 34)
        shoes = np.zeros(is_white.shape, bool)
        if name not in ("lie", "dive"):
            shoes[int(a.shape[0] * .9):] = True  # white shoes stay white
        paint(v, is_red, red, 215.)
        if white:
            paint(v, is_white & ~shoes, white, 240.)
        a[..., :3] = v.astype(np.uint8)
        Image.fromarray(a, "RGBA").save(f"{A}/foes/{new}/{name}.png")
    meta["foes"][new] = meta["foes"][src]
json.dump(meta, open(f"{A}/meta.json", "w"))
