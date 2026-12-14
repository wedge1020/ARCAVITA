#!/usr/bin/env python3
"""Writes a v32sim --input script that plays Arcavita: starts an Abyss colony,
builds a small town, speeds up, summons a leviathan, saves to slot 1, quits to
the title and loads the save again. Prints the script and, on stderr, the
cartridge frames worth a screenshot.

    v32sim --turbo -x -r -M card.memc --max-frames=N \\
           --input="$(python3 tools/playscript.py)" bin/arcavita.v32
"""
import sys

ev = []          # (button, first, last)
f = 30           # first frame to act on (title is up by then)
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

def move(x, y, paint=False):
    """Step the cursor to (x, y); with paint, A is held and every step builds."""
    global f
    start = f
    steps = []
    while cur[0] != x:
        steps.append('RIGHT' if x > cur[0] else 'LEFT'); cur[0] += 1 if x > cur[0] else -1
    while cur[1] != y:
        steps.append('DOWN' if y > cur[1] else 'UP'); cur[1] += 1 if y > cur[1] else -1
    for s in steps:
        ev.append((s, f + 1, f + 1)); f += 3
    if paint:
        ev.append(('A', start, f)); f += 2

def build_at(x, y):
    move(x, y); tap('A')

def line(x0, y0, x1, y1):
    move(x0, y0)
    global f
    ev.append(('A', f, f)); f += 2          # first tile
    a0 = f
    ev.pop()
    f -= 2
    # one hold of A: pressed on the first tile, then painting while moving
    start = f
    steps = []
    while cur[0] != x1:
        steps.append('RIGHT' if x1 > cur[0] else 'LEFT'); cur[0] += 1 if x1 > cur[0] else -1
    while cur[1] != y1:
        steps.append('DOWN' if y1 > cur[1] else 'UP'); cur[1] += 1 if y1 > cur[1] else -1
    t = f + 2
    for s in steps:
        ev.append((s, t, t)); t += 3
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

BIOME = int(sys.argv[1]) if len(sys.argv) > 1 else 0      # 0 abyss, 1 orbit, 2 ember
EVENT = int(sys.argv[2]) if len(sys.argv) > 2 else 1      # row in the DISASTERS menu
# title -> new colony -> biome
tap('A'); wait(20)
for _ in range(BIOME): tap('RIGHT')
tap('A'); wait(30)
mark('start')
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
# quit to title: START, down 7, A
menu(7, 1)
wait(40)
mark('title2')
# continue -> slot 1
tap('DOWN'); tap('A'); wait(10); tap('A'); wait(60)
mark('loaded')
wait(60)

print(','.join('%s@%d-%d' % e for e in ev))
print(' '.join('%s=%d' % kv for kv in marks.items()), 'end=%d' % f, file=sys.stderr)
