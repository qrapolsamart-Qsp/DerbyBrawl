"""Six walk frames (walk6_0-5) from one drawn stride, by turning its two whole legs about the hip.

usage: python3 -I tools/make_trouser_walk.py <godot/assets> <key> <sheet.jpg>
A leg goes: front drawing 0, 17, 32 degrees back (standing on it), then the rear drawing 0, 15, 32 degrees forward
(swinging). The two legs are half a cycle apart and the far one is darker, so left and right really change over.
The polygons below trace the stride on the sheet (px on the sheet).
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image, ImageDraw
from cut_kit_sheets import bg_mask, despeckle

RIGS = {"gst": dict(
    crop=(660, 60, 1080, 620), hip=(885, 385), px=455, height=124, col=(112, 110, 110), waist=374,
    front=[(845, 386), (866, 370), (920, 370), (922, 402), (912, 418), (890, 438), (873, 457), (871, 478), (853, 510), (843, 531), (836, 552), (750, 552), (750, 494), (796, 494), (828, 420)],
    rear=[(913, 414), (1000, 480), (1000, 550), (900, 550), (900, 502), (868, 463), (874, 455)],
    thigh=[(850, 380), (921, 380), (916, 424), (893, 445), (878, 460), (858, 428)],
    pelvis=[(809, 366), (921, 366), (921, 402), (885, 424), (830, 420)],
    bag=[(904, 330), (1020, 330), (1020, 395), (946, 422), (922, 420), (918, 400), (908, 372)])}
SKIN_Y = 392  # the hands end above here
INK = (18, 14, 18, 255)


def main(assets, key, sheet):
    r = RIGS[key]
    x0, y0, x1, y1 = r["crop"]
    a = np.asarray(Image.open(sheet).convert("RGB").crop(r["crop"]))
    src = Image.fromarray(np.dstack([a, (~bg_mask(a) * 255).astype(np.uint8)]), "RGBA")
    P = lambda name: [(x - x0, y - y0) for x, y in r[name]]
    hip = (r["hip"][0] - x0, r["hip"][1] - y0)

    def cut(name):
        m = Image.new("L", src.size, 0)
        ImageDraw.Draw(m).polygon(P(name), fill=255)
        out = Image.new("RGBA", src.size, (0, 0, 0, 0))
        out.paste(src, (0, 0), Image.fromarray(np.minimum(np.asarray(m), np.asarray(src)[..., 3])))
        return out

    front = cut("front")
    rear = Image.new("RGBA", src.size, (0, 0, 0, 0))
    rear.alpha_composite(cut("rear"))
    d = ImageDraw.Draw(rear)
    d.polygon(P("thigh"), fill=r["col"] + (255,))
    t = P("thigh")
    d.line([t[0], t[5], t[4]], fill=INK, width=4)
    d.line([t[1], t[2]], fill=INK, width=4)
    pelvis = Image.new("RGBA", src.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(pelvis)
    d.polygon(P("pelvis"), fill=tuple(int(c * .8) for c in r["col"]) + (255,))
    p = P("pelvis")
    d.line([p[0], p[4], p[3]], fill=INK, width=4)
    s = np.asarray(src).copy()
    yy, xx = np.mgrid[:s.shape[0], :s.shape[1]]
    hands = (yy + y0 < SKIN_Y) & ((xx + x0 < 790) | (xx + x0 > 950))
    s[..., 3] = np.where((yy + y0 < r["waist"]) | hands | (np.asarray(cut("bag"))[..., 3] > 0), s[..., 3], 0)
    body = Image.fromarray(s, "RGBA")

    def leg(i, shade):
        im = (front if i < 3 else rear).rotate([0, 17, 32, 0, -15, -32][i], Image.BICUBIC, center=hip)
        n = np.asarray(im).copy()
        n[..., :3] = (n[..., :3] * shade).astype(np.uint8)
        return Image.fromarray(n, "RGBA")

    meta = json.load(open(f"{assets}/meta.json"))
    M = meta["foes"][key]
    f = r["height"] / r["px"]
    for i in range(6):
        im = Image.new("RGBA", src.size, (0, 0, 0, 0))
        for layer in (leg((i + 3) % 6, .7), pelvis, leg(i, 1), body):
            im.alpha_composite(layer)
        out = im.convert("RGBa").resize((round(im.width * f), round(im.height * f)), Image.LANCZOS).convert("RGBA")
        q = np.asarray(out).copy()
        q[..., 3] = np.where(q[..., 3] > 110, 255, 0)
        q = despeckle(q)
        ys, xs = np.nonzero(q[..., 3])
        Image.fromarray(q[ys.min():ys.max() + 1, xs.min():xs.max() + 1], "RGBA").save(f"{assets}/foes/{key}/walk6_{i}.png")
        M["anchor"][f"walk6_{i}"] = int(round((hip[0] - 25) * f - xs.min()))
        M["base"][f"walk6_{i}"] = int(ys.max() + 1 - ys.min())
    json.dump(meta, open(f"{assets}/meta.json", "w"))


main(*sys.argv[1:4])
