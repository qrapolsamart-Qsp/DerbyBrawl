"""Cut the bold-style hero sheets into frames for the four playable kits.

usage: python3 tools/cut_hero_new.py <godot/assets> <art/hero> [kit ...]
art/hero/new_k4_<n>.jpg   sheets 1-5 in the striped kit (kit 4)
art/hero/new_k4_walk.jpg and new_c_walk.jpg: the walk cycle; on the colour-key one the near sock is yellow.
art/hero/new_c_<n>.jpg    the same sheets in colour-key clothes: green shirt, blue shorts, magenta socks.
                          They are recoloured here into kits 1 (red), 2 (sky blue) and 3 (blue).
Carry and pipe walks (cwalk_0-4, pwalk_0-4) are built from an upper body and the walk's legs, one step in playing order.
"""
import glob, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from cut_kit_sheets import bg_mask, despeckle

A, SRC = sys.argv[1], sys.argv[2]
GUARD_H = 124  # height of the fighting stance in the game
WALK_H = 652  # what a fighting stance would measure on the walk sheet
# sheet -> (columns, rows, height of a fighting stance on that sheet in px, frames; "" = not used)
SHEETS = {
    1: (4, 3, 468, ["c_guard", "gwk_2", "", "c_jab", "", "c_upper", "knee", "kick_ext", "hurt", "fall", "lie", "getup"]),
    2: (4, 2, 588, ["", "", "", "", "", "", "run_0", "run_1"]),
    3: (4, 3, 468, ["c_cross", "jump", "jumpkick", "land", "block", "release", "othrow", "lift", "g_hold", "g_knee", "g_throw", "caught"]),
    4: (4, 2, 586, ["p_ready", "p_wind", "p_swing", "p_smash", "p_stand", "hurt_hi", "hurt_back", "stomp"]),
    5: (4, 2, 604, ["super", "s_low", "s_spring", "s_rise", "win_0", "win_1", "win_2", "win"]),
    "walk": (3, 2, WALK_H, [f"walk6_{i}" for i in range(6)]),
}
COPY = {"br2": "c_guard", "gwk_1": "walk6_0", "gwk_pass": "walk6_2", "throw": "g_throw"}
SUPER = {1: ["super", "s_rise", "land"], 2: ["block", "g_throw", "kick_ext"], 3: ["win_2", "block", "release"], 4: ["s_low", "s_spring", "s_rise"]}
# held steady by the body instead of the feet
BODY = {"gwk_2", "knee", "kick_ext", "hurt", "hurt_hi", "hurt_back", "jump", "jumpkick", "g_knee", "stomp", "s_spring", "s_rise", "run_0", "run_1"} | {f"walk6_{i}" for i in range(6)}
RATIO = {"fall": .33, "lie": .35}  # lying across the frame
KITS = {  # shirt, shorts, socks
    1: ((226, 52, 40), (240, 238, 232), (62, 58, 58)),
    2: ((136, 194, 232), (38, 54, 104), (136, 194, 232)),
    3: ((48, 98, 216), (48, 98, 216), (240, 240, 244)),
}
# paper showing through between limbs, as points on the colour-key sheets (teeth are white too, so these are picked by eye)
GAPS = {"walk": [(2052, 1478)], 1: [(2015, 825), (169, 1353), (2055, 1500), (1565, 1599)], 3: [(2053, 372)],
        4: [(946, 199), (936, 250), (925, 231), (2361, 432), (443, 1009), (255, 1140)],
        5: [(390, 463), (1074, 468), (972, 973), (940, 988), (2263, 1126), (1107, 1128)]}


def gaps(n):
    a = np.asarray(Image.open(f"{SRC}/new_c_{n}.jpg").convert("RGB"))
    lab, k = nd.label(~bg_mask(a) & (a.min(2) > 244))
    out = np.zeros(lab.shape, bool)
    for x, y in GAPS.get(n, []):
        w = lab[y - 25:y + 26, x - 25:x + 26]
        out |= lab == np.bincount(w[w > 0]).argmax()
    return nd.binary_dilation(out, iterations=4)


def cut(path, cols, rows, hole):
    a = np.asarray(Image.open(path).convert("RGB"))
    fg = ~bg_mask(a) & ~(hole & (a.min(2) > 170))
    lab, n = nd.label(nd.binary_dilation(fg, iterations=5))
    size = nd.sum(fg, lab, range(1, n + 1))
    out = {}
    for l in np.nonzero(size > size.max() * .3)[0] + 1:
        m = (lab == l) & fg
        ys, xs = np.nonzero(m)
        s = np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        c = int((ys.min() + ys.max()) / 2 / (a.shape[0] / rows)) * cols + int((xs.min() + xs.max()) / 2 / (a.shape[1] / cols))
        assert c not in out, (path, c)
        out[c] = np.dstack([a, (m * 255).astype(np.uint8)])[s]
    assert len(out) == cols * rows, (path, sorted(out))
    return [out[i] for i in range(cols * rows)]


def parts(a):
    """soft masks 0..1 of the colour-key shirt, shorts and socks"""
    r, g, b = [a[..., i].astype(float) for i in range(3)]
    shirt = np.clip((g - np.maximum(r, b)) / 40, 0, 1)
    shorts = np.clip((b - np.maximum(r, g)) / 40, 0, 1) * (r < b * .55)
    socks = np.clip((np.minimum(r, b) - g) / 50, 0, 1) * (b > r * .38)
    return shirt, shorts, socks


def same_socks(a):
    """walk sheet: the near leg's yellow sock becomes magenta like the far one"""
    a = a.copy()
    v = a[..., :3].astype(float)
    r, g, b = v[..., 0], v[..., 1], v[..., 2]
    m = (g > r * .72) & (g < r * 1.08) & (b < r * .36) & (r > 90)
    # its shaded rim is a darker olive: take it too where it touches the sock
    m |= nd.binary_dilation(m, iterations=9) & (g > r * .68) & (g < r * 1.1) & (b < r * .6) & (r > 34)
    m[:int(a.shape[0] * .6)] = False
    a[m, 1] = 10
    a[m, 2] = (v[..., 0][m] * .6).astype(np.uint8)
    return a


def recolour(a, kit):
    o = a[..., :3].astype(float)
    for w, tone, ch, base in zip(parts(a), KITS[kit], (1, 2, 0), (205., 238., 232.)):
        t = np.clip(a[..., ch] / base, 0, 1.12)
        if min(tone) > 180:
            t = np.clip(t, 0, 1) ** .55  # white cloth: lighter folds
        o = o * (1 - w[..., None]) + np.array(tone)[None, None] * t[..., None] * w[..., None]
    return np.dstack([o.clip(0, 255).astype(np.uint8), a[..., 3]])


def shrink(a, f):
    im = Image.fromarray(a, "RGBA")
    im = im.convert("RGBa").resize((max(1, round(im.width * f)), max(1, round(im.height * f))), Image.LANCZOS).convert("RGBA")
    q = np.asarray(im).copy()
    q[..., 3] = np.where(q[..., 3] > 110, 255, 0)
    return despeckle(q)


def small(w, a, f):
    return np.asarray(Image.fromarray((w * (a[..., 3] > 0) * 255).astype(np.uint8)).resize((max(1, round(a.shape[1] * f)), max(1, round(a.shape[0] * f))), Image.BOX)) > 110


def centre(m):
    return float(np.nonzero(m)[1].mean())


def feet(a):
    xs = np.nonzero((a[-max(3, a.shape[0] // 10):, :, 3] > 0).any(0))[0]
    return (xs[0] + xs[-1] + 1) / 2


key, own = {}, {}
for n, (c, r, h, names) in SHEETS.items():
    hole = gaps(n)
    for d, tag in ((key, "c"), (own, "k4")):
        for name, a in zip(names, cut(f"{SRC}/new_{tag}_{n}.jpg", c, r, hole)):
            if name:
                d[name] = (same_socks(a) if n == "walk" and tag == "c" else a, GUARD_H / h)

# "caught" came with a white cushion under the arms: paint shirt over it, from the hem rows below
for d in (key, own):
    a, f = d["caught"]
    a = a.copy()
    H, W = a.shape[:2]
    lo, hi = int(H * .44), int(H * .535)
    v = a[..., :3].astype(int)
    pale = (v.min(2) > 165) & (v.max(2) - v.min(2) < 34)
    if d is key:
        box = np.zeros((H, W), bool)
        box[lo:hi, int(W * .36):int(W * .86)] = True
        l, k = nd.label(pale & box)
        s = nd.sum(l > 0, l, range(1, k + 1))
        patch = nd.binary_dilation(l == 1 + int(np.argmax(s)), iterations=6)
        PATCH = (patch, H, W)
        a[patch, :3] = (8, 196, 16)
    else:
        p = np.asarray(Image.fromarray(PATCH[0]).resize((W, H), Image.NEAREST))
        src = int(H * .555)
        yy, xx = np.nonzero(p)
        cols = np.nonzero((a[src, :, 3] > 0) & (v[src].min(1) < 235))[0]
        cols = cols[(cols > W * .3) & (cols < W * .8)]
        a[yy, xx, :3] = a[src, np.clip(xx, cols.min() + 8, cols.max() - 8), :3]
    d["caught"] = (a, f)

mask = {}
for name, (a, f) in key.items():
    mask[name] = [small(w, a, f) for w in parts(a)]


def frames(kit):
    """name -> (image, anchor x)"""
    out, mk = {}, {}
    for name, (a, f) in (own if kit == 4 else key).items():
        q = shrink(a if kit == 4 else recolour(a, kit), f)
        fit = lambda m: np.asarray(Image.fromarray(m).resize((q.shape[1], q.shape[0]), Image.NEAREST))
        sh, so, _ = mk[name] = [fit(m) for m in mask[name]]
        if name in RATIO:
            ax = q.shape[1] * RATIO[name]
        elif name in BODY:
            ax = centre(sh | so) + out["c_guard"][2]
        else:
            ax = feet(q)
        out[name] = [q, ax, feet(q) - centre(sh | so) if name == "c_guard" else 0]
    # one walk drawing grits his teeth, which flickers on every step: give it the calm mouth of the next one
    a, b = out["walk6_4"][0], out["walk6_5"][0]
    head = np.s_[4:25, 46:72]
    dy, dx = min(((y, x) for y in range(-3, 4) for x in range(-4, 5)), key=lambda q: np.abs(
        a[head].astype(int) - b[4 + q[0]:25 + q[0], 46 + q[1]:72 + q[1]].astype(int)).sum())
    a[26:37, 52:71] = b[26 + dy:37 + dy, 52 + dx:71 + dx]
    # upper bodies on walking legs: the same grip as when he stands, so nothing jumps when he sets off
    for new, top in (("cwalk", "lift"), ("pwalk", "p_ready")):
        U = out[top][0]
        us, uo, _ = mk[top]
        uy = int(np.nonzero(uo.sum(1) > 8)[0][0])
        ux = centre(uo[uy:uy + 12])
        for i, w in enumerate(("walk6_0", "walk6_1", "walk6_4", "walk6_5", "walk6_2")):
            L = out[w][0]
            lo = mk[w][1]
            ly = int(np.nonzero(lo.sum(1) > 8)[0][0])
            lx = centre(lo[ly:ly + 12])
            dx, dy = round(ux - lx), uy - ly
            P = 40
            C = np.zeros((U.shape[0] + 2 * P, U.shape[1] + 2 * P, 4), np.uint8)
            leg = L.copy()
            leg[:ly - 1] = 0
            # hands and scarf of the walk pose hang beside the shorts: keep only what is joined to the shorts
            lab, _ = nd.label(leg[..., 3] > 0)
            leg[lab != np.bincount(lab[lo & (lab > 0)]).argmax(), 3] = 0
            y0, x0 = P + dy, P + dx
            C[y0:y0 + L.shape[0], x0:x0 + L.shape[1]] = leg
            up = U.copy()
            cut_y = uy
            hem = np.nonzero(us[uy - 6:uy - 2].any(0))[0]
            up[uy - 2:uy, :hem[0] - 1] = 0 if new == "cwalk" else up[uy - 2:uy, :hem[0] - 1]
            up[uy - 2:uy, hem[-1] + 2:] = 0
            low = up[cut_y:]
            hand = np.zeros(low.shape[:2], bool)
            if new == "pwalk":  # the low end of the pipe, in front of the shorts
                yy, xx = np.mgrid[cut_y:U.shape[0], :U.shape[1]]
                off = ((xx - 23) * 35 + (yy - 73) * 57) / 66.9  # px from the pipe's axis, (23, 73) to (80, 38)
                hand = (np.abs(off) < 5) & (xx < 44)
            low[~hand] = 0
            m = up[..., 3] > 0
            C[P:P + U.shape[0], P:P + U.shape[1]][m] = up[m]
            lab, n = nd.label(C[..., 3] > 0, np.ones((3, 3)))
            size = np.bincount(lab.ravel())
            C[size[lab] < 40] = 0  # crumbs along the seam
            ys, xs = np.nonzero(C[..., 3])
            out[f"{new}_{i}"] = [C[ys.min():ys.max() + 1, xs.min():xs.max() + 1], P + out[top][1] - xs.min(), 0]
    for k, v in COPY.items():
        out[k] = out[v]
    out["cwalk1"], out["cwalk2"] = out["cwalk_0"], out["cwalk_1"]
    for i, v in enumerate(SUPER[kit]):
        out[f"sup_{i}"] = out[v]
    for k in ("p_stand", "s_low", "s_spring", "s_rise"):
        del out[k]
    return out


for kit in [int(k) for k in sys.argv[3:]] or (1, 2, 3, 4):
    d = f"{A}/kits/{kit}"
    old = json.load(open(f"{d}/meta.json"))
    F = frames(kit)
    print(kit, "missing:", sorted(set(old) - set(F)), "new:", sorted(set(F) - set(old)))
    for name, (q, ax, _) in F.items():
        Image.fromarray(q, "RGBA").save(f"{d}/{name}.png")
        old[name] = [round(ax), q.shape[0]]
    json.dump(old, open(f"{d}/meta.json", "w"))
