"""Cut the redrawn Bruno (stage 1 boss) sheet back into game frames.

usage: python3 -I tools/cut_boss1_sheet.py <godot/assets> <sheet.jpg>
The sheet follows bruno-sheet-template (4x2 cells of 340x320, frames at 2x).
Writes assets/boss1/<frame>.png and updates meta.json "boss1" anchor/base so each
frame stands where the old one did.
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
from cut_kit_sheets import cut, align

ORDER = ["stance", "walk", "run", "taunt", "hurt", "dive", "slide", "lie"]
CW, CH, COLS, TS = 340, 320, 4, 2

assets, path = sys.argv[1], sys.argv[2]
sheet = Image.open(path)
sx, sy = sheet.width / (COLS * CW), sheet.height / (2 * CH)
mp = f"{assets}/meta.json"
meta = json.load(open(mp))
m = meta["boss1"]
for i, k in enumerate(ORDER):
    new = cut(sheet, i, sx, sy, COLS, CW, CH, TS)
    orig = Image.open(f"art/boss1_orig/{k}.png")
    ox, oy = align(new, orig)
    new.save(f"{assets}/boss1/{k}.png")
    m["anchor"][k] = int(m["anchor"][k] - ox)
    m["base"][k] = int(m["base"][k] - oy)
json.dump(meta, open(mp, "w"))
print("boss1 ok")
