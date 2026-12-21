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

out = os.path.join(root, 'stages')
for s in range(4):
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
