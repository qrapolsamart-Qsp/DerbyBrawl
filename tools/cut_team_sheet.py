"""Cut a new team's sheet (4 columns x 3 rows, white background, facing left) into foe frames.

usage: python3 -I tools/cut_team_sheet.py <godot/assets> <art dir> [key ...]     (then make_foe_walk.py for the walks:
       g6=...=1.0=long=84303F g6b=...=1.0=slim b6=...=1.0, g9 b9 g10 b10 =1.0, g9b g10b =1.0=long, g8 =1.0, b8 =1.0=stone, g8b =1.0=skirt, gcel =1.0=slim=DFE2EA, g11 =1.0=wipe:322,190,376,273, b11 =1.0, g11b =1.0=long, gnews =1.0, gex =1.0=stone,
       g2d g2e =1.15=C83734=hip:-30, g2f =1.15=stone=C83734=hip:-30=bare:D83A36, g2g =1.15=long=838282=hip:-30)
SHEETS: frame names in reading order with the pose's own middle (px on the sheet: between the feet, or the torso
when a foot is off the ground; None = middle of the picture) and how far off the ground it is drawn.
Every pose of a sheet has the same scale: the stance becomes HEIGHT px tall.
"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy import ndimage
from cut_kit_sheets import bg_mask, despeckle

SHEETS = {
    "g7": (122, [("stance", 148), ("walk1", 435), ("walk2", 725), ("atk", 1025), ("hurt", 145), ("dive", None, 18), ("getup", 725), ("lie", None),
                 ("prep", 140), ("smash", 490)]),
    "g7b": (128, [("stance", 150), ("walk1", 432), ("walk2", 717), ("atk", 1025), ("hurt", 145), ("dive", None, 18), ("getup", 725), ("lie", None),
                  ("prep", 155), ("slide", None)]),
    "g5": (124, [("stance", 150), ("walk1", 435), ("walk2", 722), ("atk", 1030), ("hurt", 145), ("dive", None, 18), ("getup", 725), ("lie", None),
                 ("prep", 148), ("smash", 480)]),
    "g5b": (126, [("stance", 148), ("walk1", 435), ("walk2", 720), ("atk", 1030), ("hurt", 145), ("dive", None, 18), ("getup", 725), ("lie", None),
                  ("prep", 140), ("charge", 435)]),
    "b5": (158, [("stance", 148), ("walk", 435), ("walk2", 715), ("atk", 1025), ("taunt", 145), ("hurt", 425), ("dive", None, 14), ("lie", None),
                 ("lift", 160), ("stomp", 445), ("leap", 700, 26), ("rage", 1002)]),
    "b7": (144, [("stance", 148), ("walk", 435), ("walk2", 722), ("wind", 1025), ("taunt", 140), ("hurt", 440), ("dive", None, 14), ("lie", None),
                 ("prep", 140), ("atk", 450), ("swing", 755), ("rage", 1003)]),
    "g6": (128, [("stance", 148), ("walk1", 432), ("walk2", 718), ("atk", 1030), ("hurt", 145), ("dive", None, 18), ("getup", 735), ("lie", None),
                 ("hug", 150), ("charge", 435)]),
    "g6b": (132, [("stance", 148), ("walk1", 435), ("walk2", 715), ("atk", 1030), ("hurt", 145), ("dive", None, 18), ("getup", 735), ("lie", None),
                  ("throw", 205), ("bow", 458)]),
    "b6": (146, [("stance", 148), ("walk", 428), ("walk2", 712), ("atk", 1022), ("taunt", 155), ("hurt", 425), ("dive", None, 14), ("lie", None),
                 ("prep", 155), ("hip", 440, 22), ("sit", 700, 10), ("rage", 1005)]),
    "g9": (126, [("stance", 170), ("walk1", 507), ("walk2", 842), ("atk", 1205), ("hurt", 170), ("dive", None, 18), ("getup", 850), ("lie", None),
                 ("prep", 170, 10), ("kick", 505, 10)]),
    "g9b": (134, [("stance", 172), ("walk1", 507), ("walk2", 840), ("atk", 1200), ("hurt", 168), ("dive", None, 18), ("getup", 845), ("lie", None),
                  ("prep", 185), ("throw", 545)]),
    "b9": (152, [("stance", 168), ("walk", 505), ("walk2", 840), ("atk", 1195, 16), ("taunt", 172), ("hurt", 515), ("dive", None, 14), ("lie", None),
                 ("prep", 175), ("run", 490), ("skid", 805), ("rage", 1170)]),
    "g10": (126, [("stance", 172), ("walk1", 508), ("walk2", 840), ("atk", 1200), ("hurt", 168), ("dive", None, 18), ("getup", 855), ("lie", None),
                  ("prep", 168), ("throw", 540)]),
    "g10b": (128, [("stance", 172), ("walk1", 505), ("walk2", 838), ("atk", 1195), ("hurt", 168), ("dive", None, 18), ("getup", 862), ("lie", None),
                   ("prep", 165), ("smash", 555)]),
    "b10": (160, [("stance", 175), ("walk", 505), ("walk2", 842), ("atk", 1180), ("taunt", 168), ("hurt", None, 4), ("dive", None, 14), ("lie", None),
                  ("prep", 165), ("shout", 505), ("charge", 850, 26), ("rage", 1180)]),
    "g8": (126, [("stance", 172), ("walk1", 505), ("walk2", 838), ("atk", 1200), ("hurt", 165), ("dive", None, 18), ("getup", 835), ("lie", None),
                 ("prep", 170), ("kick", 500, 10)]),
    "g8b": (118, [("stance", 172), ("walk1", 507), ("walk2", 842), ("atk", 1195), ("hurt", 150), ("dive", None, 18), ("getup", 845), ("lie", None),
                  ("prep", 170), ("smash", 555)]),
    "b8": (146, [("stance", 174), ("walk", 505), ("walk2", 842), ("atk", 1205), ("taunt", 163), ("hurt", 492), ("dive", None, 14), ("lie", None),
                 ("shield", 163), ("charge", 505, 6), ("raise", 842), ("rage", 1172)]),
    "gcel": (126, [("stance", 148), ("walk1", 435), ("walk2", 717), ("atk", 1030), ("hurt", 145), ("dive", None, 18), ("getup", 715), ("lie", None),
                   ("selfie", 167), ("slap", 430), ("cry", 720), ("kiss", 1023)]),
    "gnews": (125, [("stance", 148), ("walk1", 433), ("walk2", 720), ("atk", 1030), ("hurt", 145), ("dive", None, 18), ("getup", 715), ("lie", None),
                    ("shout", 150), ("whip", 480), ("prep", 730), ("throw", 1078)]),
    "gex": (128, [("stance", 150), ("walk1", 430), ("walk2", 717), ("atk", 1026), ("hurt", 150), ("dive", None, 18), ("getup", 735), ("lie", None),
                  ("point", 170), ("slide", None), ("ache", 730), ("smash", 1010)]),
    # Liverpool's four extra men
    "g2d": (138, [("stance", 150), ("walk1", 432), ("walk2", 717), ("atk", 1026), ("hurt", 145), ("dive", None, 18), ("getup", 725), ("lie", None),
                  ("crouch", 155), ("run", 440), ("shot", 745), ("hush", 1016)]),
    "g2e": (122, [("stance", 150), ("walk1", 432), ("walk2", 717), ("atk", 1026), ("hurt", 145), ("dive", None, 18), ("getup", 725), ("lie", None),
                  ("spin", 145), ("heel", 440), ("dizzy", 740), ("sick", 1015)]),
    "g2f": (128, [("stance", 150), ("walk1", 432), ("walk2", 717), ("atk", 1026), ("hurt", 145), ("dive", None, 18), ("getup", 725), ("lie", None),
                  ("wind", 150), ("shot", 440), ("hop", 745), ("proud", 1015)]),
    "g2g": (124, [("stance", 150), ("walk1", 432), ("walk2", 717), ("atk", 1026), ("hurt", 145), ("dive", None, 18), ("getup", 725), ("lie", None),
                  ("tell", 140), ("whack", 470), ("throw", 760), ("wipe", 1012)]),
    # the VAR room
    "g11": (128, [("stance", 148), ("walk1", 434), ("walk2", 712), ("atk", 1030), ("hurt", 145), ("dive", None, 18), ("getup", 725), ("lie", None, -14),
                  ("prep", 148), ("smash", 475)]),
    "g11b": (125, [("stance", 150), ("walk1", 437), ("walk2", 718), ("atk", 1030), ("hurt", 145), ("dive", None, 18), ("getup", 725), ("lie", None),
                   ("prep", 146), ("smash", 392)]),
    "b11": (156, [("stance", 306), ("walk", 867), ("walk2", 1436), ("atk", 2050), ("taunt", 305), ("hurt", 850), ("dive", None, 14), ("lie", None),
                  ("prep", 279), ("throw", 975), ("blow", 1475), ("rage", 2010)]),
}
# loose bits that are left out: the tray, papers and cards in the air are drawn by the game, and so are the lines of a noise
ALONE = {("g6b", "throw"), ("gnews", "throw"), ("b11", "throw"), ("b11", "blow"), ("g11b", "hurt"), ("g11b", "prep")}
MIRROR = {("gcel", "slap"), ("gex", "hurt"), ("gex", "dive"), ("g11b", "smash")}  # drawn facing right


# paper shut in by an arm, a lasso or a pair of legs: white spots of at least so many px are cut out too
POCKET = {"g2d": 55, "g2e": 55, "g2f": 55, "g2g": 1500, "g11": 55, "g11b": 55, "b11": 600}


def pockets(a, least):
    lab, k = ndimage.label(a.min(-1) > 240)
    size = ndimage.sum(lab > 0, lab, range(1, k + 1))
    m = np.isin(lab, [i + 1 for i in range(k) if size[i] >= least])
    return ndimage.binary_dilation(m, iterations=3, mask=a.min(-1) > 150)


def blobs(a, n, alone=()):
    """the n poses in reading order, loose bits (a cap in the air) joined to the nearest one"""
    fg = ~bg_mask(a)
    lab, k = ndimage.label(ndimage.binary_dilation(fg, iterations=3))
    size = ndimage.sum(fg, lab, range(1, k + 1))
    big = [int(i) + 1 for i in np.argsort(size)[::-1][:n]]
    com = {l: ndimage.center_of_mass(lab == l) for l in range(1, k + 1) if size[l - 1] > 150}
    own = {l: [l] for l in big}
    for l, c in com.items():
        if l not in own:
            own[min(([b for b in big if com[b][0] > c[0]] or big), key=lambda b: (com[b][0] - c[0]) ** 2 + (com[b][1] - c[1]) ** 2)].append(l)  # it is over his head
    bottom = {l: np.nonzero(lab == l)[0].max() for l in big}
    big.sort(key=lambda l: bottom[l])  # four to a row
    big = [l for i in (0, 4, 8) for l in sorted(big[i:i + 4], key=lambda l: com[l][1])]
    return [np.isin(lab, [l] if n in alone else own[l]) & fg for n, l in enumerate(big)]


def main(assets, art, *only):
    meta = json.load(open(f"{assets}/meta.json"))
    for key, (height, names) in SHEETS.items():
        if only and key not in only:
            continue
        a = np.asarray(Image.open(f"{art}/foe_{key}_sheet.jpg").convert("RGB"))
        ms = blobs(a, len(names), [i for i, n in enumerate(names) if (key, n[0]) in ALONE])
        if key in POCKET:
            hole = pockets(a, POCKET[key])
            ms = [m & ~hole for m in ms]
        ys = np.nonzero(ms[0])[0]
        f = height / (ys.max() + 1 - ys.min())
        os.makedirs(f"{assets}/foes/{key}", exist_ok=True)
        M = {"base": {}, "anchor": {}}
        for m, (name, mid, *lift) in zip(ms, names):
            ys, xs = np.nonzero(m)
            im = Image.fromarray(np.dstack([a, (m * 255).astype(np.uint8)])[ys.min():ys.max() + 1, xs.min():xs.max() + 1], "RGBA")
            if (key, name) in MIRROR:
                im, mid = im.transpose(Image.FLIP_LEFT_RIGHT), mid and xs.min() + xs.max() - mid
            out = im.convert("RGBa").resize((max(1, round(im.width * f)), max(1, round(im.height * f))), Image.LANCZOS).convert("RGBA")
            q = np.asarray(out).copy()
            q[..., 3] = np.where(q[..., 3] > 110, 255, 0)
            Image.fromarray(despeckle(q), "RGBA").save(f"{assets}/foes/{key}/{name}.png")
            M["anchor"][name] = round((mid - xs.min()) * f) if mid else out.width // 2
            M["base"][name] = out.height + (lift[0] if lift else 0)
        meta["foes"][key] = M
        print(key, "scale", round(f, 3), M["base"])
    json.dump(meta, open(f"{assets}/meta.json", "w"))


main(*sys.argv[1:])
