"""Cut the remote-control uncle (gtv) and his television (tv), with the presenter baked into its screen.

usage: python3 -I tools/cut_tv_uncle.py <godot/assets> <art dir>     (then make_foe_walk.py for his walk)
The presenter gets one picture per pose on the good screen (<pose>) and one behind cracked glass (<pose>_crack).
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy import ndimage
from cut_kit_sheets import bg_mask, despeckle

UNCLE = 116 / 417  # game pixels per sheet pixel
# name: (cell, middle of the pose on the sheet or None, lift)
POSES = {"stance": (0, 300, 0), "walk1": (1, 870, 0), "walk2": (2, 1443, 0), "atk": (3, 2063, 0), "hurt": (4, 292, 0), "dive": (5, None, 18),
         "getup": (6, 1450, 0), "lie": (7, None, 0), "raise": (8, 297, 0), "slam": (9, 906, 0), "call": (10, 1495, 0), "shock": (11, 2031, 0)}
TV = .137
SETS = ["on", "static", "off", "crack", "broken", "boom"]
TALK = ["calm", "talk", "point", "laugh", "cheer", "shock", "shame", "beg"]
BUST = .53  # presenter to television, sheet pixels


def cells(path, cols, rows, keep=300):
    a = np.asarray(Image.open(path).convert("RGB"))
    fg = ~bg_mask(a)
    lab, _ = ndimage.label(ndimage.binary_dilation(fg, iterations=3))
    ch, cw = a.shape[0] / rows, a.shape[1] / cols
    out = {}
    for l, sl in enumerate(ndimage.find_objects(lab), 1):
        m = fg[sl] & (lab[sl] == l)
        if m.sum() < keep: continue
        cy, cx = (sl[0].start + sl[0].stop) / 2, (sl[1].start + sl[1].stop) / 2
        full = out.setdefault(int(cy // ch) * cols + int(cx // cw), np.zeros(fg.shape, bool))
        full[sl] |= m
    return a, out


def shrink(im, f):
    q = np.asarray(im.convert("RGBa").resize((max(1, round(im.width * f)), max(1, round(im.height * f))), Image.LANCZOS).convert("RGBA")).copy()
    q[..., 3] = np.where(q[..., 3] > 110, 255, 0)
    return Image.fromarray(despeckle(q), "RGBA")


def pick(a, m):
    ys, xs = np.nonzero(m)
    y0, x0 = ys.min(), xs.min()
    return Image.fromarray(np.dstack([a, (m * 255).astype(np.uint8)])[y0:ys.max() + 1, x0:xs.max() + 1], "RGBA"), x0, y0


def main(assets, art):
    meta = json.load(open(f"{assets}/meta.json"))
    U = meta["foes"]["gtv"] = {"base": {}, "anchor": {}}
    T = meta["foes"]["tv"] = {"base": {}, "anchor": {}}
    for k in ("gtv", "tv"): os.makedirs(f"{assets}/foes/{k}", exist_ok=True)
    a, C = cells(f"{art}/foe_gtv_sheet.jpg", 4, 3)
    for n, (c, mid, lift) in POSES.items():
        im, x0, _ = pick(a, C[c])
        out = shrink(im, UNCLE)
        out.save(f"{assets}/foes/gtv/{n}.png")
        U["anchor"][n] = round((mid - x0) * UNCLE) if mid else out.width // 2
        U["base"][n] = out.height + lift

    a, C = cells(f"{art}/foe_tv_set.jpg", 3, 2, 40)
    sets, foot = {}, {}
    for i, n in enumerate(SETS):
        mid = a.shape[1] / 6 * (1 + 2 * (i % 3)) + 1  # the televisions stand in the middle of their cells
        sets[n] = pick(a, C[i]) + (mid,)
    def save(n, im, x0, mid):
        out = shrink(im, TV)
        out.save(f"{assets}/foes/tv/{n}.png")
        T["anchor"][n], T["base"][n] = round((mid - x0) * TV), out.height
    for n, (im, x0, y0, mid) in sets.items(): save(n, im, x0, mid)

    # the glass: the blue patch round the middle of the switched-on screen
    on, x0, y0, mid = sets["on"]
    q = np.asarray(on).astype(int)
    blue = (q[..., 2] > q[..., 0] + 22) & (q[..., 2] > 60) & (q[..., 3] > 0)
    lab, _ = ndimage.label(blue)
    glass = ndimage.binary_fill_holes(ndimage.binary_closing(lab == lab[int(on.height * .6), int(on.width * .42)], iterations=6))
    ys, xs = np.nonzero(glass)
    cx, bottom = (xs.min() + xs.max()) / 2, ys.max()
    ck = np.asarray(sets["crack"][0]).astype(int)
    dy = on.height - ck.shape[0]  # both stand on the same feet; the bent aerial makes one of them shorter
    print("screen", xs.min(), xs.max(), ys.min(), ys.max(), "crack", ck.shape, on.size)
    pa, P = cells(f"{art}/foe_tvp_sheet.jpg", 4, 2)
    for i, n in enumerate(TALK):
        man, _, _ = pick(pa, P[i])
        cols = np.nonzero(np.asarray(man)[-30, :, 3])[0]  # the waist gives the middle of the body
        man = man.convert("RGBa").resize((round(man.width * BUST), round(man.height * BUST)), Image.LANCZOS).convert("RGBA")
        lay = Image.new("RGBA", on.size)
        lay.paste(man, (round(cx - (cols[0] + cols[-1]) / 2 * BUST), bottom + 14 - man.height), man)
        l = np.asarray(lay)
        for tail, src, off in (("", q, 0), ("_crack", ck, dy)):
            base = src.copy()
            h = min(base.shape[0], on.height - off)
            w = min(base.shape[1], on.width)
            sub, g, m = base[:h, :w], glass[off:off + h, :w], l[off:off + h, :w]
            studio = np.array([64, 132, 178])  # brighter than the empty tube, so the dark jacket stands out
            show = np.where(m[..., 3:] > 128, m[..., :3], studio)
            if tail:
                shard = sub[..., :3].min(2) > 88
                show = np.where(shard[..., None], [225, 240, 250], show * .86)
            sub[..., :3] = np.where(g[..., None], show, sub[..., :3])
            save(n + tail, Image.fromarray(base.astype(np.uint8), "RGBA"), sets["crack" if tail else "on"][1], sets["crack" if tail else "on"][3])
    json.dump(meta, open(f"{assets}/meta.json", "w"))
    print(T["anchor"], T["base"])


if __name__ == "__main__":
    main(*sys.argv[1:3])
