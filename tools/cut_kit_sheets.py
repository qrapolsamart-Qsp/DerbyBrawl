"""Cut Gemini hero kit sheets (7x3 grid from hero-sheet-template) into game frames.

usage: python3 -I tools/cut_kit_sheets.py <godot/assets> <kit_no>=<sheet.jpg> ...
Writes assets/kits/<n>/<frame>.png plus assets/kits/<n>/meta.json {frame: [anchor, base]}.
Each frame is aligned to the original tum frame by matching silhouettes, so it sits
where the old sprite did.
"""
import json, sys
from collections import deque
import numpy as np
from PIL import Image

ORDER = ["c_guard", "br2", "gwk_1", "gwk_pass", "gwk_2", "c_jab", "c_cross", "c_upper", "knee",
         "kick_ext", "jump", "jumpkick", "super", "release", "hurt", "fall", "lie", "getup", "win",
         "block", "throw"]
CW, CH, TS = 270, 300, 2  # template cell size and template scale


def bg_mask(rgb):
    """True where background: near-white pixels connected to the cell border."""
    a = rgb.astype(np.int16)
    mn, mx = a.min(2), a.max(2)
    white = (mn > 222) & (mx - mn < 30)
    h, w = white.shape
    seen = np.zeros_like(white)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if white[y, x] and not seen[y, x]: seen[y, x] = 1; q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if white[y, x] and not seen[y, x]: seen[y, x] = 1; q.append((y, x))
    while q:
        y, x = q.popleft()
        for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
            if 0 <= yy < h and 0 <= xx < w and white[yy, xx] and not seen[yy, xx]:
                seen[yy, xx] = 1; q.append((yy, xx))
    return seen


def main_component(fg):
    """Keep blobs that are large (drop specks / neighbour-cell spill)."""
    from scipy import ndimage
    lab, n = ndimage.label(fg)
    if n == 0: return fg
    sizes = ndimage.sum(fg, lab, range(1, n + 1))
    keep = [i + 1 for i, s in enumerate(sizes) if s >= max(60, sizes.max() * 0.02)]
    return np.isin(lab, keep)


def cut_full(sheet, i, sx, sy):
    """Same cell at the sheet's own resolution (for the title-screen character art)."""
    c, r = i % 7, i // 7
    box = (int(c * CW * sx), int(r * CH * sy), int((c + 1) * CW * sx), int((r + 1) * CH * sy))
    cell = np.asarray(sheet.crop(box).convert("RGB"))
    fg = main_component(~bg_mask(cell))
    # peel the light anti-aliased halo left from the white background
    from scipy import ndimage
    for _ in range(3):
        edge = fg & ~ndimage.binary_erosion(fg)
        light = cell.astype(np.int16).min(2) > 150
        fg = fg & ~(edge & light)
    fg = ndimage.binary_erosion(fg) | (fg & (cell.astype(np.int16).max(2) < 120))
    ys, xs = np.nonzero(fg)
    rgba = np.dstack([cell, (fg * 255).astype(np.uint8)])[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    return Image.fromarray(rgba, "RGBA")


def cut(sheet, i, sx, sy, cols=7, cw=CW, ch=CH, ts=TS):
    c, r = i % cols, i // cols
    box = (int(c * cw * sx), int(r * ch * sy), int((c + 1) * cw * sx), int((r + 1) * ch * sy))
    cell = np.asarray(sheet.crop(box).convert("RGB"))
    fg = main_component(~bg_mask(cell))
    ys, xs = np.nonzero(fg)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    rgba = np.dstack([cell, (fg * 255).astype(np.uint8)])[y0:y1, x0:x1]
    im = Image.fromarray(rgba, "RGBA")
    f = 1.0 / (ts * sx)  # back to original sprite scale
    nw, nh = max(1, round(im.width * f)), max(1, round(im.height * f))
    # premultiply-free downscale: scale colour and alpha, then harden alpha
    # premultiplied resize so the white background can't bleed into edge colours
    out = im.convert("RGBa").resize((nw, nh), Image.LANCZOS).convert("RGBA")
    a = np.asarray(out).copy()
    a[..., 3] = np.where(a[..., 3] > 110, 255, 0)
    return Image.fromarray(despeckle(a), "RGBA")


def despeckle(a):
    """Gemini leaves white glints/gaps inside dark hair; they flicker between frames.
    A light pixel mostly surrounded by dark pixels takes the dark neighbours' colour."""
    a = a.copy()
    for _ in range(2):
        rgb = a[..., :3].astype(np.int16)
        lum = rgb.mean(2)
        sat = rgb.max(2) - rgb.min(2)
        dark = (lum < 110) & (a[..., 3] > 0)
        light = (lum > 130) & (sat < 60) & (a[..., 3] > 0)
        H, W = lum.shape
        pad = np.pad(dark, 1)
        cnt = sum(pad[1 + dy:1 + dy + H, 1 + dx:1 + dx + W].astype(int)
                  for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx)
        ys, xs = np.nonzero(light & (cnt >= 5))
        if len(ys) == 0: break
        for y, x in zip(ys, xs):
            ny0, ny1, nx0, nx1 = max(0, y - 1), min(H, y + 2), max(0, x - 1), min(W, x + 2)
            m = dark[ny0:ny1, nx0:nx1]
            a[y, x, :3] = rgb[ny0:ny1, nx0:nx1][m].mean(0).astype(np.uint8)
    # lone light pixels on the outline (left over from the white background) go transparent
    op = a[..., 3] > 0
    H, W = op.shape
    pad = np.pad(op, 1)
    n = sum(pad[1 + dy:1 + dy + H, 1 + dx:1 + dx + W].astype(int)
            for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx)
    rgb = a[..., :3].astype(np.int16)
    lightp = (rgb.mean(2) > 130) & (rgb.max(2) - rgb.min(2) < 60)
    a[op & lightp & (n <= 2), 3] = 0
    return a


def align(new, orig):
    """Offset (ox, oy) of new inside orig coords maximising silhouette overlap, feet near bottom."""
    om = np.asarray(orig)[..., 3] > 0
    nm = np.asarray(new)[..., 3] > 0
    oy0, oy1 = np.nonzero(om.any(1))[0][[0, -1]]
    ox0, ox1 = np.nonzero(om.any(0))[0][[0, -1]]
    by = oy1 + 1 - nm.shape[0]
    bx = (ox0 + ox1 + 1) // 2 - nm.shape[1] // 2
    best, bo = -1e9, (bx, by)
    H, W = om.shape
    pad = 60
    big = np.zeros((H + 2 * pad, W + 2 * pad), bool); big[pad:pad + H, pad:pad + W] = om
    for dy in range(-8, 9):
        for dx in range(-24, 25):
            x, y = bx + dx + pad, by + dy + pad
            if x < 0 or y < 0 or x + nm.shape[1] > big.shape[1] or y + nm.shape[0] > big.shape[0]: continue
            reg = big[y:y + nm.shape[0], x:x + nm.shape[1]]
            sc = (reg & nm).sum() * 2 - (reg ^ nm).sum() - abs(dy) * 20
            if sc > best: best, bo = sc, (bx + dx, by + dy)
    return bo


def run(assets, kit, path):
    sheet = Image.open(path)
    sx, sy = sheet.width / (7 * CW), sheet.height / (3 * CH)
    meta = json.load(open(f"{assets}/meta.json"))["tum"]
    out = {}
    import os
    os.makedirs(f"{assets}/kits/{kit}", exist_ok=True)
    for i, k in enumerate(ORDER):
        new = cut(sheet, i, sx, sy)
        orig = Image.open(f"{assets}/tum/{k}.png")
        ox, oy = align(new, orig)
        new.save(f"{assets}/kits/{kit}/{k}.png")
        out[k] = [int(meta["anchor"][k] - ox), int(meta["base"][k] - oy)]
    json.dump(out, open(f"{assets}/kits/{kit}/meta.json", "w"))
    cut_full(sheet, ORDER.index("c_guard"), sx, sy).save(f"{assets}/kits/{kit}/art.png")
    print(kit, path, "ok")


if __name__ == "__main__":
    assets = sys.argv[1]
    for a in sys.argv[2:]:
        n, p = a.split("=", 1)
        run(assets, int(n), p)
