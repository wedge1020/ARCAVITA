#!/usr/bin/env python3
"""Preview of the isometric art (assets/iso.png + src/iso_atlas.lua), for iterating on make_iso.py.

    python3 tools/iso_preview.py OUT.png [BIOME 0..3 [ZOOM]]

Writes a sample town on that biome's floor blocks (drawn back to front like the game does) above a
contact sheet of every sprite of the biome's building set. Needs PIL."""
import os, random, re, sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
out = sys.argv[1]
bi = int(sys.argv[2]) if len(sys.argv) > 2 else 0
zoom = int(sys.argv[3]) if len(sys.argv) > 3 else 3
src = open(os.path.join(ROOT, 'src', 'iso_atlas.lua')).read()
names = dict((n, int(i)) for n, i in re.findall(r'^RI_(\w+) = (\d+)', src, re.M))
rects = [tuple(map(int, m)) for m in re.findall(r'^\s+(\d+), (\d+), (\d+), (\d+), (\d+), (\d+),', src, re.M)]
img = Image.open(os.path.join(ROOT, 'assets', 'iso.png')).convert('RGBA')
BIO = ['ABYSS', 'ORBIT', 'EMBER', 'CHASM']

def spr(n):
    x, y, w, h, hx, hy = rects[names[n]]
    return img.crop((x, y, x + w, y + h)), hx, hy

def put(canvas, n, x, y, ox, oy):
    im, hx, hy = spr(n)
    canvas.alpha_composite(im, ((x - y) * 16 + ox - hx, (x + y) * 8 + oy - hy))

N = 12
W, H = N * 32 + 64, N * 16 + 140
town = Image.new('RGBA', (W, H), (10, 24, 40, 255))
ox, oy = W // 2, 80
for by in range(3):
    for bx in range(3):
        im, hx, hy = spr('FBLK_%s_%d' % (BIO[bi], (bx + by) % 2))
        town.alpha_composite(im, ((bx - by) * 64 + ox - hx, (bx + by) * 32 + oy - hy))
pre = 'B%d_' % bi
kinds = ['HAB_1', 'HAB_2', 'HAB_3', 'WORK_1', 'WORK_2', 'WORK_3', 'MKT_1', 'MKT_2', 'MKT_3', 'POWER', 'AIR', 'CLINIC',
         'GUARD', 'REPAIR', 'PARK', 'TURRET', 'PYLON', 'RUBBLE', 'HAB_0', 'WORK_0', 'MKT_0']
rnd = random.Random(3)
corr = set([(i, 5) for i in range(N)] + [(5, i) for i in range(N)])
bl = {}
for y in range(N):
    for x in range(N):
        if (x, y) not in corr and rnd.random() < 0.55: bl[(x, y)] = rnd.choice(kinds)
bl[(5, 5)] = 'HUB'
def solid(x, y): return (x, y) in bl or (x, y) in corr
for y in range(N):
    for x in range(N):
        if (x, y) in corr and (x, y) != (5, 5):
            m = (1 if solid(x, y - 1) else 0) | (2 if solid(x + 1, y) else 0) | (4 if solid(x, y + 1) else 0) | (8 if solid(x - 1, y) else 0)
            put(town, pre + 'CORR_%d' % m, x, y, ox, oy)
        elif (x, y) in bl:
            put(town, pre + bl[(x, y)], x, y, ox, oy)
            if bl[(x, y)] == 'TURRET':
                im, hx, hy = spr('GUN')
                town.alpha_composite(im, ((x - y) * 16 + ox - hx, (x + y) * 8 + oy + 8 - 6 - hy))
cells = [(n[len(pre):], spr(n)[0]) for n in names if n.startswith(pre)]
cw = max(c[1].width for c in cells) + 6; ch = max(c[1].height for c in cells) + 6
cols = max(1, W // cw); rows = (len(cells) + cols - 1) // cols
sheet = Image.new('RGBA', (W, rows * ch), (40, 50, 70, 255))
for k, (n, im) in enumerate(cells):
    sheet.alpha_composite(im, ((k % cols) * cw + 3, (k // cols) * ch + ch - im.height - 3))
full = Image.new('RGBA', (W, H + sheet.height), (0, 0, 0, 255))
full.paste(town, (0, 0)); full.paste(sheet, (0, H))
full = full.resize((full.width * zoom, full.height * zoom), Image.NEAREST)
full.convert('RGB').save(out)
print(out, full.size)
