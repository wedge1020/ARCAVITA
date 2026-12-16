#!/usr/bin/env python3
"""Arcavita asset generator: draws assets/atlas.png (1024x1024) with cairo and
writes src/atlas.lua (region ids + rectangles) so art and code stay in step.

    python3 tools/make_atlas.py            (run from the project folder)

Region ids are assigned in the order sprites are added below; src/atlas.lua
names each one R_<NAME>. Re-running is deterministic.
"""
import math, os, random, sys
import cairocffi as cairo

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W = H = 1024
T = 20                                    # map tile size in pixels

surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
cx = cairo.Context(surf)

def hexc(h, a=1.0):
    h = h.lstrip('#')
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)

def col(c, a=None):
    r, g, b, aa = hexc(c) if isinstance(c, str) else c
    cx.set_source_rgba(r, g, b, aa if a is None else a)

def rect(x, y, w, h, c, a=None):
    col(c, a); cx.rectangle(x, y, w, h); cx.fill()

def circ(x, y, r, c, a=None):
    col(c, a); cx.arc(x, y, r, 0, 2 * math.pi); cx.fill()

def ell(x, y, rx, ry, c, a=None):
    cx.save(); cx.translate(x, y); cx.scale(rx, ry)
    col(c, a); cx.arc(0, 0, 1, 0, 2 * math.pi); cx.fill(); cx.restore()

def poly(pts, c, a=None):
    col(c, a); cx.move_to(*pts[0])
    for p in pts[1:]: cx.line_to(*p)
    cx.close_path(); cx.fill()

def line(x1, y1, x2, y2, c, w=1.0, a=None):
    col(c, a); cx.set_line_width(w); cx.move_to(x1, y1); cx.line_to(x2, y2); cx.stroke()

def rrect(x, y, w, h, r, c, a=None):
    col(c, a)
    cx.new_sub_path()
    cx.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    cx.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    cx.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    cx.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
    cx.close_path(); cx.fill()

# ---------------------------------------------------------------- packing
regions = []          # (name, x, y, w, h, hx, hy)
shelf = {'x': 0, 'y': 0, 'h': 0, 'x0': 0, 'x1': W}

def alloc(w, h):
    if shelf['x'] + w > shelf['x1']:
        shelf['x'] = shelf['x0']; shelf['y'] += shelf['h'] + 1; shelf['h'] = 0
    x, y = shelf['x'], shelf['y']
    shelf['x'] += w + 1; shelf['h'] = max(shelf['h'], h)
    if y + h > H - 240: sys.exit('atlas full')             # (the fifth background is below)
    return x, y

def sprite(name, w, h, hx=0, hy=0, at=None):
    """Decorator: allocates a cell, translates the context, draws, records."""
    def deco(fn):
        x, y = at if at else alloc(w, h)
        cx.save(); cx.rectangle(x, y, w, h); cx.clip(); cx.translate(x, y)
        fn()
        cx.restore()
        regions.append((name, x, y, w, h, hx, hy))
        return fn
    return deco

def add(name, w, h, fn, hx=0, hy=0, at=None):
    sprite(name, w, h, hx, hy, at)(fn)

# ---------------------------------------------------------------- biomes
BIOMES = ['abyss', 'orbit', 'ember', 'chasm', 'wilds']
PAL = {
    'abyss': dict(bg0='#02101f', bg1='#06334f', far='#0b4a63', near='#05283a',
                  fl0='#1d4b57', fl1='#245c69', fl2='#16393f', seam='#0e2a30',
                  acc='#59e0d0', glow='#7fe9ff'),
    'orbit': dict(bg0='#05040e', bg1='#1a1238', far='#3b2a6e', near='#120c26',
                  fl0='#4a4f68', fl1='#596079', fl2='#383c52', seam='#2a2d3f',
                  acc='#9fb7ff', glow='#b48cff'),
    'ember': dict(bg0='#140504', bg1='#4a120a', far='#6b1d0c', near='#260806',
                  fl0='#4b3a36', fl1='#5a4741', fl2='#3a2c29', seam='#ff7a2a',
                  acc='#ffb040', glow='#ff8a3a'),
    'chasm': dict(bg0='#04030a', bg1='#16102a', far='#2a2440', near='#0c0a16',
                  fl0='#3a3746', fl1='#474458', fl2='#2a2834', seam='#14121c',
                  acc='#5ae8c8', glow='#8a5af0'),
    'wilds': dict(bg0='#0c2a3a', bg1='#7fc4d8', far='#3f7a6a', near='#173a24',
                  fl0='#7a7560', fl1='#8c8770', fl2='#645f4c', seam='#46562e',
                  acc='#9be86a', glow='#ffe27a'),
}
BGW, BGH = 368, 240

def bg_abyss():
    p = PAL['abyss']
    g = cairo.LinearGradient(0, 0, 0, BGH)
    g.add_color_stop_rgba(0, *hexc('#0a5a7a')); g.add_color_stop_rgba(0.45, *hexc(p['bg1']))
    g.add_color_stop_rgba(1, *hexc(p['bg0']))
    cx.set_source(g); cx.paint()
    rnd = random.Random(11)
    for i in range(9):                                   # light rays
        x = rnd.uniform(0, BGW); w = rnd.uniform(10, 26)
        poly([(x, 0), (x + w, 0), (x + w * 3 + 40, BGH * 0.8), (x + 30, BGH * 0.8)], '#9fe8ff', 0.05)
    for layer, (c, base, amp) in enumerate([(p['far'], 165, 18), (p['near'], 200, 14)]):
        col(c); cx.move_to(0, BGH)
        for xx in range(0, BGW + 8, 8):
            cx.line_to(xx, base + amp * math.sin(xx * 0.031 + layer * 2) + 6 * math.sin(xx * 0.11))
        cx.line_to(BGW, BGH); cx.close_path(); cx.fill()
    for i in range(26):                                  # kelp silhouettes
        x = rnd.uniform(0, BGW); hgt = rnd.uniform(25, 70); base = rnd.uniform(195, 235)
        col('#06303f' if i % 2 else '#0a4350'); cx.set_line_width(rnd.uniform(1.5, 3))
        cx.move_to(x, base)
        for k in range(1, 9):
            cx.line_to(x + 4 * math.sin(k * 0.9 + i), base - hgt * k / 8)
        cx.stroke()
    for i in range(60):
        circ(rnd.uniform(0, BGW), rnd.uniform(0, BGH * 0.8), rnd.uniform(0.5, 1.4), '#bff4ff', rnd.uniform(0.15, 0.5))

def bg_orbit():
    g = cairo.LinearGradient(0, 0, BGW, BGH)
    g.add_color_stop_rgba(0, *hexc('#06050f')); g.add_color_stop_rgba(1, *hexc('#120b2a'))
    cx.set_source(g); cx.paint()
    rnd = random.Random(5)
    for i in range(7):                                   # nebula puffs
        rg = cairo.RadialGradient(0, 0, 0, 0, 0, 1)
        c = hexc(['#6a2fb0', '#2a4fb0', '#b02f7a'][i % 3])
        rg.add_color_stop_rgba(0, c[0], c[1], c[2], 0.22); rg.add_color_stop_rgba(1, c[0], c[1], c[2], 0)
        cx.save(); cx.translate(rnd.uniform(0, BGW), rnd.uniform(0, BGH * 0.7)); cx.scale(rnd.uniform(60, 120), rnd.uniform(30, 60))
        cx.set_source(rg); cx.paint(); cx.restore()
    for i in range(260):
        a = rnd.uniform(0.3, 1.0); s = rnd.choice([0.5, 0.5, 0.5, 0.8, 1.1])
        circ(rnd.uniform(0, BGW), rnd.uniform(0, BGH), s, rnd.choice(['#ffffff', '#cfd8ff', '#ffe6c8']), a)
    rg = cairo.RadialGradient(BGW * 0.75, BGH * 1.9, BGH * 1.05, BGW * 0.75, BGH * 1.9, BGH * 1.25)
    rg.add_color_stop_rgba(0, *hexc('#3f7bd6', 0.9)); rg.add_color_stop_rgba(1, *hexc('#3f7bd6', 0.0))
    cx.set_source(rg); cx.paint()
    rg = cairo.RadialGradient(BGW * 0.6, BGH * 1.5, 10, BGW * 0.75, BGH * 1.9, BGH * 1.1)
    rg.add_color_stop_rgba(0, *hexc('#2c6bb8')); rg.add_color_stop_rgba(0.85, *hexc('#16306a'))
    rg.add_color_stop_rgba(1, *hexc('#0b1638'))
    cx.set_source(rg); cx.arc(BGW * 0.75, BGH * 1.9, BGH * 1.1, 0, 2 * math.pi); cx.fill()
    for i in range(12):                                  # asteroids
        x = rnd.uniform(0, BGW); y = rnd.uniform(10, BGH * 0.7); r = rnd.uniform(1.5, 5)
        circ(x, y, r, '#4a4458'); circ(x - r * 0.3, y - r * 0.3, r * 0.5, '#6a6478')

def bg_ember():
    g = cairo.LinearGradient(0, 0, 0, BGH)
    g.add_color_stop_rgba(0, *hexc('#1a0605')); g.add_color_stop_rgba(0.6, *hexc('#5a160a'))
    g.add_color_stop_rgba(1, *hexc('#8a2a0c'))
    cx.set_source(g); cx.paint()
    rnd = random.Random(3)
    for i in range(40):
        circ(rnd.uniform(0, BGW), rnd.uniform(0, BGH * 0.5), rnd.uniform(0.4, 1.0), '#ffb27a', rnd.uniform(0.1, 0.4))
    for (vx, vh, c) in [(90, 120, '#3a0d07'), (270, 150, '#2c0a06')]:   # volcanoes
        poly([(vx - 120, BGH), (vx - 14, BGH - vh), (vx + 14, BGH - vh), (vx + 120, BGH)], c)
        rg = cairo.RadialGradient(vx, BGH - vh, 0, vx, BGH - vh, 40)
        rg.add_color_stop_rgba(0, *hexc('#ffb040', 0.7)); rg.add_color_stop_rgba(1, *hexc('#ff5020', 0))
        cx.set_source(rg); cx.paint()
        line(vx, BGH - vh + 2, vx - 25, BGH - 20, '#ff6a1a', 2, 0.7)
    col('#1c0604'); cx.move_to(0, BGH)
    for xx in range(0, BGW + 8, 8):
        cx.line_to(xx, 205 + 10 * math.sin(xx * 0.05) + 4 * math.sin(xx * 0.17))
    cx.line_to(BGW, BGH); cx.close_path(); cx.fill()
    for i in range(5):
        x = rnd.uniform(0, BGW)
        line(x, 214, x + rnd.uniform(-30, 30), BGH, '#ff5a14', 1.2, 0.6)
    for i in range(5):                                   # ash plumes
        ell(rnd.uniform(0, BGW), rnd.uniform(20, 80), rnd.uniform(30, 60), rnd.uniform(8, 14), '#2a0c08', 0.5)

def bg_chasm():
    g = cairo.LinearGradient(0, 0, 0, BGH)
    g.add_color_stop_rgba(0, *hexc('#0b0818')); g.add_color_stop_rgba(0.55, *hexc('#1a1230'))
    g.add_color_stop_rgba(1, *hexc('#06050e'))
    cx.set_source(g); cx.paint()
    rnd = random.Random(21)
    # a faint shaft of light far above, then the far canyon walls
    poly([(BGW * 0.55, 0), (BGW * 0.70, 0), (BGW * 0.85, BGH * 0.7), (BGW * 0.45, BGH * 0.7)], '#8fe8ff', 0.05)
    for (c, base, amp, seed) in [('#2c2548', 120, 40, 0), ('#1d1636', 165, 30, 2)]:
        col(c); cx.move_to(0, 0)
        for xx in range(0, BGW + 8, 8):          # stalactites hang from the top
            cx.line_to(xx, 18 + 46 * abs(math.sin(xx * 0.045 + seed)) ** 1.5 * (0.5 + 0.5 * math.sin(xx * 0.13 + seed)) + (base - 120) * 0.1)
        cx.line_to(BGW, 0); cx.close_path(); cx.fill()
    for (c, base, amp, seed) in [('#2a2244', 150, 30, 1), ('#150f26', 188, 22, 3)]:
        col(c); cx.move_to(0, BGH)                # canyon floor ridges
        for xx in range(0, BGW + 8, 8):
            cx.line_to(xx, base + amp * math.sin(xx * 0.035 + seed) + 8 * math.sin(xx * 0.14 + seed * 2))
        cx.line_to(BGW, BGH); cx.close_path(); cx.fill()
    # glowing crystals and fungi on the ridges
    for i in range(34):
        x = rnd.uniform(0, BGW); y = rnd.uniform(170, 232)
        c = rnd.choice(['#5ae8c8', '#8a5af0', '#5ae8c8', '#c07aff'])
        h = rnd.uniform(5, 16)
        rg = cairo.RadialGradient(x, y - h * 0.5, 0, x, y - h * 0.5, h * 1.8)
        cc = hexc(c); rg.add_color_stop_rgba(0, cc[0], cc[1], cc[2], 0.35); rg.add_color_stop_rgba(1, cc[0], cc[1], cc[2], 0)
        cx.set_source(rg); cx.rectangle(x - h * 2, y - h * 2.5, h * 4, h * 3); cx.fill()
        poly([(x - 2.2, y), (x - 0.6, y - h), (x + 1.4, y - h * 0.8), (x + 2.4, y)], c, 0.9)
        poly([(x + 2.4, y), (x + 1.4, y - h * 0.8), (x + 4.2, y - h * 0.45), (x + 5, y)], c, 0.6)
    for i in range(10):                              # hanging glow-worms
        x = rnd.uniform(0, BGW); l = rnd.uniform(14, 50)
        line(x, 0, x, l, '#5ae8c8', 0.6, 0.35); circ(x, l, 1.2, '#b8fff0', 0.8)
    for i in range(45):
        circ(rnd.uniform(0, BGW), rnd.uniform(0, BGH), rnd.uniform(0.4, 1.1), rnd.choice(['#8afff0', '#c8a0ff']), rnd.uniform(0.2, 0.6))

def bg_wilds():
    # a morning under two moons: far ranges in the haze, hills, a river, and things that grow too tall
    g = cairo.LinearGradient(0, 0, 0, BGH)
    g.add_color_stop_rgba(0, *hexc('#12405e')); g.add_color_stop_rgba(0.42, *hexc('#3f8ea0'))
    g.add_color_stop_rgba(0.68, *hexc('#c8dca0')); g.add_color_stop_rgba(1, *hexc('#27552e'))
    cx.set_source(g); cx.paint()
    rnd = random.Random(31)
    rg = cairo.RadialGradient(250, 150, 4, 250, 150, 130)                  # the low sun's haze
    rg.add_color_stop_rgba(0, *hexc('#fff6c0', 0.75)); rg.add_color_stop_rgba(1, *hexc('#fff6c0', 0)); cx.set_source(rg); cx.paint()
    for (x, y, r, c, d) in [(76, 46, 25, '#d8ecec', '#a8ccd4'), (128, 28, 9, '#f0e4c8', '#cdbf9c')]:
        circ(x, y, r, c, 0.75)
        for (dx, dy, f) in [(-0.3, -0.2, 0.22), (0.35, 0.1, 0.28), (-0.05, 0.45, 0.18)]: circ(x + dx * r, y + dy * r, r * f, d, 0.6)
    for i in range(9):                                                      # thin clouds
        ell(rnd.uniform(0, BGW), rnd.uniform(26, 108), rnd.uniform(24, 60), rnd.uniform(2, 5), '#f4fbff', rnd.uniform(0.12, 0.28))
    for (c, base, amp, fr, seed) in [('#6ba39a', 138, 17, 0.030, 0.4), ('#4a8676', 156, 13, 0.041, 2.0), ('#3a7350', 174, 10, 0.027, 4.1)]:
        col(c); cx.move_to(0, BGH)
        for xx in range(0, BGW + 6, 6):
            cx.line_to(xx, base - amp * math.sin(xx * fr + seed) - amp * 0.4 * math.sin(xx * fr * 2.7 + seed * 2))
        cx.line_to(BGW, BGH); cx.close_path(); cx.fill()
    cx.move_to(206, 180); cx.curve_to(150, 194, 262, 204, 168, 222); cx.line_to(110, BGH); cx.line_to(216, BGH)
    cx.curve_to(236, 220, 300, 200, 214, 180); cx.close_path(); col('#8fd8e0', 0.85); cx.fill()      # a river
    def cap(x, y, h, r, c, s):                                              # a giant mushroom
        poly([(x - r * 0.13, y), (x - r * 0.09, y - h), (x + r * 0.09, y - h), (x + r * 0.15, y)], s)
        col(shade_(c, 0.62)); cx.save(); cx.translate(x, y - h); cx.scale(r, r * 0.22); cx.arc(0, 0, 1, 0, 2 * math.pi); cx.restore(); cx.fill()
        col(c); cx.save(); cx.translate(x, y - h); cx.scale(r, r * 0.62); cx.arc(0, 0, 1, math.pi, 2 * math.pi); cx.restore(); cx.fill()
        for k in range(4): ell(x + (k - 1.5) * r * 0.42, y - h - r * (0.26 + 0.14 * (k % 2)), r * 0.10, r * 0.06, '#fff0d8', 0.85)
    for (x, y, h, r, c) in [(30, 200, 46, 22, '#a8566a'), (58, 206, 27, 13, '#b86a58'), (318, 196, 58, 27, '#8e4f80'), (346, 204, 34, 15, '#a8566a')]:
        cap(x, y, h, r, c, '#c8bfa0')
    for i in range(46):                                                     # the edge of the jungle
        x = rnd.uniform(0, BGW); r = rnd.uniform(7, 17); y = 212 + rnd.uniform(-5, 12)
        if 140 < x < 250: continue
        circ(x, y, r, rnd.choice(['#1f4f2c', '#28603a', '#1a4426'])); circ(x - r * 0.3, y - r * 0.35, r * 0.5, '#3f8448', 0.7)
    for i in range(16):                                                     # vines that coil in front, with thorns
        x = rnd.uniform(0, BGW)
        if 130 < x < 260: continue
        h = rnd.uniform(26, 58); col(rnd.choice(['#12341c', '#173f22'])); cx.set_line_width(rnd.uniform(2, 3.6)); cx.move_to(x, BGH)
        bend = rnd.choice([-1, 1]) * rnd.uniform(8, 18)
        cx.curve_to(x - bend, BGH - h * 0.5, x + bend, BGH - h * 0.8, x + bend * 0.9, BGH - h); cx.curve_to(x + bend * 0.9, BGH - h - 9, x + bend * 0.1, BGH - h - 9, x + bend * 0.3, BGH - h + 1)
        cx.stroke()
        circ(x + bend * 0.3, BGH - h + 1, 2.1, '#d85a7a')
    for i in range(55):                                                     # pollen
        circ(rnd.uniform(0, BGW), rnd.uniform(60, BGH), rnd.uniform(0.5, 1.3), '#fbffc0', rnd.uniform(0.25, 0.7))

def shade_(c, f):
    r, g, b, a = hexc(c); return (r * f, g * f, b * f, 1.0)

# (four of them fill the texture's left edge; the fifth is in the lower right corner, under everything else)
BG5 = (W - BGW, H - BGH)
for i, fn in enumerate([bg_abyss, bg_orbit, bg_ember, bg_chasm, bg_wilds]):
    add('BG_' + BIOMES[i].upper(), BGW, BGH, fn, at=(0, i * BGH) if i < 4 else BG5)

# The rest goes to the right of the backgrounds.
shelf.update(x=BGW + 1, y=0, h=0, x0=BGW + 1)

# ---------------------------------------------------------------- tiles
def floor_tile(b, v):
    p = PAL[b]
    def f():
        rect(0, 0, T, T, p['seam'])
        rect(0.5, 0.5, T - 1, T - 1, p['fl0'])
        if b == 'abyss':
            rect(2, 2, T - 4, T - 4, p['fl1'])
            for (x, y) in [(3, 3), (T - 4, 3), (3, T - 4), (T - 4, T - 4)]:
                circ(x + 0.5, y + 0.5, 0.9, p['fl2'])
            if v:
                for k in range(5, T - 4, 3): line(5, k + 0.5, T - 5, k + 0.5, p['fl2'], 1)
        elif b == 'orbit':
            poly([(T/2, 2), (T - 3, 6), (T - 3, T - 6), (T/2, T - 2), (3, T - 6), (3, 6)], p['fl1'])
            if v: poly([(T/2, 6), (T - 7, 8), (T - 7, T - 8), (T/2, T - 6), (7, T - 8), (7, 8)], p['fl2'])
        elif b == 'chasm':
            poly([(2, 3), (T - 4, 2), (T - 2, T - 5), (T - 5, T - 2), (3, T - 3)], p['fl1'])
            line(3, 4, 8, 3, '#ffffff', 1, 0.10)
            line(5, T - 4, T - 6, T - 3, p['fl2'], 1.2)
            if v:
                line(5, 8, 10, 11, '#8a5af0', 1, 0.55); line(10, 11, 9, 16, '#8a5af0', 1, 0.45)
                circ(14.5, 5.5, 1.1, '#5ae8c8', 0.9); circ(14.5, 5.5, 2.4, '#5ae8c8', 0.2)
            else:
                circ(6, 14, 0.8, '#5ae8c8', 0.55)
        elif b == 'wilds':                               # flagstones with moss in the joints
            for (x, y, w, h) in ([(1, 1, 10.5, 8), (12.5, 1, 6.5, 8), (1, 10, 6.5, 9), (8.5, 10, 10.5, 9)] if not v else
                                 [(1, 1, 6.5, 10), (8.5, 1, 10.5, 7), (1, 12, 9, 7), (11, 9, 8, 10)]):
                rrect(x, y, w, h, 1.5, p['fl1']); line(x + 1.5, y + 0.8, x + w - 1.5, y + 0.8, '#ffffff', 0.8, 0.14)
            if v:
                for (x, y, r) in [(9.5, 10, 2.0), (4, 11.5, 1.2), (12, 8.2, 1.2)]: circ(x, y, r, '#5f9a3c', 0.85)
                circ(9.2, 9.6, 0.7, '#f0f0a0')
        else:
            rect(1.5, 1.5, T - 3, T - 3, p['fl1'])
            if v:
                line(4, 6, 10, 9, '#ff7a2a', 1, 0.45); line(10, 9, 15, 15, '#ff7a2a', 1, 0.35)
        rect(0, 0, T, 1, '#ffffff', 0.06); rect(0, 0, 1, T, '#ffffff', 0.06)
    return f

for b in BIOMES:
    for v in range(2):
        add('FLOOR_%s_%d' % (b.upper(), v), T, T, floor_tile(b, v))

def edge_tile():
    rg = cairo.RadialGradient(T / 2, T / 2, 0, T / 2, T / 2, T * 0.75)
    rg.add_color_stop_rgba(0, 1, 1, 1, 0.35); rg.add_color_stop_rgba(1, 1, 1, 1, 0.0)
    cx.set_source(rg); cx.paint()
add('EDGE', T, T, edge_tile)
add('SOLID', T, T, lambda: rect(0, 0, T, T, '#ffffff'))
add('PIX', 4, 4, lambda: rect(0, 0, 4, 4, '#ffffff'))

def floor_block(b, v):
    def f():
        rnd = random.Random(100 + v * 7 + BIOMES.index(b))
        for ty in range(4):
            for tx in range(4):
                vv = 1 if rnd.random() < (0.15 + 0.1 * v) else 0
                cx.save(); cx.translate(tx * T, ty * T)
                cx.rectangle(0, 0, T, T); cx.clip()
                floor_tile(b, vv)()
                cx.restore()
    return f

for b in BIOMES:
    for v in range(2):
        add('FBLK_%s_%d' % (b.upper(), v), 4 * T, 4 * T, floor_block(b, v))

def noconn():
    circ(3, 3, 3, '#3a0000'); circ(3, 3, 2.2, '#ff4a4a')
add('NOCONN', 6, 6, noconn)

def corridor(mask):
    def f():
        tube = '#9fd8e6'; dark = '#5c8f9c'; hi = '#e8fbff'
        m = T / 2
        arms = [(mask & 1, (m - 4, 0, 8, m)), (mask & 2, (m, m - 4, m, 8)),
                (mask & 4, (m - 4, m, 8, m)), (mask & 8, (0, m - 4, m, 8))]
        for on, (x, y, w, h) in arms:
            if on: rect(x - 1, y - 1 if h > w else y - 1, w + 2, h + 2, dark)
        for on, (x, y, w, h) in arms:
            if on:
                rect(x, y, w, h, tube)
                if h > w: rect(x + 1.5, y, 2, h, hi, 0.7)
                else: rect(x, y + 1.5, w, 2, hi, 0.7)
        circ(m, m, 5.5, dark); circ(m, m, 4.5, tube); circ(m - 1.3, m - 1.3, 1.6, hi, 0.8)
    return f
for mk in range(16):
    add('CORR_%d' % mk, T, T, corridor(mk))

def lot(c):
    def f():
        col(c, 0.85); cx.set_line_width(1.5); cx.set_dash([3, 2])
        cx.rectangle(2.75, 2.75, T - 5.5, T - 5.5); cx.stroke(); cx.set_dash([])
        rect(3.5, 3.5, T - 7, T - 7, c, 0.12)
    return f

def shade_box(x, y, w, h, top, side, roof_h=3):
    rect(x, y + roof_h, w, h - roof_h, side); rect(x, y, w, h - roof_h, top)

def hab(l):
    def f():
        if l == 0: return lot('#6bff9a')()
        if l == 1:
            ell(10, 15, 7, 3, '#0a2a22', 0.4)
            col('#3fbf8a'); cx.arc(10, 13, 6, math.pi, 2 * math.pi); cx.fill()
            rect(4, 13, 12, 3, '#2a8a66'); circ(8, 10, 1.6, '#c8ffe8', 0.8)
            rect(9, 13, 3, 3, '#ffe58a')
        elif l == 2:
            for (x, y, r) in [(6, 13, 4.5), (14, 12, 5)]:
                ell(x, y + 3, r + 1, 2, '#0a2a22', 0.4)
                col('#46c896'); cx.arc(x, y, r, math.pi, 2 * math.pi); cx.fill()
                rect(x - r, y, 2 * r, 3, '#2b8f6a'); rect(x - 1, y, 2, 3, '#ffe58a')
            rect(2, 4, 7, 5, '#2f9f78'); rect(3, 5, 2, 2, '#ffe58a'); rect(6, 5, 2, 2, '#ffe58a')
        else:
            ell(10, 18, 8, 2, '#0a2a22', 0.4)
            shade_box(5, 2, 10, 16, '#5ad8a6', '#2b8f6a', 3)
            for yy in range(4, 14, 3):
                for xx in (6.5, 9.5, 12.5): rect(xx, yy, 1.5, 1.5, '#fff0a0')
            rect(9, 0, 2, 3, '#c8ffe8'); circ(10, 0.8, 1, '#ff6060')
    return f
def work(l):
    def f():
        if l == 0: return lot('#ffcf4a')()
        if l == 1:
            shade_box(3, 7, 14, 10, '#d9a23a', '#8f6420', 3)
            poly([(3, 7), (10, 3), (17, 7)], '#b88428'); rect(8, 12, 4, 5, '#3a2a10')
        elif l == 2:
            shade_box(2, 8, 16, 10, '#e0a84a', '#8f6420', 3)
            for xx in (4, 9, 14): poly([(xx, 8), (xx + 4, 5), (xx + 4, 8)], '#c48a2a')
            rect(14, 1, 3, 8, '#7a6a5a'); circ(15.5, 1, 2, '#c8c8c8', 0.6)
        else:
            shade_box(1, 9, 11, 9, '#e8b050', '#8f6420', 3)
            for (x, y) in [(15, 8), (15, 14)]:
                circ(x, y, 4, '#b0b8c0'); circ(x - 1, y - 1, 2, '#e0e8f0')
            rect(3, 1, 3, 9, '#6a5a4a'); rect(7, 3, 3, 7, '#6a5a4a')
            circ(4.5, 1, 2.2, '#d0d0d0', 0.6); circ(8.5, 2.5, 1.8, '#d0d0d0', 0.5)
            rect(2, 12, 8, 1.5, '#ff8a2a')
    return f
def mkt(l):
    def f():
        if l == 0: return lot('#ff6ad5')()
        if l == 1:
            shade_box(4, 8, 12, 9, '#6a7ae8', '#3a3f9a', 3)
            for k in range(4):
                rect(4 + k * 3, 6, 3, 3, '#ff6ad5' if k % 2 == 0 else '#ffe8f6')
        elif l == 2:
            shade_box(2, 5, 16, 13, '#7a5ae8', '#3f2f9a', 3)
            rect(4, 7, 12, 3, '#ff6ad5'); rect(5, 8, 10, 1, '#ffe0f6')
            rect(4, 12, 4, 3, '#a8f0ff'); rect(12, 12, 4, 3, '#a8f0ff')
        else:
            shade_box(4, 1, 12, 17, '#8a6af0', '#40309f', 3)
            rect(4, 3, 12, 2, '#ff6ad5'); rect(4, 8, 12, 1.5, '#5ae8ff')
            for yy in (10, 13):
                for xx in (6, 9, 12): rect(xx, yy, 2, 2, '#ffe0f6')
            rect(2, 6, 2, 10, '#ff6ad5')
    return f
for nm, fn in [('HAB', hab), ('WORK', work), ('MKT', mkt)]:
    for l in range(4):
        add('%s_%d' % (nm, l), T, T, fn(l))

def power(b):
    def f():
        if b == 'abyss':
            circ(10, 12, 7, '#2a1a10'); circ(10, 12, 4, '#ff8a3a', 0.8); circ(10, 12, 2, '#ffe08a')
            rect(9, 1, 2, 9, '#8a9aa8'); rect(6, 1, 8, 3, '#b8c8d8'); rect(6, 2, 8, 1, '#ffd84a')
        elif b == 'orbit':
            for (x, y) in [(1, 2), (11, 2), (1, 11), (11, 11)]:
                rect(x, y, 8, 7, '#2a4fb0'); rect(x + 0.5, y + 0.5, 7, 6, '#3f7be6')
                line(x + 4, y, x + 4, y + 7, '#9fc8ff', 0.6); line(x, y + 3.5, x + 8, y + 3.5, '#9fc8ff', 0.6)
            rect(9, 9, 2, 2, '#ffd84a')
        elif b == 'chasm':
            ell(10, 17, 8, 2.5, '#000000', 0.35); poly([(2, 18), (4, 13), (16, 13), (18, 18)], '#3a3746')
            for (x, h, w, c, c2) in [(6, 12, 2.6, '#8a5af0', '#c8a8ff'), (11, 16, 3.2, '#5ae8c8', '#c8fff0'), (15, 9, 2.2, '#8a5af0', '#c8a8ff')]:
                rg = cairo.RadialGradient(x, 12 - h * 0.4, 0, x, 12 - h * 0.4, h)
                cc = hexc(c); rg.add_color_stop_rgba(0, cc[0], cc[1], cc[2], 0.4); rg.add_color_stop_rgba(1, cc[0], cc[1], cc[2], 0)
                cx.set_source(rg); cx.rectangle(x - h, 12 - h * 1.4, 2 * h, 2 * h); cx.fill()
                poly([(x - w, 14), (x - w * 0.5, 14 - h), (x + w * 0.4, 14 - h - 1), (x + w, 14)], c)
                poly([(x - w * 0.5, 14 - h), (x, 14 - h * 0.3), (x - w * 0.1, 14 - h * 0.9)], c2, 0.8)
        elif b == 'wilds':                               # a wind turbine
            circ(10, 10, 8.5, '#5f9a3c', 0.45); circ(10, 10, 3, '#b8c4c8')
            for k in range(3):
                a = k * 2 * math.pi / 3 - 1.2; n = a + 0.32
                poly([(10, 10), (10 + 5 * math.cos(n), 10 + 5 * math.sin(n)), (10 + 9 * math.cos(a), 10 + 9 * math.sin(a))], '#f4f8fa')
            circ(10, 10, 1.7, '#ffb83a')
        else:
            poly([(4, 18), (6, 4), (14, 4), (16, 18)], '#7a6a64'); poly([(6, 4), (14, 4), (13, 6), (7, 6)], '#ff7a2a')
            rect(6, 12, 8, 2, '#ffb040'); ell(10, 3, 5, 2, '#d0c8c0', 0.5)
    return f
def air(b):
    def f():
        if b == 'abyss':
            # a nodule bed: dark potato-sized polymetallic nodules on the sea floor, faint bubbles of "dark oxygen" above them
            rrect(1, 2, 18, 17, 3, '#0f2c34'); rrect(2, 3, 16, 15, 2, '#1b4852')
            for (x, y, rx, ry) in [(5, 6, 3.0, 2.3), (11.5, 5, 2.6, 2.1), (15.5, 9.5, 2.3, 2.6), (7, 11.5, 3.2, 2.5),
                                   (12.5, 14, 3.0, 2.3), (4.5, 15.5, 2.1, 1.7), (9.5, 17, 2.2, 1.5), (16, 15.5, 1.7, 1.5)]:
                ell(x + 0.6, y + 0.9, rx, ry, '#000000', 0.4)
                ell(x, y, rx, ry, '#2b2622'); ell(x - 0.5, y - 0.6, rx * 0.62, ry * 0.5, '#54463c')
                circ(x - rx * 0.35, y - ry * 0.45, 0.6, '#9a8878')
            for (x, y, r) in [(6.5, 3.2, 0.9), (12, 2.3, 0.7), (16.5, 5.5, 0.8), (9.5, 8.3, 0.6), (3, 9, 0.7)]:
                circ(x, y, r + 0.8, '#bff4ff', 0.18); circ(x, y, r, '#d8fbff', 0.8)
        elif b == 'orbit':
            rrect(1, 2, 18, 16, 3, '#3a6a4a'); rrect(2, 3, 16, 14, 2, '#a8d8ff', 0.5)
            for y in (5, 9, 13): rect(3, y, 14, 2, '#4aff8a')
            rect(2, 3, 16, 2, '#ffffff', 0.3)
        elif b == 'chasm':
            ell(10, 17, 8, 2.5, '#000000', 0.35); ell(10, 16, 8.5, 3, '#2a4a3a')
            for (x, y, r, c) in [(5.5, 11, 3.6, '#5ae8c8'), (13.5, 9, 4.4, '#c07aff'), (10, 6.5, 3, '#5ae8c8')]:
                rect(x - 0.9, y, 1.8, 7 + (13.5 - y) * 0.2, '#d8d0b8')
                circ(x, y, r + 2, c, 0.18)
                col(c); cx.arc(x, y, r, math.pi, 2 * math.pi); cx.fill()
                rect(x - r, y - 0.5, 2 * r, 1.5, '#2a2a40', 0.5)
                circ(x - r * 0.35, y - r * 0.5, 0.9, '#ffffff', 0.8)
            for (x, y, c) in [(3, 5, '#5ae8c8'), (17, 4, '#c07aff'), (9, 2, '#c07aff'), (18, 12, '#5ae8c8'), (2, 11, '#c07aff')]:
                circ(x, y, 1.8, c, 0.18); circ(x, y, 0.8, '#ffffff', 0.7)           # drifting spores
        elif b == 'wilds':                               # a pollen filter: a drum with a fan, hedges round it
            rrect(1, 1, 18, 18, 3, '#4f8a3a'); rrect(2, 2, 16, 16, 2, '#66a84a')
            circ(10, 10, 6.6, '#58707a'); circ(10, 10, 5.4, '#24343c')
            for k in range(6):
                a = k * math.pi / 3; line(10, 10, 10 + 5 * math.cos(a), 10 + 5 * math.sin(a), '#a8dcd0', 1.7)
            circ(10, 10, 1.6, '#e8fff4')
            for (x, y) in [(3.4, 3.4), (16.6, 3.4), (3.4, 16.6), (16.6, 16.6)]: circ(x, y, 1.3, '#f6e27a')
        else:
            for (x, y) in [(6, 7), (14, 7), (10, 14)]:
                circ(x, y, 4.5, '#8a9aa8'); circ(x, y, 3, '#5ab8ff'); circ(x - 1, y - 1, 1, '#e8f8ff')
    return f
for b in BIOMES: add('POWER_' + b.upper(), T, T, power(b))
for b in BIOMES: add('AIR_' + b.upper(), T, T, air(b))

def clinic():
    ell(10, 17, 8, 2, '#000000', 0.3); shade_box(3, 4, 14, 14, '#f0f4f8', '#a8b0b8', 3)
    rect(8, 6, 4, 9, '#ff3a4a'); rect(5.5, 8.5, 9, 4, '#ff3a4a')
def guard():
    ell(10, 17, 8, 2, '#000000', 0.3); shade_box(3, 5, 14, 13, '#3a5ab8', '#22357a', 3)
    poly([(10, 6), (14, 8), (13, 13), (10, 15), (7, 13), (6, 8)], '#ffd84a')
    poly([(10, 8), (12, 9), (11.5, 12), (10, 13), (8.5, 12), (8, 9)], '#3a5ab8')
def repair():
    ell(10, 17, 8, 2, '#000000', 0.3); shade_box(2, 6, 16, 12, '#ff9a3a', '#a85a1a', 3)
    rect(2, 9, 16, 1.5, '#2a2a2a'); circ(10, 11, 3.5, '#4a4a4a'); circ(10, 11, 1.5, '#ff9a3a')
    for k in range(6):
        a = k * math.pi / 3; circ(10 + 3.8 * math.cos(a), 11 + 3.8 * math.sin(a), 1, '#4a4a4a')
def park():
    circ(10, 10, 9, '#2a8a4a'); circ(10, 10, 8, '#3fb060')
    for (x, y, r) in [(6, 7, 3), (14, 8, 2.6), (8, 14, 2.4), (14, 14, 3)]:
        circ(x + 0.6, y + 0.8, r, '#1a5a2a', 0.6); circ(x, y, r, '#5ad870'); circ(x - 0.8, y - 0.8, r * 0.4, '#b8ffb0', 0.8)
    rect(9, 2, 2, 16, '#d8c8a0', 0.6)
def turret_base():
    poly([(6, 2), (14, 2), (18, 6), (18, 14), (14, 18), (6, 18), (2, 14), (2, 6)], '#4a5260')
    poly([(7, 4), (13, 4), (16, 7), (16, 13), (13, 16), (7, 16), (4, 13), (4, 7)], '#6a7484')
    circ(10, 10, 3, '#2a3038')
def pylon():
    ell(10, 17, 7, 2.5, '#000000', 0.3); poly([(5, 18), (8, 6), (12, 6), (15, 18)], '#5a6478')
    poly([(8, 6), (12, 6), (11, 16), (9, 16)], '#8a94a8')
    rg = cairo.RadialGradient(10, 5, 0, 10, 5, 6)
    rg.add_color_stop_rgba(0, 1, 1, 1, 1); rg.add_color_stop_rgba(0.4, 0.5, 0.95, 1, 0.9); rg.add_color_stop_rgba(1, 0.3, 0.8, 1, 0)
    cx.set_source(rg); cx.paint()
def hub():
    circ(10, 11, 9.5, '#1a1a2a', 0.5); circ(10, 10, 9, '#c0c8d8'); circ(10, 10, 7, '#8a94b0')
    circ(10, 10, 4.5, '#ffd84a'); circ(10, 10, 2.5, '#ffffff')
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4; circ(10 + 7.5 * math.cos(a), 10 + 7.5 * math.sin(a), 1.3, '#5ae8ff')
def rubble():
    rnd = random.Random(7)
    for i in range(9):
        x, y = rnd.uniform(3, 17), rnd.uniform(4, 17); r = rnd.uniform(1.5, 3.2)
        poly([(x - r, y), (x, y - r), (x + r, y + r * 0.3), (x - r * 0.2, y + r)], rnd.choice(['#5a5a5a', '#7a746a', '#3a3a3a']))
def bulldoze():
    rect(3, 9, 12, 6, '#ffb030'); rect(4, 5, 7, 5, '#ffb030'); rect(5, 6, 5, 3, '#a8e0ff')
    rect(2, 15, 14, 3, '#2a2a2a'); rect(15, 6, 3, 12, '#9a9a9a')
def inspect():
    circ(8, 8, 5.5, '#e8f0ff'); circ(8, 8, 4, '#3a5a8a'); line(12, 12, 17, 17, '#e8f0ff', 2.5)
for nm, fn in [('CLINIC', clinic), ('GUARD', guard), ('REPAIR', repair), ('PARK', park),
               ('TURRET', turret_base), ('PYLON', pylon), ('HUB', hub), ('RUBBLE', rubble),
               ('BULLDOZE', bulldoze), ('INSPECT', inspect)]:
    add(nm, T, T, fn)

def gun():
    rect(0, 2, 12, 4, '#2a3038'); rect(4, 2.5, 10, 3, '#9aa8b8'); rect(13, 3, 3, 2, '#5ae8ff')
    circ(4, 4, 3.6, '#b8c4d4'); circ(3.4, 3.4, 1.2, '#ffffff', 0.7)
add('GUN', 16, 8, gun, 4, 4)

# ---- the build tree: three more defences (tile art), their gun heads, the missile, level pips and the lock
def missile_base():
    poly([(6, 2), (14, 2), (18, 6), (18, 14), (14, 18), (6, 18), (2, 14), (2, 6)], '#5a4a40')
    poly([(7, 4), (13, 4), (16, 7), (16, 13), (13, 16), (7, 16), (4, 13), (4, 7)], '#7a6a5a')
    rect(5, 8, 10, 4, '#3a3028'); rect(6, 9, 3, 2, '#ff9a3a'); rect(11, 9, 3, 2, '#ff9a3a')
    circ(10, 10, 2, '#2a2420')
def flak_base():
    poly([(6, 2), (14, 2), (18, 6), (18, 14), (14, 18), (6, 18), (2, 14), (2, 6)], '#4a5a50')
    poly([(7, 4), (13, 4), (16, 7), (16, 13), (13, 16), (7, 16), (4, 13), (4, 7)], '#6a7a70')
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4; circ(10 + 6 * math.cos(a), 10 + 6 * math.sin(a), 1.1, '#ffd84a')
    circ(10, 10, 3, '#2a3a30'); circ(10, 10, 1.4, '#ffd84a')
def tesla_base():
    circ(10, 10, 9, '#3a4458'); circ(10, 10, 7.5, '#5a6a88')
    for r, a in [(6, 0.9), (4.2, 0.9)]:
        col('#7fe9ff', a); cx.set_line_width(1.1); cx.arc(10, 10, r, 0, 2 * math.pi); cx.stroke()
    circ(10, 10, 2.6, '#c8f4ff'); circ(10, 10, 1.2, '#ffffff')
    for k in range(4):
        a = k * math.pi / 2; circ(10 + 8 * math.cos(a), 10 + 8 * math.sin(a), 1, '#7fe9ff')
for nm, fn in [('MISSILE', missile_base), ('FLAK', flak_base), ('TESLA', tesla_base)]:
    add(nm, T, T, fn)
def mgun():
    rect(0, 1.5, 15, 7, '#2a2420'); rect(1, 2.5, 14, 2, '#c8b8a0'); rect(1, 5.5, 14, 2, '#c8b8a0')
    poly([(15, 2.5), (18, 3.5), (15, 4.5)], '#ff5a3a'); poly([(15, 5.5), (18, 6.5), (15, 7.5)], '#ff5a3a')
    circ(4, 5, 3.4, '#8a7a68'); circ(3.4, 4.4, 1.1, '#ffffff', 0.6)
add('MGUN', 18, 10, mgun, 4, 5)
def fgun():
    rect(0, 0.5, 13, 2.2, '#2a3038'); rect(0, 5.3, 13, 2.2, '#2a3038')
    rect(3, 0.9, 10, 1.4, '#c8d4c8'); rect(3, 5.7, 10, 1.4, '#c8d4c8'); rect(12, 0.9, 2, 1.4, '#ffd84a'); rect(12, 5.7, 2, 1.4, '#ffd84a')
    circ(4, 4, 3.6, '#7a8a80'); circ(3.4, 3.4, 1.2, '#ffffff', 0.7)
add('FGUN', 14, 8, fgun, 4, 4)
def msl():
    rect(0, 0.5, 7, 3, '#e8e8e8'); poly([(7, 0.5), (10, 2), (7, 3.5)], '#ff4a3a'); rect(0, 0, 2, 4, '#9a9a9a')
add('MSL', 10, 4, msl, 5, 2)
def pip0():
    circ(2.5, 2.5, 2.4, '#10182a'); circ(2.5, 2.5, 1.7, '#e8f0ff')
def pip1():
    circ(2.5, 2.5, 2.4, '#10182a'); circ(2.5, 2.5, 1.7, '#ffd84a')
add('PIP_0', 5, 5, pip0, 2, 2)
add('PIP_1', 5, 5, pip1, 2, 2)
def lock():
    rect(1, 4, 6, 5, '#0a0a12'); rect(1.5, 4.5, 5, 4, '#ff9a6a')
    col('#0a0a12'); cx.set_line_width(2.4); cx.arc(4, 4, 2.2, math.pi, 2 * math.pi); cx.stroke()
    col('#ff9a6a'); cx.set_line_width(1.0); cx.arc(4, 4, 2.2, math.pi, 2 * math.pi); cx.stroke()
add('LOCK', 8, 9, lock, 0, 0)

def fire(k):
    def f():
        rnd = random.Random(20 + k)
        for i in range(7):
            x = rnd.uniform(4, 16); y = rnd.uniform(9, 17); r = rnd.uniform(2, 4)
            h = rnd.uniform(5, 10) * (0.8 + 0.2 * math.sin(k * 1.6 + i))
            poly([(x - r, y), (x, y - h), (x + r, y)], '#ff5a14', 0.9)
            poly([(x - r * 0.5, y), (x + 0.4, y - h * 0.6), (x + r * 0.5, y)], '#ffd84a', 0.95)
        ell(10, 4 - k % 2, 6, 2.5, '#3a3a3a', 0.5)
    return f
def flood(k):
    def f():
        rect(0, 0, T, T, '#2a8aff', 0.45)
        for i in range(4):
            y = (i * 5 + k * 1.5) % T
            col('#bfe8ff', 0.7); cx.set_line_width(1); cx.move_to(0, y)
            for xx in range(0, T + 1, 2): cx.line_to(xx, y + math.sin(xx * 0.7 + k + i) * 1.2)
            cx.stroke()
        circ(4 + k * 3 % 12, 14 - k * 2, 1.2, '#e8ffff', 0.8)
    return f
def gas(k):
    def f():
        rnd = random.Random(40 + k)
        rect(0, 0, T, T, '#6a30c0', 0.18)
        for i in range(6):
            x = (rnd.uniform(2, 18) + k * 1.5 * (1 if i % 2 else -1)) % T
            y = (rnd.uniform(3, 17) - k * 1.2) % T
            r = rnd.uniform(3.5, 6)
            rg = cairo.RadialGradient(x, y, 0, x, y, r)
            c = hexc('#b8ff4a' if i % 3 == 0 else '#b060ff')
            rg.add_color_stop_rgba(0, c[0], c[1], c[2], 0.75); rg.add_color_stop_rgba(1, c[0], c[1], c[2], 0)
            cx.set_source(rg); cx.rectangle(x - r, y - r, 2 * r, 2 * r); cx.fill()
        for i in range(3):
            circ(rnd.uniform(3, 17), (rnd.uniform(4, 17) - k * 2) % T, 0.9, '#e8ffb0', 0.8)
    return f
for k in range(4): add('FIRE_%d' % k, T, T, fire(k))
for k in range(4): add('GAS_%d' % k, T, T, gas(k))
for k in range(4): add('FLOOD_%d' % k, T, T, flood(k))
def grown(k):                                            # overgrown: creepers and toadstools
    def f():
        rnd = random.Random(60); rect(0, 0, T, T, '#2f7a24', 0.30); cx.set_line_cap(cairo.LINE_CAP_ROUND)
        for i in range(5):
            x, y = [(0, 4), (20, 8), (3, 20), (18, 20), (9, 0)][i]; s = math.sin(k * math.pi / 2 + i * 1.3) * 1.8
            x2, y2 = rnd.uniform(5, 15), rnd.uniform(5, 15)
            for w, c in ((2.6, '#1b4a1c'), (1.3, '#58b040')):
                col(c); cx.set_line_width(w); cx.move_to(x, y); cx.curve_to(x * 0.6 + x2 * 0.4 + s, y * 0.6 + y2 * 0.4 - s, x2 + s * 1.6, y2 + 4, x2, y2 + s * 0.5); cx.stroke()
        for (x, y, r, c) in [(6, 8, 2.6, '#e0506a'), (14, 13, 3.0, '#e8703a'), (11, 5, 2.0, '#e0506a')]:
            circ(x, y + 0.5, r + 0.6, '#3a1418'); circ(x, y, r, c); circ(x - r * 0.35, y - r * 0.3, 0.6, '#fff0d8'); circ(x + r * 0.4, y + r * 0.2, 0.5, '#fff0d8')
    return f
for k in range(4): add('GROWN_%d' % k, T, T, grown(k))

def cursor():
    c = '#ffffff'
    for (x, y, dx, dy) in [(1, 1, 1, 1), (23, 1, -1, 1), (1, 23, 1, -1), (23, 23, -1, -1)]:
        rect(min(x, x + 6 * dx), y if dy > 0 else y - 1, 6, 2, c)
        rect(x if dx > 0 else x - 1, min(y, y + 6 * dy), 2, 6, c)
add('CURSOR', 24, 24, cursor, 2, 2)

# ---------------------------------------------------------------- entities / FX
def leviathan(k):
    def f():
        ph = k * math.pi
        pts = []
        for i in range(0, 61, 3):
            t = i / 60
            y = 16 + 4 * math.sin(t * 6 + ph) * t
            w = 9 * math.sin(math.pi * min(1, t * 1.3)) + 1
            pts.append((60 - i, y, w))
        col('#1a4a3a'); cx.move_to(pts[0][0], pts[0][1] - pts[0][2])
        for x, y, w in pts: cx.line_to(x, y - w)
        for x, y, w in reversed(pts): cx.line_to(x, y + w)
        cx.close_path(); cx.fill()
        for x, y, w in pts[2::3]: circ(x, y - w * 0.4, w * 0.25, '#5affc8', 0.6)
        poly([(2, 16 + 6 * math.sin(6 + ph)), (-4, 6), (8, 14)], '#2a6a5a')
        poly([(2, 16 + 6 * math.sin(6 + ph)), (-4, 26), (8, 18)], '#2a6a5a')
        circ(54, 13, 2, '#ffe84a'); circ(54.5, 13, 0.9, '#000000')
        poly([(60, 15), (64, 13), (64, 19), (60, 17)], '#e8e0c8')
    return f
for k in range(2): add('LEVI_%d' % k, 64, 32, leviathan(k), 32, 16)

def pirate():
    poly([(17, 7), (3, 1), (6, 7), (3, 13)], '#b82a3a'); poly([(15, 7), (6, 4), (8, 7), (6, 10)], '#2a2a3a')
    rect(0, 5, 4, 4, '#ffb040'); circ(11, 7, 1.5, '#5ae8ff')
add('PIRATE', 18, 14, pirate, 9, 7)
def meteor():
    circ(6, 6, 5, '#6a5a4a'); circ(5, 5, 3.5, '#8a7a64'); circ(7.5, 7, 1.2, '#4a3a2a'); circ(4, 4, 1, '#b8a890')
add('METEOR', 12, 12, meteor, 6, 6)
def lavab():
    rg = cairo.RadialGradient(6, 6, 0, 6, 6, 6)
    rg.add_color_stop_rgba(0, *hexc('#fff0a0')); rg.add_color_stop_rgba(0.4, *hexc('#ff9a2a'))
    rg.add_color_stop_rgba(0.85, *hexc('#c83a10')); rg.add_color_stop_rgba(1, *hexc('#c83a10', 0))
    cx.set_source(rg); cx.paint()
add('LAVA', 12, 12, lavab, 6, 6)
def rockb():
    poly([(1, 5), (4, 1), (9, 1), (11, 5), (10, 10), (5, 11), (1, 9)], '#4a4658')
    poly([(4, 1), (9, 1), (7, 5), (3, 5)], '#6e6a82'); poly([(7, 5), (11, 5), (10, 10), (7, 8)], '#34303f')
    line(3, 7, 6, 6, '#8a5af0', 0.8, 0.7)
add('ROCK', 12, 12, rockb, 6, 6)
def crawler(k):
    def f():
        # faces +x; two leg poses
        for j in range(3):
            x = 3 + j * 3.5; d = 3 if (j + k) % 2 else -3
            line(x, 5, x - 1.5, 5 + d + (3 if d > 0 else -3) * 0.5, '#2a2438', 1.1)
            line(x, 5, x + 1.5, 5 - d - (3 if d > 0 else -3) * 0.5, '#2a2438', 1.1)
        ell(7, 5, 6, 3, '#3a3250'); ell(7, 4.3, 5, 2, '#5a4e80')
        poly([(11, 3), (14, 4.5), (11, 6)], '#2a2438')
        circ(11, 3.6, 0.9, '#5ae8c8'); circ(11, 6.4, 0.9, '#5ae8c8')
        circ(4, 5, 1.2, '#5ae8c8', 0.85)
    return f
for k in range(2): add('CRAWL_%d' % k, 15, 10, crawler(k), 7, 5)
def worm_head():
    circ(8, 8, 7, '#5a2a1a'); circ(8, 8, 5.5, '#8a3a1a')
    for a in (-0.6, 0.6):
        poly([(12, 8 + a * 4), (17, 8 + a * 7), (13, 8 + a * 2)], '#e8d8b8')
    circ(10, 5, 1.2, '#ffd84a'); circ(10, 11, 1.2, '#ffd84a')
    line(3, 3, 5, 13, '#ff7a2a', 1, 0.8)
add('WORM_H', 18, 16, worm_head, 8, 8)
def worm_seg():
    circ(6, 6, 5.5, '#5a2a1a'); circ(6, 6, 4.2, '#7a321a'); line(2, 6, 10, 6, '#ff7a2a', 1.2, 0.8)
add('WORM_S', 12, 12, worm_seg, 6, 6)
# the Verdant Wilds' own: a burr (it falls like a rock), a trapjaw (it crawls), a strangler vine (it burrows like a worm). Purple, red and
# yellow: on the meadow a green attacker is not seen.
def burr():
    circ(6, 6, 5, '#2a1230', 0.8)
    for k in range(9):
        a = k * 2 * math.pi / 9 + 0.2
        poly([(6 + 2.6 * math.cos(a - 0.4), 6 + 2.6 * math.sin(a - 0.4)), (6 + 5.9 * math.cos(a), 6 + 5.9 * math.sin(a)), (6 + 2.6 * math.cos(a + 0.4), 6 + 2.6 * math.sin(a + 0.4))], '#ffd25a')
    circ(6, 6, 3.7, '#6a2a52'); circ(5.3, 5.2, 2.3, '#b04a86'); circ(4.8, 4.6, 0.8, '#ffd0ec')
add('BURR', 12, 12, burr, 6, 6)
def trapjaw(k):
    def f():
        for j in range(3):                                # roots for legs
            x = 2.5 + j * 2.8; d = 2.6 if (j + k) % 2 else -2.6
            line(x, 5, x - 1.2, 5 + d * 1.6, '#f0d890', 1.2); line(x, 5, x + 1.2, 5 - d * 1.6, '#f0d890', 1.2)
        ell(4.5, 5, 4.2, 2.8, '#3a1440'); ell(4.5, 4.4, 3.2, 1.7, '#9a4ab0')
        o = 3.6 if k else 2.2                             # the jaws
        for d in (-1, 1):
            poly([(7, 5), (9.5, 5 + d * o), (14.4, 5 + d * o * 0.9), (12, 5 + d * 0.5)], '#d8405a')
            poly([(7, 5), (8.6, 5 + d * (o + 0.8)), (14, 5 + d * (o + 0.6)), (9.5, 5 + d * o)], '#ffe25a')
            for q in range(3): line(10 + q * 1.6, 5 + d * o, 10.4 + q * 1.6, 5 + d * (o - 1.5), '#fff6d0', 0.6)
    return f
for k in range(2): add('TRAP_%d' % k, 15, 10, trapjaw(k), 7, 5)
def vine_head():
    for d in (-1, 1): poly([(5, 8 + d * 2), (10, 8 + d * 7.6), (17.6, 8 + d * 3.4), (11, 8)], '#c23a6a'); poly([(6, 8 + d * 2), (10, 8 + d * 5.4), (15.4, 8 + d * 3)], '#f07aa0')
    circ(7, 8, 5.6, '#32103a'); circ(6.4, 7, 4, '#8a3aa0'); circ(10.4, 8, 2.2, '#ffe25a'); circ(10.8, 8, 1, '#5a2a10')
    for a in (2.2, 3.1, 4.0): line(7 + 4.6 * math.cos(a), 8 + 4.6 * math.sin(a), 7 + 7 * math.cos(a), 8 + 7 * math.sin(a), '#ffe9a0', 1.1)
add('VINE_H', 18, 16, vine_head, 8, 8)
def vine_seg():
    for a in (0.7, 2.4, 3.9, 5.5): poly([(6 + 3.4 * math.cos(a - .5), 6 + 3.4 * math.sin(a - .5)), (6 + 6 * math.cos(a), 6 + 6 * math.sin(a)), (6 + 3.4 * math.cos(a + .5), 6 + 3.4 * math.sin(a + .5))], '#ffe9a0')
    circ(6, 6, 4.7, '#32103a'); circ(5.4, 5.2, 3.2, '#8a3aa0'); circ(4.8, 4.4, 1.1, '#d08ae0')
add('VINE_S', 12, 12, vine_seg, 6, 6)
def bolt():
    rect(0, 0, 10, 3, '#ff5a3a', 0.5); rect(3, 0.5, 7, 2, '#ffd8a0')
add('BOLT', 10, 3, bolt, 5, 1)
def beam():
    rect(0, 0, 4, 3, '#5ae8ff', 0.5); rect(0, 1, 4, 1, '#ffffff')
add('BEAM', 4, 3, beam, 0, 1)
def expl(k):
    def f():
        t = (k + 1) / 5
        r = 4 + 11 * t
        circ(16, 16, r + 1, '#3a3a3a', 0.3 * t)
        circ(16, 16, r, '#ff7a2a', 0.9 - 0.6 * t)
        circ(16, 16, r * (0.7 - 0.3 * t), '#ffe08a', 0.9 - 0.7 * t)
        rnd = random.Random(k)
        for i in range(6):
            a = rnd.uniform(0, 6.3); d = r * rnd.uniform(0.6, 1.1)
            circ(16 + d * math.cos(a), 16 + d * math.sin(a), 2.5 * (1 - t * 0.5), '#5a4a40', 0.6)
    return f
for k in range(5): add('EXPL_%d' % k, 32, 32, expl(k), 16, 16)
def spark():
    rg = cairo.RadialGradient(4, 4, 0, 4, 4, 4)
    rg.add_color_stop_rgba(0, 1, 1, 1, 1); rg.add_color_stop_rgba(1, 1, 1, 1, 0)
    cx.set_source(rg); cx.paint()
add('SPARK', 8, 8, spark, 4, 4)
def shield_hit():
    for r, a in [(11, 0.25), (9, 0.5), (7, 0.25)]:
        col('#ffffff', a); cx.set_line_width(1.6); cx.arc(12, 12, r, 0, 2 * math.pi); cx.stroke()
add('SHIELDHIT', 24, 24, shield_hit, 12, 12)
def dome_glow():
    # a soft round flash: where something strikes the dome (additive, tinted by the game)
    rg = cairo.RadialGradient(24, 24, 0, 24, 24, 24)
    rg.add_color_stop_rgba(0, 1, 1, 1, 0.9); rg.add_color_stop_rgba(0.25, 1, 1, 1, 0.45)
    rg.add_color_stop_rgba(0.6, 1, 1, 1, 0.14); rg.add_color_stop_rgba(1, 1, 1, 1, 0)
    cx.set_source(rg); cx.paint()
add('DGLOW', 48, 48, dome_glow, 24, 24)
def mouse_arrow():
    # the mouse pointer: a white arrow with a dark outline, its tip is the hotspot
    pts = [(1.5, 1.5), (1.5, 17.5), (5.6, 13.6), (8.6, 20.4), (11.4, 19.2), (8.5, 12.6), (14, 12.6)]
    cx.move_to(*pts[0])
    for p in pts[1:]: cx.line_to(*p)
    cx.close_path()
    cx.set_line_join(cairo.LINE_JOIN_ROUND); cx.set_line_width(2.4)
    col('#0a1020'); cx.stroke_preserve()
    col('#ffffff'); cx.fill()
add('MOUSE', 17, 23, mouse_arrow, 1, 1)
def arrow():
    poly([(15, 8), (4, 1), (7, 8), (4, 15)], '#ff3a4a'); poly([(12, 8), (6, 4), (8, 8), (6, 12)], '#ffd84a')
add('ARROW', 16, 16, arrow, 8, 8)
def bubble():
    col('#e8ffff', 0.8); cx.set_line_width(1); cx.arc(3, 3, 2.3, 0, 6.3); cx.stroke()
add('BUBBLE', 6, 6, bubble, 3, 3)
def glossy(x, y, r, a=1.0):                             # a bubble with a rim, a little body and a highlight
    rg = cairo.RadialGradient(x, y, r * 0.2, x, y, r)
    rg.add_color_stop_rgba(0, 0.75, 0.95, 1, 0.10 * a); rg.add_color_stop_rgba(0.75, 0.75, 0.95, 1, 0.28 * a); rg.add_color_stop_rgba(1, 0.9, 1, 1, 0.75 * a)
    cx.set_source(rg); cx.arc(x, y, r, 0, 6.3); cx.fill()
    cx.set_source_rgba(0.93, 1, 1, 0.95 * a); cx.set_line_width(max(0.7, r * 0.14)); cx.arc(x, y, r - 0.4, 0, 6.3); cx.stroke()
    if r > 1.6: circ(x - r * 0.35, y - r * 0.38, max(0.6, r * 0.2), '#ffffff', a)
def gas_cloud(seed):                                    # a swarm of bubbles of a seaquake's gas (events.lua, gb_*): dense in the middle
    def f():
        import random
        q = random.Random(seed); put = []
        while len(put) < 34:
            r = q.choice([1.1, 1.3, 1.6, 2.0, 2.4, 3.0, 4.2]); x = min(38 - r, max(2 + r, q.gauss(20, 7.5))); y = min(46 - r, max(2 + r, q.gauss(24, 10)))
            if all((x - u) ** 2 + (y - v) ** 2 > (r + w) ** 2 * 0.8 for u, v, w in put): put.append((x, y, r))
        for x, y, r in put: glossy(x, y, r)
    return f
def hand_arrow():                                       # the pointing arrow of the tutorial and the menus: white (the game tints it), its tip the hotspot
    pts = [(24.5, 11), (12.5, 1.8), (12.5, 7), (2, 7), (2, 15), (12.5, 15), (12.5, 20.2)]
    cx.move_to(*pts[0])
    for p in pts[1:]: cx.line_to(*p)
    cx.close_path(); cx.set_line_join(cairo.LINE_JOIN_ROUND); cx.set_line_width(3); col('#08140e'); cx.stroke_preserve(); col('#ffffff'); cx.fill()
add('HAND', 27, 22, hand_arrow, 25, 11)
def side_button():                                      # the border of a button at the side of the map (devices.lua: MB_W x MB_H), white
    col('#ffffff'); cx.rectangle(0, 0, 46, 15); cx.rectangle(1, 1, 44, 13); cx.set_fill_rule(cairo.FILL_RULE_EVEN_ODD); cx.fill(); cx.set_fill_rule(cairo.FILL_RULE_WINDING)
add('BUTTON', 46, 15, side_button)
PLAYER = [('#1f6fe0', '#8cc4ff'), ('#c42f94', '#ff9ae0')]              # the two players' colours: the fill and the light edge
DIGIT = ['..##. .###. ####. ..##. ..##. ..##. ..##. ..##. #####'.replace(' ', '').ljust(45, '.'),          # 5 x 9, a pixel a character
         '.###. #...# ....# ....# ...#. ..#.. .#... #.... #####'.replace(' ', '')]
def digit(p, x, y, sx, sy, c):
    rows = [DIGIT[p][k * 5:k * 5 + 5] for k in range(9)]
    for j, r in enumerate(rows):
        for i, ch in enumerate(r):
            if ch == '#': rect(x + i * sx, y + j * sy, sx, sy, c)
def player_cap(p):                                      # the cap over a player's cursor (players.lua): a lid with the number set in it, its tip the hotspot
    def f():
        pts = [(3, 2), (23, 2), (25, 4), (25, 17), (23, 19), (17.5, 19), (13, 25), (8.5, 19), (3, 19), (1, 17), (1, 4)]
        cx.move_to(*pts[0])
        for q in pts[1:]: cx.line_to(*q)
        cx.close_path(); cx.set_line_join(cairo.LINE_JOIN_ROUND); cx.set_line_width(2); col('#060c18'); cx.stroke_preserve(); col(PLAYER[p][1]); cx.fill()
        rrect(3, 4, 20, 13, 2, '#060c18'); rrect(4, 5, 18, 11, 1.5, PLAYER[p][0])
        digit(p, 10, 6, 1, 1, '#ffffff'); digit(p, 11, 6, 1, 1, '#ffffff')
    return f
for p in (0, 1): add('CAP_%d' % (p + 1), 26, 27, player_cap(p), 13, 26)
def player_num(p):                                      # the small number of the tool strip
    def f():
        rect(0, 0, 9, 11, '#060c18'); rect(1, 1, 7, 9, PLAYER[p][0])
        digit(p, 2, 1, 1, 1, '#ffffff')
    return f
for p in (0, 1): add('NUM_%d' % (p + 1), 9, 11, player_num(p))
def tile_glow():
    # the glow of the cursor tile in the top-down view (additive, white: the game tints it): a soft square a little
    # wider than the tile, the alpha building up toward the middle. The hotspot is the tile's top-left corner.
    for k in range(6):
        rect(k * 0.9, k * 0.9, 28 - k * 1.8, 28 - k * 1.8, '#ffffff', 0.12)
add('TGLOW', 28, 28, tile_glow, 4, 4)
def pad_hint():
    # the d-pad arrows as they go on the isometric screen: four arrows from the middle of a faint tile outline
    # (UP up-right, RIGHT down-right, DOWN down-left, LEFT up-left)
    ccx, ccy = 28, 14
    pts = [(ccx, ccy - 10), (ccx + 20, ccy), (ccx, ccy + 10), (ccx - 20, ccy)]
    col('#ffffff', 0.35); cx.set_line_width(1.0); cx.move_to(*pts[0])
    for q in pts[1:]: cx.line_to(*q)
    cx.close_path(); cx.stroke()
    for (dx, dy) in [(2, -1), (2, 1), (-2, 1), (-2, -1)]:     # screen directions of the four arrows
        n = math.hypot(dx, dy); ux, uy = dx / n, dy / n
        x0, y0 = ccx + dx * 1.5, ccy + dy * 1.5
        x1, y1 = ccx + dx * 7.0, ccy + dy * 7.0
        col('#ffffff', 0.9); cx.set_line_width(1.6); cx.move_to(x0, y0); cx.line_to(x1 - ux * 2, y1 - uy * 2); cx.stroke()
        poly([(x1 + ux * 2.5, y1 + uy * 2.5), (x1 - ux * 2 - uy * 3.0, y1 - uy * 2 + ux * 3.0), (x1 - ux * 2 + uy * 3.0, y1 - uy * 2 - ux * 3.0)], '#ffffff', 1.0)
add('PADHINT', 56, 28, pad_hint, 28, 14)

for k in range(3): add('PLUME_%d' % k, 40, 48, gas_cloud(40 + k), 20, 24)
add('GASBIG', 20, 20, lambda: glossy(10, 10, 9), 10, 10)

# ---------------------------------------------------------------- DEFEND mode: its attackers (every site has its own look for
# the same four kinds), the railgun, the mine and the beacon. Everything faces +x, like the older attackers.
def glowdot(x, y, r, c, a=0.9):
    rg = cairo.RadialGradient(x, y, 0, x, y, r)
    rg.add_color_stop_rgba(0, *hexc(c, a)); rg.add_color_stop_rgba(1, *hexc(c, 0))
    cx.set_source(rg); cx.arc(x, y, r, 0, 2 * math.pi); cx.fill()
def arcline(x, y, r, a0, a1, c, w, a=None):
    col(c, a); cx.set_line_width(w); cx.new_sub_path(); cx.arc(x, y, r, a0, a1); cx.stroke()

# swarmers: 16 x 12, small and quick, they ram the dome
def sw_abyss(k):                                                     # a razor fish
    def f():
        d = 2 if k else -2
        poly([(5, 6), (0, 2 + d * .5), (1.5, 6), (0, 10 + d * .5)], '#c8503a')
        ell(8.5, 6, 6, 3.8, '#e8704a'); ell(8.5, 5, 5, 2.2, '#ffa46a')
        poly([(6, 3), (9, 0), (11, 3)], '#c8503a')
        circ(12, 4.8, 1.3, '#ffffff'); circ(12.4, 4.8, 0.7, '#100808')
        for q in range(3): poly([(12 + q * .9, 7.2), (12.6 + q * .9, 9), (13.2 + q * .9, 7.2)], '#ffffff')
    return f
def sw_orbit(k):                                                     # a hunter drone
    def f():
        rect(4, 0.5, 5, 2, '#5a6480'); rect(4, 9.5, 5, 2, '#5a6480'); line(7, 2, 7, 10, '#8a94b0', 1.6)
        if k: rect(1.5, 0.8, 3, 1.4, '#ffb040'); rect(1.5, 9.8, 3, 1.4, '#ffb040')
        else: rect(2.6, 0.8, 2, 1.4, '#ff7a2a'); rect(2.6, 9.8, 2, 1.4, '#ff7a2a')
        ell(9, 6, 4.6, 3, '#a8b4d0'); ell(9, 5.2, 3.6, 1.6, '#e0e8ff')
        circ(12.2, 6, 1.6, '#ff3a5a'); circ(12.5, 5.7, 0.6, '#ffffff')
    return f
def sw_ember(k):                                                     # a cinder wasp
    def f():
        s = 4.6 if k else 2.6
        for d in (-1, 1): ell(7, 6 + d * s, 2.6, 1.9 if k else 2.6, '#ffe0a0', 0.75)
        ell(4.4, 6, 4, 2.6, '#ff7a1a'); line(3, 4, 3, 8, '#3a1408', 1.2); line(5.4, 3.8, 5.4, 8.2, '#3a1408', 1.2)
        ell(9, 6, 2.6, 2.4, '#5a2410'); circ(12, 6, 2.1, '#ffa02a'); circ(12.8, 5, .8, '#fff4c0'); circ(12.8, 7, .8, '#fff4c0')
        line(0.2, 6, 1, 6, '#fff0c0', 0.8)
    return f
def sw_chasm(k):                                                     # a cave bat
    def f():
        s = 5.8 if k else 3.6
        for d in (-1, 1):
            poly([(9, 6), (7, 6 + d * s), (4.4, 6 + d * (s - 1.6)), (3.4, 6 + d * s), (2.4, 6 + d * 1.4), (5, 6)], '#6a4a9a')
            line(8.6, 6, 7, 6 + d * (s - .4), '#a88ae0', 0.8)
        ell(8.6, 6, 3.6, 2.2, '#3a2860'); poly([(11, 4.2), (13.4, 2.4), (12.6, 5)], '#6a4a9a'); poly([(11, 7.8), (13.4, 9.6), (12.6, 7)], '#6a4a9a')
        circ(11.8, 6, 1.9, '#4a3478'); circ(12.6, 5.2, .75, '#7affc8'); circ(12.6, 6.8, .75, '#7affc8')
    return f
def sw_wilds(k):                                                     # a thornfly
    def f():
        s = 4.8 if k else 2.8
        for d in (-1, 1): ell(7.4, 6 + d * s, 3.2, 2 if k else 2.7, '#d8ffe0', 0.8); line(8.6, 6, 6.4, 6 + d * (s + .6), '#7ac87a', .7)
        ell(5, 6, 4.6, 2.5, '#4a1030'); ell(5, 5.5, 3.6, 1.5, '#ff7a3a'); line(4, 4.2, 4, 7.8, '#4a1030', 1); line(6.4, 4.2, 6.4, 7.8, '#4a1030', 1); circ(10, 6, 2.4, '#7a2a5a'); circ(10.9, 5, .8, '#ffe25a'); circ(10.9, 7, .8, '#ffe25a')
        poly([(11.6, 5.2), (15.8, 6), (11.6, 6.8)], '#f6f0c0')
    return f
for b, fn in zip(BIOMES, (sw_abyss, sw_orbit, sw_ember, sw_chasm, sw_wilds)):
    for k in range(2): add('SWARM_%s_%d' % (b.upper(), k), 16, 12, fn(k), 8, 6)

# spitters: 26 x 20, they stop short of the dome and shoot
def sp_abyss(k):                                                     # a squid, its siphon forward
    def f():
        for j in range(5):
            y = 5 + j * 2.5; d = 1.6 * math.sin(j * 2.1 + k * math.pi)
            col('#b85a8a'); cx.set_line_width(1.6); cx.move_to(9, y); cx.curve_to(6, y + d, 4, y - d, 0.8, y + d); cx.stroke()
        ell(14, 10, 8, 6.6, '#c86a9a'); ell(14, 8.2, 6.4, 3.8, '#f09ac0')
        for x, y, r in ((11, 7, 1), (14, 6, 1.2), (12, 12, 1), (9.5, 10, .9)): circ(x, y, r, '#8a3a6a', 0.7)
        poly([(20, 7), (25, 8.4), (25, 11.6), (20, 13)], '#8a3a6a'); circ(24.4, 10, 1.3, '#7affe8')
        circ(17, 6.6, 2, '#fff8d0'); circ(17.5, 6.6, 1, '#100818'); circ(17, 13.4, 2, '#fff8d0'); circ(17.5, 13.4, 1, '#100818')
    return f
def sp_orbit(k):                                                     # a gunboat
    def f():
        glowdot(3, 5, 4 if k else 3, '#5ac8ff'); glowdot(3, 15, 4 if k else 3, '#5ac8ff')
        poly([(4, 2), (14, 4), (22, 8), (22, 12), (14, 16), (4, 18), (7, 10)], '#4a5474')
        poly([(6, 4), (14, 5.4), (20, 9), (12, 10), (8, 10)], '#7a88b0')
        rect(16, 9, 9.5, 2, '#20263a'); rect(22.5, 8.6, 3, 2.8, '#ff5a6a'); ell(13, 10, 3, 2, '#ffd84a')
    return f
def sp_ember(k):                                                     # a salamander that spits lava
    def f():
        col('#8a2a10'); cx.set_line_width(2.6); cx.move_to(8, 10); cx.curve_to(5, 6 + 8 * k, 3, 14 - 8 * k, 0.8, 10); cx.stroke()
        for x in (9, 16):
            for d in (-1, 1): line(x, 10, x + (2 if (k + (x > 10)) % 2 else -2), 10 + d * 7.4, '#8a2a10', 2)
        ell(12.5, 10, 7.4, 4.6, '#c8401a'); ell(12.5, 8.6, 6, 2.4, '#ff7a3a')
        for x in (8, 11, 14, 17): circ(x, 10, 1.1, '#ffd84a')
        ell(20.5, 10, 4.4, 3.8, '#d84a1a'); circ(21, 7.6, 1.1, '#fff0a0'); circ(21, 12.4, 1.1, '#fff0a0'); glowdot(24, 10, 2.4, '#fff0a0', 1)
    return f
def sp_chasm(k):                                                     # a floating spore pod
    def f():
        for j in range(4):
            d = 1.5 * math.sin(j * 1.8 + k * math.pi)
            line(9, 5.5 + j * 3, 1, 4 + j * 4 + d, '#3a8a78', 1.2)
        ell(13, 10, 8, 7.4, '#2a6a60'); ell(13, 8.4, 6.6, 4.8, '#4ab09a')
        for x, y, r in ((10, 6, 1.6), (14.5, 5.4, 1.9), (12, 11, 1.5), (8.4, 10.5, 1.2), (14, 14, 1.3)): circ(x, y, r, '#c0ffe8', 0.75)
        poly([(19, 6), (25, 8), (25, 12), (19, 14)], '#1e4a44'); circ(24, 10, 1.8, '#d0ff6a')
    return f
def sp_wilds(k):                                                     # a spitcap: a toadstool that walks, and spits acid
    def f():
        for j in range(4):
            d = 1.6 * math.sin(j * 2.0 + k * math.pi); line(8, 5.6 + j * 3, 1.2, 4 + j * 4 + d, '#c8bf9a', 1.7)
        rect(6, 7.4, 8, 5.2, '#e8dfc0'); ell(13.4, 10, 7.4, 8.6, '#7a2038'); ell(13, 9.2, 6.4, 7, '#d8405a'); ell(12, 7.4, 4, 3.4, '#f07a7a', .7)
        for x, y, r in ((10, 5.4, 1.4), (15.4, 5, 1.2), (12.4, 10, 1.7), (9.4, 13.4, 1.2), (15.6, 14, 1.3)): circ(x, y, r, '#fff4dc')
        poly([(19.4, 7.4), (25.4, 8.6), (25.4, 11.4), (19.4, 12.6)], '#5a1a2a'); circ(24.4, 10, 1.7, '#c8ff4a')
    return f
for b, fn in zip(BIOMES, (sp_abyss, sp_orbit, sp_ember, sp_chasm, sp_wilds)):
    for k in range(2): add('SPIT_%s_%d' % (b.upper(), k), 26, 20, fn(k), 13, 10)

# brutes: 32 x 26, slow and armoured
def legs(n, x0, dx, cy, l, k, c, w):
    for j in range(n):
        for d in (-1, 1):
            s = 1.8 if (j + k + (d > 0)) % 2 else -1.8
            x = x0 + j * dx
            line(x, cy + d * 5, x + s, cy + d * (5 + l * .6), c, w); line(x + s, cy + d * (5 + l * .6), x + s * 1.6 - 1, cy + d * (5 + l), c, w * .8)
def br_abyss(k):                                                     # a king crab
    def f():
        legs(3, 8, 4.6, 13, 7, k, '#8a3a2a', 2)
        ell(13.5, 13, 10, 8, '#a8402a'); ell(13.5, 11.4, 8.6, 5.6, '#d86a40')
        for x, y in ((9, 9), (13.5, 7.6), (18, 9.4), (11.6, 13), (16, 13)): circ(x, y, 1.3, '#ffb880')
        for d in (-1, 1):
            o = 1 if k else 0
            line(21, 13 + d * 4, 25, 13 + d * 8, '#8a3a2a', 2.6)
            poly([(23, 13 + d * 6), (28, 13 + d * (9.4 + o)), (31.4, 13 + d * 5), (28, 13 + d * (6 - o * .6)), (30, 13 + d * 3.2), (25, 13 + d * 4)], '#e07a4a')
        circ(22.6, 11, 1.3, '#ffffff'); circ(22.6, 15, 1.3, '#ffffff'); circ(23, 11, .7, '#100808'); circ(23, 15, .7, '#100808')
    return f
def br_orbit(k):                                                     # an armoured assault walker of the pirates
    def f():
        legs(2, 9, 9, 13, 7, k, '#3a425c', 3)
        rrect(4, 5, 19, 16, 4, '#4a5474'); rrect(6, 6.4, 15, 8, 3, '#7a88b0')
        poly([(23, 7), (29, 10), (29, 16), (23, 19)], '#c83a4a'); rect(26, 11.6, 5.6, 2.8, '#20263a')
        rect(8, 16, 11, 2.6, '#ffb040'); rect(10, 16, 2, 2.6, '#20263a'); rect(14, 16, 2, 2.6, '#20263a')
        circ(13, 10, 2.8, '#20263a'); circ(13, 10, 1.6, '#ff4a5a')
    return f
def br_ember(k):                                                     # a golem of basalt
    def f():
        for d in (-1, 1):
            o = 3 if (k == 0) == (d > 0) else 0
            circ(21 + o, 13 + d * 9, 3.6, '#3a2a26'); circ(21 + o, 13 + d * 9 - .8, 2.4, '#5a4640')
        poly([(3, 9), (8, 3), (18, 2.6), (24, 8), (24, 18), (18, 23.4), (8, 23), (3, 17)], '#3a2a26')
        poly([(5, 9), (9, 4.8), (17, 4.4), (21, 8), (14, 12), (7, 12)], '#6a544c')
        for p in ([(5, 12), (10, 14), (14, 12), (20, 15)], [(10, 14), (9, 20)], [(14, 12), (13, 6)], [(20, 15), (17, 21)]):
            for q in range(len(p) - 1): line(*p[q], *p[q + 1], '#ff8a2a', 1.4)
        circ(24.4, 10.4, 1.7, '#ffe070'); circ(24.4, 15.6, 1.7, '#ffe070')
    return f
def br_chasm(k):                                                     # a crystal beetle
    def f():
        legs(3, 8, 5, 13, 6, k, '#2a2448', 2)
        ell(13, 13, 10.4, 8.2, '#34285c'); ell(13, 11.6, 9, 6, '#54448c'); line(3, 13, 22, 13, '#1c1636', 1.3)
        for p in ([(7, 8), (10, 2), (12, 9)], [(12, 8), (16, 3), (17, 10)], [(8, 18), (10, 23.6), (13, 17)], [(14, 17), (17, 22), (18, 16)]):
            poly(p, '#5ae8c8'); poly([p[0], p[1], ((p[0][0] + p[2][0]) / 2, (p[0][1] + p[2][1]) / 2)], '#b0fff0')
        ell(23.4, 13, 4, 4.4, '#2a2048')
        for d in (-1, 1): poly([(25, 13 + d * 2), (31, 13 + d * 3.6), (29, 13 + d * .6)], '#8a7ac8'); circ(24.4, 13 + d * 2.4, 1.1, '#c8ffe8')
    return f
def br_wilds(k):                                                     # a barkhulk: a stump that got up
    def f():
        for j in range(3):
            for d in (-1, 1):
                s = 2 if (j + k + (d > 0)) % 2 else -2; x = 7 + j * 5.4
                line(x, 13 + d * 6, x + s, 13 + d * 10, '#4a3220', 3.2); line(x + s, 13 + d * 10, x + s * 2, 13 + d * 12.4, '#6a4a2c', 2)
        rrect(2.6, 4.6, 20, 16.8, 6, '#4a3220'); rrect(4, 5.4, 17, 10, 5, '#7a5634')
        ell(9.6, 12, 5.8, 5, '#b88a54'); ell(9.6, 12, 4, 3.4, '#8a6238'); ell(9.6, 12, 2.2, 1.8, '#c89a60')
        for x, y, r in ((5, 6, 2.6), (9, 4.6, 2.2), (6, 19.6, 2.4), (15, 20.4, 2)): circ(x, y, r, '#4f9a34'); circ(x - .6, y - .7, r * .5, '#9cd84a')
        for d in (-1, 1): poly([(20, 13 + d * 4), (27, 13 + d * 9), (31.4, 13 + d * 5.6), (26, 13 + d * 6), (23, 13 + d * 2)], '#6a4a2c')
        ell(22.8, 13, 3.6, 5, '#3a2414'); circ(24, 10.8, 1.3, '#c8ff4a'); circ(24, 15.2, 1.3, '#c8ff4a')
    return f
for b, fn in zip(BIOMES, (br_abyss, br_orbit, br_ember, br_chasm, br_wilds)):
    for k in range(2): add('BRUTE_%s_%d' % (b.upper(), k), 32, 26, fn(k), 15, 13)

# the commanders of every fifth wave: 76 x 56
def bo_abyss():                                                      # the kraken
    for j in range(7):
        y = 10 + j * 6; s = 1 if j % 2 else -1
        for w, c in ((4.4, '#4a1a4a'), (2.4, '#8a3a7a')):
            col(c); cx.set_line_width(w); cx.move_to(34, 14 + j * 4.6); cx.curve_to(24, y + s * 8, 14, y - s * 8, 2, 28 + (y - 28) * 1.25 + s * 3); cx.stroke()
    ell(46, 28, 23, 20, '#5a2458'); ell(46, 24, 20, 14, '#8a3c80'); ell(44, 19, 13, 6.6, '#b45aa0')
    for x, y, r in ((34, 18, 2.4), (41, 13, 2), (49, 14, 2.4), (36, 36, 2.4), (45, 40, 2), (54, 38, 1.8)): circ(x, y, r, '#f09ad0', 0.6)
    for d in (-1, 1):
        ell(59, 28 + d * 9, 5.4, 4.6, '#fff0a0'); ell(60.4, 28 + d * 9, 1.7, 4, '#180818'); glowdot(59, 28 + d * 9, 9, '#ffe84a', 0.35)
    poly([(66, 23), (75, 28), (66, 33), (69, 28)], '#e8d8a8'); poly([(64, 24), (71, 28), (64, 32)], '#b89a60')
def bo_orbit():                                                      # the dreadnought
    for y in (14, 24, 32, 42): glowdot(5, y, 7, '#5ac8ff')
    poly([(6, 6), (30, 10), (54, 18), (74, 26), (74, 30), (54, 38), (30, 46), (6, 50), (12, 28)], '#343c58')
    poly([(9, 9), (30, 13), (54, 21), (70, 27), (40, 28), (14, 27)], '#5c6890')
    poly([(18, 14), (30, 16), (46, 22), (30, 24), (20, 23)], '#8a98c4')
    poly([(28, 22), (46, 24), (52, 28), (46, 32), (28, 34), (24, 28)], '#20263a'); ell(40, 28, 7, 3.4, '#ffd84a'); ell(41, 27, 4, 1.6, '#fff8d0')
    for d in (-1, 1):
        for x in (20, 34, 48):
            yy = 28 + d * (15.5 - (x - 20) * .24); circ(x, yy, 3.2, '#20263a'); rect(x, yy - .9, 8, 1.8, '#c8d0e8'); circ(x, yy, 1.5, '#ff4a5a')
    poly([(60, 24), (75, 28), (60, 32)], '#c83a4a'); line(8, 8, 52, 18.6, '#b0bce0', 1); rect(12, 37, 8, 3, '#c83a4a'); rect(23, 35.4, 6, 3, '#c83a4a')
def bo_ember():                                                      # the magma titan
    for d in (-1, 1):
        circ(52, 28 + d * 20, 7.6, '#2c1a14'); circ(52, 27 + d * 20, 5.6, '#5a3c30'); line(40, 28 + d * 14, 50, 28 + d * 19, '#3a241c', 8)
        for q in (-3, 0, 3): poly([(57, 28 + d * 20 + q - 1.2), (64, 28 + d * 20 + q), (57, 28 + d * 20 + q + 1.2)], '#e8c8a0')
    poly([(4, 20), (14, 7), (34, 4), (50, 12), (54, 28), (50, 44), (34, 52), (14, 49), (4, 36)], '#2c1a14')
    poly([(8, 20), (16, 10), (33, 7.6), (46, 14), (40, 25), (18, 27)], '#5e4036'); poly([(16, 12), (32, 9.6), (38, 14), (26, 19)], '#86604e')
    for p in ([(6, 28), (18, 30), (26, 25), (38, 30), (48, 26)], [(18, 30), (16, 42), (24, 48)], [(26, 25), (28, 12)], [(38, 30), (40, 44)], [(48, 26), (46, 14)]):
        for w, c in ((4, '#c83a10'), (2, '#ffc04a')):
            for q in range(len(p) - 1): line(*p[q], *p[q + 1], c, w)
    glowdot(27, 28, 9, '#ffd84a', 0.8)
    poly([(50, 16), (66, 19), (71, 28), (66, 37), (50, 40)], '#3a241c'); poly([(52, 18), (64, 20.6), (67, 26), (54, 27)], '#6a483c')
    for d in (-1, 1): poly([(58, 28 + d * 10), (68, 28 + d * 17), (64, 28 + d * 8)], '#e8c8a0'); ell(62, 28 + d * 5, 3, 1.8, '#fff0a0')
    glowdot(70, 28, 5, '#ffb03a', 1)
def bo_chasm():                                                      # the brood queen
    for j in range(4):
        for d in (-1, 1):
            x = 28 + j * 7; line(x, 28 + d * 8, x + 5 - j, 28 + d * 19, '#2a2048', 3); line(x + 5 - j, 28 + d * 19, x - 2 + j * 2.4, 28 + d * 27, '#2a2048', 2.2)
    ell(19, 28, 18, 16, '#2c2250'); ell(19, 24.6, 16, 11, '#4c3c84')
    for x in (8, 15, 22, 29): arcline(x - 9, 28, 14.5, -0.9, 0.9, '#5ae8c8', 1.6, 0.8)
    for x, y, r in ((11, 21, 3), (19, 18, 3.4), (26, 22, 2.6), (13, 33, 2.8), (22, 35, 3)): circ(x, y, r, '#a0ffe0', 0.5); circ(x, y, r * .5, '#e8fff8', 0.8)
    ell(44, 28, 13, 10, '#3a2c68'); ell(44, 25.4, 11, 6, '#6a58a8')
    poly([(38, 22), (43, 8), (48, 21)], '#5ae8c8'); poly([(46, 21), (52, 11), (54, 22)], '#8affe0'); poly([(38, 34), (43, 48), (48, 35)], '#3ab8a0'); poly([(46, 35), (52, 45), (54, 34)], '#5ae8c8')
    ell(60, 28, 8, 8.4, '#2a2048'); ell(60, 25.6, 6.4, 4.4, '#54448c')
    for d in (-1, 1):
        poly([(64, 28 + d * 4), (74, 28 + d * 8), (75, 28 + d * 2.4), (70, 28 + d * 4)], '#c8b8f0')
        circ(62, 28 + d * 3.4, 2, '#d8ff6a'); circ(57.6, 28 + d * 5.6, 1.3, '#d8ff6a')
def bo_wilds():                                                      # the root mother
    for j in range(8):                                                      # roots that drag her along
        y = 6 + j * 6.3; s = 1 if j % 2 else -1
        for w, c in ((5, '#2a1c10'), (2.6, '#6a4a2c')):
            col(c); cx.set_line_width(w); cx.move_to(34, 12 + j * 4.6); cx.curve_to(24, y + s * 7, 12, y - s * 7, 2, 28 + (y - 28) * 1.15 + s * 2); cx.stroke()
    ell(38, 28, 22, 21, '#234a1e'); ell(37, 25, 19, 15.6, '#3f7a30'); ell(35, 21, 12, 8, '#68ac44', .8)
    for x, y, r, c in ((24, 14, 5.4, '#d8405a'), (33, 9, 4.2, '#e8703a'), (25, 41, 5.6, '#d8405a'), (36, 46, 4, '#e8703a'), (19, 27, 4.6, '#b0488a')):
        circ(x + .8, y + 1, r, '#1a1010', .5); circ(x, y, r, c)
        for dx, dy in ((-.4, -.3), (.35, .05), (-.05, .45)): circ(x + dx * r, y + dy * r, r * .18, '#fff4dc')
    for k in range(9):                                                      # the flower, its teeth, and the throat
        a = -1.9 + k * 0.475; n = a + 0.24
        poly([(52 + 7 * math.cos(a - .28), 28 + 8 * math.sin(a - .28)), (52 + 19 * math.cos(a), 28 + 24 * math.sin(a)), (52 + 7 * math.cos(a + .28), 28 + 8 * math.sin(a + .28))], '#a82a62' if k % 2 else '#d84a86')
    ell(54, 28, 11, 13, '#5a1238'); ell(55, 28, 8.4, 10, '#22060f')
    for k in range(10):
        a = k * 2 * math.pi / 10; poly([(54 + 9.6 * math.cos(a - .2), 28 + 11.4 * math.sin(a - .2)), (54 + 5.2 * math.cos(a), 28 + 6 * math.sin(a)), (54 + 9.6 * math.cos(a + .2), 28 + 11.4 * math.sin(a + .2))], '#fff0c8')
    glowdot(55, 28, 7, '#c8ff4a', .95); circ(55, 28, 2.4, '#f4ffd0')
    for d in (-1, 1):
        for x, y in ((43, 8.6), (46.6, 11)): circ(x, 28 + d * y, 1.7, '#ffe25a'); circ(x + .4, 28 + d * y, .7, '#201008')
for b, fn in zip(BIOMES, (bo_abyss, bo_orbit, bo_ember, bo_chasm, bo_wilds)): add('BOSS_' + b.upper(), 76, 56, fn, 38, 28)

# the railgun (top-down base and gun), the mine (two blinks), the beacon (two blinks), the core's icon, the crosshair of the waves
def rail_base():
    poly([(6, 2), (14, 2), (18, 6), (18, 14), (14, 18), (6, 18), (2, 14), (2, 6)], '#4a3a6a')
    poly([(7, 4), (13, 4), (16, 7), (16, 13), (13, 16), (7, 16), (4, 13), (4, 7)], '#6a58a0')
    for k in range(4):
        a = k * math.pi / 2; circ(10 + 6.6 * math.cos(a), 10 + 6.6 * math.sin(a), 1.2, '#ff9aff')
    circ(10, 10, 3.2, '#241a3c')
add('RAIL', T, T, rail_base)
def rgun():
    rect(0, 2, 22, 2.2, '#241a3c'); rect(0, 5.8, 22, 2.2, '#241a3c'); rect(2, 2.4, 19, 1.2, '#c8b8f0'); rect(2, 6.2, 19, 1.2, '#c8b8f0')
    rect(5, 4.4, 17, 1.2, '#ff9aff'); circ(5, 5, 4, '#8a78c0'); circ(4.4, 4.3, 1.4, '#ffffff', 0.7)
add('RGUN', 23, 10, rgun, 5, 5)
def mine(k):
    def f():
        ell(8, 12, 7, 3, '#000000', 0.35)
        for j in range(6):
            a = j * math.pi / 3 + .3; line(8, 8, 8 + 7 * math.cos(a), 8 + 7 * math.sin(a), '#8a94a8', 1.4)
        circ(8, 8, 5, '#3a4254'); circ(7.2, 7, 3.4, '#5e6a84'); circ(8, 8, 1.8, '#ff4a3a' if k else '#6a2420')
        if k: glowdot(8, 8, 5, '#ff6a4a', 0.7)
    return f
for k in range(2): add('MINE_%d' % k, 16, 16, mine(k), 8, 10)
def beacon(k):
    def f():
        ell(9, 26, 8, 3.4, '#000000', 0.35); poly([(2, 26), (9, 22), (16, 26), (9, 29)], '#4a5474'); poly([(4, 25), (9, 22.4), (14, 25), (9, 27.4)], '#7a88b0')
        line(5, 25, 9, 9, '#c8d0e8', 1.4); line(13, 25, 9, 9, '#9aa4c0', 1.4); line(6.4, 19, 11.6, 19, '#9aa4c0', 1)
        glowdot(9, 8, 8 if k else 6, '#ffd84a', 0.9 if k else 0.5); circ(9, 8, 3, '#ffb040'); circ(8.2, 7.2, 1.2, '#ffffff')
    return f
for k in range(2): add('BEACON_%d' % k, 18, 30, beacon(k), 9, 25)
def ic_core():
    poly([(7, 1), (12.6, 4), (12.6, 10), (7, 13), (1.4, 10), (1.4, 4)], '#5ae8ff'); poly([(7, 2.8), (11, 5), (11, 9), (7, 11.2), (3, 9), (3, 5)], '#123048')
    circ(7, 7, 2.6, '#ffd84a'); circ(6.4, 6.4, 1, '#ffffff')
add('IC_CORE', 14, 14, ic_core)
def ic_foe():
    ell(7, 6, 5.6, 5, '#ff6a5a'); rect(4, 8, 6, 4, '#ff6a5a'); circ(4.8, 6, 1.6, '#200808'); circ(9.2, 6, 1.6, '#200808')
    for x in (5, 7, 9): line(x, 10, x, 12.4, '#200808', .9)
add('IC_FOE', 14, 14, ic_foe)

# ---------------------------------------------------------------- HUD icons (14x14)
I = 14
def ic_credit():
    circ(7, 7, 6, '#c8962a'); circ(7, 7, 5, '#ffd84a'); rect(6, 3.5, 2, 7, '#c8962a'); rect(4.5, 5, 5, 1.2, '#c8962a'); rect(4.5, 8, 5, 1.2, '#c8962a')
def ic_pop():
    circ(7, 4, 2.6, '#e8f0ff'); rrect(2.5, 7.5, 9, 6, 2.5, '#e8f0ff')
def ic_mood():
    circ(7, 7, 6, '#ffd84a'); circ(5, 5.5, 0.9, '#3a2a10'); circ(9, 5.5, 0.9, '#3a2a10')
    col('#3a2a10'); cx.set_line_width(1.2); cx.arc(7, 7.5, 3, 0.4, math.pi - 0.4); cx.stroke()
def ic_power():
    poly([(8, 1), (3, 8), (6.5, 8), (5, 13), (11, 5.5), (7.5, 5.5)], '#ffd84a')
def ic_air():
    poly([(7, 1), (11.5, 8), (7, 13), (2.5, 8)], '#7fe9ff'); circ(7, 8.5, 4.5, '#7fe9ff'); circ(5.5, 8, 1.3, '#ffffff', 0.8)
def ic_shield():
    poly([(7, 1), (12.5, 3), (11.5, 9), (7, 13), (2.5, 9), (1.5, 3)], '#5ae8ff'); poly([(7, 3), (10.5, 4.5), (9.5, 8.5), (7, 11), (7, 3)], '#c8f8ff')
def ic_clock():
    circ(7, 7, 6, '#e8f0ff'); circ(7, 7, 4.8, '#3a4a6a'); line(7, 7, 7, 3.5, '#e8f0ff', 1.2); line(7, 7, 9.5, 8, '#e8f0ff', 1.2)
for nm, fn in [('IC_CREDIT', ic_credit), ('IC_POP', ic_pop), ('IC_MOOD', ic_mood), ('IC_POWER', ic_power),
               ('IC_AIR', ic_air), ('IC_SHIELD', ic_shield), ('IC_CLOCK', ic_clock)]:
    add(nm, I, I, fn)

# ---------------------------------------------------------------- small font
FONT_FACE = 'DejaVu Sans Mono'
FW, FH = 7, 12
def glyph(ch):
    def f():
        cx.select_font_face(FONT_FACE, cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
        cx.set_font_size(11.5)
        fo = cairo.FontOptions(); fo.set_antialias(cairo.ANTIALIAS_GRAY); fo.set_hint_style(cairo.HINT_STYLE_FULL)
        cx.set_font_options(fo)
        col('#ffffff'); cx.move_to(0, 10); cx.show_text(ch)
    return f

# Logo
def logo():
    cx.select_font_face('DejaVu Sans', cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    cx.set_font_size(58)
    text = 'ARCAVITA'
    ext = cx.text_extents(text)
    x0 = (400 - ext[4]) / 2; y0 = 66
    for d, a in [(6, 0.10), (4, 0.18), (2, 0.35)]:
        col('#5ae8ff', a); cx.set_line_width(d * 2); cx.move_to(x0, y0); cx.text_path(text)
        cx.set_line_join(cairo.LINE_JOIN_ROUND); cx.stroke()
    g = cairo.LinearGradient(0, 14, 0, 70)
    g.add_color_stop_rgba(0, *hexc('#ffffff')); g.add_color_stop_rgba(0.55, *hexc('#bff4ff'))
    g.add_color_stop_rgba(1, *hexc('#4ab8e8'))
    cx.move_to(x0, y0); cx.text_path(text); cx.set_source(g); cx.fill()
    rect(x0, 76, ext[4], 2, '#5ae8ff', 0.8)

# second region of the atlas below the backgrounds
shelf.update(x=BGW + 1, y=max(290, shelf['y'] + shelf['h'] + 1), h=0, x0=BGW + 1)
add('LOGO', 400, 84, logo)
font_first = len(regions)
for c in range(32, 127):
    add('FONT_%d' % c, FW + 1, FH, glyph(chr(c)))

# The accented letters of Spanish and French, after the ASCII ones (so no earlier region id moves): FONTX_N regions, in
# this order: U+00C0..U+00FF (64: the Latin-1 letters), then the inverted ! (U+00A1), << (U+00AB), >> (U+00BB), the
# inverted ? (U+00BF), the oe ligature (U+0153) and the OE ligature (U+0152). The code (util.lua, glyphs_of) finds a
# character's region from its code point without a table. A cell is two rows taller than the ASCII ones, with its
# hotspot two rows down, so that the accent of a capital letter has room above the line: it is drawn at the same y.
# The regions are defined on demand (atlas_define_accents), only when a language that needs them is chosen.
FONTX_ACC = 2
fontx_first = len(regions)
def fontx_glyph(ch):
    def f():
        cx.select_font_face(FONT_FACE, cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
        cx.set_font_size(11.5)
        fo = cairo.FontOptions(); fo.set_antialias(cairo.ANTIALIAS_GRAY); fo.set_hint_style(cairo.HINT_STYLE_FULL)
        cx.set_font_options(fo)
        col('#ffffff'); cx.move_to(0, 10 + FONTX_ACC); cx.show_text(ch)
    return f
FONTX_CHARS = [chr(c) for c in range(0xC0, 0x100)] + ['\u00a1', '\u00ab', '\u00bb', '\u00bf', '\u0153', '\u0152']
for ch in FONTX_CHARS:
    add('FONTX_%04X' % ord(ch), FW + 1, FH + FONTX_ACC, fontx_glyph(ch), 0, FONTX_ACC)

# ---------------------------------------------------------------- write
os.makedirs(os.path.join(ROOT, 'assets'), exist_ok=True)
surf.write_to_png(os.path.join(ROOT, 'assets', 'atlas.png'))

out = ['-- GENERATED by tools/make_atlas.py -- do not edit.',
       '-- Region ids of the "atlas" texture, and their rectangles.',
       '']
for i, r in enumerate(regions):
    if r[0].startswith('FONTX_'): continue          # (no global each: R_FONTX is the first, the code adds the offset)
    out.append('R_%s = %d' % (r[0], i))
out.append('R_FONT = %d' % font_first)
out.append('R_FONTX = %d' % fontx_first)
out.append('FONTX_N = %d' % len(FONTX_CHARS))
base = [r for r in regions if not r[0].startswith('FONTX_')]      # the regions defined at boot
fontx = [r for r in regions if r[0].startswith('FONTX_')]         # the accent regions: straight-line code, run on demand
out.append('ATLAS_COUNT = %d' % len(base))
out.append('TILE = %d' % T)
out.append('FONT_W = %d' % FW)
out.append('FONT_H = %d' % FH)
out.append('')
def emit_define(name, regs, first, note):
    out.append(note)
    out.append('function %s()' % name)
    out.append('    ioports.gpu.texture = atlas')
    for i, r in enumerate(regs):
        out.append('    ioports.gpu.region = %d' % (first + i))
        out.append('    ioports.gpu.minX = %d' % r[1])
        out.append('    ioports.gpu.minY = %d' % r[2])
        out.append('    ioports.gpu.maxX = %d' % (r[1] + r[3] - 1))
        out.append('    ioports.gpu.maxY = %d' % (r[2] + r[4] - 1))
        out.append('    ioports.gpu.hotX = %d' % (r[1] + r[5]))
        out.append('    ioports.gpu.hotY = %d' % (r[2] + r[6]))
    out.append('end')
    out.append('')

# Straight-line code, not a table walked by a loop: a table constructor costs the boot about 160 cycles an element
# (6 elements a region), and the boot has to end by cart frame 30.
emit_define('atlas_define', base, 0, '-- The regions defined at boot (one block of port writes each; see make_atlas.py)')
emit_define('atlas_define_fontx', fontx, fontx_first,
            '-- The accented letters (regions R_FONTX ... R_FONTX + FONTX_N - 1) are defined when a language that needs them is chosen\n-- (atlas_define_accents in util.lua).')
with open(os.path.join(ROOT, 'src', 'atlas.lua'), 'w') as fp:
    fp.write('\n'.join(out) + '\n')
print('atlas: %d regions (%d accent regions as code), font at %d' % (len(regions), len(fontx), font_first))
