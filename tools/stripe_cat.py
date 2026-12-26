"""The ninja cat's pictures were painted for a red shirt with white sleeves; his shirt now has red and white stripes, black shorts
and black socks. stripe(picture, name) repaints one of them. Every patch is four corners (left top, right top, right bottom, left bottom);
only the cloth of the right colour inside it changes, and the stripes lean with its sides."""
import numpy as np
from PIL import Image, ImageDraw

# name -> (stripes over the shirt, shirt, sleeves, shorts, socks)
PATCH = {
    "title": (9, [(300, 520), (530, 475), (530, 765), (285, 765)], [[(275, 560), (392, 560), (392, 705), (275, 705)], [(505, 480), (590, 485), (582, 600), (522, 600)]],
              [(225, 750), (600, 640), (565, 822), (225, 905)], [[(540, 735), (672, 735), (650, 868), (540, 868)], [(300, 872), (362, 872), (362, 935), (300, 935)]]),
    "cutin": (9, [(440, 420), (885, 370), (900, 864), (530, 864)], [[(310, 440), (460, 440), (482, 705), (290, 705)], [(782, 385), (950, 385), (1012, 662), (800, 662)]], None, []),
    "e_1": (8, [(126, 160), (275, 160), (292, 338), (122, 338)], [[(75, 168), (138, 168), (136, 258), (72, 258)], [(262, 108), (352, 108), (348, 228), (268, 228)]],
            [(55, 312), (352, 312), (352, 436), (55, 436)], [[(45, 415), (362, 415), (362, 522), (45, 522)]]),
    "e_2": (8, [(108, 130), (292, 130), (300, 322), (84, 322)], [[(86, 122), (172, 122), (167, 218), (82, 218)], [(283, 128), (352, 128), (352, 232), (283, 232)]],
            [(94, 268), (322, 268), (322, 386), (94, 386)], [[(155, 328), (342, 328), (322, 422), (155, 422)]]),
    "e_3": (8, [(85, 103), (272, 103), (272, 202), (85, 202)], [], None, []),
    "e_4": (7, [(118, 158), (277, 158), (290, 338), (128, 338)], [[(82, 178), (148, 178), (146, 268), (78, 268)], [(255, 162), (302, 162), (302, 248), (262, 248)]],
            [(112, 312), (288, 312), (288, 428), (112, 428)], [[(108, 442), (248, 442), (248, 522), (108, 522)]]),
    "e_5": (6, [(5, 98), (152, 98), (140, 268), (5, 268)], [[(68, 112), (138, 112), (142, 196), (68, 196)]], [(12, 232), (104, 232), (110, 352), (12, 352)], [])}


def across(quad, h, w):
    """0 at the left side of the patch, 1 at the right, for every pixel; and which pixels are inside"""
    (x0, y0), (x1, y1), (x2, y2), (x3, y3) = quad
    a, b = [], []
    for (x, y), (u, v) in zip(quad, ((0, 0), (1, 0), (1, 1), (0, 1))):
        a += [[x, y, 1, 0, 0, 0, -u * x, -u * y], [0, 0, 0, x, y, 1, -v * x, -v * y]]
        b += [u, v]
    m = np.linalg.solve(np.array(a, float), np.array(b, float))
    yy, xx = np.mgrid[:h, :w]
    inside = Image.new("L", (w, h))
    ImageDraw.Draw(inside).polygon(quad, fill=255)
    return (m[0] * xx + m[1] * yy + m[2]) / (m[6] * xx + m[7] * yy + 1), np.asarray(inside) > 0


def stripe(im, name, dx=0, dy=0):
    if name not in PATCH:
        return im
    n, shirt, sleeves, shorts, socks = PATCH[name]
    q = np.array(im)
    c = q[..., :3].astype(float)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    lum, grey = c.max(2), np.ptp(c, 2)
    red = np.clip((r - np.maximum(g, b) * 2.1) / 30, 0, 1) * (r > 60)  # soft at the drawn lines
    white = np.clip((lum - 95) / 40, 0, 1) * np.clip((np.where(b > r, 75, 34) - grey) / 8, 0, 1)  # its shadows are bluish
    if q.shape[2] == 4:
        red, white = red * (q[..., 3] > 0), white * (q[..., 3] > 0)
    out = c.copy()

    def paint(m, col):
        out[:] = out * (1 - m[..., None]) + col * m[..., None]

    def patch(quad):
        return across([(x + dx, y + dy) for x, y in quad], *lum.shape)

    v = np.clip(112 + r * .57, 0, 248)
    as_white = np.dstack([v, v, np.clip(v + 5, 0, 252)])
    as_red = np.dstack([lum * .92, lum * .92 * .19, lum * .92 * .17])
    black = 16 + np.clip(lum - 90, 0, 165) * .30
    as_black = np.dstack([black, black, black * 1.12])
    u, inside = patch(shirt)
    on = np.clip((np.abs((u * n) % 2 - 1.5) * -2 + 1) * lum.shape[0] / 150 + .5, 0, 1)
    paint(red * inside * on, as_white)
    for s in sleeves:
        u, inside = patch(s)
        paint(white * inside * (np.floor(u * 4 + .5) % 2 == 0), as_red)
    if shorts:
        _, inside = patch(shorts)
        paint(white * inside, as_black)
    for s in socks:
        _, inside = patch(s)
        k = 14 + r[..., None] * .2
        paint(red * inside, np.concatenate([k, k, k * 1.12], 2))
    q[..., :3] = np.clip(out, 0, 255)
    return Image.fromarray(q)
