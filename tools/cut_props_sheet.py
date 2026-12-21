"""Cut a Gemini props sheet (items in one row on white) into assets/props/<name>.png.

usage: python3 -I tools/cut_props_sheet.py <sheet.jpg> <assets/props> <scale> name1,name2,...
Items are found as the largest non-white blobs, left to right, and shrunk by 1/scale.
"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

sheet, outdir, scale, names = sys.argv[1], sys.argv[2], float(sys.argv[3]), sys.argv[4].split(",")
im = Image.open(sheet).convert("RGB")
a = np.array(im).astype(np.int16)
mn, mx = a.min(2), a.max(2)
fg = ~((mn > 228) & (mx - mn < 26))
fg = ndimage.binary_opening(fg, iterations=2)
fg = ndimage.binary_fill_holes(ndimage.binary_closing(fg, iterations=6))
lab, n = ndimage.label(fg)
sizes = ndimage.sum(fg, lab, range(1, n + 1))
keep = np.argsort(sizes)[::-1][:len(names)] + 1
boxes = sorted([(ndimage.find_objects((lab == k).astype(int))[0], k) for k in keep], key=lambda b: b[0][1].start)
for (sl, k), name in zip(boxes, names):
    ys, xs = sl
    crop = a[ys, xs].astype(np.uint8)
    m = (lab[ys, xs] == k)
    # the holes inside (tyre hole, gaps in the barrier, net) that are white stay see-through
    cmn, cmx = crop.min(2).astype(int), crop.max(2).astype(int)
    white = (cmn > 232) & (cmx - cmn < 20)
    m = m & ~white
    rgba = np.dstack([crop, (m * 255).astype(np.uint8)])
    img = Image.fromarray(rgba, "RGBA")
    w, h = max(1, round(img.width / scale)), max(1, round(img.height / scale))
    # premultiplied resize so edges don't pick up white
    pm = np.array(img).astype(np.float32)
    pm[..., :3] *= pm[..., 3:] / 255
    small = np.array(Image.fromarray(pm.astype(np.uint8)).resize((w, h), Image.LANCZOS)).astype(np.float32)
    al = small[..., 3:]
    small[..., :3] = np.where(al > 0, small[..., :3] * 255 / np.maximum(al, 1), 0)
    small[..., 3] = np.where(al[..., 0] < 40, 0, np.minimum(255, al[..., 0] * 1.2))
    Image.fromarray(np.clip(small, 0, 255).astype(np.uint8)).save(f"{outdir}/{name}.png")
    print(name, w, h)
