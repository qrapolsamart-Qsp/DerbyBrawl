"""Build one continuous 2160x540 background strip per stage for the Godot port.
Layout: zone A slice (520) | connector middle (300) | zone B slice (520) | connector (300) | zone C slice (520).
Connector art: godot/assets/transitions/S<s>-T<t>.png (Gemini fill of the S<s>-T<t>-template, any 16:9 size).
Without it, a placeholder (crossfade under a dark pillar) is used.
Usage: python3 -I tools/make_godot_strips.py godot/assets"""
import os, sys
from PIL import Image, ImageDraw, ImageFilter
root = sys.argv[1]
S = [['stage1_bg', 'stage1_tunnel', 'stage1_goal'], ['stage2_bg1', 'stage2_bg2', 'stage2_bg3'],
     ['stage3_bg1', 'stage3_bg2', 'stage3_bg3'], ['stage4_bg1', 'stage4_bg2', 'stage4_bg3']]
OFF = [[0, 0, 830], [0, 0, 600], [200, 400, 0], [0, 700, 0]]
ZW, MID, EDGE, H = 520, 300, 330, 540

def feather_mask(w, f):
    m = Image.new('L', (w, H), 255)
    d = ImageDraw.Draw(m)
    for i in range(f):
        v = int(255 * i / f)
        d.line([(i, 0), (i, H)], fill=v)
        d.line([(w - 1 - i, 0), (w - 1 - i, H)], fill=v)
    return m

def placeholder(a, b, oa, ob):
    # 300px middle: A continues, B arrives, crossfaded behind a dark pillar
    left = a.crop((oa + ZW, 0, oa + ZW + MID, H)) if oa + ZW + MID <= a.width else a.crop((oa + ZW - MID, 0, oa + ZW, H)).transpose(Image.FLIP_LEFT_RIGHT)
    right = b.crop((ob - MID, 0, ob, H)) if ob >= MID else b.crop((ob, 0, ob + MID, H)).transpose(Image.FLIP_LEFT_RIGHT)
    g = Image.linear_gradient('L').rotate(90, expand=True).transpose(Image.FLIP_LEFT_RIGHT).resize((MID, H))
    mid = Image.composite(right, left, g)
    sh = Image.new('L', (MID, H), 0)
    d = ImageDraw.Draw(sh)
    for x in range(MID):
        t = 1 - abs(x - MID / 2) / (MID / 2)
        d.line([(x, 0), (x, H)], fill=int(235 * min(1, t * 1.6)))
    return Image.composite(Image.new('RGB', (MID, H), (10, 12, 16)), mid, sh)

# Stages whose joins were drawn as whole scenes: list of (image, x0, x1) in source pixels.
# Each piece is scaled to 540 tall and butted together (cuts sit on pillars), with a short blend.
LAYOUTS = {
    1: [('art/transitions/s1_pitch_tunnel.jpg', 256, 2688), ('art/transitions/s1_tunnel_pitch.jpg', 0, 2442),
        ('godot/assets/stages/stage1_goal.jpg', 790, 1672)],
    2: [('art/transitions/s2_street.jpg', 420, 1860), ('art/transitions/s2_tunnel.jpg', 945, 2450),
        ('art/transitions/s2_gate2.jpg', 0, 1740), ('godot/assets/stages/stage2_bg3.jpg', 600, 1672)],
    3: [('art/transitions/s3_plaza_glass.jpg', 0, 2688), ('art/transitions/s3_plaza_hall.jpg', 0, 1800, 'flip'),
        ('godot/assets/stages/stage3_bg3.jpg', 0, 1000)],
    4: [('art/transitions/s4_street_door.jpg', 313, 2688), ('art/transitions/s4_dress_pitch.jpg', 0, 2688),
        ('godot/assets/stages/stage4_bg3.jpg', 0, 1000)],
}
BLEND = 24

def build_layout(segs):
    pieces = []
    pillars = []
    for seg in segs:
        if seg[0] == 'pillar':
            pillars.append(sum(p.width for p in pieces))
            continue
        f, x0, x1 = seg[:3]
        im = Image.open(os.path.join(root, '..', '..', f)).convert('RGB')
        if 'flip' in seg[3:]:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        sc = H / im.height
        if sc != 1:
            im = im.resize((round(im.width * sc), H), Image.LANCZOS)
            x0, x1 = round(x0 * sc), round(x1 * sc)
        pieces.append(im.crop((x0, 0, x1, H)))
    total = sum(p.width for p in pieces)
    strip = Image.new('RGB', (total, H))
    x = 0
    for i, pc in enumerate(pieces):
        if i == 0:
            strip.paste(pc, (0, 0))
        else:
            m = Image.new('L', (pc.width, H), 255)
            d = ImageDraw.Draw(m)
            for k in range(BLEND):
                d.line([(k, 0), (k, H)], fill=int(255 * (k + 1) / (BLEND + 1)))
            strip.paste(pc, (x - BLEND // 2, 0), m)
        x += pc.width
    for px in pillars:  # dark pillar over a seam that has no connector art yet
        band = Image.new('L', (160, H), 0)
        d = ImageDraw.Draw(band)
        for k in range(160):
            d.line([(k, 0), (k, H)], fill=int(235 * min(1, (1 - abs(k - 80) / 80) * 1.6)))
        strip.paste(Image.new('RGB', (160, H), (10, 12, 16)), (px - 80, 0), band)
    return strip

out = os.path.join(root, 'stages')
for s in range(4):
    if s + 1 in LAYOUTS:
        st = build_layout(LAYOUTS[s + 1])
        assert st.width >= 3 * ZW + 2 * MID, ('strip too short', s + 1, st.width)
        st = st.crop((0, 0, 3 * ZW + 2 * MID, H))
        st.save(os.path.join(out, f'strip{s+1}.jpg'), quality=92)
        print('layout stage', s + 1, st.size)
        continue
    ims = [Image.open(os.path.join(out, n + '.jpg')).convert('RGB') for n in S[s]]
    strip = Image.new('RGB', (3 * ZW + 2 * MID, H))
    for z in range(3):
        strip.paste(ims[z].crop((OFF[s][z], 0, OFF[s][z] + ZW, H)), (z * (ZW + MID), 0))
    for t in range(2):
        x0 = ZW + t * (ZW + MID)
        a, b, oa, ob = ims[t], ims[t + 1], OFF[s][t], OFF[s][t + 1]
        p = os.path.join(root, 'transitions', f'S{s+1}-T{t+1}.png')
        if not os.path.exists(p):
            p = p[:-4] + '.jpg'
        if os.path.exists(p):
            g = Image.open(p).convert('RGB').resize((2 * EDGE + MID, H), Image.LANCZOS)
            strip.paste(g, (x0 - EDGE, 0), feather_mask(g.width, 110))
            print('connector', p)
        else:
            strip.paste(placeholder(a, b, oa, ob), (x0, 0))
    strip.save(os.path.join(out, f'strip{s+1}.jpg'), quality=92)
print('ok')
