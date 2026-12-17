#!/usr/bin/env python3
"""Two players on one screen (src/players.lua), played in v32sim.

    python3 tools/twoplayer_test.py [--rom bin/ARCAVITAOpt.v32] [--out DIR] [--only NAME]

  one       one player is as before: gamepad 2 does nothing, no caps
  pads      two gamepads: the players screen, two cursors and two tools, building at the same time, the caps, the shared
            screen (a cursor stops, zooming in is refused when they are too far apart, turning and the other view keep both in place), the menu belongs to
            the one who opened it (also when that gamepad is pulled out), the info panel, saving and loading
  mouse     a gamepad and the keyboard with the mouse, as player 2 and as player 1: the pointer stays on its tile when the other one
            moves the view, panning stops where the other cursor would leave the screen, the keyboard's keys are its player's
  defend    a wave with two players, both views
  tutorial  the tutorial stays a game for one
Screenshots go to the output folder. Exit status 0 when every check passed. Needs a built cartridge (make) and v32sim in the PATH."""
import os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
args = sys.argv[1:]
rom = os.path.join(ROOT, 'bin', 'ARCAVITAOpt.v32')
asmf = os.path.join(ROOT, 'obj', 'ARCAVITAOpt.asm')
out, only = '/tmp/twoplayer_test', None
while args:
    a = args.pop(0)
    if a == '--rom': rom = os.path.abspath(args.pop(0)); asmf = rom.replace('/bin/', '/obj/').replace('.v32', '.asm')
    elif a == '--out': out = args.pop(0)
    elif a == '--only': only = args.pop(0)
    else: sys.exit(__doc__)
os.makedirs(out, exist_ok=True)
ADDR = dict(re.findall(r'^%define\s+var_(\S+)\s+(0x[0-9A-Fa-f]+)\s*$', open(asmf).read(), re.M))
fails = []
KBM = '--v32kbd=2 --v32mouse=3'


def check(name, cond, detail=''):
    print('  %-82s %s %s' % (name, 'ok' if cond else 'FAIL', '' if cond else detail), flush=True)
    if not cond: fails.append(name)


def s32(v): return v - (1 << 32) if v >= (1 << 31) else v


class Sim:
    def __init__(self, tag, devices='', pads=2, card=None):
        print('=== ' + tag)
        self.tag = tag
        self.card = card or os.path.join(out, tag + '.memc')
        if not card:
            with open(self.card, 'wb') as f: f.write(b'V32-MEMC' + bytes(262144 * 4))
        self.log = open(os.path.join(out, tag + '.log'), 'w')
        cmd = ['v32sim', '--batch', '--fast', '--gpu-eager', '--seed=1', '-M', self.card] + devices.split() + [rom]
        self.p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=self.log, text=True, bufsize=1)
        for n in range(pads): self.cmd('gamepad %d connect' % n)
        if devices: self.cmd('kbd sync on')
        self.run(330)
        self.FALSE = self.g('tu_on')

    def cmd(self, line): self.p.stdin.write(line + '\n'); self.p.stdin.flush()
    def run(self, n): self.cmd('run %d' % n)
    def word(self, addr):
        self.cmd('x/d 0x%X' % addr)
        return int(self.p.stdout.readline().split(':')[1])
    def g(self, name): return s32(self.word(int(ADDR[name], 16)) & 0xFFFFFFFF)
    def on(self, name): return self.g(name) != self.FALSE
    def el(self, name, k): return s32(self.word(self.word((self.word(int(ADDR[name], 16)) & 0x3FFFFF) + 2) + k - 1) & 0xFFFFFFFF)
    def tile(self, x, y): return self.el('m_type', y * 48 + x + 1)
    def poke(self, name, v): self.cmd('set 0x%08X=0x%08X' % (int(ADDR[name], 16), v & 0xFFFFFFFF))
    def shot(self, name): self.cmd('screenshot %s' % os.path.join(out, '%s_%s.png' % (self.tag, name))); self.run(1)
    def hold(self, n, b, frames, after=3): self.cmd('gamepad %d %s' % (n, b)); self.run(frames); self.cmd('gamepad %d %s' % (n, b)); self.run(after)
    def tap(self, n, *bs):
        for b in bs: self.hold(n, b, 3, 4)
    def combo(self, n, mod, b):
        self.cmd('gamepad %d %s' % (n, mod)); self.run(3); self.tap(n, b); self.cmd('gamepad %d %s' % (n, mod)); self.run(4)
    def key(self, k): self.cmd('kbd key %s' % k); self.run(5)
    def click(self, btn='left'): self.cmd('mouse click %s' % btn); self.run(6)
    def mouse_to(self, px, py):
        for _ in range(8):
            mx, my = self.g('mo_x'), self.g('mo_y')
            dx, dy = round((px - mx) / 3), round((py - my) / 3)
            if dx == 0 and dy == 0: return
            self.cmd('mouse move %d %d' % (dx, dy)); self.run(max(abs(dx), abs(dy)) // 5 + 3)
    def cur(self, p): return (self.g('cur_x'), self.g('cur_y')) if p == 1 else (self.el('ps_x', 2), self.el('ps_y', 2))
    def tool(self, p): return self.g('tool') if p == 1 else self.el('ps_tool', 2)
    def px(self, c):
        """the middle of tile c on the screen"""
        (x, y), cx, cy, zq = c, self.g('cam_x'), self.g('cam_y'), self.g('zm_q')
        if self.g('view_mode') == 1:
            rot = self.g('iso_rot')
            u, v = [(x, y), (35 - y, x), (47 - x, 35 - y), (y, 47 - x)][rot]
            return (u - v) * 4 * zq + 4 * zq * (48 if rot & 1 else 36) - cx, (u + v) * 2 * zq + 2 * zq - cy + 24
        return x * 5 * zq + 5 * zq // 2 - cx, y * 5 * zq + 5 * zq // 2 - cy + 24
    def seen(self, what):
        """both cursors on the map's window"""
        q = [self.px(self.cur(p)) for p in (1, 2)]
        check(what + ': both cursors are on the screen', all(0 <= x < 640 and 24 <= y < 318 for x, y in q), str(q))
    def players(self, one, two):
        """title -> the players screen -> claims (functions that press the device's button) -> title"""
        while self.g('title_sel') != 3: self.tap(0, 'down')
        self.tap(0, 'a')
        check('the third row of the title opens the players screen', self.g('gs') == 7, str(self.g('gs')))
        self.shot('players0')
        self.tap(0, 'down', 'a')
        self.shot('players1'); one()
        check('player 1 has a device', self.g('pl_stage') == 2, str(self.g('pl_stage')))
        one()
        check('... which player 2 cannot take as well', self.g('pl_stage') == 2)
        two()
        check('player 2 has another', self.g('pl_stage') == 3)
        self.shot('players3')
        self.tap(0, 'a')
        check('A goes back to the title, for two', self.g('gs') == 0 and self.g('pl_want') == 2)
        self.shot('title')
    def found(self, defend=False):
        while self.g('title_sel') > 1: self.tap(0, 'up')
        check('NEW COLONY is chosen', self.g('title_sel') == 1, str(self.g('title_sel')))
        self.tap(0, 'a')
        if defend: self.tap(0, 'down')
        self.tap(0, 'a'); self.run(30)
        check('the colony is founded', self.g('gs') == 4)
        self.poke('credits', 90000)
    def close(self):
        with_err = False
        try: self.cmd('quit'); self.p.wait(timeout=20)
        except Exception: self.p.kill()


def one():
    s = Sim('one')
    s.found()
    check('one player', s.g('pl_n') == 1)
    c = s.cur(1)
    s.tap(1, 'right', 'a', 'r'); s.hold(1, 'down', 30)
    check('gamepad 2 moves nothing', s.cur(1) == c and s.g('tool') == 2)
    s.tap(0, 'right')
    check('gamepad 1 does', s.cur(1) != c)
    s.shot('play'); s.close()


def pads():
    s = Sim('pads')
    s.players(lambda: s.tap(0, 'a'), lambda: s.tap(1, 'a'))
    s.found()
    check('two players', s.g('pl_n') == 2)
    a, b = s.cur(1), s.cur(2)
    check('two cursors side by side', b == (a[0] + 2, a[1]), '%s %s' % (a, b))
    s.seen('at the start'); s.shot('start')
    s.tap(1, 'right')
    check('gamepad 2 moves cursor 2 only', s.cur(1) == a and s.cur(2) == (b[0] + 1, b[1]), str(s.cur(2)))
    s.tap(0, 'left')
    check('gamepad 1 moves cursor 1 only', s.cur(1) == (a[0] - 1, a[1]) and s.cur(2) == (b[0] + 1, b[1]))
    s.tap(1, 'r')
    check('each has a tool', s.tool(1) == 2 and s.tool(2) == 3, '%d %d' % (s.tool(1), s.tool(2)))
    # both build in the same frame
    cr = s.g('credits')
    s.cmd('gamepad 0 a'); s.cmd('gamepad 1 a'); s.run(3); s.cmd('gamepad 0 a'); s.cmd('gamepad 1 a'); s.run(3)
    check('A on both at once: a corridor and homes', s.tile(*s.cur(1)) == 1 and s.tile(*s.cur(2)) == 2, '%d %d' % (s.tile(*s.cur(1)), s.tile(*s.cur(2))))
    # both paint at the same time, in two directions
    p, q = s.cur(1), s.cur(2)
    for n, d in ((0, 'down'), (1, 'up')): s.cmd('gamepad %d a' % n); s.cmd('gamepad %d %s' % (n, d))
    s.run(40)
    for n, d in ((0, 'down'), (1, 'up')): s.cmd('gamepad %d a' % n); s.cmd('gamepad %d %s' % (n, d))
    s.run(4)
    p2, q2 = s.cur(1), s.cur(2)
    check('both paint at once', p2[1] > p[1] + 1 and q2[1] < q[1] - 1 and all(s.tile(p[0], y) == 1 for y in range(p[1], p2[1] + 1)) and
          all(s.tile(q[0], y) in (2, 13) for y in range(q2[1], q[1] + 1) if s.tile(q[0], y) != 13), '%s %s' % (p2, q2))
    s.run(20); s.shot('build')
    # the info panel follows the one who asks
    s.tap(1, 'b')
    check('B of player 2: the panel, with player 2\'s tile', s.on('info_on') and s.g('pl_info') == 2)
    s.shot('info')
    s.tap(0, 'b')
    check('B of player 1: the panel goes over to player 1', s.on('info_on') and s.g('pl_info') == 1)
    s.tap(0, 'b')
    check('... and again: off', not s.on('info_on'))
    # on one tile
    while s.cur(2) != s.cur(1):
        (x1, y1), (x2, y2) = s.cur(1), s.cur(2)
        s.tap(1, 'left' if x2 > x1 else 'right' if x2 < x1 else 'up' if y2 > y1 else 'down')
    s.run(20); s.shot('same'); check('two cursors on one tile', True)
    # apart: cursor 2 stops
    s.hold(0, 'left', 130, 10); s.hold(1, 'right', 400, 40)
    c2 = s.cur(2)
    check('cursor 2 is stopped before the edge of the map', c2[0] < 47, str(c2)); s.seen('at the stop'); s.shot('apart')
    s.tap(1, 'right'); check('... and goes no farther', s.cur(2) == c2)
    lv = s.g('zm_lv'); s.combo(0, 'y', 'up')
    check('zooming in is refused', s.g('zm_lv') == lv)
    s.tap(1, 'left'); check('the way back is open', s.cur(2) == (c2[0] - 1, c2[1]), str(s.cur(2))); s.tap(1, 'right')
    s.combo(1, 'y', 'down')
    check('player 2 zooms out', s.g('zm_lv') == lv - 1); s.run(30); s.seen('after it')
    s.hold(1, 'right', 120, 40)
    check('... and can go on', s.cur(2)[0] > c2[0], str(s.cur(2))); s.seen('farther apart')
    # turning and the other view: both cursors stay where they are from the spire on the screen, however far apart they are
    def offs():
        (hx, hy), q = s.px((24, 18)), [s.px(s.cur(p)) for p in (1, 2)]
        return [(x - hx, y - hy) for x, y in q]
    for k in range(4):
        was = offs(); rot = s.g('iso_rot'); s.combo(0, 'x', 'r'); s.run(40); now = offs()
        check('X + R turns the view (%d)' % (rot + 1), s.g('iso_rot') == (rot + 1) % 4)
        edge = lambda p: s.cur(p)[0] in (0, 47) or s.cur(p)[1] in (0, 35)            # (the map is no square: a place can be off it)
        check('... round the spire: both cursors are at their places on the screen', all(was[p - 1] == now[p - 1] or edge(p) for p in (1, 2)), '%s %s' % (was, now)); s.seen('then')
    both = s.cur(1), s.cur(2)
    was = offs(); s.combo(0, 'x', 'up'); s.run(40); now = offs()
    check('the overhead view', s.g('view_mode') == 0); s.seen('in it'); s.shot('top')
    check('... both cursors about where they were', all(abs(a[0] - b[0]) <= 8 and abs(a[1] - b[1]) <= 8 for a, b in zip(was, now)), '%s %s' % (was, now))
    s.combo(1, 'x', 'down'); s.run(40); check('and back: on the same tiles', (s.cur(1), s.cur(2)) == both, '%s %s' % (both, (s.cur(1), s.cur(2))))
    while s.cur(2)[0] > s.cur(1)[0] + 4: s.hold(1, 'left', 10)
    s.combo(0, 'x', 'up'); s.run(40)
    for d in ('right', 'down', 'left', 'up'):
        s.hold(1, d, 260, 40); s.seen('overhead, cursor 2 all the way ' + d)
        s.hold(0, d, 260, 40); s.seen('overhead, cursor 1 after it')
    s.combo(1, 'x', 'down'); s.run(40)
    check('player 2 changes the view back', s.g('view_mode') == 1)
    for d in ('right', 'down', 'left', 'up'):
        s.hold(0, d, 300, 40); s.seen('isometric, cursor 1 all the way ' + d)
        s.hold(1, d, 300, 40); s.seen('isometric, cursor 2 after it')
    # the menu is the one's who opened it
    s.tap(1, 'start')
    check('START of player 2 opens the menu', s.g('menu') == 1 and s.g('pl_menu') == 2)
    c, sel = s.cur(1), s.g('menu_sel')
    s.tap(0, 'down', 'right', 'b', 'start')
    check('player 1 cannot work it, nor move meanwhile', s.g('menu') == 1 and s.g('menu_sel') == sel and s.cur(1) == c)
    s.shot('menu')
    s.tap(1, 'down'); check('player 2 can', s.g('menu_sel') == sel + 1)
    s.cmd('gamepad 1 disconnect'); s.run(5); s.tap(0, 'b')
    check('gamepad 2 is pulled out: player 1 can close it', s.g('menu') == 0)
    s.cmd('gamepad 1 connect'); s.run(5)
    c = s.cur(2); s.tap(1, 'up'); s.tap(1, 'down', 'down'); check('... and it plays on when it is back', s.cur(2) != c)
    # the build menu, player 2's tool
    t1 = s.tool(1)
    s.tap(1, 'x'); check('X of player 2: the build menu', s.g('menu') == 2, str(s.g('menu'))); s.shot('buildmenu')
    s.tap(1, 'down', 'a'); check('... gives player 2 another tool and player 1 none', s.tool(1) == t1 and s.g('menu') == 0)
    # saving as player 2, loading as player 1
    s.tap(1, 'start', 'down', 'down', 'down', 'down', 'down', 'a'); s.shot('save'); s.tap(1, 'a'); s.run(20)
    check('player 2 saves', s.g('menu') == 0 and s.g('gs') == 4)
    n = sum(s.tile(x, y) == 1 for y in range(36) for x in range(48))
    s.tap(1, 'start', 'up', 'a'); s.run(20); check('player 2 quits to the title', s.g('gs') == 0)
    s.tap(1, 'down'); check('where both gamepads work', s.g('title_sel') == 2); s.tap(1, 'a', 'a'); s.run(30)
    check('the colony is loaded, for two', s.g('gs') == 4 and s.g('pl_n') == 2 and n == sum(s.tile(x, y) == 1 for y in range(36) for x in range(48)), str(s.g('gs')))
    s.seen('after loading'); s.shot('loaded')
    s.tap(0, 'start', 'up', 'a'); s.run(20); s.tap(0, 'down', 'down', 'a', 'up', 'a')
    check('back to one player', s.g('gs') == 0 and s.g('pl_want') == 1, '%d %d' % (s.g('gs'), s.g('pl_want')))
    s.close()


def mouse(first):
    s = Sim('mouse%d' % (2 if first else 1), KBM, 1)
    pad, kbm = lambda: s.tap(0, 'a'), lambda: s.key('enter')
    m = 1 if first else 2; g = 3 - m
    s.cmd('mouse move 2 2'); s.run(5)
    if first: s.players(lambda: s.click(), pad)
    else: s.players(pad, kbm)
    s.found(); s.seen('at the start')
    a = s.cur(g)
    s.mouse_to(240, 150); s.run(5)
    check('the mouse moves its player\'s cursor only', s.cur(g) == a and s.cur(m) != a)
    x, y = s.px(s.cur(m)); check('... to the tile under the pointer', abs(x - s.g('mo_x')) <= 18 and abs(y - s.g('mo_y')) <= 10)
    s.cmd('kbd type 3'); s.run(5); check('key 3: its player\'s tool', s.tool(m) == 3 and s.tool(g) == 2); s.shot('mouse')
    s.mouse_to(300, 200); c = s.cur(m); s.click(); check('a click builds there', s.tile(*c) == 2, '%s %d' % (c, s.tile(*c)))
    # the other one moves the view: the pointer stays on its tile
    cam = s.g('cam_x'); c = s.cur(m)
    s.hold(0, 'right', 160, 40)
    check('the gamepad has moved the view', s.g('cam_x') != cam)
    check('the pointer has kept its tile', s.cur(m) == c, '%s %s' % (c, s.cur(m)))
    x, y = s.px(c); check('... and is on it', abs(x - s.g('mo_x')) <= 18 and abs(y - s.g('mo_y')) <= 10, '%d,%d %d,%d' % (x, y, s.g('mo_x'), s.g('mo_y')))
    s.seen('after it'); s.shot('carried')
    c = s.cur(m); s.combo(0, 'y', 'down'); s.run(30)
    check('the gamepad zooms: the pointer keeps its tile', s.g('zm_lv') == 2 and s.cur(m) == c, '%s %s' % (c, s.cur(m)))
    # panning at the edge stops where the gamepad's cursor would leave the screen
    s.mouse_to(0, 160); s.cmd('mouse move -20 0'); s.run(200); s.seen('panning left at the edge') if m == 1 else check('panning left leaves the gamepad\'s cursor on the screen', 0 <= s.px(s.cur(g))[0] < 640, str(s.px(s.cur(g))))
    s.shot('pan')
    s.mouse_to(320, 160); s.cmd('mouse down right'); s.run(3); s.cmd('mouse move 90 60'); s.run(40); s.cmd('mouse up right'); s.run(10)
    x, y = s.px(s.cur(g)); check('dragging the map too', 0 <= x < 640 and 24 <= y < 318, '%d,%d' % (x, y))
    # the keyboard's arrows: the mouse player's cursor
    s.mouse_to(320, 180); c, a = s.cur(m), s.cur(g); s.key('right')
    check('the arrow keys move the same cursor', s.cur(m) == (c[0] + 1, c[1]) and s.cur(g) == a, '%s %s' % (c, s.cur(m)))
    # menus
    s.tap(0, 'start'); check('the gamepad opens the menu', s.g('menu') == 1 and s.g('pl_menu') == g); s.key('down'); s.mouse_to(300, 150); s.click(); s.key('backspace')
    check('keys and clicks do nothing in it', s.g('menu') == 1 and s.g('menu_sel') == 1, '%d %d' % (s.g('menu'), s.g('menu_sel'))); s.tap(0, 'b')
    s.key('m'); check('M opens it for the other', s.g('menu') == 1 and s.g('pl_menu') == m); s.tap(0, 'b'); check('... and the gamepad cannot close it', s.g('menu') == 1); s.key('m')
    check('M closes it', s.g('menu') == 0)
    s.key('c'); s.run(40); check('C turns the view', s.g('iso_rot') == 1); s.seen('turned')
    s.close()


def defend():
    s = Sim('defend')
    s.players(lambda: s.tap(1, 'a'), lambda: s.tap(0, 'a'))
    s.found(True)
    check('DEFEND, and the first to press was gamepad 2', s.g('mode') == 1 and s.el('pl_src', 1) == 2, '%d %d' % (s.g('mode'), s.el('pl_src', 1)))
    s.seen('at the start'); c = s.cur(1); s.tap(1, 'up'); check('gamepad 2 is player 1', s.cur(1) != c); s.tap(1, 'down')
    s.run(400)
    for n in (0, 1): s.tap(n, 'a')
    check('both have put up a gun', s.g('tur_n') == 2, str(s.g('tur_n'))); s.shot('guns')
    s.tap(0, 'l'); s.run(30); s.shot('strip')
    s.combo(1, 'y', 'a'); s.run(600); s.shot('wave'); check('the wave has come', s.g('wv_n') >= 1 and s.g('gs') == 4)
    s.combo(0, 'x', 'up'); s.run(60); s.shot('wavetop')
    s.close()


def tutorial():
    s = Sim('tutorial')
    s.players(lambda: s.tap(0, 'a'), lambda: s.tap(1, 'a'))
    s.tap(0, 'down', 'a'); s.run(30)
    check('the tutorial runs, for one', s.on('tu_on') and s.g('pl_n') == 1, '%d' % s.g('title_sel')); s.shot('tutorial')
    s.close()


T = {'one': one, 'pads': pads, 'mouse': lambda: (mouse(False), mouse(True)), 'defend': defend, 'tutorial': tutorial}
for k, f in T.items():
    if only in (None, k): f()
for f in os.listdir(out):
    if f.endswith('.log') and re.search(r'(?i)\b(halted|cpu error|hardware error)', open(os.path.join(out, f), errors='replace').read()): print('  (see %s)' % f)
print('%d failed' % len(fails) + (': ' + ', '.join(fails) if fails else ''))
sys.exit(1 if fails else 0)
