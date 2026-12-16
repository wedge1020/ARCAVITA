#!/usr/bin/env python3
"""Writes a v32sim --input script that plays Arcavita: starts an Abyss colony,
builds a small town, speeds up, summons a leviathan, saves to slot 1, quits to
the title and loads the save again. Prints the script and, on stderr, the
cartridge frames worth a screenshot.

    python3 tools/playscript.py [BIOME [EVENT [VIEW [plain]]]]     BIOME 0..4, EVENT = row of the DISASTERS menu,
                                                          VIEW iso (default) or top (switches the view in the START menu),
                                                          plain: for bin/ARCAVITA.v32 (see below)
    v32sim --turbo -x -r -M card.memc --max-frames=N \\
           --input="$(python3 tools/playscript.py)" bin/ARCAVITAOpt.v32

The script presses its first button at cartridge frame 30, when the optimized cartridge (bin/ARCAVITAOpt.v32) has its title
up. The plain cartridge (bin/ARCAVITA.v32) boots about two frames later and would miss that press (every later input would
then land on the wrong screen: a BIOME or EVENT that comes out as another one): use `plain`, which starts at frame 40.
"""
import sys

VIEW = sys.argv[3] if len(sys.argv) > 3 else 'iso'        # 'iso' (the default view) or 'top'
ISO = VIEW != 'top'
PLAIN = 'plain' in sys.argv[1:]                            # the plain cartridge boots later than the optimized one

ev = []          # (button or BUTTON+BUTTON, first, last)
f = 40 if PLAIN else 30   # first frame to act on (the title is up by then)
cur = [24, 20]   # cursor start in a new colony
tool = [2]       # corridor
marks = {}

def tap(b, hold=1):
    global f
    ev.append((b, f, f + hold - 1)); f += hold + 1

def wait(n):
    global f
    f += n

def mark(name):
    marks[name] = f

# One tile step of the cursor. Both views: the d-pad, one direction per grid step (isometric: the d-pad is turned
# onto the diamonds, RIGHT = x+1, LEFT = x-1, DOWN = y+1, UP = y-1 in the default rotation, so a direction always walks
# a straight grid row). Isometric: the first move happens on the second frame of a press (or on release after one
# frame), so a step is held two frames.
def step_buttons(dx, dy):
    return {(1, 0): 'RIGHT', (-1, 0): 'LEFT', (0, -1): 'UP', (0, 1): 'DOWN'}[(dx, dy)]

def steps_to(x, y):
    out = []
    while cur[0] != x:
        d = 1 if x > cur[0] else -1; out.append((d, 0)); cur[0] += d
    while cur[1] != y:
        d = 1 if y > cur[1] else -1; out.append((0, d)); cur[1] += d
    return out

def do_steps(steps, t):
    """schedule the steps from frame t; returns the frame after the last one"""
    for (dx, dy) in steps:
        if ISO:
            ev.append((step_buttons(dx, dy), t, t + 1)); t += 4
        else:
            ev.append((step_buttons(dx, dy), t + 1, t + 1)); t += 3
    return t

def move(x, y):
    """step the cursor to (x, y)"""
    global f
    f = do_steps(steps_to(x, y), f)

def build_at(x, y):
    move(x, y); tap('A')

def line(x0, y0, x1, y1):
    """one hold of A: pressed on the first tile, then painting while the cursor steps"""
    global f
    move(x0, y0)
    start = f
    t = do_steps(steps_to(x1, y1), f + 2)
    ev.append(('A', start, t))
    f = t + 3

def select(k):
    while tool[0] != k:
        tap('R'); tool[0] = tool[0] % 13 + 1

def menu(down, a_presses=1, extra=()):
    tap('START'); wait(4)
    for _ in range(down): tap('DOWN')
    for b in extra: tap(b)
    for _ in range(a_presses): tap('A'); wait(4)

BIOME = int(sys.argv[1]) if len(sys.argv) > 1 else 0      # 0 abyss, 1 orbit, 2 ember, 3 chasm
EVENT = int(sys.argv[2]) if len(sys.argv) > 2 else 1      # row in the DISASTERS menu
# title -> new colony -> biome
tap('A'); wait(20)
for _ in range(BIOME): tap('RIGHT')
tap('A'); wait(30)
mark('start')
if not ISO:                            # the view toggle: START, down to VIEW, A, close
    tap('START'); wait(4)
    for _ in range(7): tap('DOWN')
    tap('A'); wait(4); tap('B'); wait(6)
select(2)
line(18, 21, 30, 21)                   # main street
line(18, 15, 30, 15)                   # industrial street
select(3)
line(18, 22, 30, 22)                   # homes south of main street
line(25, 20, 26, 20)
line(22, 20, 23, 20)
select(6); build_at(19, 20)            # thermal tap
select(7); build_at(29, 20); build_at(28, 20)   # kelp farms
select(4)
line(18, 14, 30, 14)                   # workshops
line(18, 16, 23, 16)
select(5)
for (x, y) in [(22, 17), (23, 17), (25, 17), (26, 17), (22, 19), (23, 19), (25, 19), (26, 19)]:
    build_at(x, y)
select(8); build_at(21, 20)            # clinic
select(9); build_at(27, 20)            # guard post
select(11); build_at(20, 20)           # garden
select(12); build_at(18, 20); build_at(30, 20)   # turrets on the rim
select(10); build_at(25, 16)           # repair bay
mark('built')
# speed: START, down to SPEED, right twice (normal -> fast), close
menu(1, 0, ('RIGHT', 'RIGHT')); tap('B'); wait(6)
wait(1500)
mark('grown')
tap('B'); wait(4); mark('info'); wait(30); tap('B'); wait(6)
# a disaster: START, down 4 (DISASTERS), A, then the EVENT row, A
tap('START'); wait(4)
for _ in range(4): tap('DOWN')
tap('A'); wait(4)
for _ in range(EVENT - 1): tap('DOWN')
tap('A'); wait(4)
wait(700)
mark('attack')
wait(900)
mark('after')
# save to slot 1: START, down 5 (SAVE), A, A
menu(5, 2)
wait(30)
mark('saved')
# quit to title: START, down 13 (QUIT TO TITLE, the last row), A
menu(13, 1)
wait(40)
mark('title2')
# continue -> slot 1
tap('DOWN'); tap('A'); wait(10); tap('A'); wait(60)
mark('loaded')
wait(60)

print(','.join('%s@%d-%d' % e for e in ev))
print(' '.join('%s=%d' % kv for kv in marks.items()), 'end=%d' % f, file=sys.stderr)
