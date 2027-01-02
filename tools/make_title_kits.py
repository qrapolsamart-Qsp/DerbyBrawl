"""Turn the Gemini kit key art (art/title/*.jpg) into title screen images:
assets/title_art_k<n>.png (540x720, left/right edges faded like the main title art)
and assets/title_glow_k<n>.png (only the glowing effect pixels, for a soft flicker).
Kit 4 is the main title art: title_art.png and title_glow.png.
Kits with their own cut-in picture (OWN) come from art/form. usage: make_title_kits.py [root] [only this kit]
Also cuts art/title/new_cutin.jpg (2x2 panels) into the super move cut-ins, assets/cutin_k<n>.png."""
import sys
import numpy as np
import os
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from stripe_cat import stripe

root = sys.argv[1] if len(sys.argv) > 1 else "."
KITS = {0: "kit_yellow", 1: "new_red", 2: "new_skyblue", 3: "new_blue", 4: "new_salika", 5: "kit_blackgold"}
CUTIN = {4: (41, 41), 1: (1044, 41), 2: (41, 1044), 3: (1044, 1044)}  # top left corner of each panel
only = int(sys.argv[2]) if len(sys.argv) > 2 else None
# kit -> (title, cut-in, left edge of a 1051x864 window, rows of the title that may glow)
OWN = {6: ("cat_title", "cat_cutin", 30, 330), 7: ("bird_title", "bird_cutin", 0, 1152), 8: ("iron_title", "iron_cutin", 0, 640)}
ref = np.array(Image.open(f"{root}/godot/assets/title_art.png"))[:, :, 3].astype(np.float32)
fade = ref[360] / 255.0  # alpha across one row of the main title art


def glow_mask(k, r, g, b):
    lum = .3 * r + .59 * g + .11 * b
    if k == 1:  # lava, embers, demon eyes
        return np.clip((r - 200) / 40, 0, 1) * np.clip((g - 50) / 40, 0, 1) * np.clip((r - b - 120) / 40, 0, 1)
    if k == 2:  # water and wind swirl
        return np.clip((lum - 185) / 40, 0, 1) * np.clip((b - r + 5) / 20, 0, 1)
    if k == 3:  # icy lion and frost
        return np.clip((b - 190) / 40, 0, 1) * np.clip((b - r - 30) / 40, 0, 1) * np.clip((lum - 120) / 40, 0, 1)
    if k == 4:  # fire aura and lightning
        return np.clip((r - 215) / 30, 0, 1) * np.clip((g - 130) / 50, 0, 1) * np.clip((r - b - 60) / 50, 0, 1)
    if k == 6:  # claw marks and the eyes of the cat
        return np.clip((r - 200) / 40, 0, 1) * np.clip((r - b - 90) / 40, 0, 1)
    if k == 7:  # the bird of fire
        return np.clip((r - 215) / 30, 0, 1) * np.clip((g - 90) / 60, 0, 1) * np.clip((105 - b) / 30, 0, 1)
    if k == 8:  # the visor of the giant suit and the welding sparks
        return np.maximum(np.clip((b - 170) / 40, 0, 1) * np.clip((b - r - 40) / 40, 0, 1), np.clip((r - 225) / 20, 0, 1) * np.clip((g - 120) / 40, 0, 1) * np.clip((120 - b) / 30, 0, 1))
    if k == 5:  # golden lightning
        return np.clip((r - 210) / 30, 0, 1) * np.clip((g - 190) / 30, 0, 1) * np.clip((lum - 200) / 30, 0, 1)
    # sunburst rays
    return np.clip((r - 225) / 25, 0, 1) * np.clip((g - 170) / 40, 0, 1) * np.clip((b - 110) / 40, 0, 1)


for k, n in list(KITS.items()) + [(k, "../form/" + o[0]) for k, o in OWN.items()]:
    if only not in (None, k):
        continue
    tag = "" if k == 4 else f"_k{k}"
    im = stripe(Image.open(f"{root}/art/title/{n}.jpg").convert("RGB"), "title" if k == 6 else "").resize((540, 720), Image.LANCZOS)
    a = np.array(im).astype(np.float32)
    alpha = np.repeat(fade[None, :], 720, axis=0) * 255
    Image.fromarray(np.dstack([a, alpha]).astype(np.uint8)).save(f"{root}/godot/assets/title_art{tag}.png")
    m = glow_mask(k, a[..., 0], a[..., 1], a[..., 2])
    if k in OWN:
        m[round(OWN[k][3] * 720 / 1152):] = 0
    mi = np.array(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))) / 255.0
    m = np.maximum(m, mi) * (alpha / 255)
    out = np.dstack([a, m * 255]).astype(np.uint8)
    Image.fromarray(out).save(f"{root}/godot/assets/title_glow{tag}.png")
    print(k, n, round(float(m.mean()), 3))

sheet = Image.open(f"{root}/art/title/new_cutin.jpg").convert("RGB")
for k, (x, y) in CUTIN.items():
    if only not in (None, k):
        continue
    im = sheet.crop((x + 6, y + 6, x + 956, y + 786)).resize((600, 493), Image.LANCZOS)
    side = np.clip(np.minimum(np.arange(600), np.arange(600)[::-1]) / 90, 0, 1)  # soft left and right edges
    Image.fromarray(np.dstack([np.array(im), np.repeat((side * 255).astype(np.uint8)[None], 493, axis=0)])).save(f"{root}/godot/assets/cutin_k{k}.png")
for k, (_, n, x, _) in OWN.items():
    if only in (None, k):
        im = Image.open(f"{root}/art/form/{n}.jpg").convert("RGB")
        im = stripe(im, "cutin" if k == 6 else "")
        im = im.resize((round(im.width * 864 / im.height), 864), Image.LANCZOS)
        im = im.crop((x, 0, x + 1051, 864)).resize((600, 493), Image.LANCZOS)
        side = np.clip(np.minimum(np.arange(600), np.arange(600)[::-1]) / 90, 0, 1)
        Image.fromarray(np.dstack([np.array(im), np.repeat((side * 255).astype(np.uint8)[None], 493, axis=0)])).save(f"{root}/godot/assets/cutin_k{k}.png")
