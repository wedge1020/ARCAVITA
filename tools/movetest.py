#!/usr/bin/env python3
"""Headless checks of the cursor controls in v32sim: movement along one grid axis in every rotation, hold timing
(first move at once, then a delayed slow repeat), one-frame taps, the X combos (tap = build menu, X + L / R turns the view,
X + UP / DOWN switches the view), the Y combos (tap = overlay, Y + UP / DOWN = zoom) and the save of the rotation and the zoom.

    python3 tools/movetest.py [--plain]        (needs a built cartridge; exit status 0 when every check passes)

Each check starts a new Abyss colony (the cursor is at 24, 20), plays an input script and reads cur_x, cur_y, iso_rot,
view_mode and menu from the globals at the end."""
import os, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
plain = '--plain' in sys.argv
ROM = os.path.join(ROOT, 'bin', 'ARCAVITA.v32' if plain else 'ARCAVITAOpt.v32')
ASM = open(os.path.join(ROOT, 'obj', 'ARCAVITA.asm' if plain else 'ARCAVITAOpt.asm')).read()
ADDR = dict(re.findall(r'^%define\s+var_(\S+)\s+(0x[0-9A-Fa-f]+)\s*$', ASM, re.M))
VARS = ['cur_x', 'cur_y', 'iso_rot', 'view_mode', 'menu', 'gs', 'zm_lv', 'overlay']

START = 90                       # the colony is up (title, then the site choice, as in tools/playscript.py)
BOOT = 'A@30-31,A@60-61'

# the d-pad in the frame of the view: RIGHT = u+1, DOWN = v+1, LEFT = u-1, UP = v-1; the grid step of u and v per rotation
UX, UY, VX, VY = [1, 0, -1, 0], [0, -1, 0, 1], [0, 1, 0, -1], [1, 0, -1, 0]
DIR = {'RIGHT': (1, 0), 'DOWN': (0, 1), 'LEFT': (-1, 0), 'UP': (0, -1)}

def grid_step(rot, du, dv):
    return (du * UX[rot] + dv * VX[rot], du * UY[rot] + dv * VY[rot])

def moves_after(hold):
    """tiles moved by a direction held for `hold` frames (first move on frame 2, or on release after one frame)"""
    if hold <= 0: return 0
    n = 1
    for v in range(2, hold + 1):
        if v >= 20 and ((v - 20) % 7 == 0 if v < 62 else (v - 62) % 4 == 0): n += 1
    return n

def run(events, frames):
    cmd = tempfile.NamedTemporaryFile('w', suffix='.cmd', delete=False)
    for n in VARS: cmd.write('d/d %s %s\n' % (ADDR[n], n))
    cmd.close()
    card = tempfile.mktemp(suffix='.memc')
    open(card, 'wb').write(b'V32-MEMC' + bytes(262144 * 4))
    out = subprocess.run(['v32sim', '--turbo', '--seed=1', '--fixed-clock', '-x', '-r', '-M', card, '--max-frames=%d' % frames,
                          '-C', cmd.name, '--input=' + BOOT + ',' + ','.join(events), ROM],
                         stdin=subprocess.DEVNULL, capture_output=True, text=True).stdout
    os.unlink(cmd.name); os.unlink(card)
    r = {}
    for line in out.splitlines():
        m = re.search(r'd:(-?\d+):(\w+)$', line)
        if m and m.group(2) in VARS: r[m.group(2)] = int(m.group(1))
    return r

def turn_events(t, steps):
    """X + R (steps > 0) or X + L: one rotation step each; returns the events and the next free frame"""
    ev = []
    for _ in range(abs(steps)):
        ev.append('X@%d-%d' % (t, t + 4)); ev.append('%s@%d-%d' % ('R' if steps > 0 else 'L', t + 1, t + 1)); t += 8
    return ev, t

tests = []
def check(name, events, frames, expect):
    tests.append((name, events, frames, expect))

# holding each direction for 70 frames, in every rotation (the camera and the view stay where they are)
for rot in range(4):
    for d, (du, dv) in DIR.items():
        ev, t = turn_events(START + 10, rot)
        ev.append('%s@%d-%d' % (d, t + 4, t + 4 + 69))
        n = moves_after(70)
        gx, gy = grid_step(rot, du, dv)
        check('hold %-5s rot %d (%d tiles along one axis)' % (d, rot, n), ev, t + 4 + 70 + 6,
              dict(cur_x=24 + VX[rot] * 2 + gx * n, cur_y=18 + VY[rot] * 2 + gy * n, iso_rot=rot, view_mode=1, menu=0))
# taps: 1 to 19 frames move one tile, 20 frames two
for hold, tiles in [(1, 1), (2, 1), (3, 1), (10, 1), (19, 1), (20, 2), (26, 2), (27, 3)]:
    ev = ['RIGHT@%d-%d' % (START + 10, START + 9 + hold)]
    check('tap RIGHT for %d frame(s) moves %d tile(s)' % (hold, tiles), ev, START + 10 + hold + 10, dict(cur_x=24 + tiles, cur_y=20))
# two directions together: both axes; one pressed a frame late is still one move
check('RIGHT+DOWN together: u+1, v+1 (one tile each)', ['RIGHT+DOWN@%d-%d' % (START + 10, START + 14)], START + 40, dict(cur_x=25, cur_y=21))
check('DOWN a frame after RIGHT: still one move of both', ['RIGHT@%d-%d' % (START + 10, START + 14), 'DOWN@%d-%d' % (START + 11, START + 14)],
      START + 40, dict(cur_x=25, cur_y=21))
# B held: 4 tiles at a time
check('B + RIGHT tap moves 4 tiles', ['B@%d-%d' % (START + 8, START + 20), 'RIGHT@%d-%d' % (START + 10, START + 11)], START + 40, dict(cur_x=28, cur_y=20))
# the X combos
check('X tap opens the build menu', ['X@%d-%d' % (START + 10, START + 14)], START + 30, dict(menu=2, iso_rot=0, view_mode=1))
check('X held long, nothing else: menu on release', ['X@%d-%d' % (START + 10, START + 80)], START + 100, dict(menu=2))
check('X + R turns right, no menu', ['X@%d-%d' % (START + 10, START + 20), 'R@%d-%d' % (START + 12, START + 12)], START + 40, dict(menu=0, iso_rot=1))
def turned(r): return dict(menu=0, iso_rot=r, cur_x=24 + VX[r] * 2, cur_y=18 + VY[r] * 2)
check('X + R twice: the cursor keeps its place on the screen, round the spire', ['X@%d-%d' % (START + 10, START + 30), 'R@%d-%d' % (START + 12, START + 13),
      'R@%d-%d' % (START + 20, START + 21)], START + 50, turned(2))
check('X + L turns left (3)', ['X@%d-%d' % (START + 10, START + 20), 'L@%d-%d' % (START + 12, START + 12)], START + 40, dict(menu=0, iso_rot=3))
# (the cursor is 2 tiles "down" from the spire, 32 pixels to the left and 16 down on the screen: from above that is 2 tiles left, 1 down)
check('X + UP: overhead view, no menu, the cursor at its place on the screen', ['X@%d-%d' % (START + 10, START + 30), 'UP@%d-%d' % (START + 12, START + 16)], START + 50,
      dict(menu=0, view_mode=0, cur_x=22, cur_y=19))
check('X + UP then X + DOWN: back to iso, on the same tile', ['X@%d-%d' % (START + 10, START + 30), 'UP@%d-%d' % (START + 12, START + 16),
      'X@%d-%d' % (START + 40, START + 60), 'DOWN@%d-%d' % (START + 42, START + 46)], START + 80, dict(menu=0, view_mode=1, cur_x=24, cur_y=20))
check('L alone is still the previous tool, R the next (no rotation)', ['R@%d-%d' % (START + 10, START + 11)], START + 30, dict(iso_rot=0, menu=0))
check('top view: d-pad is the plain grid (RIGHT = x+1, DOWN = y+1)', ['X@%d-%d' % (START + 10, START + 30), 'UP@%d-%d' % (START + 12, START + 13),
      'RIGHT@%d-%d' % (START + 40, START + 41), 'DOWN@%d-%d' % (START + 50, START + 51)], START + 70, dict(view_mode=0, cur_x=23, cur_y=20))
check('top view: hold RIGHT 70 frames', ['X@%d-%d' % (START + 10, START + 30), 'UP@%d-%d' % (START + 12, START + 13),
      'RIGHT@%d-%d' % (START + 40, START + 109)], START + 120, dict(view_mode=0, cur_x=22 + moves_after(70) - 0, cur_y=19))

# Y: a tap (released with no combo) cycles the overlay; held with UP / DOWN it zooms (level 3 is 1x, 1 is 1/2x, 4 is 5/4x, 5 is 3/2x)
def y_combo(t, dirs):
    ev = ['Y@%d-%d' % (t, t + 8 * len(dirs) + 4)]
    for i, d in enumerate(dirs): ev.append('%s@%d-%d' % (d, t + 2 + 8 * i, t + 3 + 8 * i))
    return ev
check('Y tap cycles the overlay, no zoom', ['Y@%d-%d' % (START + 10, START + 13)], START + 40, dict(overlay=1, zm_lv=3))
check('Y held long with no combo: the overlay on release', ['Y@%d-%d' % (START + 10, START + 80)], START + 100, dict(overlay=1, zm_lv=3))
check('Y + UP zooms in (5/4x), no overlay, no cursor move', y_combo(START + 10, ['UP']), START + 60, dict(zm_lv=4, overlay=0, cur_x=24, cur_y=20))
check('Y + UP twice: 3/2x', y_combo(START + 10, ['UP', 'UP']), START + 70, dict(zm_lv=5, overlay=0))
check('Y + UP three times stops at 3/2x', y_combo(START + 10, ['UP', 'UP', 'UP']), START + 80, dict(zm_lv=5, overlay=0))
check('Y + DOWN zooms out (3/4x)', y_combo(START + 10, ['DOWN']), START + 60, dict(zm_lv=2, overlay=0, cur_x=24, cur_y=20))
check('Y + DOWN twice: 1/2x', y_combo(START + 10, ['DOWN', 'DOWN']), START + 70, dict(zm_lv=1, overlay=0))
check('Y + DOWN three times stops at 1/2x', y_combo(START + 10, ['DOWN', 'DOWN', 'DOWN']), START + 80, dict(zm_lv=1, overlay=0))
check('Y + DOWN, Y + UP: back to 1x', y_combo(START + 10, ['DOWN', 'UP']), START + 70, dict(zm_lv=3, overlay=0))
check('top view: Y + UP zooms too', ['X@%d-%d' % (START + 10, START + 30), 'UP@%d-%d' % (START + 12, START + 13)] + y_combo(START + 40, ['UP']),
      START + 90, dict(view_mode=0, zm_lv=4))
check('the zoom keeps the cursor tile: R key is no gamepad button (cursor stays)', y_combo(START + 10, ['DOWN']) + ['RIGHT@%d-%d' % (START + 50, START + 51)],
      START + 80, dict(zm_lv=2, cur_x=25, cur_y=20))

def taps(t, buttons, hold=2, gap=4):
    ev = []
    for b in buttons:
        ev.append('%s@%d-%d' % (b, t, t + hold - 1)); t += hold + gap
    return ev, t

# save with a rotation (and the view), quit to the title, continue: the rotation and the view come back
def save_load(name, pre, post, expect):
    ev = list(pre(START + 10))
    t = START + 10 + 60
    s1, t = taps(t, ['START'] + ['DOWN'] * 5 + ['A', 'A'], gap=6)       # START, SAVE COLONY, slot 1
    t += 30
    s1 += post(t)                                                       # change the view after the save: loading must undo it
    t += 80
    s2, t = taps(t, ['START'] + ['DOWN'] * 13 + ['A'], gap=6)           # QUIT TO TITLE (the last row of the options menu)
    t += 40
    s3, t = taps(t, ['DOWN', 'A'], gap=8)                              # CONTINUE
    s4, t = taps(t + 10, ['A'], gap=8)                                  # slot 1
    check(name, ev + s1 + s2 + s3 + s4, t + 80, expect)

def pre_rot2(t):
    return turn_events(t, 2)[0]
def post_turn(t):
    return turn_events(t, 1)[0]
def pre_rot3_top(t):
    ev, t = turn_events(t, 3)
    return ev + ['X@%d-%d' % (t + 2, t + 20), 'UP@%d-%d' % (t + 4, t + 5)]
def post_iso_turn(t):
    return ['X@%d-%d' % (t, t + 20), 'DOWN@%d-%d' % (t + 2, t + 3)] + turn_events(t + 30, 1)[0]
save_load('save and load: rotation 2 (iso)', pre_rot2, post_turn, dict(iso_rot=2, view_mode=1, gs=4))
save_load('save and load: rotation 3 and the overhead view', pre_rot3_top, post_iso_turn, dict(iso_rot=3, view_mode=0, gs=4))

def pre_zoom_in(t):
    return y_combo(t, ['UP'])
def post_zoom_out(t):
    return y_combo(t, ['DOWN', 'DOWN'])
save_load('save and load: zoom 5/4x', pre_zoom_in, post_zoom_out, dict(zm_lv=4, gs=4))
def pre_zoom_out(t):
    return y_combo(t, ['DOWN', 'DOWN'])
save_load('save and load: zoom 1/2x', pre_zoom_out, post_turn, dict(zm_lv=1, gs=4))
def pre_zoom_max(t):
    return y_combo(t, ['UP', 'UP'])
def post_zoom_down(t):
    return y_combo(t, ['DOWN'])
save_load('save and load: zoom 3/2x', pre_zoom_max, post_zoom_down, dict(zm_lv=5, gs=4))

def go(t):
    name, events, frames, expect = t
    got = run(events, frames)
    bad = {k: (got.get(k), v) for k, v in expect.items() if got.get(k) != v}
    return name, bad, got

if __name__ == '__main__':
    fails = 0
    with ThreadPoolExecutor(max_workers=int(os.environ.get('MOVETEST_WORKERS', '3'))) as ex:
        for name, bad, got in ex.map(go, tests):
            print('%-4s %s' % ('ok' if not bad else 'FAIL', name) + ('' if not bad else '   (got, wanted) %s   state %s' % (bad, got)))
            fails += bool(bad)
    print('%d checks, %d failed' % (len(tests), fails))
    sys.exit(1 if fails else 0)
