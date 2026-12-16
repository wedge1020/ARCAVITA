#!/usr/bin/env python3
"""Arcavita isometric art: draws assets/iso.png (1024x1024) with cairo and
writes src/iso_atlas.lua (region ids RI_*, rectangles) for the "isotex" texture.

    python3 tools/make_iso.py            (run from the project folder)

2:1 diamonds, tile footprint 32x16. Every sprite keeps its tile's diamond in
its bottom 16 rows and the region hotspot on the diamond's top vertex, so the
game draws any sprite at the tile's top vertex (sx, sy); taller sprites rise
above. Style: flat vector, lineless, three faces (lit top, mid left face, dark
right face). Floors are the top-down plates drawn through the iso matrix, and
a 4x4 block is the exact union of 16 tiles (hard-edged, tiles seamlessly).
Re-running is deterministic.
"""
import json, math, os, random, subprocess, sys, tempfile
import cairocffi as cairo

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W = H = 1024
T = 20                                    # top-down tile size (floor art is drawn in it)

# One texture per zoom level (ZM_Q = 2, 3, 4, 5, 6 quarters: 1/2x, 3/4x, 1x, 5/4x, 3/2x, src/zoom.lua): the vector art is drawn again
# at the scale Q / 4 (not resampled), with the same region ids in every texture. Run without arguments, this makes them all (the
# 1x one here, the others in child runs: `--q N [--part a|b] --split FILE --json FILE` writes one texture and its rectangles).
# The 3/2x sprites of all five biomes would not fit one 1024 x 1024 texture, so that level has two: part a holds the sprites of
# the abyss and the orbit (the floors, the building sets), part b those of the ember, the chasm and the wilds, each with the
# sprites every biome uses; the game picks the texture of its biome (zm_itex).
# The sprite sizes are rounded up to whole pixels; the tile diamond (the bottom 16 * S rows of a building sprite, with the
# hotspot on its top vertex) is 16 x 8, 24 x 12, 32 x 16, 40 x 20 and pixel exact at every level.
ARGS = sys.argv[1:]
def arg(name, default=None):
    return ARGS[ARGS.index(name) + 1] if name in ARGS else default
Q = int(arg('--q', 4))
S = Q / 4.0
PART = arg('--part', '')
PNG = {2: 'iso_q2.png', 3: 'iso_q3.png', 4: 'iso.png', 5: 'iso_q5.png', 6: 'iso_q6%s.png' % PART}[Q]

def cl(v): return int(math.ceil(v - 1e-9))

def skipped(name):
    """at 3/2x: the sprites of the other part's biomes are not in this texture (their regions are left undefined)"""
    if Q != 6: return False
    other = (2, 3, 4) if PART == 'a' else (0, 1)
    for bi in other:
        b = ('ABYSS', 'ORBIT', 'EMBER', 'CHASM', 'WILDS')[bi]
        if name.startswith(('FLOOR_%s_' % b, 'FBLK_%s_' % b, 'B%d_' % bi)): return True
    return False

surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, W, H)
cx = cairo.Context(surf)

# ---------------------------------------------------------------- colour helpers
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
    """albedo -> (top, left, right)"""
    if isinstance(c, tuple): return c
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
    col(c, a); cx.set_line_width(max(w, 0.9 / S) if (S < 1 and w >= 0.5) else w); cx.move_to(x1, y1); cx.line_to(x2, y2); cx.stroke()

# ---------------------------------------------------------------- packing
regions = []          # (name, x, y, w, h, hx, hy)
shelf = {'x': 0, 'y': 0, 'h': 0}

def alloc(w, h):
    if shelf['x'] + w > W:
        shelf['x'] = 0; shelf['y'] += shelf['h'] + 1; shelf['h'] = 0
    x, y = shelf['x'], shelf['y']
    shelf['x'] += w + 1; shelf['h'] = max(shelf['h'], h)
    if y + h > H: sys.exit('iso atlas full')
    return x, y

OX = OY = 0       # current diamond centre in sprite coordinates

def measure_top(fn, w, h, centre, tr):
    """rows of empty space above the drawing (the diamond is at the bottom, so only the top can be trimmed); (w, h) is the
    sprite's size in pixels at this level, tr = (dx, dy) places the art's origin"""
    global cx, OX, OY
    tmp = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    saved = cx
    cx = cairo.Context(tmp)
    cx.translate(*tr); cx.scale(S, S)
    fn()
    cx = saved
    data = tmp.get_data()
    stride = tmp.get_stride()
    for r in range(h):
        row = data[r * stride:(r + 1) * stride]
        if any(row[k] > 10 for k in range(3, len(row), 4)): return r        # alpha byte
    return h - 16

def add(name, w, h, fn, hx=None, hy=None, centre=None, floor=None):
    """A sprite of w x h (at 1x) drawn at the scale S; the region has the hotspot (hx, hy) of the art, rounded up to whole pixels.
    Sprites with a building body: diamond in the bottom 16 rows, hotspot on its top vertex.
    floor=BIOME bakes that biome's plate into the diamond first (so the game need not draw the floor
    under a building: the GPU is charged for the whole sprite rectangle anyway) and trims the
    empty rows above the drawing (the GPU is charged for those too)."""
    global OX, OY
    if skipped(name):
        regions.append((name, 0, 0, 0, 0, 0, 0)); return
    if hx is None: hx = w // 2
    ha = h - 16 if (floor or hy is None) else hy          # the hotspot's row in the art
    hx2 = cl(hx * S); hy2 = cl(ha * S)
    w2 = hx2 + cl((w - hx) * S); h2 = hy2 + cl((h - ha) * S)
    tr = (hx2 - hx * S, hy2 - ha * S)
    top = 0
    OX, OY = centre if centre else (w / 2, h - 8)
    if floor:
        top = max(0, min(measure_top(fn, w2, h2, centre, tr), hy2))
        OX, OY = centre if centre else (w / 2, h - 8)
    x, y = alloc(w2, h2 - top)
    hh = h2 - top
    cx.save(); cx.rectangle(x, y, w2, hh); cx.clip(); cx.translate(x + tr[0], y - top + tr[1]); cx.scale(S, S)
    if floor: floor_tile_at(floor, 0, w // 2 - 16, h - 16)
    fn()
    cx.restore()
    regions.append((name, x, y, w2, hh, hx2, hy2 - top))

BLD = []          # building sprites, drawn once per biome with that biome's plate baked in
def bld(name, w, h, fn, hx=None, hy=None, centre=None):
    BLD.append((name, w, h, fn, hx, hy, centre))

# ---------------------------------------------------------------- iso geometry
def P(u, v, z=0):
    """tile coordinates (u along +x, v along +y, relative to the tile centre, tile = -.5..+.5) and
    height z in pixels -> sprite pixels"""
    return (OX + (u - v) * 16, OY + (u + v) * 8 - z)

def quad(pts, c, a=None): poly(pts, c, a)

def shadow(r=0.5, a=0.30, c='#000000'):
    poly([P(-r, -r), P(r, -r), P(r, r), P(-r, r)], c, a)

def ibox(u0, u1, v0, v1, z0, z1, c, top=True):
    t, l, r = faces(c)
    quad([P(u0, v1, z0), P(u1, v1, z0), P(u1, v1, z1), P(u0, v1, z1)], l)       # left face (plane v=v1)
    quad([P(u1, v1, z0), P(u1, v0, z0), P(u1, v0, z1), P(u1, v1, z1)], r)       # right face (plane u=u1)
    if top: quad([P(u0, v0, z1), P(u1, v0, z1), P(u1, v1, z1), P(u0, v1, z1)], t)

def wf(f):
    """a window's share of its cell: grown a little at the smaller levels, or the windows are lost between the pixels"""
    return min(0.8, f * (1 / S) ** 0.8) if S < 1 else f

def wins_L(u0, u1, v1, z0, z1, c, nu, nz, fu=0.55, fz=0.55, a=None):
    """window grid on a left face (plane v=v1) spanning u0..u1, z0..z1"""
    fu = wf(fu); fz = wf(fz)
    for i in range(nu):
        for j in range(nz):
            ua = u0 + (u1 - u0) * (i + (1 - fu) / 2) / nu; ub = u0 + (u1 - u0) * (i + (1 + fu) / 2) / nu
            za = z0 + (z1 - z0) * (j + (1 - fz) / 2) / nz; zb = z0 + (z1 - z0) * (j + (1 + fz) / 2) / nz
            quad([P(ua, v1, za), P(ub, v1, za), P(ub, v1, zb), P(ua, v1, zb)], c, a)

def wins_R(v0, v1, u1, z0, z1, c, nv, nz, fv=0.55, fz=0.55, a=None):
    """window grid on a right face (plane u=u1) spanning v0..v1"""
    fv = wf(fv); fz = wf(fz)
    for i in range(nv):
        for j in range(nz):
            va = v1 + (v0 - v1) * (i + (1 - fv) / 2) / nv; vb = v1 + (v0 - v1) * (i + (1 + fv) / 2) / nv
            za = z0 + (z1 - z0) * (j + (1 - fz) / 2) / nz; zb = z0 + (z1 - z0) * (j + (1 + fz) / 2) / nz
            quad([P(u1, va, za), P(u1, vb, za), P(u1, vb, zb), P(u1, va, zb)], c, a)

def iroof(u0, u1, v0, v1, z, h, c, along='u'):
    """ridge roof of height h on a box top at height z; ridge runs along u (default) or v"""
    t, l, r = faces(c)
    if along == 'u':
        vm = (v0 + v1) / 2
        quad([P(u0, v1, z), P(u1, v1, z), P(u1, vm, z + h), P(u0, vm, z + h)], t)              # front slope (lit)
        poly([P(u1, v1, z), P(u1, v0, z), P(u1, vm, z + h)], r)                                # right gable
        quad([P(u0, v0, z), P(u1, v0, z), P(u1, vm, z + h), P(u0, vm, z + h)], l, 0.0)
    else:
        um = (u0 + u1) / 2
        poly([P(u0, v1, z), P(u1, v1, z), P(um, v1, z + h)], l)                                # left gable
        quad([P(u1, v1, z), P(u1, v0, z), P(um, v0, z + h), P(um, v1, z + h)], r)              # right slope (dark)

def ipyr(u0, u1, v0, v1, z, h, c):
    t, l, r = faces(c)
    um, vm = (u0 + u1) / 2, (v0 + v1) / 2
    poly([P(u0, v1, z), P(u1, v1, z), P(um, vm, z + h)], t)
    poly([P(u1, v1, z), P(u1, v0, z), P(um, vm, z + h)], r)

def ielltop(u, v, rho, z, c, a=None):
    x, y = P(u, v, z); ell(x, y, 22.6 * rho, 11.3 * rho, c, a)

def icyl(u, v, rho, z0, z1, c):
    """upright cylinder: base z0, top z1"""
    t, l, r = faces(c)
    x0, y0 = P(u, v, z0); x1, y1 = P(u, v, z1)
    rx, ry = 22.6 * rho, 11.3 * rho
    ell(x0, y0, rx, ry, r)
    g = cairo.LinearGradient(x0 - rx, 0, x0 + rx, 0)
    g.add_color_stop_rgba(0, *hexc(mix(l, t, 0.15))); g.add_color_stop_rgba(0.45, *hexc(l))
    g.add_color_stop_rgba(1, *hexc(r))
    cx.set_source(g); cx.rectangle(x0 - rx, y1, 2 * rx, y0 - y1); cx.fill()
    ell(x1, y1, rx, ry, t)

def idome(u, v, rho, z, h, c, glass=False):
    """half ellipsoid on a base at height z, rising h pixels"""
    t, l, r = faces(c)
    x, y = P(u, v, z); rx, ry = 22.6 * rho, 11.3 * rho
    cx.save(); cx.translate(x, y)
    cx.new_path(); cx.move_to(-rx, 0)
    cx.save(); cx.scale(rx, h); cx.arc(0, 0, 1, math.pi, 2 * math.pi); cx.restore()
    cx.save(); cx.scale(rx, ry); cx.arc(0, 0, 1, 0, math.pi); cx.restore()
    cx.close_path()
    rg = cairo.RadialGradient(-rx * 0.35, -h * 0.55, 0, -rx * 0.1, -h * 0.2, max(rx, h) * 1.3)
    rg.add_color_stop_rgba(0, *hexc(mix(t, '#ffffff', 0.25), 0.9 if glass else 1))
    rg.add_color_stop_rgba(0.45, *hexc(t, 0.85 if glass else 1))
    rg.add_color_stop_rgba(0.8, *hexc(l, 0.9 if glass else 1)); rg.add_color_stop_rgba(1, *hexc(r, 0.95 if glass else 1))
    cx.set_source(rg); cx.fill(); cx.restore()

def diamond_rows(Wd, Hd, dx=0, dy=0, trim=0, inset=0):
    """pixel-exact diamond in DEVICE pixels: (Wd, Hd) is its size at 1x, (dx, dy) its cell's corner in the art's units. Row r is
    4r+2 wide in the top half, mirrored in the bottom half (whatever the level: a diamond of H rows is exactly 2 H wide, so the
    tiles join without a seam). trim rows are left off the top and the bottom, and each side is moved in by inset."""
    m = cx.get_matrix()
    ox, oy = m.transform_point(dx, dy)
    ox = int(round(ox)); oy = int(round(oy))
    wd = int(round(Wd * S)); hd = int(round(Hd * S))
    rows = []
    for r in range(trim, hd - trim):
        half = 2 * r + 1 if r < hd // 2 else 2 * (hd - 1 - r) + 1
        half -= inset
        if half > 0: rows.append((ox + wd // 2 - half, oy + r, 2 * half, 1))
    return rows

def fill_dev(rows):
    cx.save(); cx.identity_matrix()
    for (x, y, w, h) in rows: cx.rectangle(x, y, w, h)
    cx.fill(); cx.restore()

def diamond_clip(Wd=32, Hd=16, dx=0, dy=0):
    rows = diamond_rows(Wd, Hd, dx, dy)
    cx.save(); cx.identity_matrix(); cx.new_path()
    for (x, y, w, h) in rows: cx.rectangle(x, y, w, h)
    cx.restore()
    cx.clip()

def solid_diamond(c, a=None, Wd=32, Hd=16, dx=0, dy=0):
    col(c, a)
    fill_dev(diamond_rows(Wd, Hd, dx, dy))

def tile_matrix(dx=0, dy=0):
    """top-down tile square (0..T) -> iso diamond in a 32x16 cell at (dx, dy)"""
    return cairo.Matrix(xx=16 / T, yx=8 / T, xy=-16 / T, yy=8 / T, x0=16 + dx, y0=dy)

# ---------------------------------------------------------------- biomes / floors
BIOMES = ['abyss', 'orbit', 'ember', 'chasm', 'wilds']
PAL = {
    'abyss': dict(fl0='#1d4b57', fl1='#245c69', fl2='#16393f', seam='#0e2a30', acc='#59e0d0', glow='#7fe9ff'),
    'orbit': dict(fl0='#4a4f68', fl1='#596079', fl2='#383c52', seam='#2a2d3f', acc='#9fb7ff', glow='#b48cff'),
    'ember': dict(fl0='#4b3a36', fl1='#5a4741', fl2='#3a2c29', seam='#ff7a2a', acc='#ffb040', glow='#ff8a3a'),
    'chasm': dict(fl0='#3a3746', fl1='#474458', fl2='#2a2834', seam='#14121c', acc='#5ae8c8', glow='#8a5af0'),
    'wilds': dict(fl0='#7a7560', fl1='#8c8770', fl2='#645f4c', seam='#46562e', acc='#9be86a', glow='#ffe27a'),
}

def floor_art(b, v):
    """the top-down plate (same art as the atlas), drawn in a T x T square"""
    p = PAL[b]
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
    elif b == 'wilds':                                   # flagstones with moss in the joints
        for (x, y, w, h) in ([(1, 1, 10.5, 8), (12.5, 1, 6.5, 8), (1, 10, 6.5, 9), (8.5, 10, 10.5, 9)] if not v else
                             [(1, 1, 6.5, 10), (8.5, 1, 10.5, 7), (1, 12, 9, 7), (11, 9, 8, 10)]):
            rect(x, y, w, h, p['fl1']); line(x + 1, y + 0.6, x + w - 1, y + 0.6, '#ffffff', 0.8, 0.14)
        if v:
            for (x, y, r) in [(9.5, 10, 2.0), (4, 11.5, 1.2), (12, 8.2, 1.2)]: circ(x, y, r, '#5f9a3c', 0.85)
            circ(9.2, 9.6, 0.7, '#f0f0a0')
    else:
        rect(1.5, 1.5, T - 3, T - 3, p['fl1'])
        if v:
            line(4, 6, 10, 9, '#ff7a2a', 1, 0.45); line(10, 9, 15, 15, '#ff7a2a', 1, 0.35)
    # lit north-west edges, shaded south-east edges (the plate reads as a raised slab)
    line(0.5, T - 0.5, 0.5, 0.5, '#ffffff', 1.0, 0.10); line(0.5, 0.5, T - 0.5, 0.5, '#ffffff', 1.0, 0.10)
    line(T - 0.5, 0.5, T - 0.5, T - 0.5, '#000000', 1.0, 0.18); line(0.5, T - 0.5, T - 0.5, T - 0.5, '#000000', 1.0, 0.18)

def floor_tile_at(b, v, dx, dy):
    cx.save()
    diamond_clip(32, 16, dx, dy)
    cx.transform(tile_matrix(dx, dy))
    floor_art(b, v)
    cx.restore()

for b in BIOMES:
    for v in range(2):
        add('FLOOR_%s_%d' % (b.upper(), v), 32, 16, lambda b=b, v=v: floor_tile_at(b, v, 0, 0), 16, 0, centre=(16, 8))

def block_art(b, v):
    rnd = random.Random(100 + v * 7 + BIOMES.index(b))
    for ty in range(4):
        for tx in range(4):                     # tile (tx, ty): its top vertex is at (64 + (tx - ty) * 16, (tx + ty) * 8)
            vv = 1 if rnd.random() < (0.15 + 0.1 * v) else 0
            floor_tile_at(b, vv, 64 + (tx - ty) * 16 - 16, (tx + ty) * 8)

for b in BIOMES:
    for v in range(2):
        add('FBLK_%s_%d' % (b.upper(), v), 128, 64, lambda b=b, v=v: block_art(b, v), 64, 0, centre=(64, 32))

def edge_tile():
    cx.save(); diamond_clip()
    rg = cairo.RadialGradient(16, 8, 0, 16, 8, 17)
    rg.add_color_stop_rgba(0, 1, 1, 1, 0.45); rg.add_color_stop_rgba(1, 1, 1, 1, 0.0)
    cx.set_source(rg); cx.paint(); cx.restore()
add('EDGE', 32, 16, edge_tile, 16, 0, centre=(16, 8))
add('SOLID', 32, 16, lambda: solid_diamond('#ffffff'), 16, 0, centre=(16, 8))

def cursor():
    # the ring: the full diamond in white, then a smaller diamond cleared (4 px in at each side, 2 rows off the top and the
    # bottom, scaled with the level)
    col('#ffffff')
    fill_dev(diamond_rows(32, 16))
    cx.set_operator(cairo.OPERATOR_CLEAR)
    fill_dev(diamond_rows(32, 16, trim=int(round(2 * S)), inset=int(round(4 * S))))
    cx.set_operator(cairo.OPERATOR_OVER)
add('CURSOR', 32, 16, cursor, 16, 0, centre=(16, 8))
add('NOCONN', 6, 6, lambda: (circ(3, 3, 3, '#3a0000'), circ(3, 3, 2.2, '#ff4a4a')), 0, 0, centre=(3, 3))

# The glow of the cursor tile (additive, white: the game tints it): a soft diamond a little wider than the tile (the
# hotspot is the tile's own top vertex) and a faint column of light rising from the tile's centre.
def tile_glow():
    # layers of shrinking diamonds: the alpha builds up toward the middle
    for k in range(7):
        hw, hh = 20 - k * 2.2, 10 - k * 1.1
        poly([(20, 10 - hh), (20 + hw, 10), (20, 10 + hh), (20 - hw, 10)], '#ffffff', 0.11)
add('TGLOW', 40, 20, tile_glow, 20, 2)

def light_column():
    # 32 x 92: a column that fades out upward, brightest at its foot (the tile's centre, hotspot 16, 90), with a thin
    # brighter core; the game draws it BEHIND the cursor tile's building, so it reads behind and around it (and shows
    # above a tall one)
    g = cairo.LinearGradient(0, 0, 0, 92)
    g.add_color_stop_rgba(0.0, 1, 1, 1, 0.0); g.add_color_stop_rgba(0.45, 1, 1, 1, 0.24)
    g.add_color_stop_rgba(1.0, 1, 1, 1, 0.66)
    m = cairo.LinearGradient(0, 0, 32, 0)
    for t, a_ in [(0.0, 0.0), (0.14, 0.38), (0.5, 1.0), (0.86, 0.38), (1.0, 0.0)]: m.add_color_stop_rgba(t, 0, 0, 0, a_)
    cx.set_source(g); cx.mask(m)
    g2 = cairo.LinearGradient(0, 8, 0, 92)
    g2.add_color_stop_rgba(0.0, 1, 1, 1, 0.0); g2.add_color_stop_rgba(1.0, 1, 1, 1, 0.5)
    cx.set_source(g2); cx.rectangle(15, 8, 2, 84); cx.fill()
add('LCOL', 32, 92, light_column, 16, 90)

# The front half of the cursor tile: the two lower edges of the diamond (toward the viewer), as a glow band and as the
# outline. Used on a tile with a building, where the whole diamond would be drawn through the walls: the band is
# clipped to the outside of the edges (below the V), so it never lies on a wall. 40 x 24, hotspot on the tile's top
# vertex (20, 2), like TGLOW.
def front_edges():
    cx.save()
    cx.move_to(0, 10); cx.line_to(4, 10); cx.line_to(20, 18); cx.line_to(36, 10); cx.line_to(40, 10)
    cx.line_to(40, 24); cx.line_to(0, 24); cx.close_path(); cx.clip()
    cx.set_line_join(cairo.LINE_JOIN_ROUND); cx.set_line_cap(cairo.LINE_CAP_ROUND)
    for w, a in [(9, 0.07), (7, 0.10), (5, 0.16), (3.4, 0.30)]:
        col('#ffffff', a); cx.set_line_width(w)
        cx.move_to(4, 10); cx.line_to(20, 18); cx.line_to(36, 10); cx.stroke()
    col('#ffffff', 0.9); cx.set_line_width(1.6)
    cx.move_to(4, 10); cx.line_to(20, 18); cx.line_to(36, 10); cx.stroke()
    cx.restore()
add('TEDGE', 40, 24, front_edges, 20, 2)

def cursor_front():
    cursor()
    cx.set_operator(cairo.OPERATOR_CLEAR)
    m = cx.get_matrix(); ox, oy = m.transform_point(0, 0)
    cx.save(); cx.identity_matrix(); cx.rectangle(int(round(ox)), int(round(oy)), int(round(32 * S)), int(7 * S)); cx.fill(); cx.restore()   # the rows above the middle: the back edges
    cx.set_operator(cairo.OPERATOR_OVER)
add('CURSORF', 32, 16, cursor_front, 16, 0, centre=(16, 8))


# ---------------------------------------------------------------- corridors (glass tubes along the diagonals)
def corridor(mask):
    def f():
        # grid-space drawing: (u, v) in 0..T, tile centre (T/2, T/2); arms N=1 (v-), E=2 (u+), S=4 (v+), W=8 (u-)
        cx.save()
        cx.transform(tile_matrix(0, 8 + 0))               # the diamond is the lower 16 rows of the 32x24 sprite
        m = T / 2
        arms = [(1, (m - 3.5, 0, 7, m)), (2, (m, m - 3.5, m, 7)), (4, (m - 3.5, m, 7, m)), (8, (0, m - 3.5, m, 7))]
        def shapes(c, a=None, grow=0):
            for bit, (x, y, w, h) in arms:
                if mask & bit: rect(x - grow, y - grow, w + 2 * grow, h + 2 * grow, c, a)
            circ(m, m, 5.2 + grow, c, a)
        shapes('#000000', 0.30, 1.6)                      # ground shadow
        cx.restore()
        for z, c in [(0, '#3d6672'), (1, '#4a7a88'), (2, '#4a7a88'), (3, '#4a7a88'), (4, '#5c8f9c')]:
            cx.save(); cx.transform(tile_matrix(0, 8 - z)); shapes(c); cx.restore()
        cx.save(); cx.transform(tile_matrix(0, 8 - 5))
        shapes('#9fd8e6')
        for bit, (x, y, w, h) in arms:                    # glass highlight along each tube
            if mask & bit:
                if h > w: rect(x + 1.2, y, 1.6, h, '#e8fbff', 0.75)
                else: rect(x, y + 1.2, w, 1.6, '#e8fbff', 0.75)
        circ(m - 1.2, m - 1.2, 1.7, '#e8fbff', 0.85)
        cx.restore()
    return f
for mk in range(16):
    bld('CORR_%d' % mk, 32, 24, corridor(mk), 16, 8, centre=(16, 16))

# ---------------------------------------------------------------- zones
def lot(c):
    def f():
        cx.save(); cx.transform(tile_matrix(0, 0))
        col(c, 0.9); cx.set_line_width(1.6); cx.set_dash([3, 2])
        cx.rectangle(2.75, 2.75, T - 5.5, T - 5.5); cx.stroke(); cx.set_dash([])
        rect(3.5, 3.5, T - 7, T - 7, c, 0.16)
        cx.restore()
    return f

def window(c='#ffe58a'): return c

GREEN = '#46c896'; GREEN_D = '#2b8f6a'

def hab(l):
    def f():
        if l == 1:
            shadow(0.40)
            ibox(-0.30, 0.30, -0.26, 0.26, 0, 7, '#2f9f78')
            wins_L(-0.30, 0.30, 0.26, 1.5, 5.5, '#ffe58a', 2, 1, 0.5, 0.6)
            idome(0, 0, 0.30, 7, 10, GREEN, glass=True)
            quad([P(0.0, 0.26, 0), P(0.12, 0.26, 0), P(0.12, 0.26, 4), P(0.0, 0.26, 4)], '#ffe58a')
        elif l == 2:
            shadow(0.46)
            ibox(-0.42, 0.10, -0.34, 0.34, 0, 9, '#2f9f78')
            wins_L(-0.42, 0.10, 0.34, 2, 7, '#ffe58a', 3, 1, 0.45, 0.55)
            idome(-0.16, 0, 0.30, 9, 11, GREEN, glass=True)
            ibox(0.14, 0.44, -0.30, 0.30, 0, 13, '#3fb88e')
            wins_L(0.14, 0.44, 0.30, 2, 11, '#ffe58a', 1, 2, 0.45, 0.55)
            wins_R(-0.30, 0.30, 0.44, 2, 11, '#ffe58a', 2, 2, 0.45, 0.5)
            ibox(0.18, 0.40, -0.26, 0.26, 13, 15, '#c8ffe8')
        else:
            shadow(0.48)
            ibox(-0.42, 0.42, -0.42, 0.42, 0, 5, '#4db89a')                    # podium
            ibox(-0.28, 0.28, -0.28, 0.28, 5, 42, '#46c896')                   # tower
            wins_L(-0.28, 0.28, 0.28, 8, 40, '#fff0a0', 3, 8, 0.5, 0.5)
            wins_R(-0.28, 0.28, 0.28, 8, 40, '#fff0a0', 3, 8, 0.5, 0.5, a=0.8)
            ibox(-0.34, 0.34, -0.34, 0.34, 42, 44, '#c8ffe8')
            line(*P(0, 0, 44), *P(0, 0, 54), '#9ad8c0', 1.4); circ(*P(0, 0, 54.5), 1.4, '#ff5a5a')
    return f

AMB = '#d9a23a'
def work(l):
    def f():
        if l == 1:
            shadow(0.42)
            ibox(-0.34, 0.34, -0.30, 0.30, 0, 8, '#d9a23a')
            iroof(-0.38, 0.38, -0.34, 0.34, 8, 6, '#b88428')
            quad([P(-0.2, 0.30, 0), P(0.12, 0.30, 0), P(0.12, 0.30, 5.5), P(-0.2, 0.30, 5.5)], '#3a2a10')
        elif l == 2:
            shadow(0.48)
            ibox(-0.42, 0.42, -0.34, 0.34, 0, 11, '#e0a84a')
            wins_L(-0.42, 0.42, 0.34, 3, 9, '#5a3a14', 4, 1, 0.5, 0.5)
            for k in range(3):                                                   # sawtooth roof
                ua = -0.42 + k * 0.28
                t, l_, r_ = faces('#c48a2a')
                poly([P(ua, 0.34, 11), P(ua + 0.28, 0.34, 11), P(ua + 0.28, 0.34, 16)], l_)
                quad([P(ua, 0.34, 11), P(ua + 0.28, 0.34, 16), P(ua + 0.28, -0.34, 16), P(ua, -0.34, 11)], t)
            icyl(-0.26, -0.18, 0.09, 11, 28, '#7a6a5a')
            ielltop(-0.26, -0.18, 0.09, 28, '#2a2018')
            circ(*P(-0.26, -0.18, 31), 3.2, '#c8c8c8', 0.55); circ(*P(-0.22, -0.18, 35), 2.4, '#c8c8c8', 0.40)
        else:
            shadow(0.50)
            ibox(-0.44, 0.10, -0.40, 0.40, 0, 10, '#e8b050')
            wins_L(-0.44, 0.10, 0.40, 3, 8, '#5a3a14', 3, 1, 0.5, 0.5)
            ibox(-0.44, 0.10, -0.1, 0.1, 10, 16, '#c88a2a')
            icyl(0.26, 0.22, 0.17, 0, 20, '#b0b8c0'); ielltop(0.26, 0.22, 0.17, 20, '#e0e8f0')
            icyl(0.28, -0.22, 0.15, 0, 16, '#a0a8b0'); ielltop(0.28, -0.22, 0.15, 16, '#d0d8e0')
            for (u, v, hh) in [(-0.34, -0.28, 36), (-0.14, -0.28, 30)]:
                icyl(u, v, 0.08, 10, hh, '#6a5a4a'); ielltop(u, v, 0.08, hh, '#1a1410')
                circ(*P(u, v, hh + 3), 3.0, '#d0d0d0', 0.55)
            circ(*P(-0.34, -0.28, 39), 2.6, '#ff8a2a', 0.9)
            quad([P(-0.44, 0.40, 3), P(0.10, 0.40, 3), P(0.10, 0.40, 4.6), P(-0.44, 0.40, 4.6)], '#ff8a2a')
    return f

def mkt(l):
    def f():
        if l == 1:
            shadow(0.42)
            ibox(-0.34, 0.34, -0.30, 0.30, 0, 8, '#6a7ae8')
            for k in range(4):                                                  # striped awning on the left face
                ua = -0.34 + k * 0.17
                quad([P(ua, 0.30, 8), P(ua + 0.17, 0.30, 8), P(ua + 0.17 + 0.0, 0.40, 5.6), P(ua, 0.40, 5.6)],
                     '#ff6ad5' if k % 2 == 0 else '#ffe8f6')
            quad([P(-0.2, 0.30, 0), P(0.2, 0.30, 0), P(0.2, 0.30, 4.5), P(-0.2, 0.30, 4.5)], '#2a2f78')
            quad([P(0.34, -0.2, 3), P(0.34, 0.2, 3), P(0.34, 0.2, 6), P(0.34, -0.2, 6)], '#a8f0ff', 0.9)
        elif l == 2:
            shadow(0.48)
            ibox(-0.40, 0.40, -0.34, 0.34, 0, 16, '#7a5ae8')
            quad([P(-0.40, 0.34, 11), P(0.40, 0.34, 11), P(0.40, 0.34, 14), P(-0.40, 0.34, 14)], '#ff6ad5')
            wins_L(-0.40, 0.40, 0.34, 2, 9, '#a8f0ff', 3, 1, 0.5, 0.6)
            wins_R(-0.34, 0.34, 0.40, 2, 14, '#a8f0ff', 3, 1, 0.5, 0.6, a=0.8)
            ibox(-0.12, 0.12, -0.12, 0.12, 16, 20, '#c8b8ff')
            circ(*P(0, 0, 22), 1.6, '#ff6ad5')
        else:
            shadow(0.46)
            ibox(-0.34, 0.34, -0.34, 0.34, 0, 6, '#6a4ac8')
            ibox(-0.26, 0.26, -0.26, 0.26, 6, 40, '#8a6af0')
            quad([P(-0.26, 0.26, 22), P(0.26, 0.26, 22), P(0.26, 0.26, 25), P(-0.26, 0.26, 25)], '#ff6ad5')
            quad([P(0.26, 0.26, 22), P(0.26, -0.26, 22), P(0.26, -0.26, 25), P(0.26, 0.26, 25)], '#c04ab0')
            wins_L(-0.26, 0.26, 0.26, 8, 21, '#ffe0f6', 3, 3, 0.5, 0.5)
            wins_L(-0.26, 0.26, 0.26, 27, 38, '#5ae8ff', 3, 2, 0.5, 0.5)
            wins_R(-0.26, 0.26, 0.26, 27, 38, '#5ae8ff', 3, 2, 0.5, 0.5, a=0.8)
            ibox(-0.30, 0.30, -0.30, 0.30, 40, 42, '#ff6ad5')
            line(*P(0, 0, 42), *P(0, 0, 50), '#c8b8ff', 1.4); circ(*P(0, 0, 50.5), 1.4, '#5ae8ff')
    return f

for nm, fn, col_ in [('HAB', hab, '#6bff9a'), ('WORK', work, '#ffcf4a'), ('MKT', mkt, '#ff6ad5')]:
    bld('%s_0' % nm, 32, 16, lot(col_), 16, 0, centre=(16, 8))
    for l, h in zip((1, 2, 3), {'HAB': (32, 40, 64), 'WORK': (32, 44, 56), 'MKT': (32, 40, 56)}[nm]):
        bld('%s_%d' % (nm, l), 32, h, fn(l))

# ---------------------------------------------------------------- power / air plants
def power(b):
    def f():
        shadow(0.46)
        if b == 'abyss':
            ibox(-0.42, 0.42, -0.42, 0.42, 0, 3, '#3a4a58')
            circ(*P(0, 0, 3), 1, '#000000', 0)
            ielltop(0, 0, 0.30, 3.2, '#ff8a3a', 0.85); ielltop(0, 0, 0.17, 3.4, '#ffe08a')
            icyl(0, 0, 0.12, 3, 24, '#8a9aa8'); ielltop(0, 0, 0.12, 24, '#b8c8d8')
            icyl(-0.28, 0.14, 0.07, 3, 14, '#7a8a98'); ielltop(-0.28, 0.14, 0.07, 14, '#c8d8e8')
            icyl(0.26, -0.14, 0.07, 3, 11, '#7a8a98'); ielltop(0.26, -0.14, 0.07, 11, '#c8d8e8')
            ielltop(0, 0, 0.08, 24.2, '#ffd84a')
            circ(*P(0, 0, 28), 2.5, '#ffd84a', 0.35)
        elif b == 'orbit':
            ibox(-0.10, 0.10, -0.10, 0.10, 0, 7, '#6a7484')
            for (u, v) in [(-0.27, -0.27), (0.27, -0.27), (-0.27, 0.27), (0.27, 0.27)]:
                ibox(u - 0.20, u + 0.20, v - 0.20, v + 0.20, 7, 8.6, ('#7fb0ff', '#3f7be6', '#2a4fb0'))
                for k in (-0.1, 0.1):
                    line(*P(u + k, v - 0.2, 8.6), *P(u + k, v + 0.2, 8.6), '#cfe4ff', 0.7, 0.8)
                line(*P(u - 0.2, v, 8.6), *P(u + 0.2, v, 8.6), '#cfe4ff', 0.7, 0.8)
            circ(*P(0, 0, 8), 2, '#ffd84a')
        elif b == 'ember':
            ibox(-0.42, 0.42, -0.42, 0.42, 0, 3, '#4a3a36')
            icyl(0, 0, 0.30, 3, 24, '#8a7468'); ielltop(0, 0, 0.30, 24, '#2a1a14')
            ielltop(0, 0, 0.21, 24.1, '#ff7a2a'); ielltop(0, 0, 0.11, 24.2, '#ffd84a')
            quad([P(-0.30, 0.0, 12), P(-0.30, 0.0, 14), P(0.3, 0.0, 14), P(0.3, 0.0, 12)], '#ffb040', 0.0)
            for (u, v) in [(-0.38, 0.30), (0.38, -0.30)]:
                icyl(u, v, 0.07, 3, 17, '#6a5a54'); ielltop(u, v, 0.07, 17, '#ff7a2a')
            circ(*P(0, 0, 32), 4, '#d0c8c0', 0.40)
        elif b == 'wilds':
            # a wind turbine on a mossy plinth
            ibox(-0.34, 0.34, -0.34, 0.34, 0, 3, '#8c8770'); ielltop(-0.2, 0.2, 0.09, 3, '#5f9a3c', 0.9); ielltop(0.22, 0.1, 0.07, 3, '#5f9a3c', 0.9)
            bx, by = P(0, 0, 3); hx_, hy_ = P(0, 0, 33)
            poly([(bx - 2.1, by), (bx, by + 1), (hx_, hy_), (hx_ - 1.1, hy_)], '#dfe6ea'); poly([(bx, by + 1), (bx + 2.1, by), (hx_ + 1.1, hy_), (hx_, hy_)], '#93a1aa')
            poly([(hx_ - 2.2, hy_ - 1.4), (hx_ + 3.4, hy_ - 3), (hx_ + 3.8, hy_ - 0.4), (hx_ - 1.6, hy_ + 1.6)], '#c2ccd2')
            for k in range(3):
                a = k * 2 * math.pi / 3 - 1.25; ca, sa = math.cos(a), math.sin(a); n = (-sa, ca)
                x0, y0 = hx_ - 1.8, hy_ + 0.2
                poly([(x0 + n[0] * 0.6, y0 + n[1] * 0.6), (x0 + ca * 4 + n[0] * 1.7, y0 + sa * 4 + n[1] * 1.7), (x0 + ca * 13, y0 + sa * 13), (x0 - n[0] * 0.6, y0 - n[1] * 0.6)], '#ffffff' if k != 1 else '#dce6ea')
                line(x0 + ca * 9.5, y0 + sa * 9.5, x0 + ca * 12.4, y0 + sa * 12.4, '#ff7a3a', 1.1)
            circ(hx_ - 1.8, hy_ + 0.2, 1.8, '#ffb83a')
        else:
            ibox(-0.42, 0.42, -0.42, 0.42, 0, 3, '#3a3746')
            for (u, v, h, w, c, c2) in [(-0.20, -0.06, 26, 0.10, '#8a5af0', '#c8a8ff'), (0.10, 0.18, 32, 0.12, '#5ae8c8', '#c8fff0'),
                                         (0.22, -0.20, 20, 0.09, '#8a5af0', '#c8a8ff'), (-0.14, 0.26, 16, 0.08, '#5ae8c8', '#c8fff0')]:
                x, y = P(u, v, 3 + h * 0.5)
                gr = min(h * 0.9, 15)
                rg = cairo.RadialGradient(x, y, 0, x, y, gr)
                cc = hexc(c); rg.add_color_stop_rgba(0, cc[0], cc[1], cc[2], 0.35); rg.add_color_stop_rgba(1, cc[0], cc[1], cc[2], 0)
                cx.set_source(rg); cx.arc(x, y, gr, 0, 2 * math.pi); cx.fill()
                bx, by = P(u, v, 3)
                tx, ty = P(u, v, 3 + h)
                poly([(bx - w * 22, by), (tx - 0.4, ty), (tx + 1.6, ty + 1.5), (bx + w * 22, by + 1)], c)
                poly([(tx - 0.4, ty), (bx - w * 22, by), (bx - w * 8, by), (tx, ty + 3)], c2, 0.8)
    return f

def air(b):
    def f():
        shadow(0.46)
        if b == 'abyss':
            # a nodule bed: a patch of silted sea floor strewn with dark potato-sized polymetallic nodules, a few
            # faint bubbles of "dark oxygen" rising from them
            ell(*P(0, 0, 0.5), 16, 8, '#0f2c34', 0.8)
            ell(*P(0, 0, 1.0), 14.5, 7.2, '#1b4852')
            spots = [(-0.30, -0.22, 5.5, 3.6), (0.05, -0.30, 4.6, 3.1), (0.32, -0.12, 5.0, 3.4), (-0.12, 0.02, 6.2, 4.0),
                     (0.18, 0.18, 5.2, 3.5), (-0.34, 0.20, 4.4, 3.0), (0.04, 0.34, 4.0, 2.8), (0.38, 0.32, 3.2, 2.4),
                     (-0.20, -0.40, 3.4, 2.4)]
            for (u, v, rx, ry) in sorted(spots, key=lambda t: t[0] + t[1]):
                x, y = P(u, v, 1.5)
                ell(x + 1.2, y + 1.6, rx, ry * 0.9, '#000000', 0.4)
                ell(x, y - ry * 0.4, rx, ry * 1.15, '#2b2622')
                ell(x - rx * 0.12, y - ry * 0.75, rx * 0.66, ry * 0.62, '#54463c')
                circ(x - rx * 0.35, y - ry * 0.95, 0.9, '#a89684', 0.9)
            for (u, v, h, r) in [(-0.12, 0.02, 20, 1.5), (0.18, 0.18, 14, 1.2), (-0.30, -0.22, 10, 1.0), (0.32, -0.12, 17, 1.2)]:
                x, y = P(u, v, 7)
                for k in range(3):                                              # a short column of bubbles
                    circ(x + (k % 2) * 1.2 - 0.6, y - 4 - k * h / 3.0, r * (1 - 0.15 * k) + 0.7, '#bff4ff', 0.16)
                    circ(x + (k % 2) * 1.2 - 0.6, y - 4 - k * h / 3.0, r * (1 - 0.15 * k), '#e4fcff', 0.85)
        elif b == 'orbit':
            ibox(-0.42, 0.42, -0.40, 0.40, 0, 6, '#3a6a4a')
            wins_L(-0.42, 0.42, 0.40, 1.5, 4.5, '#4aff8a', 4, 1, 0.6, 0.6)
            iroof(-0.42, 0.42, -0.40, 0.40, 6, 9, '#a8d8ff')
            for k in range(4):                                                  # green rows glimpsed under the glass
                v = -0.3 + k * 0.2
                line(*P(-0.36, v, 7), *P(0.36, v, 7), '#4aff8a', 1.2, 0.7)
            line(*P(-0.42, 0, 6), *P(0.42, 0, 6), '#ffffff', 0.8, 0.3)
        elif b == 'ember':
            ibox(-0.40, 0.40, -0.40, 0.40, 0, 3, '#4a5a64')
            icyl(-0.14, -0.10, 0.17, 3, 30, '#8a9aa8'); ielltop(-0.14, -0.10, 0.17, 30, '#c8d8e8')
            quad([P(-0.31, -0.10, 14), P(-0.31, -0.10, 16), P(-0.31, -0.10, 16), P(-0.31, -0.10, 14)], '#5ab8ff')
            icyl(0.22, 0.20, 0.13, 3, 12, '#6a7a88'); ielltop(0.22, 0.20, 0.13, 12, '#9ab0c0')
            ielltop(-0.14, -0.10, 0.07, 30.1, '#5ab8ff')
            line(*P(0.22, 0.20, 12), *P(-0.14, -0.10, 22), '#5a6a78', 2.0)
            circ(*P(-0.14, -0.10, 34), 2.5, '#9ad8ff', 0.5)
        elif b == 'wilds':
            # a pollen filter: a drum with a fan on top between clipped hedges
            for (u, v) in [(-0.34, -0.30), (0.32, -0.34)]: idome(u, v, 0.13, 0, 7, '#4f9a3c')
            icyl(0, 0, 0.32, 0, 17, '#6f929c')
            for z in (5, 9): 
                x, y = P(0, 0, z); cx.save(); cx.translate(x, y); cx.scale(22.6 * 0.32, 11.3 * 0.32); col('#a8ecd8', 0.85); cx.set_line_width(0.22); cx.arc(0, 0, 1, 0.1, math.pi - 0.1); cx.stroke(); cx.restore()
            ielltop(0, 0, 0.32, 17, '#b8d4d8'); ielltop(0, 0, 0.25, 17.2, '#1c3038')
            for k in range(6):
                a = k * math.pi / 3 + 0.3; x, y = P(0, 0, 17.2); line(x, y, x + 5.2 * math.cos(a), y + 2.6 * math.sin(a), '#8fe0c8', 1.4)
            circ(*P(0, 0, 17.6), 1.3, '#f4fff8')
            for (u, v, h) in [(-0.32, 0.30, 6), (0.34, 0.26, 7)]:
                idome(u, v, 0.14, 0, h, '#5fb044'); x, y = P(u, v, h * 0.8); circ(x - 1, y, 0.9, '#ffe27a'); circ(x + 1.6, y + 1.2, 0.8, '#ff8aa8')
            for (u, v, z) in [(-0.10, -0.1, 25), (0.16, 0.0, 22), (0.02, 0.1, 29)]:                  # clean air going up
                x, y = P(u, v, z); circ(x, y, 1.7, '#e8fff0', 0.28); circ(x, y, 0.8, '#ffffff', 0.7)
        else:
            ell(*P(0, 0, 0), 16, 8, '#2a4a3a')
            ell(*P(0, 0, 2), 14.5, 7, '#3a6a52')
            for (u, v, h, r, c) in [(-0.22, -0.16, 9, 6.5, '#5ae8c8'), (0.24, 0.0, 12, 8, '#c07aff'), (-0.04, 0.22, 7, 5.5, '#5ae8c8'), (0.06, -0.20, 14, 5, '#c07aff')]:
                x, y = P(u, v, 0)
                rect(x - 0.9, y - h, 1.8, h, '#d8d0b8')
                circ(x, y - h, r + 2, c, 0.18)
                col(c); cx.save(); cx.translate(x, y - h); cx.scale(r, r * 0.7); cx.arc(0, 0, 1, math.pi, 2 * math.pi); cx.restore(); cx.fill()
                ell(x, y - h, r, r * 0.25, shade(c, 0.6))
                circ(x - r * 0.35, y - h - r * 0.35, 0.9, '#ffffff', 0.8)
            for (u, v, z, c) in [(-0.36, 0.10, 22, '#5ae8c8'), (0.40, -0.30, 24, '#c07aff'), (0.0, -0.10, 27, '#c07aff'),
                                 (0.34, 0.34, 15, '#5ae8c8'), (-0.30, -0.36, 17, '#c07aff')]:
                x, y = P(u, v, z)
                circ(x, y, 2.4, c, 0.18); circ(x, y, 1.0, '#ffffff', 0.8)            # drifting spores
    return f

for b in BIOMES: bld('POWER_' + b.upper(), 32, {'orbit': 32, 'wilds': 64}.get(b, 44), power(b))
for b in BIOMES: bld('AIR_' + b.upper(), 32, {'abyss': 32, 'orbit': 40, 'ember': 40, 'chasm': 36, 'wilds': 46}[b], air(b))

# ---------------------------------------------------------------- services
def clinic():
    shadow(0.44)
    ibox(-0.38, 0.38, -0.34, 0.34, 0, 14, '#f0f4f8')
    quad([P(-0.38, 0.34, 0), P(0.38, 0.34, 0), P(0.38, 0.34, 3), P(-0.38, 0.34, 3)], '#a8c8e0')
    # red cross on the left face
    for (a0, a1, z0, z1) in [(-0.06, 0.06, 4, 12), (-0.19, 0.19, 6.5, 9.5)]:
        quad([P(a0, 0.34, z0), P(a1, 0.34, z0), P(a1, 0.34, z1), P(a0, 0.34, z1)], '#ff3a4a')
    wins_R(-0.34, 0.34, 0.38, 4, 11, '#9fd8ff', 2, 1, 0.5, 0.6, a=0.9)
    for (a0, a1, b0, b1) in [(-0.05, 0.05, -0.16, 0.16), (-0.16, 0.16, -0.05, 0.05)]:           # cross on the roof
        quad([P(a0, b0, 14), P(a1, b0, 14), P(a1, b1, 14), P(a0, b1, 14)], '#ff3a4a')
def guard():
    shadow(0.44)
    ibox(-0.38, 0.38, -0.34, 0.34, 0, 12, '#3a5ab8')
    quad([P(-0.38, 0.34, 0), P(0.38, 0.34, 0), P(0.38, 0.34, 2.5), P(-0.38, 0.34, 2.5)], '#22357a')
    cx_, cy_ = P(0, 0.34, 7.5)
    poly([(cx_, cy_ - 5), (cx_ + 4.5, cy_ - 2.8), (cx_ + 3.6, cy_ + 2.5), (cx_, cy_ + 5), (cx_ - 3.6, cy_ + 2.5), (cx_ - 4.5, cy_ - 2.8)], '#ffd84a')
    poly([(cx_, cy_ - 3), (cx_ + 2.6, cy_ - 1.6), (cx_ + 2, cy_ + 1.6), (cx_, cy_ + 3), (cx_ - 2, cy_ + 1.6), (cx_ - 2.6, cy_ - 1.6)], '#3a5ab8')
    wins_R(-0.34, 0.34, 0.38, 4, 10, '#ffd84a', 2, 1, 0.4, 0.5, a=0.85)
    ibox(-0.10, 0.10, -0.10, 0.10, 12, 16, '#2c4890')
    line(*P(0, 0, 16), *P(0, 0, 24), '#c8d8ff', 1.3); circ(*P(0, 0, 24.5), 1.5, '#ff4a4a')
def repair():
    shadow(0.46)
    ibox(-0.42, 0.42, -0.36, 0.36, 0, 11, '#ff9a3a')
    quad([P(-0.30, 0.36, 0), P(0.30, 0.36, 0), P(0.30, 0.36, 8), P(-0.30, 0.36, 8)], '#3a2a1a')
    for k in range(4):
        z = 1.5 + k * 1.7
        line(*P(-0.30, 0.36, z), *P(0.30, 0.36, z), '#5a4a3a', 0.8)
    quad([P(-0.42, 0.36, 8.5), P(0.42, 0.36, 8.5), P(0.42, 0.36, 10), P(-0.42, 0.36, 10)], '#2a2a2a', 0.0)
    gx, gy = P(0, 0, 11)
    ell(gx, gy, 6.5, 3.2, '#4a4a4a'); ell(gx, gy - 0.4, 5.2, 2.5, '#9a9a9a'); ell(gx, gy - 0.6, 2.2, 1.1, '#ff9a3a')
    for k in range(6):
        a = k * math.pi / 3
        circ(gx + 5.4 * math.cos(a), gy + 2.7 * math.sin(a) - 0.4, 0.8, '#4a4a4a')
    quad([P(0.42, -0.30, 3), P(0.42, 0.30, 3), P(0.42, 0.30, 5), P(0.42, -0.30, 5)], '#2a2a2a', 0.8)
def park():
    ell(*P(0, 0, 0), 16, 8, '#2a8a4a')
    ell(*P(0, 0, 0.8), 15, 7.3, '#3fb060')
    poly([P(-0.5, 0.05), P(0.5, 0.05), P(0.5, -0.05), P(-0.5, -0.05)], '#d8c8a0', 0.5)
    for (u, v, r, h) in [(-0.22, -0.22, 6, 9), (0.26, -0.05, 5, 8), (-0.08, 0.26, 5.5, 7), (0.18, 0.28, 4.5, 6)]:
        x, y = P(u, v, 0)
        ell(x + 1, y + 1, r, r * 0.5, '#0a2a12', 0.4)
        rect(x - 0.8, y - h * 0.5, 1.6, h * 0.5, '#7a5a3a')
        circ(x, y - h, r, '#2f8a44'); circ(x - 0.5, y - h - 0.6, r * 0.82, '#4ac860')
        circ(x - r * 0.3, y - h - r * 0.35, r * 0.35, '#b8ffb0', 0.8)
def turret_base():
    shadow(0.46)
    icyl(0, 0, 0.40, 0, 4, '#6a7484'); ielltop(0, 0, 0.32, 4.1, '#4a5260')
    ielltop(0, 0, 0.22, 4.2, '#6a7484'); ielltop(0, 0, 0.12, 4.3, '#2a3038')
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        x, y = P(0.32 * math.cos(a) * 0.78, 0.32 * math.sin(a) * 0.78, 4.3)
        circ(x, y, 0.8, '#5ae8ff', 0.9)
def pylon():
    shadow(0.34)
    icyl(0, 0, 0.26, 0, 4, '#5a6478'); ielltop(0, 0, 0.20, 4.1, '#8a94a8')
    # tapered spire
    t, l, r = faces('#8a94a8')
    poly([P(-0.09, 0.09, 4), P(0.09, 0.09, 4), P(0.0, 0.0, 40), P(0.0, 0.0, 40)], l)
    poly([P(0.09, 0.09, 4), P(0.09, -0.09, 4), P(0.0, 0.0, 40)], r)
    poly([P(-0.09, 0.09, 4), P(0.09, 0.09, 4), P(0.0, 0.0, 40)], l)
    for z in (12, 20, 28):
        x, y = P(0, 0, z)
        ell(x, y, 5.5 - z * 0.12, 2.8 - z * 0.06, '#5ae8ff', 0.0)
        cx.save(); cx.translate(x, y); cx.scale(5.5 - z * 0.1, 2.8 - z * 0.05); col('#5ae8ff', 0.8); cx.set_line_width(0.35)
        cx.arc(0, 0, 1, 0, 2 * math.pi); cx.stroke(); cx.restore()
    x, y = P(0, 0, 44)
    rg = cairo.RadialGradient(x, y, 0, x, y, 8)
    rg.add_color_stop_rgba(0, 1, 1, 1, 1); rg.add_color_stop_rgba(0.35, 0.5, 0.95, 1, 0.9); rg.add_color_stop_rgba(1, 0.3, 0.8, 1, 0)
    cx.set_source(rg); cx.rectangle(x - 9, y - 9, 18, 18); cx.fill()
def rubble():
    rnd = random.Random(7)
    shadow(0.40, 0.25)
    items = []
    for i in range(11):
        u, v = rnd.uniform(-0.36, 0.36), rnd.uniform(-0.36, 0.36)
        items.append((u + v, u, v))
    for _, u, v in sorted(items):
        s = rnd.uniform(0.07, 0.15); h = rnd.uniform(1.5, 5)
        ibox(u - s, u + s, v - s, v + s, 0, h, rnd.choice(['#6a6a6a', '#8a847a', '#4a4a4a', '#7a746a']))
    line(*P(-0.2, 0.1, 5), *P(0.2, -0.2, 7), '#3a3a3a', 1.2)
def missile_battery():
    shadow(0.46)
    icyl(0, 0, 0.40, 0, 6, '#7a6a5a'); ielltop(0, 0, 0.34, 6.1, '#5a4a40'); ielltop(0, 0, 0.24, 6.2, '#8a7a68')
    ibox(-0.16, 0.16, -0.16, 0.16, 6, 9, '#3a3028')
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        x, y = P(0.30 * math.cos(a), 0.30 * math.sin(a), 6.3)
        circ(x, y, 0.9, '#ff9a3a', 0.95)
def flak_tower():
    shadow(0.46)
    icyl(0, 0, 0.40, 0, 4, '#6a7a70'); ielltop(0, 0, 0.32, 4.1, '#4a5a50')
    ibox(-0.12, 0.12, -0.12, 0.12, 4, 10, '#7a8a80')
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        x, y = P(0.28 * math.cos(a), 0.28 * math.sin(a), 4.2)
        circ(x, y, 0.9, '#ffd84a', 0.95)
    ielltop(0, 0, 0.14, 10.1, '#2a3a30')
def tesla_coil():
    shadow(0.44)
    icyl(0, 0, 0.36, 0, 5, '#5a6a88'); ielltop(0, 0, 0.30, 5.1, '#3a4458')
    t, l, r = faces('#8a9ab8')
    poly([P(-0.10, 0.10, 5), P(0.10, 0.10, 5), P(0.03, 0.0, 34), P(-0.03, 0.0, 34)], l)
    poly([P(0.10, 0.10, 5), P(0.10, -0.10, 5), P(0.03, 0.0, 34)], r)
    for z, rho in [(10, 0.26), (16, 0.22), (22, 0.18), (28, 0.14)]:
        x, y = P(0, 0, z)
        cx.save(); cx.translate(x, y); cx.scale(22.6 * rho, 11.3 * rho); col('#7fe9ff', 0.95); cx.set_line_width(0.22)
        cx.arc(0, 0, 1, 0, 2 * math.pi); cx.stroke(); cx.restore()
    x, y = P(0, 0, 36)
    circ(x, y, 3.4, '#c8f4ff'); circ(x, y, 2.0, '#ffffff')
def rail_base():                                                      # the railgun (DEFEND): its capacitors glow
    shadow(0.46)
    icyl(0, 0, 0.42, 0, 5, '#6a58a0'); ielltop(0, 0, 0.36, 5.1, '#4a3a6a'); ielltop(0, 0, 0.26, 5.2, '#7a68b4')
    ibox(-0.14, 0.14, -0.14, 0.14, 5, 12, '#54448c')
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        u, v = 0.31 * math.cos(a), 0.31 * math.sin(a)
        icyl(u, v, 0.06, 5, 9, '#c8a0e8'); x, y = P(u, v, 9.4); circ(x, y, 1.2, '#ff9aff')
for nm, h, fn in [('CLINIC', 34, clinic), ('GUARD', 40, guard), ('REPAIR', 36, repair), ('PARK', 32, park),
                  ('TURRET', 28, turret_base), ('PYLON', 60, pylon), ('RUBBLE', 24, rubble),
                  ('MISSILE', 30, missile_battery), ('FLAK', 28, flak_tower), ('TESLA', 52, tesla_coil), ('RAIL', 32, rail_base)]:
    bld(nm, 32, h, fn)

def hub():
    # a landmark: a command tower on a wide plinth
    shadow(0.52, 0.35)
    ibox(-0.50, 0.50, -0.50, 0.50, 0, 5, '#9aa4b8')
    for (u, v) in [(-0.44, 0.44), (0.44, 0.44), (0.44, -0.44), (-0.44, -0.44)]:
        circ(*P(u, v, 5.5), 1.4, '#5ae8ff')
    icyl(0, 0, 0.36, 5, 17, '#c0c8d8'); ielltop(0, 0, 0.36, 17, '#e8eef8')
    ielltop(0, 0, 0.30, 17.1, '#8a94b0')
    for k in range(10):                                                  # ring of lit windows
        a = math.pi * (0.1 + 0.8 * k / 9)
        x, y = P(0.36 * math.cos(a), 0.36 * math.sin(a), 11)
        rect(x - 1, y - 2.5, 2, 4, '#ffe58a')
    icyl(0, 0, 0.20, 17, 36, '#a8b0c8'); ielltop(0, 0, 0.20, 36, '#e8eef8')
    for z in (23, 30):
        x, y = P(0, 0, z)
        cx.save(); cx.translate(x, y); cx.scale(22.6 * 0.215, 11.3 * 0.215); col('#ffd84a', 0.9); cx.set_line_width(0.14)
        cx.arc(0, 0, 1, 0, math.pi); cx.stroke(); cx.restore()
    idome(0, 0, 0.14, 36, 9, '#ffd84a', glass=True)
    line(*P(0, 0, 44), *P(0, 0, 58), '#c8d0e0', 1.6)
    x, y = P(0, 0, 59)
    rg = cairo.RadialGradient(x, y, 0, x, y, 8)
    rg.add_color_stop_rgba(0, 1, 1, 1, 1); rg.add_color_stop_rgba(0.4, 0.4, 0.9, 1, 0.8); rg.add_color_stop_rgba(1, 0.3, 0.8, 1, 0)
    cx.set_source(rg); cx.rectangle(x - 9, y - 9, 18, 18); cx.fill()
bld('HUB', 32, 72, hub)

def gun():
    ell(11, 6, 5.5, 3.2, '#000000', 0.25)
    rect(8, 3, 12, 3, '#2a3038'); rect(9, 3.4, 11, 2, '#9aa8b8'); rect(18, 3.6, 2, 1.6, '#5ae8ff')
    circ(8, 4.5, 4.6, '#6a7484'); circ(8, 4.5, 3.6, '#b8c4d4'); circ(7.2, 3.6, 1.3, '#ffffff', 0.7)
add('GUN', 22, 10, gun, 8, 5, centre=(8, 5))
def missile_gun():
    ell(12, 7, 6.5, 3.4, '#000000', 0.25)
    rect(8, 2, 14, 3, '#2a2420'); rect(8, 6, 14, 3, '#2a2420'); rect(9, 2.4, 13, 2, '#d8c8b0'); rect(9, 6.4, 13, 2, '#d8c8b0')
    poly([(22, 2.4), (25, 3.4), (22, 4.4)], '#ff5a3a'); poly([(22, 6.4), (25, 7.4), (22, 8.4)], '#ff5a3a')
    circ(8, 5.5, 4.6, '#7a6a58'); circ(8, 5.5, 3.6, '#a89880'); circ(7.2, 4.6, 1.3, '#ffffff', 0.7)
add('MGUN', 26, 12, missile_gun, 8, 6, centre=(8, 6))
def flak_gun():
    ell(9, 6, 5.5, 3.2, '#000000', 0.25)
    rect(7, 2, 11, 2, '#2a3038'); rect(7, 5.6, 11, 2, '#2a3038'); rect(8, 2.3, 10, 1.4, '#d0dcd0'); rect(8, 5.9, 10, 1.4, '#d0dcd0')
    rect(16, 2.3, 2, 1.4, '#ffd84a'); rect(16, 5.9, 2, 1.4, '#ffd84a')
    circ(7, 4.8, 4.2, '#6a7a70'); circ(7, 4.8, 3.2, '#a8b8b0'); circ(6.3, 4, 1.2, '#ffffff', 0.7)
add('FGUN', 20, 10, flak_gun, 7, 5, centre=(7, 5))
def rail_gun():
    ell(14, 7, 8, 3.2, '#000000', 0.25)
    rect(6, 2, 25, 2.4, '#241a3c'); rect(6, 6.2, 25, 2.4, '#241a3c'); rect(8, 2.4, 22, 1.4, '#c8b8f0'); rect(8, 6.6, 22, 1.4, '#c8b8f0')
    rect(10, 4.6, 21, 1.4, '#ff9aff')
    circ(8, 5.4, 4.8, '#54448c'); circ(8, 5.2, 3.7, '#a898d8'); circ(7.2, 4.4, 1.4, '#ffffff', 0.7)
add('RGUN', 32, 12, rail_gun, 8, 6, centre=(8, 6))

# ---------------------------------------------------------------- damage overlays (diamond in the bottom 16 rows of 32x32)
def fire(k):
    def f():
        rnd = random.Random(20 + k)
        for i in range(8):
            u, v = rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3)
            x, y = P(u, v, 3); r = rnd.uniform(2.2, 3.8)
            h = rnd.uniform(7, 15) * (0.8 + 0.2 * math.sin(k * 1.6 + i))
            poly([(x - r, y), (x + 0.3 * math.sin(k + i), y - h), (x + r, y)], '#ff5a14', 0.92)
            poly([(x - r * 0.5, y), (x + 0.4, y - h * 0.6), (x + r * 0.5, y)], '#ffd84a', 0.95)
        ell(*P(0, 0, 18 + k % 2), 7, 3, '#3a3a3a', 0.45)
    return f
def flood(k):
    def f():
        cx.save(); diamond_clip(32, 16, 0, 16)
        solid_diamond('#2a8aff', 0.5, 32, 16, 0, 16)
        for i in range(5):
            u = -0.45 + i * 0.22 + (k * 0.05) % 0.22
            line(*P(u, -0.5, 0), *P(u, 0.5, 0), '#bfe8ff', 0.9, 0.55)
        cx.restore()
        for i in range(3):
            circ(*P(-0.2 + i * 0.2, 0.1 - i * 0.18, 2 + (k * 3 + i * 4) % 10), 1.1, '#e8ffff', 0.8)
    return f
def gas(k):
    def f():
        rnd = random.Random(40 + k)
        solid_diamond('#6a30c0', 0.20, 32, 16, 0, 16)
        for i in range(7):
            u = rnd.uniform(-0.3, 0.3) + 0.03 * k * (1 if i % 2 else -1); v = rnd.uniform(-0.3, 0.3)
            x, y = P(u, v, 4 + ((rnd.uniform(0, 14) + k * 2.5) % 14)); r = rnd.uniform(3.5, 6)
            rg = cairo.RadialGradient(x, y, 0, x, y, r)
            c = hexc('#b8ff4a' if i % 3 == 0 else '#b060ff')
            rg.add_color_stop_rgba(0, c[0], c[1], c[2], 0.75); rg.add_color_stop_rgba(1, c[0], c[1], c[2], 0)
            cx.set_source(rg); cx.rectangle(x - r, y - r, 2 * r, 2 * r); cx.fill()
    return f
for k in range(4): add('FIRE_%d' % k, 32, 32, fire(k))
for k in range(4): add('GAS_%d' % k, 32, 32, gas(k))
for k in range(4): add('FLOOD_%d' % k, 32, 32, flood(k))
def grown(k):                                            # overgrown: creepers that climb, and toadstools
    def f():
        solid_diamond('#2f7a24', 0.30, 32, 16, 0, 16); cx.set_line_cap(cairo.LINE_CAP_ROUND)
        for i, (u, v, h, b_) in enumerate([(-0.34, -0.10, 17, 5), (0.05, -0.32, 20, -5), (0.32, 0.0, 14, 4), (-0.05, 0.30, 12, -4)]):
            x, y = P(u, v, 0); s = 1.6 * math.sin(k * math.pi / 2 + i * 1.7)
            for w, c in ((2.8, '#1b4a1c'), (1.4, '#58b040')):
                col(c); cx.set_line_width(w); cx.move_to(x, y); cx.curve_to(x - b_, y - h * 0.4, x + b_ + s, y - h * 0.7, x + b_ * 0.5 + s, y - h)
                cx.curve_to(x + b_ * 0.3 + s, y - h - 4, x - b_ * 0.4 + s, y - h - 3, x - b_ * 0.3 + s, y - h + 1); cx.stroke()
        for (u, v, h, r, c) in [(-0.18, 0.10, 5, 3.4, '#e0506a'), (0.20, 0.22, 4, 2.8, '#e8703a'), (0.16, -0.14, 6, 3, '#e0506a')]:
            x, y = P(u, v, 0); line(x, y, x, y - h, '#e8dfc0', 1.4)
            cx.save(); cx.translate(x, y - h); cx.scale(r, r * 0.8); col(c); cx.arc(0, 0, 1, math.pi, 2 * math.pi); cx.fill(); cx.restore(); ell(x, y - h, r, r * 0.3, shade(c, 0.6))
            circ(x - r * 0.3, y - h - r * 0.4, 0.6, '#fff0d8')
    return f
for k in range(4): add('GROWN_%d' % k, 32, 32, grown(k))

# ---------------------------------------------------------------- the building sets
# One set of building sprites per biome (floor plate baked into every diamond), all with the same layout:
# region id = RIB_BASE[biome] + RIO_<NAME>. POWER and AIR are the biome's own plant.
SET_BASE = []
SET_OFF = []
for bi, b in enumerate(BIOMES):
    SET_BASE.append(len(regions))
    for (name, w, h, fn, hx, hy, centre) in BLD:
        base = name
        if name.startswith('POWER_') or name.startswith('AIR_'):
            if not name.endswith('_' + b.upper()): continue
            base = name.split('_')[0]
        if bi == 0: SET_OFF.append((base, len(regions) - SET_BASE[0]))
        add('B%d_%s' % (bi, base), w, h, fn, hx, hy, centre, floor=b)

# ---------------------------------------------------------------- the dome (glass / energy cap)
# White, alpha-only strips: the game draws them rotated along the dome's outline (src/dome.lua), tinted per biome and
# with additive blending. Each has its line at the hotspot, "outward" up (-y) and "inward" down; the two ends
# fade over DM_FADE pixels so strips that overlap by that much add up to a constant.
DM_LEN, DM_FADE = 32, 8
def dm_strip(name, h, y0, stops):
    """stops: (distance in px inward of the line, alpha), linear in between; negative = outward"""
    def f():
        g = cairo.LinearGradient(0, 0, 0, h)
        for d, a in stops:
            g.add_color_stop_rgba(max(0.0, min(1.0, (y0 + d) / h)), 1, 1, 1, a)
        m = cairo.LinearGradient(0, 0, DM_LEN, 0)
        m.add_color_stop_rgba(0, 0, 0, 0, 0); m.add_color_stop_rgba(DM_FADE / DM_LEN, 0, 0, 0, 1)
        m.add_color_stop_rgba(1 - DM_FADE / DM_LEN, 0, 0, 0, 1); m.add_color_stop_rgba(1, 0, 0, 0, 0)
        cx.set_source(g); cx.mask(m)
    add(name, DM_LEN, h, f, DM_LEN // 2, y0)

def dm_curve(d, k):
    """soft falloff: 1 at d = 0, about 0 at d = k"""
    return max(0.0, 1 - d / k) ** 2

def dm_profile(line_a, inner, outer, ik, ok, y0):
    """a bright line (peak line_a, about 1.6 px wide) with a glow inward (peak `inner`, reach ik) and outward"""
    st = []
    for d in range(-int(ok), int(ik) + 1):
        glow = outer * dm_curve(-d, ok) if d < 0 else inner * dm_curve(d, ik)
        ln = line_a * math.exp(-(d / 1.05) ** 2)
        st.append((d, 1 - (1 - ln) * (1 - glow)))
    return st

# the silhouette of the cap: a bright line with a wide soft glow inside it (the glass seen edge-on is brighter)
dm_strip("DM_CROWN", 40, 8, dm_profile(0.95, 0.40, 0.30, 30, 6, 8))
# where the glass meets the ground: a thin line, a little glow on both sides
dm_strip('DM_RIM', 24, 8, dm_profile(0.85, 0.28, 0.20, 14, 6, 8))
# the specular streak: narrow, bright, symmetric
dm_strip('DM_SPEC', 12, 6, [(-5, 0.0), (-2.5, 0.28), (-1, 0.8), (0, 1.0), (1, 0.8), (2.5, 0.28), (5, 0.0)])
# a faint meridian line of the glass
dm_strip('DM_GRID', 8, 4, [(-3, 0.0), (-1, 0.5), (0, 0.7), (1, 0.5), (3, 0.0)])

def dm_glint():
    for r, a in [(14, 0.05), (10, 0.10), (7, 0.18), (4.5, 0.30), (2.5, 0.5)]:
        ell(16, 8, r * 16 / 14 * 1.15, r * 8 / 14 * 1.15, '#ffffff', a)
    ell(16, 8, 3.2, 1.4, '#ffffff', 0.9)
add('DM_GLINT', 32, 16, dm_glint, 16, 8)

# ---------------------------------------------------------------- tall sprites in two rectangles
# The GPU is charged for a sprite's whole rectangle, transparent pixels included, and a tall building is much narrower than
# 32 above its floor diamond. So a tall building sprite (set sprites taller than 36 px) is cut in two rectangles of the same
# texture pixels: the region keeps its id and becomes the lower part (the diamond and the bottom of the body, full width), and
# a new region, id + ISO_TOPD, is the upper part trimmed left and right to the body's pixels, with a hotspot that puts it
# in the same place (so the game draws it right after the lower part, at the same point). The cut row is the one that
# makes the two rectangles' area the least. The choice of which sprites are cut is made at 1x (a cut that saves less than
# 15% of the area is not worth the extra draw) and the other levels follow it. No texture pixels are added.
SPLIT_MIN_H = 36
SPLIT_SAVE = 0.85
surf.flush()
_data = bytes(surf.get_data())
_stride = surf.get_stride()

def region_rows(x, y, w, h):
    rows = []
    for r in range(h):
        base = (y + r) * _stride + x * 4
        xs = [c for c in range(w) if _data[base + c * 4 + 3] > 2]
        rows.append((min(xs), max(xs)) if xs else None)
    return rows

def best_split(reg, limit):
    name, x, y, w, h, hx, hy = reg
    if w == 0: return None
    rows = region_rows(x, y, w, h)
    full = w * h
    best = None
    for k in range(1, hy + 1):
        top = [r for r in rows[:k] if r]
        if not top: continue
        l = min(r[0] for r in top); rr = max(r[1] for r in top)
        cost = (rr - l + 1) * k + w * (h - k)
        if best is None or cost < best[0]: best = (cost, k, l, rr)
    if best is None: return None
    if limit and not (h > SPLIT_MIN_H and best[0] <= SPLIT_SAVE * full): return None
    return best

TOPD = len(regions)
tops = {}                                  # id -> (x, y, w, h, hx, hy) of the upper part
split_names = arg('--split')
if split_names: split_names = set(json.load(open(split_names)))
cut = []
area_before = area_after = 0
for i, reg in enumerate(regions):
    name = reg[0]
    if not (name[0] == 'B' and name[1].isdigit() and name[2] == '_'): continue
    if split_names is not None and name not in split_names: continue
    b = best_split(reg, split_names is None)
    if b is None: continue
    cost, k, l, rr = b
    _, x, y, w, h, hx, hy = reg
    tops[i + TOPD] = (x + l, y, rr - l + 1, k, hx - l, hy)
    regions[i] = (name, x, y + k, w, h - k, hx, hy - k)
    cut.append(name)
    area_before += w * h
    area_after += w * (h - k) + (rr - l + 1) * k

# ---------------------------------------------------------------- write
os.makedirs(os.path.join(ROOT, 'assets'), exist_ok=True)
surf.write_to_png(os.path.join(ROOT, 'assets', PNG))
rects = [[i] + list(r[1:]) for i, r in enumerate(regions)] + [[i] + list(t) for i, t in sorted(tops.items())]
print('iso atlas q=%d: %d regions + %d upper parts, used rows to y=%d; the %d cut sprites charge %d pixels instead of %d (%d%%)'
      % (Q, len(regions), len(tops), shelf['y'] + shelf['h'], len(cut), area_after, area_before, 100 * area_after // max(1, area_before)))
if arg('--json'):
    json.dump(rects, open(arg('--json'), 'w'))
    sys.exit(0)

# the main run (1x): make the other levels, then write the Lua file
levels = {4: rects}
tmp = tempfile.mkdtemp()
sp = os.path.join(tmp, 'split.json'); json.dump(cut, open(sp, 'w'))
for q, part in ((2, ''), (3, ''), (5, ''), (6, 'a'), (6, 'b')):
    js = os.path.join(tmp, 'q%d%s.json' % (q, part))
    subprocess.check_call([sys.executable, os.path.abspath(__file__), '--q', str(q), '--part', part, '--split', sp, '--json', js])
    levels[str(q) + part] = json.load(open(js))
    # (the ids are the same in every texture; a part leaves the other biomes' sprites and their upper parts undefined)
    assert set(r[0] for r in levels[str(q) + part]) <= set(r[0] for r in rects), 'the levels differ in their regions'
levels[2], levels[3], levels[5] = levels['2'], levels['3'], levels['5']

out = ['-- GENERATED by tools/make_iso.py -- do not edit.',
       '-- Region ids of the isometric sprites, the code that defines them in the textures isotex2, isotex3, isotex and isotex5',
       '-- (one per zoom level, 1/2x, 3/4x, 1x, 5/4x: the same art drawn again at each scale, the same ids in each) and the table of',
       '-- the sprites that are cut in two rectangles.',
       '-- Every sprite has its tile diamond in its bottom rows; the hotspot is the diamond\'s top vertex.',
       '']
for i, r in enumerate(regions):
    out.append('RI_%s = %d' % (r[0], i))
out.append('ISO_COUNT = %d' % len(regions))
out.append('-- the building sets: region id = RIB_BASE[biome] + RIO_<NAME>')
out.append('RIB_BASE = { %s }' % ', '.join(str(v) for v in SET_BASE))
for nm, off in SET_OFF: out.append('RIO_%s = %d' % (nm, off))
out.append('')
out.append('-- Tall sprites are two rectangles: the region is the lower part, and region + ISO_TOPD the upper part, drawn right after it.')
out.append('-- Bit (id %% 24) of word ISO_TOPBITS[id // 24 + 1] is set for the ids that have an upper part (iso_top()).')
out.append('ISO_TOPD = %d' % TOPD)
words = [0] * (TOPD // 24 + 1)
for i in sorted(tops): words[(i - TOPD) // 24] |= 1 << ((i - TOPD) % 24)
out.append('ISO_TOPBITS = { %s }' % ', '.join(str(v) for v in words))
out.append('')
names = {2: 'isotex2', 3: 'isotex3', 4: 'isotex', 5: 'isotex5', '6a': 'isotex6a', '6b': 'isotex6b'}
for q in (2, 3, 4, 5, '6a', '6b'):
    out.append('-- the regions of %s (%s x)' % (names[q], {2: '1/2', 3: '3/4', 4: '1', 5: '5/4', '6a': '3/2, abyss and orbit', '6b': '3/2, ember, chasm and wilds'}[q]))
    out.append('function iso_define_q%s()' % q)
    out.append('    ioports.gpu.texture = %s' % names[q])
    for (i, x, y, w, h, hx, hy) in levels[q]:
        if w == 0: continue
        out.append('    ioports.gpu.region = %d ioports.gpu.minX = %d ioports.gpu.minY = %d ioports.gpu.maxX = %d ioports.gpu.maxY = %d ioports.gpu.hotX = %d ioports.gpu.hotY = %d'
                   % (i, x, y, x + w - 1, y + h - 1, x + hx, y + hy))
    out.append('end')
    out.append('')
out.append('-- boot defines the 1x level only; zm_apply (zoom.lua) defines each other level the first time it is used (a region definition')
out.append('-- is a few instructions, and boot has little to spare)')
out.append('function iso_define()')
out.append('    iso_define_q4()')
out.append('end')
with open(os.path.join(ROOT, 'src', 'iso_atlas.lua'), 'w') as fp:
    fp.write('\n'.join(out) + '\n')
print('%s written' % os.path.join('src', 'iso_atlas.lua'))
