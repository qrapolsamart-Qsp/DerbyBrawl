"""Turn the Gemini kit key art (art/title/kit_<name>.jpg) into title screen images:
assets/title_art_k<n>.png (540x720, left/right edges faded like the main title art)
and assets/title_glow_k<n>.png (only the glowing effect pixels, for a soft flicker)."""
import sys
import numpy as np
from PIL import Image, ImageFilter

root = sys.argv[1] if len(sys.argv) > 1 else "."
KITS = {0: "yellow", 1: "red", 2: "skyblue", 3: "blue", 5: "blackgold"}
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
    if k == 5:  # golden lightning
        return np.clip((r - 210) / 30, 0, 1) * np.clip((g - 190) / 30, 0, 1) * np.clip((lum - 200) / 30, 0, 1)
    # sunburst rays
    return np.clip((r - 225) / 25, 0, 1) * np.clip((g - 170) / 40, 0, 1) * np.clip((b - 110) / 40, 0, 1)


for k, n in KITS.items():
    im = Image.open(f"{root}/art/title/kit_{n}.jpg").convert("RGB").resize((540, 720), Image.LANCZOS)
    a = np.array(im).astype(np.float32)
    alpha = np.repeat(fade[None, :], 720, axis=0) * 255
    Image.fromarray(np.dstack([a, alpha]).astype(np.uint8)).save(f"{root}/godot/assets/title_art_k{k}.png")
    m = glow_mask(k, a[..., 0], a[..., 1], a[..., 2])
    mi = np.array(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))) / 255.0
    m = np.maximum(m, mi) * (alpha / 255)
    out = np.dstack([a, m * 255]).astype(np.uint8)
    Image.fromarray(out).save(f"{root}/godot/assets/title_glow_k{k}.png")
    print(k, n, round(float(m.mean()), 3))
