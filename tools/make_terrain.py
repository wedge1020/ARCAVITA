#!/usr/bin/env python3
"""Arcavita terrain art: draws assets/terrain.png (1024x1024) with cairo and writes src/terrain_atlas.lua (region ids
RT_*, rectangles, and the per-biome terrain maps) for the "terrtex" texture.

    python3 tools/make_terrain.py            (run from the project folder)

The isometric view (src/terrain.lua) draws the land around the dome from these sprites, on the same 2:1 diamond grid
as the colony (a tile is 32x16, a CHUNK is 4x4 tiles = a 128x64 diamond). What is here:
  FILL     128x64 rectangles, four per biome. The ground is a seamless pattern of diamond tiles: the top-left corner of
           a rectangle is a tile's top vertex, so any rectangle placed on the lattice matches its neighbours. Only the
           tiles wholly inside a rectangle carry detail, the tiles cut by its edges are the plain base colour, so
           rectangles of different variants join without a seam. (A rectangle costs its own area on the GPU; a
           diamond block would cost twice that.)
  VOID     orbit: 128x64 diamonds of open space, where the station deck ends.
  RIVER / CRACK / EDGE   a chunk's ground feature: lava river (ember), glowing crack (chasm), the rim and the wall of the
           station deck (orbit). One sprite for each combination of the four sides (bit 1 = N = y-1, 2 = E = x+1,
           4 = S, 8 = W, as the corridors) that the river passes through the middle of: the game turns the mask with
           the view like a corridor's (ISO_ROTM).
  DECOR    standing things (rocks, kelp, crystals, antennas...), tile-sized with the diamond in their bottom 16 rows and
           the hotspot on its top vertex, like the building sprites; some have a glow sprite the game adds.
  RING     the dome's foundation: a strip the game lays along the dome's ground ellipse (grey, tinted per biome).
The maps (which chunk holds a river piece, which decoration stands where) are made here, deterministically, and
written to the Lua file: TR_MAP_<biome>. Re-running is deterministic.
"""
import json, math, os, random, subprocess, sys, tempfile
import cairocffi as cairo

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W = H = 1024

# One texture per zoom level (ZM_Q = 2, 3, 4, 5, 6 quarters: 1/2x, 3/4x, 1x, 5/4x, 3/2x, src/zoom.lua): the vector art is drawn again at
# the scale Q / 4 (not resampled), with the same region ids in every texture. Run without arguments, this makes all four (the
# 1x one here, the others in child runs: `--q N --json FILE` writes one level's texture and its rectangles). The ground
# rectangles (128 x 64 at 1x) are 64 x 32, 96 x 48, 128 x 64, 160 x 80 and join on the lattice of tiles at every level.
ARGS = sys.argv[1:]
def arg(name, default=None):
    return ARGS[ARGS.index(name) + 1] if name in ARGS else default
Q = int(arg('--q', 4))
S = Q / 4.0
PNG = {2: 'terrain_q2.png', 3: 'terrain_q3.png', 4: 'terrain.png', 5: 'terrain_q5.png', 6: 'terrain_q6.png'}[Q]

# The ground features (river, crack and deck rim pieces, 4 x 4 tiles each) are not drawn zoomed in, at 5/4x and 3/2x (the game leaves
# them out there for the GPU's sake, src/terrain.lua tr_draw_ground), and those sprites would not fit the 1024 x 1024 texture with
# them: at those levels their regions are left undefined.
LEFT_OUT = (5, 6)

def cl(v): return int(math.ceil(v - 1e-9))
def lw(w): return max(w, 0.9 / S) if (S < 1 and w >= 0.5) else w        # lines stay about a pixel wide when drawn smaller

surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
cx = cairo.Context(surf)

# ---------------------------------------------------------------- colour and drawing helpers
def hexc(h, a=1.0):
    h = h.lstrip('#')
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)

def rgbt(c):
    if isinstance(c, str): c = hexc(c)
    return c[:3]

def tohex(rgb):
    return '#%02x%02x%02x' % tuple(max(0, min(255, int(round(v * 255)))) for v in rgb[:3])

def shade(c, f):
    r, g, b = rgbt(c); return tohex((r * f, g * f, b * f))

def mix(c1, c2, t):
    a, b = rgbt(c1), rgbt(c2)
    return tohex(tuple(a[i] * (1 - t) + b[i] * t for i in range(3)))

def faces(c):
    """albedo -> (top, left, right): lit top, mid left face, dark right face"""
    return (mix(shade(c, 1.06), '#ffffff', 0.10), shade(c, 0.74), shade(c, 0.50))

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
    col(c, a); cx.set_line_width(lw(w)); cx.move_to(x1, y1); cx.line_to(x2, y2); cx.stroke()

def glow(x, y, r, c, a=0.5):
    """a soft round glow"""
    rg = cairo.RadialGradient(x, y, 0, x, y, r)
    cc = hexc(c)
    rg.add_color_stop_rgba(0, cc[0], cc[1], cc[2], a); rg.add_color_stop_rgba(1, cc[0], cc[1], cc[2], 0)
    cx.set_source(rg); cx.rectangle(x - r, y - r, 2 * r, 2 * r); cx.fill()

# ---------------------------------------------------------------- packing
regions = []          # (name, x, y, w, h, hx, hy)
shelf = {'x': 0, 'y': 0, 'h': 0}

pending = []          # (index in regions, its own surface): the sprites are drawn on their own and packed, tallest first, at the end

def pack():
    """shelf packing, tallest first (the order of `regions`, which gives the ids, is not changed); a sprite goes on the first
    shelf that still has room at its end"""
    shelves = []                                       # [y, height, next x]
    for idx, tmp in sorted(pending, key=lambda t: (-regions[t[0]][4], -regions[t[0]][3], t[0])):
        n, _, _, w, h, hx, hy = regions[idx]
        for sh in shelves:
            if sh[2] + w <= W and h <= sh[1]: break
        else:
            sh = [shelves[-1][0] + shelves[-1][1] + 1 if shelves else 0, h, 0]; shelves.append(sh)
        x, y = sh[2], sh[0]
        sh[2] += w + 1
        if y + h > H: sys.exit('terrain atlas full (%s at q=%d)' % (n, Q))
        cx.set_source_surface(tmp, x, y); cx.paint()
        regions[idx] = (n, x, y, w, h, hx, hy)
    shelf['y'] = shelves[-1][0]; shelf['h'] = shelves[-1][1]

OX = OY = 0

def add(name, w, h, fn, hx, hy, centre=None):
    """a sprite of w x h (at 1x); fn draws it at 1x with (0, 0) at its top-left corner; the region's hotspot is (hx, hy) of the art.
    Drawn at the scale S: the size and the hotspot are rounded up to whole pixels."""
    global OX, OY, cx
    if Q in LEFT_OUT and name.split('_')[0] in ('RIVER', 'CRACK', 'EDGE', 'BROOK'):
        regions.append((name, 0, 0, 0, 0, 0, 0))                  # (not drawn at this level, see LEFT_OUT)
        return
    hx2 = cl(hx * S); hy2 = cl(hy * S)
    w2 = hx2 + cl((w - hx) * S); h2 = hy2 + cl((h - hy) * S)
    OX, OY = centre if centre else (w / 2, h - 8)
    tmp = cairo.ImageSurface(cairo.FORMAT_ARGB32, w2, h2)
    saved = cx
    cx = cairo.Context(tmp)
    cx.translate(hx2 - hx * S, hy2 - hy * S); cx.scale(S, S)
    fn()
    cx = saved
    pending.append((len(regions), tmp))
    regions.append((name, None, None, w2, h2, hx2, hy2))

def rid(name):
    for i, r in enumerate(regions):
        if r[0] == name: return i
    raise KeyError(name)

# ---------------------------------------------------------------- iso geometry
def P(u, v, z=0):
    """tile coordinates relative to the tile centre (tile = -.5..+.5), height z in pixels -> sprite pixels
    (the tile's centre is at (OX, OY))"""
    return (OX + (u - v) * 16, OY + (u + v) * 8 - z)

def TP(a, b):
    """lattice coordinates, in tiles: the top vertex of tile (a, b) -> pixels (OX = OY = 0 for a rectangle)"""
    return ((a - b) * 16, (a + b) * 8)

def tile_poly(a, b):
    x, y = TP(a, b)
    return [(x, y), (x + 16, y + 8), (x, y + 16), (x - 16, y + 8)]

def at_tile(a, b, uu, vv):
    """a point of tile (a, b) by its own coordinates (0..1, 0..1; (0, 0) is the top vertex)"""
    x, y = TP(a, b)
    return (x + (uu - vv) * 16, y + (uu + vv) * 8)

def quad(pts, c, a=None): poly(pts, c, a)

def prism(x, y, rx, h, top, c, n=7, jit=0.18, rnd=None, light=-0.7, sides=True, cap=True, twist=0.0):
    """a faceted blob standing at the ground point (x, y): base ellipse rx x rx/2, height h, the top ring is `top`
    times as wide. Faces are shaded by their normal against a light from the upper left; the top is lit."""
    rnd = rnd or random.Random(1)
    base = []
    topr = []
    for k in range(n):
        th = 2 * math.pi * (k + 0.5 * twist) / n
        j = 1 + rnd.uniform(-jit, jit)
        base.append((x + rx * j * math.cos(th), y + rx * 0.5 * j * math.sin(th), th))
        jt = 1 + rnd.uniform(-jit, jit) * 0.6
        topr.append((x + rx * top * jt * math.cos(th) + rnd.uniform(-1, 1) * jit * rx * 0.3,
                     y - h + rx * 0.5 * top * jt * math.sin(th), th))
    quads = []
    for k in range(n):
        b0, b1 = base[k], base[(k + 1) % n]
        t0, t1 = topr[k], topr[(k + 1) % n]
        thm = (b0[2] + b1[2]) / 2 if k < n - 1 else (b0[2] + b1[2] + 2 * math.pi) / 2
        nx, ny = math.cos(thm), math.sin(thm)               # outward direction on the ground plane
        lit = max(0.0, min(1.0, 0.5 + 0.5 * (nx * light + ny * 0.35) / 0.9))
        quads.append((ny, [(b0[0], b0[1]), (b1[0], b1[1]), (t1[0], t1[1]), (t0[0], t0[1])], lit))
    quads.sort(key=lambda q: q[0])
    t, l, r = faces(c)
    if sides:
        for ny, pts, lit in quads:
            if ny > -0.55 or True:
                poly(pts, mix(r, l, lit) if lit < 0.5 else mix(l, t, (lit - 0.5) * 0.6))
    if cap:
        poly([(p[0], p[1]) for p in topr], t)
    return topr

def blade(x, y, h, sway, wd, c, seg=7):
    """a ribbon standing at (x, y), rising h pixels, leaning by `sway` pixels at the tip, wd wide at the root"""
    left = []; right = []
    for k in range(seg + 1):
        f = k / seg
        px = x + sway * f * f + 2.0 * math.sin(f * 5.0 + x) * f * 0.6
        py = y - h * f
        w = wd * (1 - f) ** 0.8 * 0.5 + 0.3
        left.append((px - w, py)); right.append((px + w, py))
    poly(left + right[::-1], c)

# ---------------------------------------------------------------- biomes
BIOMES = ['abyss', 'orbit', 'ember', 'chasm', 'wilds']
PAL = {
    'abyss': dict(base='#245460', lo='#1c4a56', hi='#2c606c', seam='#143a46', spec='#5fc4d0', rock='#506a78'),
    'orbit': dict(base='#454d68', lo='#3a415a', hi='#525b78', seam='#242a3d', spec='#9fb7ff', rock='#6a7088'),
    'ember': dict(base='#3a2b2d', lo='#2f2326', hi='#463638', seam='#1d1416', spec='#ff7a2a', rock='#4a3a3a'),
    'chasm': dict(base='#2d2a3d', lo='#25222f', hi='#383449', seam='#171521', spec='#5ae8c8', rock='#44405a'),
    'wilds': dict(base='#3f7438', lo='#376830', hi='#4b8440', seam='#2a5226', spec='#f0e88a', rock='#7a7a68'),
}

# ---------------------------------------------------------------- the ground (FILL)
FW, FH = 128, 64
FILL_N = 4

def tiles_of_rect():
    """the tiles (a, b) that touch the 128 x 64 rectangle, and whether each lies wholly inside it"""
    out = []
    for a in range(-6, 14):
        for b in range(-6, 14):
            x, y = TP(a, b)
            if x + 16 <= 0 or x - 16 >= FW or y + 16 <= 0 or y >= FH: continue
            inside = x - 16 >= 0 and x + 16 <= FW and y >= 0 and y + 16 <= FH
            out.append((a, b, inside))
    return out

def fill_art(bi, v):
    b = BIOMES[bi]
    p = PAL[b]
    rnd = random.Random(500 + bi * 10 + v)
    rect(0, 0, FW, FH, p['base'])
    tl = tiles_of_rect()
    for a, bb, inside in tl:
        if not inside: continue
        j = rnd.uniform(-1, 1)
        c = mix(p['base'], p['hi'] if j > 0 else p['lo'], abs(j) * JITTER[b])
        poly(tile_poly(a, bb), c)
    for a, bb, inside in tl:
        if not inside: continue
        FILL_DETAIL[b](a, bb, rnd, p, v)
    # the lattice: a faint line along every tile edge (the same on every variant, so rectangles join)
    cx.save()
    cx.set_line_width(lw(1.0))
    for a, bb, inside in tl:
        pts = tile_poly(a, bb)
        col(p['seam'], LATTICE[b])
        cx.move_to(*pts[0])
        for q in pts[1:]: cx.line_to(*q)
        cx.close_path(); cx.stroke()
    cx.restore()

JITTER = {'abyss': 0.7, 'orbit': 0.9, 'ember': 0.9, 'chasm': 0.9, 'wilds': 0.8}
LATTICE = {'abyss': 0.20, 'orbit': 0.0, 'ember': 0.30, 'chasm': 0.28, 'wilds': 0.22}

def d_abyss(a, b, rnd, p, v):
    r = rnd.random()
    if r < 0.45:                                          # ripples: short lines along the tile's u axis
        for k in range(rnd.randint(2, 3)):
            vv = 0.2 + 0.3 * k + rnd.uniform(-0.05, 0.05)
            x0, y0 = at_tile(a, b, 0.2 + rnd.uniform(0, 0.15), vv)
            x1, y1 = at_tile(a, b, 0.7 + rnd.uniform(0, 0.1), vv + rnd.uniform(-0.04, 0.04))
            line(x0, y0, x1, y1, p['spec'], 1.0, 0.10)
    elif r < 0.65:                                        # a few pebbles
        for k in range(rnd.randint(2, 4)):
            x, y = at_tile(a, b, rnd.uniform(0.2, 0.8), rnd.uniform(0.2, 0.8))
            ell(x, y + 0.5, 1.6, 0.9, p['seam'], 0.55)
            ell(x, y, 1.6, 0.9, p['rock'], 0.9)
    elif r < 0.75:                                        # a patch of silt
        x, y = at_tile(a, b, 0.5, 0.5)
        ell(x, y, 9, 4, p['lo'], 0.55)
    elif r < 0.82:                                        # shells
        for k in range(2):
            x, y = at_tile(a, b, rnd.uniform(0.25, 0.75), rnd.uniform(0.25, 0.75))
            ell(x, y, 1.4, 0.8, '#d8e8e0', 0.7)

def d_orbit(a, b, rnd, p, v):
    pts = tile_poly(a, b)
    # a slab: lit upper edges, dark lower edges
    line(pts[3][0], pts[3][1], pts[0][0], pts[0][1], '#ffffff', 1.0, 0.13)
    line(pts[0][0], pts[0][1], pts[1][0], pts[1][1], '#ffffff', 1.0, 0.13)
    line(pts[1][0], pts[1][1], pts[2][0], pts[2][1], '#000000', 1.0, 0.25)
    line(pts[2][0], pts[2][1], pts[3][0], pts[3][1], '#000000', 1.0, 0.25)
    for (uu, vv) in [(0.14, 0.14), (0.86, 0.14), (0.14, 0.86), (0.86, 0.86)]:
        x, y = at_tile(a, b, uu, vv)
        circ(x, y, 0.7, '#14182a', 0.55)
    r = rnd.random()
    if r < 0.10:                                          # hazard stripes
        for k in range(4):
            u0 = 0.15 + 0.2 * k
            x0, y0 = at_tile(a, b, u0, 0.2); x1, y1 = at_tile(a, b, u0 + 0.1, 0.2)
            x2, y2 = at_tile(a, b, u0 - 0.1, 0.8); x3, y3 = at_tile(a, b, u0, 0.8)
            poly([(x0, y0), (x1, y1), (x2, y2), (x3, y3)], '#e8b82a', 0.85)
    elif r < 0.22:                                        # a grille
        for k in range(5):
            vv = 0.2 + 0.15 * k
            x0, y0 = at_tile(a, b, 0.22, vv); x1, y1 = at_tile(a, b, 0.78, vv)
            line(x0, y0, x1, y1, '#161a2a', 1.0, 0.8)
    elif r < 0.30:                                        # a hatch
        x, y = at_tile(a, b, 0.5, 0.5)
        ell(x, y + 1, 8, 4, '#161a2a', 0.85); ell(x, y, 7, 3.4, '#6a7494'); ell(x, y, 5, 2.4, '#59627f')
        line(x - 3, y, x + 3, y, '#2a3048', 1.0, 0.8)
    elif r < 0.38:                                        # a light strip
        x0, y0 = at_tile(a, b, 0.25, 0.5); x1, y1 = at_tile(a, b, 0.75, 0.5)
        line(x0, y0, x1, y1, p['spec'], 1.6, 0.85)
        glow((x0 + x1) / 2, (y0 + y1) / 2, 8, p['spec'], 0.25)

def d_ember(a, b, rnd, p, v):
    r = rnd.random()
    if r < 0.28:                                          # a hairline crack with a faint glow
        x, y = at_tile(a, b, rnd.uniform(0.2, 0.4), rnd.uniform(0.2, 0.4))
        pts = [(x, y)]
        for k in range(3):
            x += rnd.uniform(2, 6); y += rnd.uniform(-1.5, 3)
            pts.append((x, y))
        col(p['spec'], 0.30); cx.set_line_width(1.0); cx.move_to(*pts[0])
        for q in pts[1:]: cx.line_to(*q)
        cx.stroke()
        col('#ffd070', 0.45); cx.set_line_width(0.6); cx.move_to(*pts[0])
        for q in pts[1:]: cx.line_to(*q)
        cx.stroke()
    elif r < 0.5:                                         # chips of rock
        for k in range(rnd.randint(2, 4)):
            x, y = at_tile(a, b, rnd.uniform(0.2, 0.8), rnd.uniform(0.2, 0.8))
            poly([(x - 2, y + 1), (x - 0.5, y - 1.2), (x + 2, y), (x + 1.2, y + 1.2)], p['hi'], 0.9)
            poly([(x + 2, y), (x + 1.2, y + 1.2), (x, y + 1.4)], p['seam'], 0.7)
    elif r < 0.62:                                        # ash
        x, y = at_tile(a, b, 0.5, 0.5)
        ell(x, y, 9, 4, '#6a5a58', 0.25)
    elif r < 0.68:                                        # an ember
        x, y = at_tile(a, b, rnd.uniform(0.3, 0.7), rnd.uniform(0.3, 0.7))
        glow(x, y, 4, p['spec'], 0.5); circ(x, y, 0.8, '#ffd070', 0.9)

def d_chasm(a, b, rnd, p, v):
    r = rnd.random()
    if r < 0.22:                                          # a vein
        x, y = at_tile(a, b, rnd.uniform(0.2, 0.4), rnd.uniform(0.2, 0.4))
        pts = [(x, y)]
        for k in range(3):
            x += rnd.uniform(2, 5); y += rnd.uniform(-1.5, 3)
            pts.append((x, y))
        col('#8a5af0', 0.45); cx.set_line_width(1.0); cx.move_to(*pts[0])
        for q in pts[1:]: cx.line_to(*q)
        cx.stroke()
    elif r < 0.42:                                        # stones
        for k in range(rnd.randint(2, 3)):
            x, y = at_tile(a, b, rnd.uniform(0.2, 0.8), rnd.uniform(0.2, 0.8))
            ell(x, y + 0.6, 2.2, 1.1, p['seam'], 0.5)
            ell(x, y, 2.2, 1.1, p['hi'], 0.95)
    elif r < 0.52:                                        # glints
        for k in range(3):
            x, y = at_tile(a, b, rnd.uniform(0.2, 0.8), rnd.uniform(0.2, 0.8))
            circ(x, y, 0.7, '#8afff0', 0.8)
    elif r < 0.60:                                        # moss
        x, y = at_tile(a, b, 0.5, 0.5)
        ell(x, y, 8, 3.6, '#2a7a68', 0.30)
        for k in range(5):
            xx, yy = at_tile(a, b, rnd.uniform(0.25, 0.75), rnd.uniform(0.25, 0.75))
            circ(xx, yy, 0.9, '#5ae8c8', 0.45)

def d_wilds(a, b, rnd, p, v):
    r = rnd.random()
    if r < 0.40:                                          # tufts of grass
        for k in range(rnd.randint(2, 4)):
            x, y = at_tile(a, b, rnd.uniform(0.2, 0.8), rnd.uniform(0.2, 0.8))
            c = rnd.choice(['#63a04c', '#78b458', '#2f5f2a'])
            for s in (-1.4, 0, 1.4): line(x, y + 1, x + s, y - 2.2, c, 0.8, 0.85)
    elif r < 0.54:                                        # flowers
        for k in range(rnd.randint(2, 4)):
            x, y = at_tile(a, b, rnd.uniform(0.2, 0.8), rnd.uniform(0.2, 0.8))
            circ(x, y, 1.1, rnd.choice(['#f4f0d0', '#f0d860', '#e88ab0', '#b08af0']), 0.95); circ(x, y, 0.45, '#8a5a20')
    elif r < 0.66:                                        # clover, darker
        x, y = at_tile(a, b, 0.5, 0.5); ell(x, y, 9, 4, '#2c6a34', 0.40)
        for k in range(5):
            xx, yy = at_tile(a, b, rnd.uniform(0.25, 0.75), rnd.uniform(0.25, 0.75)); circ(xx, yy, 0.9, '#58a850', 0.7)
    elif r < 0.72:                                        # a ring of little toadstools
        x, y = at_tile(a, b, 0.5, 0.5)
        for k in range(6):
            t = k * math.pi / 3 + 0.3; xx, yy = x + 7 * math.cos(t), y + 3.4 * math.sin(t); circ(xx, yy + 0.7, 0.7, '#e8dfc0'); ell(xx, yy - 0.3, 1.3, 0.9, '#e0506a')

FILL_DETAIL = {'abyss': d_abyss, 'orbit': d_orbit, 'ember': d_ember, 'chasm': d_chasm, 'wilds': d_wilds}

for bi, b in enumerate(BIOMES):
    for v in range(FILL_N):
        add('FILL_%s_%d' % (b.upper(), v), FW, FH, lambda bi=bi, v=v: fill_art(bi, v), 0, 0)


# ---------------------------------------------------------------- chunk pieces (diamonds of 4 x 4 tiles)
CW, CH = 128, 64

def chunk_clip(h=CH):
    """the chunk's diamond, pixel exact (device pixels, whatever the level: a diamond of H rows is 2 H wide) and, for h > CH, the
    wall that hangs below it"""
    ox, oy = cx.get_matrix().transform_point(0, 0)
    ox = int(round(ox)); oy = int(round(oy))
    wd = int(round(CW * S)); hd = int(round(CH * S))
    cx.save(); cx.identity_matrix(); cx.new_path()
    for r in range(hd):
        half = 2 * r + 1 if r < hd // 2 else 2 * (hd - 1 - r) + 1
        cx.rectangle(ox + wd // 2 - half, oy + r, 2 * half, 1)
    if h > CH: cx.rectangle(ox, oy + hd, wd, cl(h * S) - hd)       # the wall hangs below the diamond
    cx.restore()
    cx.clip()

def chunk_matrix():
    """chunk tile-space (U, V in 0..4; the top vertex is (0, 0), E is U + 1, S is V + 1) -> sprite pixels"""
    return cairo.Matrix(xx=16, yx=8, xy=-16, yy=8, x0=CW // 2, y0=0)

ARM = {1: (0, -1), 2: (1, 0), 4: (0, 1), 8: (-1, 0)}          # N E S W as (dU, dV)
CTR = (2.0, 2.0)

def arm_path(bit, k, jag=None, rnd=None):
    """the path of one arm from the middle to its port (the middle of the chunk's edge)"""
    dx, dy = ARM[bit]
    nx, ny = -dy, dx
    port = (CTR[0] + 2 * dx, CTR[1] + 2 * dy)
    if jag is None:
        c1 = (CTR[0] + dx * 0.7 + nx * 0.55 * k, CTR[1] + dy * 0.7 + ny * 0.55 * k)
        c2 = (port[0] - dx * 0.7 - nx * 0.25 * k, port[1] - dy * 0.7 - ny * 0.25 * k)
        return ('curve', CTR, c1, c2, port)
    pts = [CTR]
    for i in range(1, jag):
        f = i / jag
        o = rnd.uniform(-0.28, 0.28) if i < jag else 0
        pts.append((CTR[0] + 2 * dx * f + nx * o, CTR[1] + 2 * dy * f + ny * o))
    pts.append(port)
    return ('poly', pts)

def stroke_arms(mask, w, c, a=None, k=1, jag=None, seed=0, cap=cairo.LINE_CAP_ROUND):
    rnd = random.Random(seed)
    cx.set_line_width(w); cx.set_line_cap(cap); cx.set_line_join(cairo.LINE_JOIN_ROUND)
    col(c, a)
    for bit in (1, 2, 4, 8):
        if not mask & bit: continue
        pth = arm_path(bit, k, jag, random.Random(seed * 7 + bit))
        cx.move_to(*CTR)
        if pth[0] == 'curve': cx.curve_to(*pth[2], *pth[3], *pth[4])
        else:
            for q in pth[1][1:]: cx.line_to(*q)
        cx.stroke()
    cx.arc(CTR[0], CTR[1], w * 0.5, 0, 2 * math.pi); cx.fill()

def river_piece(mask):
    def f():
        rnd = random.Random(900 + mask)
        cx.save(); chunk_clip(); cx.transform(chunk_matrix())
        single = bin(mask).count('1') == 1
        stroke_arms(mask, 1.75, '#120a0c', 0.95)                          # the crust
        stroke_arms(mask, 1.50, '#4a1a10')
        stroke_arms(mask, 1.28, '#c43c14')
        stroke_arms(mask, 0.95, '#ff6a1c')
        stroke_arms(mask, 0.50, '#ffb248')
        stroke_arms(mask, 0.18, '#fff0a0', 0.9)
        if single:                                                        # a source: a round pool
            circ(CTR[0], CTR[1], 1.05, '#120a0c'); circ(CTR[0], CTR[1], 0.95, '#c43c14')
            circ(CTR[0], CTR[1], 0.75, '#ff6a1c'); circ(CTR[0], CTR[1], 0.4, '#ffb248')
        for i in range(7):                                                # floating crust and bright specks
            a = rnd.randrange(4)
            bit = 1 << a
            if not mask & bit: continue
            dx, dy = ARM[bit]
            t = rnd.uniform(0.3, 1.9)
            x = CTR[0] + dx * t + rnd.uniform(-0.3, 0.3); y = CTR[1] + dy * t + rnd.uniform(-0.3, 0.3)
            ell(x, y, 0.16, 0.10, '#3a1810', 0.8)
        cx.restore()
    return f

def crack_piece(mask):
    def f():
        cx.save(); chunk_clip(); cx.transform(chunk_matrix())
        stroke_arms(mask, 0.62, '#07060c', 0.55, jag=5, seed=mask)
        stroke_arms(mask, 0.40, '#0b0912', 1.0, jag=5, seed=mask)
        stroke_arms(mask, 0.26, '#1c8f86', 0.9, jag=5, seed=mask)
        stroke_arms(mask, 0.12, '#8afff0', 0.95, jag=5, seed=mask)
        if bin(mask).count('1') == 1:
            circ(CTR[0], CTR[1], 0.40, '#0b0912'); circ(CTR[0], CTR[1], 0.26, '#1c8f86'); circ(CTR[0], CTR[1], 0.12, '#8afff0')
        cx.restore()
    return f

EDGE_H = 22
def edge_piece(mask):
    """the deck's rim and wall; mask is the SCREEN mask: 1 = the up-right edge, 2 = down-right, 4 = down-left, 8 = up-left"""
    def f():
        cx.save()
        # the walls hang below the two lower edges
        for bit, (x0, y0, x1, y1) in [(4, (0, 32, 64, 64)), (2, (64, 64, 128, 32))]:
            if not mask & bit: continue
            base = '#2c3350' if bit == 4 else '#1d2237'
            poly([(x0, y0), (x1, y1), (x1, y1 + EDGE_H), (x0, y0 + EDGE_H)], base)
            # panel seams every 16 px, a lit line under the top edge, lights
            for k in range(1, 4):
                xx = x0 + (x1 - x0) * k / 4; yy = y0 + (y1 - y0) * k / 4
                line(xx, yy, xx, yy + EDGE_H, '#0e1220', 1.0, 0.7)
            line(x0, y0 + 1, x1, y1 + 1, '#8a93b4', 1.0, 0.8)
            line(x0, y0 + 3, x1, y1 + 3, '#0e1220', 1.0, 0.45)
            for k in range(4):
                xx = x0 + (x1 - x0) * (k + 0.5) / 4; yy = y0 + (y1 - y0) * (k + 0.5) / 4 + 9
                rect(xx - 2, yy - 1, 4, 2, '#8fe8ff', 0.8)
                glow(xx, yy, 6, '#8fe8ff', 0.25)
            line(x0, y0 + EDGE_H - 1, x1, y1 + EDGE_H - 1, '#0a0d18', 1.0, 0.8)
            for k in (0, 4):                                              # a rib at each end of the wall
                xx = x0 + (x1 - x0) * k / 4
        cx.transform(chunk_matrix())
        # the lip: a raised border along each edge of the top
        for bit, (ua, va, ub, vb) in [(1, (0, 0, 4, 0.34)), (8, (0, 0, 0.34, 4)), (2, (3.66, 0, 4, 4)), (4, (0, 3.66, 4, 4))]:
            if not mask & bit: continue
            poly([(ua, va), (ub, va), (ub, vb), (ua, vb)], '#8e98bb')
            if bit in (1, 8):
                poly([(ua, va), (ub, va), (ub, vb), (ua, vb)], '#6a7396')
            inner = {1: (0, 0.34, 4, 0.46), 8: (0.34, 0, 0.46, 4), 2: (3.54, 0, 3.66, 4), 4: (0, 3.54, 4, 3.66)}[bit]
            poly([(inner[0], inner[1]), (inner[2], inner[1]), (inner[2], inner[3]), (inner[0], inner[3])], '#1b2034', 0.8)
        cx.restore()
    return f

def void_piece(v):
    def f():
        rnd = random.Random(300 + v)
        cx.save(); chunk_clip()
        g = cairo.LinearGradient(0, 0, 0, CH)
        g.add_color_stop_rgba(0, *hexc('#080716')); g.add_color_stop_rgba(1, *hexc('#0c0a22'))
        cx.set_source(g); cx.paint()
        for i in range(8 + v * 2):
            x, y = rnd.uniform(6, CW - 6), rnd.uniform(4, CH - 4)
            circ(x, y, rnd.choice([0.5, 0.5, 0.7, 1.0]), rnd.choice(['#ffffff', '#cfd8ff', '#ffe6c8']), rnd.uniform(0.35, 1.0))
        if v == 1: glow(40, 30, 30, '#4a2fb0', 0.22)
        if v == 2: glow(90, 34, 26, '#2a5fb0', 0.20)
        cx.restore()
    return f

for mk in range(1, 16): add('RIVER_%d' % mk, CW, CH, river_piece(mk), 64, 0)
for mk in range(1, 16): add('CRACK_%d' % mk, CW, CH, crack_piece(mk), 64, 0)
def brook_piece(mask):                                   # water between banks of reeds (the wilds)
    def f():
        rnd = random.Random(950 + mask)
        cx.save(); chunk_clip(); cx.transform(chunk_matrix())
        stroke_arms(mask, 1.80, '#28522a', 0.55); stroke_arms(mask, 1.56, '#8f8a5a'); stroke_arms(mask, 1.34, '#2a7c94')
        stroke_arms(mask, 1.02, '#3f9fb4'); stroke_arms(mask, 0.46, '#7cd0d8', 0.75)
        if bin(mask).count('1') == 1:                                     # a spring: a round pond
            for r_, c_ in ((1.10, '#8f8a5a'), (0.98, '#2a7c94'), (0.78, '#3f9fb4'), (0.36, '#7cd0d8')): circ(CTR[0], CTR[1], r_, c_)
        for i in range(12):                                               # lily pads, glints
            bit = 1 << rnd.randrange(4)
            if not mask & bit: continue
            dx, dy = ARM[bit]; t = rnd.uniform(0.2, 1.9); o = rnd.uniform(-0.4, 0.4)
            x = CTR[0] + dx * t + dy * o; y = CTR[1] + dy * t + dx * o
            if i % 3 == 0: circ(x, y, 0.15, '#4fa03c'); circ(x, y, 0.05, '#f4b0d0')
            else: line(x - 0.14, y + 0.14, x + 0.10, y - 0.10, '#e0fbff', 0.05, 0.8)
        cx.restore()
    return f
for mk in range(1, 16): add('BROOK_%d' % mk, CW, CH, brook_piece(mk), 64, 0)
EDGE_MASKS = [1, 2, 4, 8, 3, 6, 12, 9]
for mk in EDGE_MASKS: add('EDGE_%d' % mk, CW, CH + EDGE_H, edge_piece(mk), 64, 0)
for v in range(3): add('VOID_%d' % v, CW, CH, void_piece(v), 64, 0)

# ---------------------------------------------------------------- decorations
def D(name, w, h, fn, pad=7):
    """a standing sprite: tile centre at (w/2, h - 8), hotspot on the top vertex of the tile's diamond; `pad` rows
    below the diamond hold the shadow"""
    add(name, w, h + pad, fn, w // 2, h - 16, centre=(w / 2, h - 8))

def shadow_at(x, y, rx, a=0.38, c='#000000'):
    ell(x, y + 1, rx, rx * 0.5, c, a)

def rockc(b, k=0):
    base = {'abyss': ['#5d7884', '#4b6672', '#6c8894'], 'orbit': ['#6a7088'], 'ember': ['#4a3a3c', '#3c2e30', '#54413f'],
            'chasm': ['#4a4562', '#3c384e', '#585375'], 'wilds': ['#8a8a76', '#767664', '#9a9a84']}[b]
    return base[k % len(base)]

# ---- abyss
def a_rock_s():
    rnd = random.Random(11); shadow_at(OX, OY, 12, 0.35)
    prism(OX, OY, 9, 9, 0.55, rockc('abyss'), 6, 0.2, rnd)
def a_rock_m():
    rnd = random.Random(12); shadow_at(OX, OY, 16, 0.35)
    prism(OX - 5, OY, 11, 15, 0.5, rockc('abyss', 1), 7, 0.2, rnd)
    prism(OX + 11, OY + 3, 7, 8, 0.55, rockc('abyss', 2), 6, 0.2, rnd)
def a_rock_l():
    rnd = random.Random(13); shadow_at(OX, OY, 26, 0.35)
    prism(OX - 6, OY + 1, 19, 20, 0.62, rockc('abyss'), 8, 0.2, rnd)
    prism(OX - 4, OY - 14, 12, 18, 0.5, rockc('abyss', 2), 7, 0.2, rnd)
    prism(OX + 16, OY + 3, 8, 9, 0.55, rockc('abyss', 1), 6, 0.2, rnd)
def a_spire():
    rnd = random.Random(14); shadow_at(OX, OY, 12, 0.35)
    prism(OX, OY, 9, 42, 0.18, rockc('abyss', 1), 5, 0.15, rnd)
    prism(OX + 8, OY + 3, 5, 14, 0.25, rockc('abyss', 0), 5, 0.15, rnd)
def a_kelp(frame):
    def f():
        rnd = random.Random(15)
        shadow_at(OX, OY, 12, 0.25)
        for i in range(7):
            x = OX + (i - 3) * 2.6 + rnd.uniform(-1, 1)
            hh = rnd.uniform(26, 50)
            sw = (5 if (i + frame) % 2 else -5) * rnd.uniform(0.6, 1.2) * (1 if frame == 0 else -0.8)
            blade(x, OY + 1 + (i % 2), hh, sw, 4.2, ['#1f6b52', '#2c8a64', '#3aa878'][i % 3])
        for i in range(3):
            x = OX + (i - 1) * 8
            circ(x, OY + 1, 2.2, '#16503f')
    return f
def a_vent():
    rnd = random.Random(16); shadow_at(OX, OY, 16, 0.4)
    prism(OX, OY + 1, 15, 9, 0.5, '#2a3a44', 7, 0.2, rnd)
    prism(OX, OY - 5, 6.5, 32, 0.72, '#26262e', 6, 0.12, rnd, cap=False)
    ell(OX, OY - 37, 4.6, 2.3, '#10101a'); ell(OX, OY - 37, 3.2, 1.6, '#ff8a3a', 0.95)
    for i in range(3):
        ell(OX + (i - 1) * 1.5 + i, OY - 44 - i * 7, 4 + i * 1.3, 2.4 + i * 0.7, '#0d1f2a', 0.45 - i * 0.1)
def a_coral():
    rnd = random.Random(17); shadow_at(OX, OY, 12, 0.3)
    def branch(x, y, ang, ln, wd, c, d):
        x2 = x + math.cos(ang) * ln; y2 = y + math.sin(ang) * ln
        line(x, y, x2, y2, c, wd, 0.95)
        if d > 0:
            branch(x2, y2, ang + rnd.uniform(0.3, 0.7), ln * 0.7, wd * 0.75, c, d - 1)
            branch(x2, y2, ang - rnd.uniform(0.3, 0.7), ln * 0.7, wd * 0.75, c, d - 1)
        else:
            circ(x2, y2, wd * 0.9, '#ffd0c0', 0.95)
    cx.set_line_cap(cairo.LINE_CAP_ROUND)
    for k, c in enumerate(['#d8506f', '#f08a62', '#c0457a']):
        branch(OX + (k - 1) * 7, OY, -math.pi / 2 + (k - 1) * 0.35, 9, 2.4, c, 2)
def a_wreck():
    rnd = random.Random(18)
    shadow_at(OX, OY - 2, 40, 0.38)
    # the hull lies along the tile's u axis
    ibox(-1.45, 1.45, -0.34, 0.34, 0, 9, '#4d4348')
    ibox(-1.45, -0.5, -0.34, 0.34, 9, 13, '#5a4d4a')
    for k in range(6):                                              # ribs standing out of the broken deck
        u = -0.4 + k * 0.32
        x0, y0 = P(u, 0.0, 9); line(x0, y0, x0 + rnd.uniform(-1, 1), y0 - rnd.uniform(8, 15), '#3a3036', 2.0)
    icyl(-0.9, 0.0, 0.22, 13, 30, '#5c5058')                         # a funnel
    ell(*P(-0.9, 0.0, 30), 4.6, 2.3, '#16121a')
    x0, y0 = P(0.9, 0.0, 9); line(x0, y0, x0 + 14, y0 - 22, '#3a3036', 2.0)     # a snapped mast
    for k in range(9):                                              # algae and rust
        x, y = P(rnd.uniform(-1.3, 1.3), 0.34, rnd.uniform(1, 8)); ell(x, y, 3, 1.6, rnd.choice(['#2c8a64', '#8a4a2a']), 0.6)
def ibox(u0, u1, v0, v1, z0, z1, c, top=True):
    t, l, r = faces(c)
    quad([P(u0, v1, z0), P(u1, v1, z0), P(u1, v1, z1), P(u0, v1, z1)], l)
    quad([P(u1, v1, z0), P(u1, v0, z0), P(u1, v0, z1), P(u1, v1, z1)], r)
    if top: quad([P(u0, v0, z1), P(u1, v0, z1), P(u1, v1, z1), P(u0, v1, z1)], t)
def icyl(u, v, rho, z0, z1, c):
    t, l, r = faces(c)
    x0, y0 = P(u, v, z0); x1, y1 = P(u, v, z1)
    rx, ry = 22.6 * rho, 11.3 * rho
    ell(x0, y0, rx, ry, r)
    g = cairo.LinearGradient(x0 - rx, 0, x0 + rx, 0)
    g.add_color_stop_rgba(0, *hexc(mix(l, t, 0.15))); g.add_color_stop_rgba(0.45, *hexc(l))
    g.add_color_stop_rgba(1, *hexc(r))
    cx.set_source(g); cx.rectangle(x0 - rx, y1, 2 * rx, y0 - y1); cx.fill()
    ell(x1, y1, rx, ry, t)

D('ABYSS_ROCK_S', 32, 28, a_rock_s)
D('ABYSS_ROCK_M', 44, 38, a_rock_m)
D('ABYSS_ROCK_L', 64, 62, a_rock_l, pad=12)
D('ABYSS_KELP_0', 40, 64, a_kelp(0))
D('ABYSS_KELP_1', 40, 64, a_kelp(1))
D('ABYSS_VENT', 36, 72, a_vent)
D('ABYSS_CORAL', 36, 40, a_coral)
D('ABYSS_WRECK', 104, 66, a_wreck, pad=20)
D('ABYSS_SPIRE', 36, 60, a_spire)

# ---- orbit
STEEL = '#7a84a6'
def o_ant():
    shadow_at(OX, OY, 8, 0.4)
    prism(OX, OY, 5, 3, 0.8, '#59627f', 6, 0.05)
    prism(OX, OY - 1, 2.0, 50, 0.6, STEEL, 4, 0.0, cap=False)
    for z in (14, 26, 38):
        x, y = P(0, 0, z); line(x - 7 + z * 0.08, y, x + 7 - z * 0.08, y - 1, '#9fa8c8', 1.2)
    x, y = P(0, 0, 52); circ(x, y, 2.6, '#ff4a4a'); circ(x, y, 1.2, '#ffd0d0')
def o_dish():
    shadow_at(OX, OY, 14, 0.4)
    icyl(0, 0, 0.35, 0, 9, '#59627f')
    x, y = P(0, 0, 24)
    cx.save(); cx.translate(x, y); cx.rotate(-0.35)
    ell(1, 2, 17, 10.5, '#3a4260'); ell(0, 0, 17, 10.5, '#c4cce8'); ell(0.5, 0.8, 14.5, 8.8, '#8b95b8')
    ell(1, 1.4, 6, 3.6, '#5a648a')
    cx.restore()
    line(x, y, x + 3, y - 11, '#c4cce8', 1.4); circ(x + 3, y - 11, 1.8, '#ffd070')
def o_solar():
    shadow_at(OX, OY - 2, 26, 0.38)
    for sgn, (ua, ub) in enumerate([(-0.85, -0.05), (0.05, 0.85)]):
        pts = [P(ua, 0.1, 9), P(ub, 0.1, 9), P(ub, -0.1, 28), P(ua, -0.1, 28)]
        poly(pts, '#1e357a'); 
        for k in range(1, 4):
            f = k / 4
            line(*(pts[0][0] + (pts[1][0] - pts[0][0]) * f, pts[0][1] + (pts[1][1] - pts[0][1]) * f),
                 *(pts[3][0] + (pts[2][0] - pts[3][0]) * f, pts[3][1] + (pts[2][1] - pts[3][1]) * f), '#7f9cf0', 0.8, 0.7)
        for k in range(1, 3):
            f = k / 3
            line(pts[0][0] + (pts[3][0] - pts[0][0]) * f, pts[0][1] + (pts[3][1] - pts[0][1]) * f,
                 pts[1][0] + (pts[2][0] - pts[1][0]) * f, pts[1][1] + (pts[2][1] - pts[1][1]) * f, '#7f9cf0', 0.8, 0.7)
        cx.set_line_width(1.2); col('#a9b2d0'); cx.move_to(*pts[0]); [cx.line_to(*q) for q in pts[1:]]; cx.close_path(); cx.stroke()
        poly([pts[3], pts[2], (pts[2][0], pts[2][1] - 0.5), (pts[3][0], pts[3][1] - 0.5)], '#ffffff', 0.5)
    x, y = P(0, 0, 0); line(x, y, x, y - 12, '#59627f', 2.2)
def o_crate():
    shadow_at(OX, OY, 18, 0.4)
    ibox(-0.45, 0.05, -0.35, 0.35, 0, 15, '#c07a3a')
    x0, y0 = P(-0.45, 0.35, 8); x1, y1 = P(0.05, 0.35, 8); line(x0, y0, x1, y1, '#8a521e', 1.4)
    ibox(0.0, 0.5, -0.3, 0.3, 0, 12, '#4a7aa8')
    ibox(-0.25, 0.2, -0.2, 0.25, 15, 25, '#8aa04a')
    x0, y0 = P(0.5, 0.3, 6); x1, y1 = P(0.5, -0.3, 6); line(x0, y0, x1, y1, '#2f5278', 1.4)
def o_tank():
    shadow_at(OX, OY, 20, 0.4)
    icyl(0, 0, 0.78, 0, 24, '#9099b8')
    for z in (6, 16):
        x, y = P(0, 0, z); ell(x, y, 17.5, 8.8, '#5a648a', 0.55)
    x, y = P(0, 0, 24); ell(x, y, 8, 4, '#c4cce8'); circ(x, y - 1.5, 2.2, '#59627f')
def o_tower():
    shadow_at(OX, OY, 12, 0.4)
    legs = [(-0.2, -0.2), (0.2, -0.2), (0.2, 0.2), (-0.2, 0.2)]
    top = [(-0.04, -0.04), (0.04, -0.04), (0.04, 0.04), (-0.04, 0.04)]
    for (lu, lv), (tu, tv) in sorted(zip(legs, top), key=lambda q: q[0][0] + q[0][1]):
        x0, y0 = P(lu, lv, 0); x1, y1 = P(tu, tv, 68); line(x0, y0, x1, y1, '#8a93b4', 1.8)
    for z in (10, 24, 38, 52):
        f = z / 68; s = 0.2 - 0.16 * f
        cp = [P(-s, -s, z), P(s, -s, z), P(s, s, z), P(-s, s, z)]
        col('#59627f'); cx.set_line_width(1.0); cx.move_to(*cp[0]); [cx.line_to(*q) for q in cp[1:]]; cx.close_path(); cx.stroke()
        x0, y0 = P(-s, s, z); x1, y1 = P(s * 0.9, s, z + 14); line(x0, y0, x1, y1, '#59627f', 1.0)
    x, y = P(0, 0, 70); circ(x, y, 2.4, '#ffe08a'); circ(x, y, 1.1, '#ffffff')
def o_pad():
    # a landing pad: 2 x 2 tiles, flat
    x, y = OX, OY
    poly([P(-0.5, -0.5), P(1.5, -0.5), P(1.5, 1.5), P(-0.5, 1.5)], '#2a3148')
    pts = [P(-0.42, -0.42), P(1.42, -0.42), P(1.42, 1.42), P(-0.42, 1.42)]
    col('#e8c040'); cx.set_line_width(1.6); cx.move_to(*pts[0]); [cx.line_to(*q) for q in pts[1:]]; cx.close_path(); cx.stroke()
    cx.save(); cx.translate(*P(0.5, 0.5)); cx.scale(1, 0.5)
    col('#e8c040'); cx.set_line_width(2.4); cx.arc(0, 0, 17, 0, 2 * math.pi); cx.stroke()
    cx.restore()
    for (a0, b0, a1, b1) in [(0.28, 0.25, 0.28, 0.75), (0.72, 0.25, 0.72, 0.75), (0.28, 0.5, 0.72, 0.5)]:
        x0, y0 = P(a0, b0); x1, y1 = P(a1, b1); line(x0, y0, x1, y1, '#e8c040', 2.6)
    for (a0, b0) in [(-0.3, -0.3), (1.3, -0.3), (1.3, 1.3), (-0.3, 1.3)]:
        x0, y0 = P(a0, b0); circ(x0, y0, 1.4, '#8fe8ff'); glow(x0, y0, 6, '#8fe8ff', 0.3)
def o_light():
    shadow_at(OX, OY, 7, 0.4)
    prism(OX, OY, 3, 2, 0.8, '#59627f', 6, 0.05)
    prism(OX, OY - 1, 1.5, 24, 0.7, STEEL, 4, 0.0, cap=False)
    x, y = P(0, 0, 25); ell(x, y, 5, 2.6, '#c4cce8'); ell(x, y - 1, 3.4, 1.7, '#fff6c0')

D('ORBIT_ANT', 24, 72, o_ant)
D('ORBIT_DISH', 44, 56, o_dish)
D('ORBIT_SOLAR', 68, 60, o_solar, pad=12)
D('ORBIT_CRATE', 44, 52, o_crate)
D('ORBIT_TANK', 40, 52, o_tank)
D('ORBIT_TOWER', 32, 88, o_tower)
add('ORBIT_PAD', 72, 40, o_pad, 36, 4, centre=(36, 12))
D('ORBIT_LIGHT', 20, 44, o_light)

# ---- ember
def e_rock_s():
    rnd = random.Random(31); shadow_at(OX, OY, 12, 0.4)
    prism(OX, OY, 9, 10, 0.6, rockc('ember'), 6, 0.2, rnd)
    x, y = P(0.1, 0.2, 1); line(x - 3, y, x + 3, y + 1, '#ff7a2a', 1.0, 0.7)
def e_rock_l():
    rnd = random.Random(32); shadow_at(OX, OY, 24, 0.4)
    for (dx, dy, rx, hh, k) in [(-12, -2, 8, 16, 0), (10, -1, 8, 22, 1), (-2, 3, 9, 30, 2), (-16, 6, 6, 10, 1), (16, 6, 6, 12, 0), (4, -8, 7, 34, 1)]:
        prism(OX + dx, OY + dy, rx, hh, 1.0, rockc('ember', k), 6, 0.05, rnd)
def e_spire():
    rnd = random.Random(33); shadow_at(OX, OY, 12, 0.4)
    prism(OX, OY, 9, 50, 0.12, '#2a2230', 5, 0.15, rnd)
    prism(OX + 9, OY + 3, 5, 18, 0.2, '#352a3a', 5, 0.15, rnd)
    x, y = P(-0.08, 0.0, 34); line(x - 1, y + 14, x + 1, y - 10, '#b8a0d8', 1.2, 0.45)
def e_cone():
    rnd = random.Random(34); shadow_at(OX, OY, 48, 0.4)
    prism(OX, OY, 46, 66, 0.12, '#52403f', 13, 0.05, rnd, cap=False)
    x, y = OX, OY - 66
    ell(x, y, 8, 4, '#241a1c'); ell(x, y + 0.5, 6, 3, '#ff6a1c'); ell(x, y + 1, 3.6, 1.8, '#ffd070')
    for sx in (-1, 1):
        for k in range(2):
            x0 = x + sx * (3 + k * 4); line(x0, y + 3, x0 + sx * (6 + k * 9), y + 34 + k * 14, '#ff6a1c', 1.6, 0.85)
            line(x0, y + 3, x0 + sx * (6 + k * 9), y + 34 + k * 14, '#ffd070', 0.6, 0.8)
    for i in range(4):
        ell(x + 6 + i * 4, y - 6 - i * 9, 6 + i * 2.4, 3.6 + i * 1.2, '#2a1c1e', 0.55 - i * 0.1)
def e_fuma():
    rnd = random.Random(35); shadow_at(OX, OY, 14, 0.4)
    prism(OX, OY, 11, 8, 0.55, rockc('ember', 1), 7, 0.2, rnd)
    ell(OX, OY - 8, 4.2, 2.1, '#1a1012'); ell(OX, OY - 8, 3, 1.5, '#ff6a1c', 0.95)
    for i in range(3):
        ell(OX + 1 + i * 1.4, OY - 14 - i * 6, 3 + i * 1.5, 2 + i * 0.8, '#d8c8c0', 0.28 - i * 0.06)
def e_pool():
    x, y = OX, OY
    ell(*P(0.5, 0.5), 30, 15, '#120a0c'); ell(*P(0.5, 0.5), 27, 13.4, '#4a1a10'); ell(*P(0.5, 0.5), 24, 12, '#c43c14')
    ell(*P(0.5, 0.5), 18, 9, '#ff6a1c'); ell(*P(0.5, 0.5), 10, 5, '#ffb248'); ell(*P(0.5, 0.5), 4, 2, '#fff0a0')
    for (a0, b0) in [(0.1, 0.3), (0.8, 0.7), (0.4, 0.9)]:
        ell(*P(a0, b0), 3, 1.5, '#3a1810', 0.8)
def e_tree():
    rnd = random.Random(36); shadow_at(OX, OY, 10, 0.35)
    def br(x, y, ang, ln, wd, d):
        x2 = x + math.cos(ang) * ln; y2 = y + math.sin(ang) * ln
        line(x, y, x2, y2, '#1c1214', wd, 1.0)
        if d > 0:
            br(x2, y2, ang + rnd.uniform(0.35, 0.8), ln * 0.72, wd * 0.7, d - 1)
            br(x2, y2, ang - rnd.uniform(0.35, 0.8), ln * 0.72, wd * 0.7, d - 1)
    cx.set_line_cap(cairo.LINE_CAP_ROUND)
    br(OX, OY, -math.pi / 2 + 0.1, 14, 3.0, 3)
    br(OX + 1, OY - 6, -math.pi / 2 + 0.7, 6, 1.6, 1)

D('EMBER_ROCK_S', 34, 30, e_rock_s)
D('EMBER_ROCK_L', 60, 62, e_rock_l, pad=12)
D('EMBER_SPIRE', 36, 68, e_spire)
D('EMBER_CONE', 108, 112, e_cone, pad=26)
D('EMBER_FUMA', 36, 48, e_fuma)
add('EMBER_POOL', 72, 38, e_pool, 36, 4, centre=(36, 11))
D('EMBER_TREE', 40, 60, e_tree)

# ---- chasm
def crystal(x, y, rx, hh, c, rnd):
    prism(x, y, rx, hh, 0.12, c, 6, 0.1, rnd, twist=0.3)
def c_crys_a():
    rnd = random.Random(41); shadow_at(OX, OY, 15, 0.4)
    glow(OX, OY - 14, 22, '#3affd0', 0.22)
    for (dx, dy, rx, hh) in [(-8, 1, 6, 22), (9, 2, 6, 18), (0, -3, 8, 38), (-2, 5, 5, 12)]:
        crystal(OX + dx, OY + dy, rx, hh, '#3ac8b0', rnd)
def c_crys_b():
    rnd = random.Random(42); shadow_at(OX, OY, 14, 0.4)
    glow(OX, OY - 12, 20, '#a070ff', 0.22)
    for (dx, dy, rx, hh) in [(-7, 1, 6, 16), (8, 2, 6, 24), (-1, -3, 7, 30)]:
        crystal(OX + dx, OY + dy, rx, hh, '#8a5af0', rnd)
def c_stalag():
    rnd = random.Random(43); shadow_at(OX, OY, 13, 0.4)
    prism(OX, OY, 10, 50, 0.07, '#4a4560', 7, 0.12, rnd)
    prism(OX + 11, OY + 3, 5, 16, 0.12, '#3c384e', 5, 0.15, rnd)
    x, y = P(-0.1, 0.0, 20); line(x - 2, y + 20, x + 1, y - 12, '#ffffff', 1.0, 0.12)
def c_fungus():
    rnd = random.Random(44); shadow_at(OX, OY, 14, 0.35)
    glow(OX, OY - 12, 20, '#5ae8c8', 0.2)
    for (dx, dy, hh, rr) in [(-9, 1, 14, 8), (6, 2, 20, 10), (-1, -3, 10, 6), (12, 3, 9, 5)]:
        x, y = OX + dx, OY + dy
        line(x, y, x + rnd.uniform(-1, 1), y - hh, '#b8e8d8', 2.2)
        ell(x, y - hh + 1.4, rr, rr * 0.5, '#1c7a68'); ell(x, y - hh, rr, rr * 0.5, '#5ae8c8')
        for k in range(3): circ(x + rnd.uniform(-rr * 0.6, rr * 0.6), y - hh - rnd.uniform(0, 1.2), 0.9, '#d8fff4', 0.9)
def c_rocks():
    rnd = random.Random(45); shadow_at(OX, OY, 15, 0.4)
    prism(OX - 4, OY, 10, 12, 0.55, rockc('chasm'), 7, 0.2, rnd)
    prism(OX + 10, OY + 3, 7, 8, 0.55, rockc('chasm', 1), 6, 0.2, rnd)
    prism(OX - 12, OY + 3, 5, 6, 0.55, rockc('chasm', 2), 6, 0.2, rnd)
def c_column():
    rnd = random.Random(46); shadow_at(OX, OY, 18, 0.4)
    prism(OX, OY, 15, 44, 0.46, '#4a4560', 8, 0.1, rnd)
    prism(OX, OY - 42, 7.5, 40, 0.55, '#4a4560', 8, 0.1, rnd, cap=False)
    x, y = P(-0.1, 0.0, 44); line(x - 3, y + 30, x + 1, y - 30, '#ffffff', 1.0, 0.10)

D('CHASM_CRYS_A', 44, 64, c_crys_a)
D('CHASM_CRYS_B', 40, 56, c_crys_b)
D('CHASM_STALAG', 36, 68, c_stalag)
D('CHASM_FUNGUS', 40, 44, c_fungus)
D('CHASM_ROCKS', 44, 36, c_rocks)
D('CHASM_COLUMN', 48, 104, c_column, pad=12)

# ---- wilds: trees, toadstools as tall as houses, and the plants that bite
def ball(x, y, r, c, hl=0.35):
    circ(x, y, r, shade(c, 0.62)); circ(x - r * 0.10, y - r * 0.12, r * 0.88, c); circ(x - r * 0.30, y - r * 0.34, r * 0.50, mix(c, '#e8ffb0', hl))
def w_tree():
    shadow_at(OX, OY, 19, 0.34)
    poly([(OX - 3, OY + 1), (OX - 1.8, OY - 22), (OX + 1.8, OY - 22), (OX + 3.4, OY + 1.4)], '#6a4a2c'); poly([(OX + 0.6, OY + 1), (OX + 0.6, OY - 22), (OX + 1.8, OY - 22), (OX + 3.4, OY + 1.4)], '#4a321c')
    for dx, dy, r, c in ((-10, -25, 10, '#2f7a34'), (10, -24, 10.5, '#2a6e30'), (0, -21, 9.5, '#357f38'), (-4, -36, 11, '#3f9440'), (7, -35, 9, '#368a3a'), (1, -44, 8, '#4aa448')): ball(OX + dx, OY + dy, r, c)
    for dx, dy in ((-12, -22), (9, -19), (2, -33), (-5, -42), (11, -30)): circ(OX + dx, OY + dy, 1.3, '#f0a03a')
def w_palm():
    shadow_at(OX, OY, 15, 0.30)
    col('#7a5a34'); cx.set_line_width(4); cx.set_line_cap(cairo.LINE_CAP_ROUND); cx.move_to(OX, OY); cx.curve_to(OX - 1, OY - 14, OX + 2, OY - 28, OX + 5, OY - 40); cx.stroke()
    x, y = OX + 5, OY - 40
    for k, (a, l) in enumerate([(-2.9, 19), (-2.3, 17), (-1.57, 15), (-0.8, 17), (-0.2, 19), (0.35, 15), (2.8, 15)]):
        ex, ey = x + l * math.cos(a), y + l * 0.75 * math.sin(a) + 6; mx, my = (x + ex) / 2, (y + ey) / 2 - 6
        col(['#2f8a3c', '#3fa048', '#57b850'][k % 3]); cx.move_to(x, y); cx.curve_to(mx, my - 2, mx, my - 2, ex, ey); cx.curve_to(mx, my + 4, mx, my + 4, x, y + 1.5); cx.fill()
    for dx in (-2, 1.5): circ(x + dx, y + 2.6, 2, '#c8503a')
def toadstool(x, y, h, r, c, s='#e6dcc0'):
    poly([(x - r * 0.24, y + 1), (x - r * 0.15, y - h), (x + r * 0.15, y - h), (x + r * 0.26, y + 1)], s); poly([(x + r * 0.05, y + 1), (x + r * 0.04, y - h), (x + r * 0.15, y - h), (x + r * 0.26, y + 1)], shade(s, 0.74))
    ell(x, y - h * 0.62, r * 0.32, r * 0.14, shade(s, 0.92)); ell(x, y - h, r, r * 0.36, shade(c, 0.5)); ell(x, y - h + r * 0.05, r * 0.78, r * 0.24, shade(s, 0.82))
    cx.save(); cx.translate(x, y - h); cx.scale(r, r * 0.78); col(shade(c, 0.78)); cx.arc(0, 0, 1, math.pi, 2 * math.pi); cx.fill(); cx.restore()
    cx.save(); cx.translate(x - r * 0.10, y - h - r * 0.06); cx.scale(r * 0.84, r * 0.66); col(c); cx.arc(0, 0, 1, math.pi, 2 * math.pi); cx.fill(); cx.restore()
    for (dx, dy, q) in ((-0.5, 0.22, 0.13), (-0.08, 0.48, 0.15), (0.42, 0.30, 0.12), (-0.28, 0.60, 0.07), (0.14, 0.18, 0.09)): ell(x + dx * r, y - h - dy * r, q * r, q * r * 0.7, '#fff2dc')
def w_shroom():
    shadow_at(OX, OY, 17, 0.36); toadstool(OX + 12, OY - 2, 18, 9, '#e8703a'); toadstool(OX - 4, OY + 1, 34, 17, '#d8405a'); toadstool(OX + 8, OY + 5, 8, 5, '#d8405a')
def w_shroom_b():
    shadow_at(OX, OY, 24, 0.36); toadstool(OX, OY, 66, 27, '#8a4a9a'); toadstool(OX - 17, OY + 3, 22, 10, '#b060b0'); toadstool(OX + 16, OY + 4, 15, 8, '#8a4a9a')
def w_puff():
    shadow_at(OX, OY, 16, 0.32)
    for dx, dy, r in ((-9, 1, 8), (9, 2, 7), (0, -3, 11), (2, 5, 5)):
        ball(OX + dx, OY + dy - r * 0.8, r, '#b8c86a', 0.5); ell(OX + dx, OY + dy - r * 1.62, r * 0.3, r * 0.13, '#4a4a1c')
    for dx, dy, r in ((-9, -22, 2.4), (1, -29, 3), (8, -24, 2), (4, -35, 1.6)): circ(OX + dx, OY + dy, r, '#e8f08a', 0.4)
def w_trap():                                                           # a flytrap the size of a hut, jaws open
    shadow_at(OX, OY, 18, 0.36)
    for k, (a, l) in enumerate([(2.7, 17), (0.4, 17), (3.4, 14), (-0.2, 14), (1.5, 9)]):
        ex, ey = OX + l * math.cos(a), OY + l * 0.5 * math.sin(a); poly([(OX - 3, OY - 2), (ex, ey), (OX + 3, OY)], ['#2f7a34', '#3f9440', '#2a6e30'][k % 3])
    for sx, lean, hh in ((-1, -9, 22), (1, 9, 27)):
        col('#3f8a34'); cx.set_line_width(3.4); cx.set_line_cap(cairo.LINE_CAP_ROUND); cx.move_to(OX, OY - 1); cx.curve_to(OX, OY - hh * 0.5, OX + lean, OY - hh * 0.5, OX + lean, OY - hh); cx.stroke()
        x, y = OX + lean, OY - hh
        for d in (-1, 1):
            cx.save(); cx.translate(x, y); cx.rotate(d * 0.62)
            cx.save(); cx.scale(5.4, 11); cx.translate(0, -0.8); col('#4fa03c'); cx.arc(0, 0, 1, 0, 2 * math.pi); cx.fill(); cx.restore()
            cx.save(); cx.scale(3.8, 8.8); cx.translate(-d * 0.22, -1.0); col('#c8304e'); cx.arc(0, 0, 1, 0, 2 * math.pi); cx.fill(); cx.restore()
            for q in range(5): line(-d * (3.2 - abs(q - 2) * 0.5), -4 - q * 3, -d * (7.2 - abs(q - 2) * 0.6), -5 - q * 3, '#fff6d8', 0.9)
            cx.restore()
        circ(x, y - 2, 1.5, '#ffe25a')
def w_vine():                                                           # strangler vines, coiled and thorny
    shadow_at(OX, OY, 14, 0.34)
    for x0, h, b_, w in ((-8, 34, 9, 4.4), (7, 44, -10, 5), (0, 22, 7, 3.6)):
        for ww, c in ((w, '#1f4a20'), (w * 0.5, '#4f9a3c')):
            col(c); cx.set_line_width(ww); cx.set_line_cap(cairo.LINE_CAP_ROUND); cx.move_to(OX + x0, OY + 1)
            cx.curve_to(OX + x0 - b_, OY - h * 0.45, OX + x0 + b_, OY - h * 0.65, OX + x0 + b_ * 0.8, OY - h); cx.curve_to(OX + x0 + b_ * 0.7, OY - h - 9, OX + x0 - b_ * 0.3, OY - h - 7, OX + x0 + b_ * 0.1, OY - h + 2); cx.stroke()
        for q in range(4):
            y = OY - h * (0.2 + 0.2 * q); x = OX + x0 + (-1 if q < 2 else 1) * b_ * 0.25; poly([(x - 1, y), (x + (4.6 if q % 2 else -4.6), y - 2), (x + 1, y + 1.6)], '#d8e89a')
        circ(OX + x0 + b_ * 0.1, OY - h + 2, 2.4, '#e0508a')
def w_rock():
    rnd = random.Random(55); shadow_at(OX, OY, 15, 0.34)
    prism(OX - 4, OY, 11, 13, 0.55, rockc('wilds'), 7, 0.2, rnd); prism(OX + 10, OY + 3, 7, 8, 0.55, rockc('wilds', 1), 6, 0.2, rnd)
    ell(OX - 5, OY - 13, 5.5, 2.5, '#5a9a3c', 0.95); ell(OX + 10, OY - 5.4, 3, 1.4, '#5a9a3c', 0.95)
D('WILDS_TREE', 48, 64, w_tree)
D('WILDS_PALM', 52, 66, w_palm)
D('WILDS_SHROOM', 48, 60, w_shroom)
D('WILDS_SHROOM_B', 60, 100, w_shroom_b, pad=12)
D('WILDS_PUFF', 40, 48, w_puff)
D('WILDS_TRAP', 46, 58, w_trap)
D('WILDS_VINE', 44, 64, w_vine)
D('WILDS_ROCK', 44, 36, w_rock)

# ---------------------------------------------------------------- glow, ring
def glow_sprite():
    g = cairo.RadialGradient(16, 16, 0, 16, 16, 16)
    g.add_color_stop_rgba(0, 1, 1, 1, 0.95); g.add_color_stop_rgba(0.35, 1, 1, 1, 0.45)
    g.add_color_stop_rgba(1, 1, 1, 1, 0.0)
    cx.set_source(g); cx.rectangle(0, 0, 32, 32); cx.fill()
add('GLOW', 32, 32, glow_sprite, 16, 16)

# the dome's foundation: a grey strip, "outward" up; the game tints it
RING_W, RING_H, RING_Y = 32, 24, 12
def ring_strip():
    rect(0, 3, RING_W, 2, '#303030')                   # outer edge
    rect(0, 5, RING_W, 2, '#f0f0f0')                   # lit lip
    rect(0, 7, RING_W, 8, '#b4b4b4')                   # the body
    for x in range(4, RING_W, 8): circ(x + 1, 10.5, 1.1, '#8c8c8c')       # bolts
    rect(0, 15, RING_W, 2, '#707070')                  # inner edge, in shade
    rect(0, 17, RING_W, 1, '#202020')
add('RING', RING_W, RING_H, ring_strip, RING_W // 2, RING_Y)


# ---------------------------------------------------------------- the maps
# A chunk (cx, cy) covers tiles 4cx .. 4cx+3, 4cy .. 4cy+3 of the map plane (the colony's 48 x 36 tiles are chunks 0..11
# by 0..8); the maps reach beyond them as far as the camera can ever look, in any of the four rotations.
CX0, CX1, CY0, CY1 = -8, 19, -10, 18
TW, TH = CX1 - CX0 + 1, CY1 - CY0 + 1
DOME_C = (24.5, 18.5)                                   # the dome's centre, in tiles
# decoration types: per biome up to 8: (sprite, footprint class, weight; glow (dx, z above the tile centre, colour, alpha, scale, mode))
BIG = 5.2                                               # distance to keep from other things, in tiles, for big sprites

DECOR = {
 'abyss': [('ROCK_S', 3.2, 3, None), ('ROCK_M', 3.4, 3, None), ('ROCK_L', BIG, 1.2, None), ('KELP_0', 3.2, 4, None),
           ('VENT', 4.0, 0.7, (0, 37, (255, 150, 70), 0.55, 0.9, 0)), ('CORAL', 3.2, 1.6, None), ('WRECK', 6.5, 0.0, None),
           ('SPIRE', 3.4, 1.3, None)],
 'orbit': [('ANT', 3.4, 2.2, (0, 52, (255, 70, 70), 0.9, 0.7, 1)), ('DISH', 3.6, 1.6, None), ('SOLAR', 4.4, 2.0, None),
           ('CRATE', 3.4, 3.0, None), ('TANK', 3.6, 2.0, None), ('TOWER', 3.6, 1.0, (0, 70, (255, 230, 150), 0.8, 0.8, 0)),
           ('PAD', 5.0, 0.8, None), ('LIGHT', 3.0, 2.0, (0, 25, (255, 246, 190), 0.55, 1.0, 0))],
 'ember': [('ROCK_S', 3.2, 3.5, None), ('ROCK_L', BIG, 1.6, None), ('SPIRE', 3.4, 2.0, None),
           ('CONE', 7.0, 0.0, (0, 66, (255, 140, 50), 0.8, 1.6, 0)),
           ('FUMA', 3.6, 1.6, (0, 8, (255, 120, 40), 0.55, 1.0, 0)), ('POOL', 5.0, 0.9, (0, 4, (255, 120, 40), 0.55, 2.0, 0)),
           ('TREE', 3.2, 2.0, None)],
 'chasm': [('CRYS_A', 3.6, 2.4, (0, 24, (60, 255, 208), 0.55, 1.6, 0)), ('CRYS_B', 3.6, 2.0, (0, 20, (170, 120, 255), 0.55, 1.5, 0)),
           ('STALAG', 3.4, 2.4, None), ('FUNGUS', 3.4, 2.4, (0, 18, (90, 232, 200), 0.45, 1.5, 0)),
           ('ROCKS', 3.2, 2.0, None), ('COLUMN', 6.0, 0.0, None)],
 'wilds': [('TREE', 3.2, 6.0, None), ('PALM', 3.2, 2.4, None), ('SHROOM', 3.6, 2.0, None), ('SHROOM_B', 6.0, 0.0, None),
           ('PUFF', 3.4, 1.4, (0, 22, (240, 250, 130), 0.40, 1.3, 0)), ('TRAP', 3.6, 1.8, None), ('VINE', 3.4, 1.8, None),
           ('ROCK', 3.2, 1.4, None)],
}
# rare, big things are placed by hand-picked chance below
RARE = {'abyss': {'WRECK': 3}, 'orbit': {}, 'ember': {'CONE': 6}, 'chasm': {'COLUMN': 7}, 'wilds': {'SHROOM_B': 8}}

def cidx(cx_, cy_): return (cy_ - CY0) * TW + (cx_ - CX0)
def in_grid(cx_, cy_): return CX0 <= cx_ <= CX1 and CY0 <= cy_ <= CY1
def cdist(cx_, cy_):
    return math.hypot(4 * cx_ + 2 - DOME_C[0], 4 * cy_ + 2 - DOME_C[1])

def walk_network(mask, rnd, start, d, maxlen, ring, spread, excl, stop_join=True):
    """a river or crack: a walk over the chunks that keeps near distance `ring` from the dome; sets the connection bits"""
    pos = start
    dirs = [(0, -1), (1, 0), (0, 1), (-1, 0)]
    bit = {(0, -1): 1, (1, 0): 2, (0, 1): 4, (-1, 0): 8}
    opp = {1: 4, 2: 8, 4: 1, 8: 2}
    di = dirs.index(d)
    if mask[cidx(*pos)] == 0: pass
    first = True
    for step in range(maxlen):
        cand = []
        for turn, base in ((0, 0.60), (1, 0.2), (-1, 0.2)):
            nd = dirs[(di + turn) % 4]
            nxt = (pos[0] + nd[0], pos[1] + nd[1])
            if in_grid(*nxt) and cdist(*nxt) < excl: continue
            w = base * math.exp(-((cdist(*nxt) - ring) ** 2) / (2 * spread ** 2)) if in_grid(*nxt) else base
            cand.append((w, (di + turn) % 4, nd, nxt))
        if not cand: return
        tot = sum(c[0] for c in cand)
        r = rnd.uniform(0, tot)
        for w, ndi, nd, nxt in cand:
            r -= w
            if r <= 0: break
        di = ndi
        b = bit[nd]
        if not in_grid(*nxt):
            mask[cidx(*pos)] |= b
            return
        joined = mask[cidx(*nxt)] != 0
        mask[cidx(*pos)] |= b
        mask[cidx(*nxt)] |= opp[b]
        pos = nxt
        if joined and stop_join: return

def make_map(bi):
    b = BIOMES[bi]
    rnd = random.Random(7000 + bi)
    mask = [0] * (TW * TH)
    void = [0] * (TW * TH)
    if b == 'ember':
        starts = [((CX0, -3), (1, 0)), ((CX1, 9), (-1, 0)), ((3, CY0), (0, 1)), ((12, CY1), (0, -1)), ((CX0, 12), (1, 0)), ((CX1, -2), (-1, 0))]
        for st, d in starts:
            walk_network(mask, rnd, st, d, 90, 14.5, 4.5, 11.0)
    elif b == 'wilds':
        for st, d in [((CX0, 1), (1, 0)), ((CX1, 5), (-1, 0)), ((6, CY0), (0, 1)), ((4, CY1), (0, -1)), ((CX1, 15), (-1, 0))]:
            walk_network(mask, rnd, st, d, 80, 13.5, 4.0, 10.0)
    elif b == 'chasm':
        for k in range(24):
            st = (rnd.randint(CX0, CX1), rnd.randint(CY0, CY1))
            if cdist(*st) < 8.5: continue
            walk_network(mask, rnd, st, rnd.choice([(0, -1), (1, 0), (0, 1), (-1, 0)]), rnd.randint(3, 9), 11.5, 5.0, 8.5, stop_join=True)
    elif b == 'orbit':
        for cy_ in range(CY0, CY1 + 1):
            for cx_ in range(CX0, CX1 + 1):
                if not (-1 <= cx_ <= 12 and -1 <= cy_ <= 9): void[cidx(cx_, cy_)] = 1
        for cy_ in range(CY0, CY1 + 1):
            for cx_ in range(CX0, CX1 + 1):
                if void[cidx(cx_, cy_)]: continue
                m = 0
                for bit_, (dx, dy) in ((1, (0, -1)), (2, (1, 0)), (4, (0, 1)), (8, (-1, 0))):
                    if in_grid(cx_ + dx, cy_ + dy) and void[cidx(cx_ + dx, cy_ + dy)]: m |= bit_
                mask[cidx(cx_, cy_)] = m
    # decorations
    types = DECOR[b]
    placed = []                                        # (x, y, spacing)
    dec = [None] * (TW * TH)
    order = [(cx_, cy_) for cy_ in range(CY0, CY1 + 1) for cx_ in range(CX0, CX1 + 1)]
    rnd.shuffle(order)
    # clusters: a coarse value noise picks which things are common here
    noise = {}
    def nz(i, j):
        if (i, j) not in noise: noise[(i, j)] = random.Random(i * 7919 + j * 104729 + bi).random()
        return noise[(i, j)]
    def pick(cx_, cy_):
        n = nz(cx_ // 3, cy_ // 3)
        ws = []
        for k, (nm, sp, w, gl) in enumerate(types):
            if w <= 0: ws.append(0); continue
            if b == 'abyss':
                f = {'KELP_0': 2.4 if n < 0.3 else 0.5, 'CORAL': 2.0 if n < 0.3 else 0.5, 'ROCK_L': 2.5 if n > 0.7 else 0.6,
                     'SPIRE': 2.0 if n > 0.7 else 0.7, 'VENT': 2.5 if n > 0.8 else 0.5}.get(nm, 1.0)
            elif b == 'ember':
                f = {'ROCK_L': 2.0 if n > 0.6 else 0.6, 'FUMA': 2.5 if n < 0.25 else 0.5, 'POOL': 2.0 if n < 0.25 else 0.4,
                     'SPIRE': 2.0 if n > 0.75 else 0.7}.get(nm, 1.0)
            elif b == 'chasm':
                f = {'CRYS_A': 2.5 if n < 0.35 else 0.5, 'CRYS_B': 2.5 if 0.2 < n < 0.5 else 0.5, 'FUNGUS': 2.5 if n > 0.7 else 0.6,
                     'STALAG': 2.0 if 0.5 < n < 0.8 else 0.7}.get(nm, 1.0)
            elif b == 'wilds':
                f = {'TREE': 2.2 if n < 0.4 else 0.6, 'PALM': 1.8 if 0.3 < n < 0.55 else 0.6, 'SHROOM': 2.6 if n > 0.75 else 0.5,
                     'PUFF': 2.4 if n > 0.75 else 0.5, 'TRAP': 2.4 if 0.5 < n < 0.78 else 0.5, 'VINE': 2.2 if 0.5 < n < 0.78 else 0.6}.get(nm, 1.0)
            else:
                f = {'CRATE': 2.0 if n < 0.3 else 0.8, 'TANK': 2.0 if 0.3 < n < 0.5 else 0.8, 'SOLAR': 2.0 if n > 0.7 else 0.7}.get(nm, 1.0)
            ws.append(w * f)
        tot = sum(ws); r = rnd.uniform(0, tot)
        for k, w in enumerate(ws):
            r -= w
            if r <= 0: return k
        return 0
    def try_place(cx_, cy_, k):
        nm, sp, w, gl = types[k]
        for attempt in range(6):
            ox, oy = rnd.randint(0, 3), rnd.randint(0, 3)
            x, y = 4 * cx_ + ox, 4 * cy_ + oy
            if all(math.hypot(x - px, y - py) >= max(sp, psp) * 0.95 for px, py, psp in placed):
                placed.append((x, y, sp)); dec[cidx(cx_, cy_)] = (k + 1, ox, oy); return True
        return False
    for cx_, cy_ in order:
        i = cidx(cx_, cy_)
        if mask[i] and b != 'orbit': continue
        if b == 'orbit':
            if void[i]: continue
            if mask[i] and rnd.random() < 0.7: continue                        # the rim: mostly bare, a few lamps
        if rnd.random() < (0.74 if b == 'wilds' else 0.52):
            k = pick(cx_, cy_)
            if b == 'orbit' and mask[i]: k = 7                                  # a lamp on the rim
            try_place(cx_, cy_, k)
    for nm, cnt in RARE[b].items():
        k = [t[0] for t in types].index(nm if nm != 'KELP' else 'KELP_0')
        got = 0
        tries = 0
        while got < cnt and tries < 400:
            tries += 1
            cx_, cy_ = rnd.randint(CX0, CX1), rnd.randint(CY0, CY1)
            i = cidx(cx_, cy_)
            if mask[i] or dec[i]: continue
            if try_place(cx_, cy_, k): got += 1
    words = []
    for i in range(TW * TH):
        gx, gy = i % TW + CX0, i // TW + CY0
        w = mask[i] | (16 if void[i] else 0)
        w |= min(255, int(math.sqrt((8 * gx - 45) ** 2 + (8 * gy - 33) ** 2))) << 20          # the chunk's distance from the dome, half tiles
        d = dec[i]
        if d:
            x, y = 4 * gx + d[1], 4 * gy + d[2]
            w |= (d[0] << 5) | (d[1] << 9) | (d[2] << 11) | (min(127, int(math.sqrt((x - 24) ** 2 + (y - 18) ** 2))) << 13)
        words.append(w)
    return words

MAPS = [make_map(bi) for bi in range(len(BIOMES))]

#@@WRITE@@
# ---------------------------------------------------------------- write
pack()
os.makedirs(os.path.join(ROOT, 'assets'), exist_ok=True)
surf.write_to_png(os.path.join(ROOT, 'assets', PNG))
if arg('--json'):
    json.dump([list(r) for r in regions], open(arg('--json'), 'w'))
    print('terrain atlas q=%d: %d regions, used rows to y=%d' % (Q, len(regions), shelf['y'] + shelf['h']))
    sys.exit(0)
levels = {4: [list(r) for r in regions]}
tmp = tempfile.mkdtemp()
for q in (2, 3, 5, 6):
    js = os.path.join(tmp, 'q%d.json' % q)
    subprocess.check_call([sys.executable, os.path.abspath(__file__), '--q', str(q), '--json', js])
    levels[q] = json.load(open(js))
    assert [r[0] for r in levels[q]] == [r[0] for r in regions], 'the levels differ in their regions'

# Data as code, not as tables: a table constructor costs about 160 cycles an element at start-up, a statement a few.
out = ['-- GENERATED by tools/make_terrain.py -- do not edit.',
       '-- Region ids of the terrain textures (the land around the dome: terrtex2, terrtex3, terrtex, terrtex5 and terrtex6 for the zoom levels 1/2x, 3/4x, 1x, 5/4x and 3/2x, the same ids in each), the code that defines them, and the terrain maps.',
       '']
for i, r in enumerate(regions):
    out.append('RT_%s = %d' % (r[0], i))
out.append('TERR_COUNT = %d' % len(regions))
out.append('RT_GLOW_ID = RT_GLOW')
out.append('')
out.append('-- the ground rectangles: the first of the %d variants of each biome' % FILL_N)
out.append('TR_FILL_N = %d' % FILL_N)
out.append('TR_FILL = { %s }' % ', '.join(str(rid('FILL_%s_0' % b.upper())) for b in BIOMES))
out.append('TR_VOID = %d      -- orbit: three variants of open space follow' % rid('VOID_0'))
out.append('TR_CX0 = %d      -- the maps hold the chunks (cx, cy), cx = %d .. %d, cy = %d .. %d, row by row' % (CX0, CX0, CX1, CY0, CY1))
out.append('TR_CY0 = %d' % CY0)
out.append('TR_CW = %d' % TW)
out.append('TR_CH = %d' % TH)
out.append('')
TNAMES = {2: 'terrtex2', 3: 'terrtex3', 4: 'terrtex', 5: 'terrtex5', 6: 'terrtex6'}
for q in (2, 3, 4, 5, 6):
    out.append('-- the regions of %s (%s x)' % (TNAMES[q], {2: '1/2', 3: '3/4', 4: '1', 5: '5/4', 6: '3/2'}[q]))
    out.append('function terr_define_q%d()' % q)
    out.append('    ioports.gpu.texture = %s' % TNAMES[q])
    for i, r in enumerate(levels[q]):
        n, x, y, w, h, hx, hy = r
        if w == 0: continue
        out.append('    ioports.gpu.region = %d ioports.gpu.minX = %d ioports.gpu.minY = %d ioports.gpu.maxX = %d ioports.gpu.maxY = %d '
                   'ioports.gpu.hotX = %d ioports.gpu.hotY = %d' % (i, x, y, x + w - 1, y + h - 1, x + hx, y + hy))
    out.append('end')
    out.append('')
out.append('-- boot defines the 1x level only; zm_apply (zoom.lua) defines each other level the first time it is used')
out.append('function terr_define()')
out.append('    terr_define_q4()')
out.append('end')
out.append('')
out.append('-- Per biome (tr_data): tr_fe[mask + 1] = the region of a river / crack / deck rim piece for the sides it touches (-1: none);')
out.append('-- for the decoration type t (1..8): tr_da[t] = region + 256 * frames (2: the next region is the second frame) + 1024 * glow mode')
out.append('-- (0 pulse, 1 blink) + 2048 * glow size (percent); tr_dg1[t] = glow colour r + 256 g + 65536 b; tr_dg2[t] = glow alpha + 256 * (y')
out.append('-- offset from the sprite\'s anchor + 128), 0 for none. tr_hmax = the tallest decoration (pixels), tr_ring = the foundation')
out.append('-- ring\'s tint r + 256 g + 65536 b')
out.append('function tr_data(b)')
RING = {'abyss': (112, 168, 176), 'orbit': (150, 158, 196), 'ember': (120, 100, 96), 'chasm': (120, 108, 150), 'wilds': (176, 168, 138)}
HMAX = {'abyss': 70, 'orbit': 80, 'ember': 104, 'chasm': 96, 'wilds': 94}
for bi, b in enumerate(BIOMES):
    out.append('    %s b == %d then' % ('if' if bi == 0 else 'elseif', bi + 1))
    for mk in range(16):
        n = {'ember': 'RIVER_%d', 'chasm': 'CRACK_%d', 'orbit': 'EDGE_%d', 'wilds': 'BROOK_%d'}.get(b, '') % mk if b != 'abyss' else ''
        r = -1
        if n:
            try: r = rid(n)
            except KeyError: r = -1
        out.append('        tr_fe[%d] = %d' % (mk + 1, r))
    for k in range(8):
        if k < len(DECOR[b]):
            nm, sp, w, gl = DECOR[b][k]
            reg = rid('%s_%s' % (b.upper(), nm))
            fr = 2 if nm == 'KELP_0' else 1
            if gl:
                gx, gz, (r_, g_, b_), a_, sc_, mode = gl
                v1 = reg + 256 * fr + 1024 * mode + 2048 * int(sc_ * 100)
                g1 = r_ + 256 * g_ + 65536 * b_
                g2 = int(a_ * 255) + 256 * (8 - gz + 128)
            else:
                v1 = reg + 256 * fr; g1 = 0; g2 = 0
        else:
            v1 = 0; g1 = 0; g2 = 0
        out.append('        tr_da[%d] = %d tr_dg1[%d] = %d tr_dg2[%d] = %d' % (k + 1, v1, k + 1, g1, k + 1, g2))
    out.append('        tr_hmax = %d' % HMAX[b])
    out.append('        tr_ring = %d' % (RING[b][0] + 256 * RING[b][1] + 65536 * RING[b][2]))
out.append('    end')
out.append('end')
out.append('')
out.append('-- The maps, one function a biome (a table made when it is needed): a chunk\'s word is')
out.append('--   bits 0..3 the sides a river / crack / deck rim touches, bit 4 open space (orbit), bits 5..8 the decoration, 9..10 its tile\'s x')
out.append('--   and 11..12 y in the chunk (map frame), 13..19 its distance from the dome\'s centre (tiles), 20..27 the chunk\'s (half tiles)')
out.append('function tr_map_of(b)')
for bi in range(len(BIOMES)):
    out.append('    %s b == %d then' % ('if' if bi == 0 else 'elseif', bi + 1))
    out.append('        return {')
    for i in range(0, TW * TH, 12):
        out.append('            ' + ', '.join(str(v) for v in MAPS[bi][i:i + 12]) + ',')
    out.append('        }')
out.append('    end')
out.append('end')
with open(os.path.join(ROOT, 'src', 'terrain_atlas.lua'), 'w') as fp:
    fp.write('\n'.join(out) + '\n')
print('terrain atlas: %d regions, used rows to y=%d' % (len(regions), shelf['y'] + shelf['h']))
