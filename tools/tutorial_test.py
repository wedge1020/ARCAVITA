#!/usr/bin/env python3
"""Plays the interactive tutorial (src/tutorial.lua) in v32sim, doing in every lesson what its panel asks for.

    python3 tools/tutorial_test.py [--rom bin/ARCAVITAOpt.v32] [--out DIR] [--dev pad|kbd|mouse|menu|all] [--lang 0|1|2]

  pad, kbd, mouse   the twenty-one lessons with that device alone, from the title to the colony that is kept: every lesson
                    ends by itself when its goal is reached (and not before), the A that goes on builds nothing, the panel
                    names the device's own buttons, the settings record on the card gets bit 9;
  menu              the TUTORIAL... row of the options menu (skip, end), goals reached before they are asked for, the
                    pause notice, the fund, a language change in the middle, saving, loading and quitting.
Screenshots of every lesson go to the output folder (--lang: in that language). Exit status 0 when every check passes.
Needs a built cartridge (make) and v32sim in the PATH."""
import os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
args = sys.argv[1:]
rom = os.path.join(ROOT, 'bin', 'ARCAVITAOpt.v32')
asmf = os.path.join(ROOT, 'obj', 'ARCAVITAOpt.asm')
out, which, lang = '/tmp/tutorial_test', 'all', 0
while args:
    a = args.pop(0)
    if a == '--rom': rom = os.path.abspath(args.pop(0)); asmf = rom.replace('/bin/', '/obj/').replace('.v32', '.asm')
    elif a == '--out': out = args.pop(0)
    elif a == '--dev': which = args.pop(0)
    elif a == '--lang': lang = int(args.pop(0))
    else: sys.exit(__doc__)
os.makedirs(out, exist_ok=True)
ADDR = dict(re.findall(r'^%define\s+var_(\S+)\s+(0x[0-9A-Fa-f]+)\s*$', open(asmf).read(), re.M))
fails = []
CORR, HAB, WORK, MKT, POWER, AIR, CLINIC, TURRET, RUBBLE = 1, 2, 3, 4, 5, 6, 7, 11, 14


def check(name, cond, detail=''):
    print('  %-74s %s %s' % (name, 'ok' if cond else 'FAIL', detail), flush=True)
    if not cond: fails.append(name)


def s32(v): return v - (1 << 32) if v >= (1 << 31) else v


class Sim:
    def __init__(self, tag, card=None, devices=''):
        self.tag = tag
        self.card = card or os.path.join(out, tag + '.memc')
        if not card:
            with open(self.card, 'wb') as f: f.write(b'V32-MEMC' + bytes(262144 * 4))
        self.log = open(os.path.join(out, tag + '.log'), 'w')
        cmd = ['v32sim', '--batch', '--fast', '--gpu-eager', '--seed=1', '-M', self.card] + devices.split() + [rom]
        self.p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=self.log, text=True, bufsize=1)
        self.cmd('gamepad 0 connect')
        if 'v32kbd' in devices: self.cmd('kbd sync on')
        self.run(330)
        self.FALSE = self.g('tu_on')                # the word of a boolean false

    def cmd(self, line): self.p.stdin.write(line + '\n'); self.p.stdin.flush()
    def run(self, n): self.cmd('run %d' % n)

    def word(self, addr):
        self.cmd('x/d 0x%X' % addr)
        return int(self.p.stdout.readline().split(':')[1])

    def g(self, name): return s32(self.word(int(ADDR[name], 16)) & 0xFFFFFFFF)
    def on(self, name): return self.g(name) != self.FALSE
    def poke(self, name, v): self.cmd('set 0x%08X=0x%08X' % (int(ADDR[name], 16), v & 0xFFFFFFFF))     # (short values are not taken)

    def tile(self, x, y, arr='m_type'):
        tab = self.word(int(ADDR[arr], 16)) & 0x3FFFFF
        return s32(self.word(self.word(tab + 2) + y * 48 + x) & 0xFFFFFFFF)

    def hub(self):
        """where the hub is on the screen (isometric view)"""
        zq, rot = self.g('zm_q'), self.g('iso_rot')
        u, v = [(24, 18), (17, 24), (23, 17), (18, 23)][rot]
        return (u - v) * 4 * zq + 4 * zq * (48 if rot & 1 else 36) - self.g('cam_x'), (u + v) * 2 * zq + 2 * zq - self.g('cam_y') + 24

    def tiles(self): return sum(self.tile(x, y) != 0 for y in range(11, 26) for x in range(17, 32))
    def shot(self, name): self.cmd('screenshot %s' % os.path.join(out, '%s_%s.png' % (self.tag, name))); self.run(1)
    def card_word(self, n):
        with open(self.card, 'rb') as f: data = f.read()
        return int.from_bytes(data[8 + 4 * (24 + n):][:4], 'little')

    def wait(self, cond, frames, step=10):
        for _ in range(0, frames, step):
            if cond(): return True
            self.run(step)
        return cond()

    def close(self):
        try: self.cmd('quit'); self.p.wait(timeout=20)
        except Exception: self.p.kill()


class Pad(Sim):
    """what a player with the gamepad does"""
    dev, hint = 1, 'A'
    def __init__(self, tag, card=None): super().__init__(tag, card)
    def btn(self, b): self.cmd('gamepad 0 %s' % b)
    def tap(self, b, n=3):
        self.btn(b); self.run(n); self.btn(b); self.run(4)
    def ok(self): self.tap('a')
    def combo(self, held, b): self.btn(held); self.run(3); self.tap(b); self.btn(held); self.run(4)

    def step(self, x, y):
        for b, d in (('right', x - self.g('cur_x')), ('left', self.g('cur_x') - x), ('down', y - self.g('cur_y')), ('up', self.g('cur_y') - y)):
            for _ in range(max(0, d)): self.tap(b)
    def move(self, x, y): self.step(x, y)
    def choose(self, k):
        while self.g('tool') != k: self.tap('r')
    def choose_menu(self, k):
        self.tap('x'); check('X opens the build menu', self.g('menu') == 2); self.shot('menu_build')
        while self.g('menu_sel') < k: self.tap('down')
        while self.g('menu_sel') > k: self.tap('up')
        self.tap('a')
    def build(self, x, y): self.move(x, y); self.tap('a')
    def paint(self, pts):
        self.move(*pts[0]); self.btn('a'); self.run(4)
        for p in pts[1:]: self.step(*p)
        self.btn('a'); self.run(4)
    def row(self, k, b):
        self.tap('start')
        for _ in range(k - 1): self.tap('down')
        self.shot('menu_row%d' % k)
        self.tap(b); self.tap('b')
    def speed(self): self.row(2, 'right')
    def tax(self): self.row(3, 'right')
    def info(self): self.tap('b')
    def layer(self): self.tap('y')
    def camera(self): self.combo('x', 'r'); self.run(5); self.half = self.g('tu_cur'); self.combo('y', 'up')
    def uncamera(self): self.combo('x', 'l'); self.combo('y', 'down')
    def view(self): self.combo('x', 'up')
    def back(self): self.combo('x', 'down')
    def upgrade(self, x, y): self.choose(7); self.build(x, y)


class Kbd(Pad):
    """... with the keyboard"""
    dev = 2
    KEYS = dict(a='enter', b='backspace', x='x', start='m')
    HOT = {1: '1', 2: '2', 3: '3', 4: '4', 5: '5', 6: '6', 7: '7', 8: '8', 12: '='}
    def __init__(self, tag, card=None): Sim.__init__(self, tag, card, '--v32kbd=2')
    def tap(self, b, n=3): self.cmd('kbd key %s' % self.KEYS.get(b, b)); self.run(7)
    def choose(self, k): self.cmd('kbd type %s' % self.HOT[k]); self.run(6)
    def paint(self, pts):
        self.move(*pts[0]); self.cmd('kbd key enter down'); self.run(4)
        for p in pts[1:]: self.step(*p)
        self.cmd('kbd key enter up'); self.run(4)
    def speed(self): self.cmd('kbd type .'); self.run(6)
    def info(self): self.tap('i')
    def layer(self): self.tap('o')
    def camera(self): self.tap('c'); self.half = self.g('tu_cur'); self.tap('r')
    def uncamera(self): self.tap('z'); self.tap('f')
    def view(self): self.tap('v')
    def back(self): self.tap('v')
    def upgrade(self, x, y): self.move(x, y); self.tap('u')


class Mouse(Sim):
    """... with the mouse alone"""
    dev = 3
    def __init__(self, tag, card=None): super().__init__(tag, card, '--v32mouse=3')
    def at(self, px, py):
        for _ in range(8):
            dx, dy = round((px - self.g('mo_x')) / 3), round((py - self.g('mo_y')) / 3)
            if dx == 0 and dy == 0: return
            self.cmd('mouse move %d %d' % (dx, dy)); self.run(max(abs(dx), abs(dy)) // 5 + 3)
    def click(self, b='left'): self.cmd('mouse click %s' % b); self.run(6)
    def strip(self, k): self.at(613, 28 + k * 17 + 7); self.click()
    def ok(self): self.at(320, self.g('tu_top') + 12); self.click()
    def move(self, x, y):
        zq, rot = self.g('zm_q'), self.g('iso_rot')
        u, v = [(x, y), (35 - y, x), (47 - x, 35 - y), (y, 47 - x)][rot]
        self.at((u - v) * 4 * zq + 4 * zq * (48 if rot & 1 else 36) - self.g('cam_x'), (u + v) * 2 * zq + 2 * zq - self.g('cam_y') + 24)
        self.run(3)
    def choose(self, k): self.at(14 + (k - 1) * 20, 332); self.click()
    def choose_menu(self, k):
        self.strip(1); check('BUILD opens the build menu', self.g('menu') == 2)
        self.at(320, 6 + 20 + (k - 1) * 16 + 6); self.shot('menu_build'); self.click()
    def build(self, x, y): self.move(x, y); self.click()
    def paint(self, pts):
        self.move(*pts[0]); self.cmd('mouse down left'); self.run(4)
        for p in pts[1:]: self.move(*p)
        self.cmd('mouse up left'); self.run(4)
    def row(self, k, b):
        self.strip(0); self.at(400, 28 + 26 + (k - 1) * 16 + 5); self.shot('menu_row%d' % k); self.click(); self.click('right')
    def speed(self): self.at(620, 10); self.click()
    def tax(self): self.row(3, 'right')
    def info(self): self.move(27, 19); self.click('right')
    def layer(self): self.strip(3)
    def camera(self): self.strip(7); self.half = self.g('tu_cur'); self.strip(8)
    def uncamera(self): self.strip(6); self.strip(9)
    def view(self): self.strip(4)
    def back(self): self.strip(4)
    def upgrade(self, x, y): self.choose(7); self.build(x, y)


ROWN = ['', 'WELCOME', 'CURSOR', 'CORRIDORS', 'POWER', 'AIR', 'HOMES', 'WORK', 'SHOPS', 'TIME', 'GROWTH', 'INFORMATION', 'LAYERS', 'TURN AND ZOOM', 'TWO VIEWS',
        'SERVICES', 'UPGRADES', 'MONEY', 'DEFENSE', 'ATTACK', 'CLEANING', 'END']


def title(s):
    """from the title to the first lesson: the fourth row"""
    for _ in range(lang): s.cmd('gamepad 0 right'); s.run(3); s.cmd('gamepad 0 right'); s.run(5)
    if isinstance(s, Mouse):
        s.cmd('mouse move 1 1'); s.run(4)
        s.at(320, 182 + 3 * 22 + 8)
        s.shot('title'); s.click()
    else:
        s.tap('down'); s.tap('down'); s.tap('down')
        s.shot('title'); s.ok()
    s.run(20)


def play(cls, tag):
    print('=== the whole tutorial: %s' % cls.__doc__.split('\n')[0])
    s = cls(tag)
    try:
        title(s)
        check('TUTORIAL starts a colony in the abyss with lesson 1', (s.g('gs'), s.on('tu_on'), s.g('tu_step'), s.g('biome')) == (4, True, 1, 1))
        n0 = s.tiles()

        def lesson(k, act, entry=None):
            """lesson k is up and not done; after act() its goal is met and lesson k + 1 comes by itself"""
            s.run(12)
            if s.on('tu_wait') and s.on('tu_met'):
                print('  lesson %d %s: its goal was met before it began' % (k, ROWN[k])); s.shot('%02d' % k); s.ok(); s.run(10)
                check('lesson %d: a press goes on' % k, s.g('tu_step') == k + 1); return
            up = s.g('tu_step') == k and not s.on('tu_met')
            s.run(40)
            hx, hy = s.hub()
            if not (190 < hx < 450 and 90 < hy < 230): check('lesson %d: the colony is in the middle of the map' % k, False, '%d,%d' % (hx, hy))
            s.shot('%02d' % k)
            act()
            done = s.wait(lambda: s.g('tu_step') == k + 1, 1500)
            check('lesson %d %s: up, done, and the next one comes' % (k, ROWN[k]), up and done, '' if up and done else 'step %d %d/%d' % (s.g('tu_step'), s.g('tu_cur'), s.g('tu_need')))
            if not done: raise RuntimeError('stuck in lesson %d' % k)

        s.run(12); s.shot('01')
        s.ok(); s.run(4)
        check('A (Enter, a click on the panel) goes on to lesson 2 and builds nothing', s.g('tu_step') == 2 and s.tiles() == n0)
        lesson(2, lambda: s.move(20, 18))
        check('the panel speaks of this device (tu_dev %d)' % s.dev, s.g('tu_key') == s.g('tu_step') * 4 + s.dev, '%d' % s.g('tu_key'))
        lesson(3, lambda: s.paint([(20, 18), (29, 18)] if cls is not Mouse else [(x, 18) for x in range(20, 30)]))
        check('nine corridors', sum(s.tile(x, 18) == CORR for x in range(20, 30)) == 9)
        lesson(4, lambda: (s.choose(6), s.build(22, 17)))
        lesson(5, lambda: (s.choose_menu(7), s.build(25, 17)))
        lesson(6, lambda: (s.choose(3), s.paint([(x, 19) for x in range(25, 30)])))
        lesson(7, lambda: (s.choose(4), s.paint([(20, 17), (21, 17)]), s.paint([(20, 19), (21, 19)])))
        lesson(8, lambda: (s.choose(5), s.paint([(28, 17), (29, 17)])))
        lesson(9, s.speed)
        m = s.g('month_total')
        s.shot('growing')
        lesson(10, lambda: s.wait(lambda: s.g('pop') >= 60, 6000))
        print('    (%d colonists after %d months)' % (s.g('pop'), s.g('month_total')))
        lesson(11, lambda: (s.info(), s.run(10), s.shot('info'), s.info()))
        check('the info panels are closed again', not s.on('info_on'))
        lesson(12, lambda: [s.layer() for _ in range(6)])
        check('the overlay is off again', s.g('overlay') == 0)
        lesson(13, s.camera)
        check('turning alone was half of lesson 13', s.half == 1, '%d' % s.half)
        s.uncamera()
        # the overhead view: a change there is half of the lesson; the way back leads to the same tile
        was = (s.g('cur_x'), s.g('cur_y'))
        lesson(14, lambda: (s.view(), s.run(10), s.shot('14_above'), setattr(s, 'half', (s.g('view_mode'), s.g('tu_cur'))), s.back()))
        check('one change of view was half of lesson 14, the second led back', s.half == (0, 1) and s.g('view_mode') == 1, '%s' % (s.half,))
        if cls is not Mouse: check('... to the same tile', (s.g('cur_x'), s.g('cur_y')) == was)
        lesson(15, lambda: (s.choose(8), s.build(27, 17)))
        lesson(16, lambda: s.upgrade(25, 17))
        check('the air plant is at Tier 2', s.tile(25, 17, 'm_lvl') == 1)
        lesson(17, s.tax)
        check('the tax rate is 8%, no menu is open', s.g('tax') == 8 and s.g('menu') == 0)
        lesson(18, lambda: (s.choose(12), s.build(23, 19)))
        s.run(60)
        check('lesson 19 waits: nothing attacks yet', s.g('tu_step') == 19 and s.on('tu_wait') and s.g('enemy_n') == 0)
        s.shot('19')
        kills, n = s.g('def_kills'), s.tiles()
        s.ok(); s.run(200)
        check('a press lets the leviathan come', s.g('enemy_n') == 1 and s.g('tu_step') == 19 and s.tiles() == n)
        s.shot('19_attack')
        t, muzzle = 0, None
        while s.g('tu_step') == 19 and t < 3000:
            s.run(20); t += 20
            if t == 320: s.shot('19_fight')
            if s.g('gm_x') != 0 and muzzle is None and s.g('enemy_n') == 1:
                # where the last shot left, against the turret's tile (23, 19) on the screen: the head is 6 pixels above its
                # middle, the barrel 12 long (GUN_H, GUN_LEN; the dome shakes by 3 when it is hit)
                zq, rot = s.g('zm_q'), s.g('iso_rot')
                if rot == 0 and zq == 4: muzzle = (s.g('gm_x') - ((23 - 19) * 16 + 576 - s.g('cam_x')), s.g('gm_y') - ((23 + 19) * 8 + 8 - s.g('cam_y') + 24 - 6))
        if muzzle: check('the beam leaves the tip of the barrel', 8 <= (muzzle[0] ** 2 + muzzle[1] ** 2) ** .5 <= 17, '%d,%d from the head' % muzzle)
        check('the turret fells it', s.g('def_kills') == kills + 1 and s.g('tu_step') == 20, '(%d frames, shield %d)' % (t + 200, s.g('shield')))
        s.run(8)
        rub = [(x, y) for y in range(11, 26) for x in range(17, 32) if s.tile(x, y) == RUBBLE]
        check('it left rubble', len(rub) >= 1, '%s' % rub)
        lesson(20, lambda: (s.choose(1), [s.build(*r) for r in rub]))
        s.run(10); s.shot('21')
        check('the last lesson waits', s.g('tu_step') == 21 and s.on('tu_on'))
        s.ok(); s.run(20)
        check('... and a press ends the tutorial: the colony goes on', s.g('gs') == 4 and not s.on('tu_on') and s.g('pop') > 0)
        s.shot('after')
        check('the settings on the card say it was played (bit 9)', s.card_word(0) == 0x41525331 and s.card_word(1) >> 9 & 1 == 1, hex(s.card_word(1)))
        check('months passed: %d, with no disaster' % s.g('month_total'), s.g('disaster_penalty') == 0)
        n, c = s.tiles(), s.g('credits')
        s.choose(2); s.build(22, 20)
        check('the panel is gone: A (Enter, a click) builds as ever', s.tiles() == n + 1 and s.g('credits') < c + 200)
    except RuntimeError as e: print('  ' + str(e)); s.shot('stuck')
    finally: s.close()


def menus():
    print('=== the TUTORIAL... menu, and the ways out')
    s = Kbd('menu')
    def pick(row):                       # the options menu's row 15 (UP from the first), then the row
        s.tap('start'); s.tap('up')
        check('the options menu has a 15th row', s.g('menu') == 1 and s.g('menu_sel') == 15)
        s.shot('row15')
        s.tap('a'); check('... which opens the tutorial\'s menu', s.g('menu') == 6); s.shot('menu6')
        for _ in range(row - 1): s.tap('down')
        s.tap('a')
    try:
        title(s)
        pick(3); check('BACK goes back to the options menu, on its row', s.g('menu') == 1 and s.g('menu_sel') == 15)
        s.tap('b'); check('Backspace closes it, still lesson 1', s.g('menu') == 0 and s.g('tu_step') == 1)
        pick(1); check('SKIP THIS LESSON: lesson 2', s.g('tu_step') == 2 and s.g('menu') == 0 and s.on('tu_on'))
        pick(1)
        s.tap('p'); s.run(20); s.shot('paused'); check('paused in a lesson that needs time: the panel says so', s.g('speed') == 0 and s.g('tu_gkey') >> 2 & 1 == 1); s.tap('p')
        # ahead of the lessons: a plant by the street while corridors are asked for
        s.choose(6); s.build(23, 17)
        check('building ahead does not end lesson 3', s.g('tu_step') == 3)
        pick(1); s.run(20)
        check('lesson 4 finds its plant there: it waits, so that the text is read', s.on('tu_wait') and s.on('tu_met') and s.g('tu_step') == 4)
        s.shot('met')
        s.tap('a'); check('... and goes on', s.g('tu_step') == 5)
        s.poke('credits', 100); low = s.g('credits'); s.run(5)
        check('a colony without money is given some', low == 100 and s.g('credits') == 6000, '%d -> %d' % (low, s.g('credits')))
        s.tap('start')
        for _ in range(12): s.tap('down')
        s.tap('right'); s.tap('b'); s.run(5); s.shot('es')
        check('the language can change in the middle', s.g('set_lang') == (lang + 1) % 3 and s.g('tu_step') == 5)
        s.cmd('kbd key ctrl+s'); s.run(30); s.g('gs')            # (a read waits for the simulator)
        check('the colony can be saved', s.card_word(32) == 0x41525631)
        pick(2); s.run(20)
        check('END THE TUTORIAL keeps the colony', not s.on('tu_on') and s.g('gs') == 4 and s.tile(23, 17) == POWER)
        s.tap('start'); s.tap('up')
        check('the options menu is back to 14 rows', s.g('menu_sel') == 14)
        s.tap('a'); s.run(10)
        check('the title', s.g('gs') == 0); s.shot('title_after')
        s.tap('down'); s.tap('down'); s.tap('down'); s.tap('a'); s.run(20)
        check('the tutorial can be played again, from the start', s.on('tu_on') and s.g('tu_step') == 1 and s.tile(23, 17) == 0)
        s.tap('start')
        for _ in range(6): s.tap('down')
        s.tap('a'); s.tap('a'); s.run(20)
        check('loading a colony leaves it', not s.on('tu_on') and s.tile(23, 17) == POWER and s.g('gs') == 4)
        s.tap('start'); s.tap('up'); s.tap('a'); s.run(10)
        s.tap('a'); s.run(5); s.tap('a'); s.run(20)
        check('NEW COLONY is an ordinary colony', s.g('gs') == 4 and not s.on('tu_on'))
    finally: s.close()


if which in ('pad', 'all'): play(Pad, 'pad')
if which in ('kbd', 'all'): play(Kbd, 'kbd')
if which in ('mouse', 'all'): play(Mouse, 'mouse')
if which in ('menu', 'all'): menus()
print('FAILED: %s' % ', '.join(fails) if fails else 'all checks passed')
sys.exit(1 if fails else 0)
