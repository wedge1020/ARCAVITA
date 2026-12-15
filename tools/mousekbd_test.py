#!/usr/bin/env python3
"""Drives Arcavita with a v32io mouse and keyboard in v32sim and checks what was built.

    python3 tools/mousekbd_test.py [--rom bin/arcavitaOpt.v32] [--out DIR] [--view iso|top|both]

v32sim runs in --batch mode with `--v32kbd=2 --v32mouse=3` (the keyboard in v32sim's gamepad slot 2 and the mouse in
slot 3, which the emulator's menus call Gamepad 3 and Gamepad 4: v32lua counts ports from 0) and is fed commands through a pipe: `mouse move`, `mouse click`, `kbd
key`, `run N`. Between commands the script reads the game's globals out of RAM (`x/d`; addresses from
obj/arcavitaOpt.asm, tables through their array part), so it can aim the pointer at a tile from the camera and
check the map afterwards. One session per view: title (click NEW COLONY, click the centre of the site screen),
tool strip clicks, hover = cursor, click and drag to build corridors, a zone by hotkey, right click info, middle
click pick, right-drag and edge scrolling, M for the START menu, Backspace to close it (Escape as a fallback),
a mouse click on its VIEW row, locked tools refusing to be picked, Ctrl+S, the gamepad moving the cursor at the same time. Screenshots go to the output folder. Exit status 0 when every
check passed.

Needs a built cartridge (make) and v32sim in the PATH."""
import os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
args = sys.argv[1:]
rom = os.path.join(ROOT, 'bin', 'arcavitaOpt.v32')
asmf = os.path.join(ROOT, 'obj', 'arcavitaOpt.asm')
out = '/tmp/mousekbd_test'
views = ['iso', 'top']
while args:
    a = args.pop(0)
    if a == '--rom': rom = os.path.abspath(args.pop(0)); asmf = rom.replace('/bin/', '/obj/').replace('.v32', '.asm')
    elif a == '--out': out = args.pop(0)
    elif a == '--view':
        v = args.pop(0); views = ['iso', 'top'] if v == 'both' else [v]
    else: sys.exit(__doc__)
os.makedirs(out, exist_ok=True)

ADDR = dict(re.findall(r'^%define\s+var_(\S+)\s+(0x[0-9A-Fa-f]+)\s*$', open(asmf).read(), re.M))
fails = []

def check(name, cond, detail=''):
    print('  %-64s %s %s' % (name, 'ok' if cond else 'FAIL', detail))
    if not cond: fails.append(name)

def s32(v):
    return v - (1 << 32) if v >= (1 << 31) else v


class Sim:
    def __init__(self, tag):
        self.card = os.path.join(out, tag + '.memc')
        with open(self.card, 'wb') as f: f.write(b'V32-MEMC' + bytes(262144 * 4))
        self.log = open(os.path.join(out, tag + '.log'), 'w')
        cmd = ['v32sim', '--batch', '--fast', '--gpu-eager', '-M', self.card, '--v32kbd=2', '--v32mouse=3', rom]
        self.p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=self.log, text=True, bufsize=1)
        self.tag = tag

    def cmd(self, line):
        self.p.stdin.write(line + '\n'); self.p.stdin.flush()

    def run(self, n): self.cmd('run %d' % n)

    def word(self, addr):
        self.cmd('x/d 0x%X' % addr)
        return int(self.p.stdout.readline().split(':')[1])

    def g(self, name): return s32(self.word(int(ADDR[name], 16)) & 0xFFFFFFFF)

    def tile(self, x, y, arr='m_type'):
        tab = self.word(int(ADDR[arr], 16)) & 0x3FFFFF
        data = self.word(tab + 2)
        return s32(self.word(data + y * 48 + x) & 0xFFFFFFFF)

    def shot(self, name):
        self.cmd('screenshot %s' % os.path.join(out, '%s_%s.png' % (self.tag, name)))
        self.run(1)

    def close(self):
        try:
            self.cmd('quit'); self.p.wait(timeout=20)
        except Exception:
            self.p.kill()

    # ---- the mouse. The pointer moves by 3 px per step, at most 5 steps per axis per frame
    def mouse_to(self, px, py):
        for _ in range(8):
            mx, my = self.g('mo_x'), self.g('mo_y')
            dx, dy = round((px - mx) / 3), round((py - my) / 3)
            if dx == 0 and dy == 0: return
            self.cmd('mouse move %d %d' % (dx, dy))
            self.run(max(abs(dx), abs(dy)) // 5 + 3)
        mx, my = self.g('mo_x'), self.g('mo_y')
        if abs(mx - px) > 4 or abs(my - py) > 4: print('    (pointer at %d,%d, wanted %d,%d)' % (mx, my, px, py))

    def click(self, btn='left'):
        self.cmd('mouse click %s' % btn); self.run(6)

    def tile_px(self, tx, ty):
        cx, cy, vm = self.g('cam_x'), self.g('cam_y'), self.g('view_mode')
        if vm == 1:
            # the tile's place (u, v) in the view's rotated frame (src/iso.lua, iso_uv)
            rot = self.g('iso_rot')
            u, v = [(tx, ty), (35 - ty, tx), (47 - tx, 35 - ty), (ty, 47 - tx)][rot]
            ox = 16 * (48 if rot & 1 else 36)
            return ((u - v) * 16 + ox - cx, (u + v) * 8 + 8 - cy + 24)
        return (tx * 20 + 10 - cx, ty * 20 + 10 - cy + 24)

    def mouse_tile(self, tx, ty):
        self.mouse_to(*self.tile_px(tx, ty))

    def key(self, k):
        self.cmd('kbd key %s' % k); self.run(5)


def rotation_checks(s):
    """Z / C turn the view; hover picks the right tile and a click builds on it in every rotation"""
    s.cmd('kbd type 2'); s.run(4)
    spots = [(30, 24), (28, 20), (21, 16), (27, 15)]          # empty tiles inside the dome, one per rotation
    for rot in range(1, 4):
        s.key('c')
        check('C turns the view right (rotation %d)' % rot, s.g('iso_rot') == rot and s.g('menu') == 0)
        tx, ty = spots[rot]
        s.mouse_tile(tx, ty); s.run(3)
        check('rotation %d: hover picks (%d,%d)' % (rot, tx, ty), (s.g('cur_x'), s.g('cur_y')) == (tx, ty), '%s' % ((s.g('cur_x'), s.g('cur_y')),))
        s.click()
        check('rotation %d: a click builds a corridor there' % rot, s.tile(tx, ty) == 1)
        s.shot('rot%d' % rot)
    s.key('z'); s.key('z')
    check('Z turns it left (rotation 1)', s.g('iso_rot') == 1)
    s.key('z')
    check('... and back to rotation 0', s.g('iso_rot') == 0)


def session(view):
    print('=== %s view' % view)
    s = Sim(view)
    try:
        s.run(330)
        s.cmd('gamepad 0 connect')
        s.FALSE = s.g('info_on')                 # the word of a boolean false (booleans are boxed values)
        check('title screen', s.g('gs') == 0)
        # the pointer shows up once it moves; NEW COLONY is the first row
        s.mouse_to(320, 199); s.run(3)
        check('hover on the title selects a row', s.g('title_sel') == 1 and s.g('mo_on') != s.FALSE)
        s.shot('title')
        s.click()
        check('click NEW COLONY opens the site screen', s.g('gs') == 1)
        s.mouse_to(320, 180); s.shot('site'); s.click()
        s.run(40)
        check('click on the site screen starts the colony', s.g('gs') == 4)
        biome = s.g('biome')
        if view == 'top':
            # the START menu by M, the VIEW row by mouse
            s.key('m')
            check('M opens the options menu', s.g('menu') == 1)
            s.mouse_to(300, 96 + 7 * 16 + 5); s.run(2)
            check('hover selects the VIEW row', s.g('menu_sel') == 8)
            s.shot('menu')
            s.click()
            check('click on VIEW toggles to the top-down view', s.g('view_mode') == 0)
            s.key('backspace')
            check('Backspace closes the menu', s.g('menu') == 0)
        check('isometric by default' if view == 'iso' else 'top-down view', s.g('view_mode') == (1 if view == 'iso' else 0))

        # ---- the tool strip
        s.mouse_to(4 + 2 * 20 + 8, 318 + 14); s.run(2)
        s.click()
        check('click on the tool strip picks HABITAT (3)', s.g('tool') == 3)
        s.mouse_to(4 + 1 * 20 + 8, 318 + 14); s.click()
        check('click on the tool strip picks CORRIDOR (2)', s.g('tool') == 2)
        s.shot('strip')

        # ---- hover moves the cursor
        s.mouse_tile(20, 22); s.run(3)
        check('hover moves the tile cursor to (20,22)', (s.g('cur_x'), s.g('cur_y')) == (20, 22), '%s' % ((s.g('cur_x'), s.g('cur_y')),))
        credits0 = s.g('credits')
        s.click()
        check('left click builds a corridor at (20,22)', s.tile(20, 22) == 1)
        check('... and costs 10 cr', credits0 - s.g('credits') == 10)

        # ---- click and drag paints (like holding A)
        s.cmd('mouse down left'); s.run(3)
        for x in range(21, 28):
            s.mouse_tile(x, 22)
        s.cmd('mouse up left'); s.run(4)
        row = [s.tile(x, 22) for x in range(19, 30)]
        check('drag paints corridors from (20,22) to (27,22)', row == [0] + [1] * 8 + [0, 0], '%s' % row)
        s.shot('corridors')

        # ---- a zone by keyboard hotkey, painted with the mouse
        s.cmd('kbd type 3'); s.run(4)
        check('key 3 picks HABITAT', s.g('tool') == 3)
        s.mouse_tile(22, 23); s.run(2)
        s.cmd('mouse down left'); s.run(3)
        for x in range(23, 26): s.mouse_tile(x, 23)
        s.cmd('mouse up left'); s.run(4)
        row = [s.tile(x, 23) for x in range(21, 27)]
        check('drag paints habitat zones (22..25, 23)', row == [0, 2, 2, 2, 2, 0], '%s' % row)
        s.cmd('kbd type 6'); s.run(4)
        check('key 6 picks the power plant', s.g('tool') == 6)
        s.mouse_tile(24, 21); s.click()
        check('click builds the power plant at (24,21)', s.tile(24, 21) == 5)

        # ---- right click: info panels; middle click: pick the tool under the pointer
        info0 = s.g('info_on')
        s.mouse_tile(23, 23); s.click('right')
        check('right click toggles the info panels', s.g('info_on') != info0)
        s.shot('info')
        s.click('right')
        check('... and back', s.g('info_on') == info0)
        s.cmd('kbd type 1'); s.run(4)
        check('key 1 picks BULLDOZE', s.g('tool') == 1)
        s.mouse_tile(24, 23); s.click('middle')
        check('middle click picks the tool of the habitat zone (3)', s.g('tool') == 3)
        s.mouse_tile(21, 22); s.click('middle')
        check('middle click on a corridor picks CORRIDOR (2)', s.g('tool') == 2)

        # ---- bulldoze with the keyboard cursor: Enter builds at the cursor, arrows / WASD move it
        s.cmd('kbd type 1'); s.run(4)
        cx0, cy0 = s.g('cur_x'), s.g('cur_y')
        s.key('right')
        check('arrow key RIGHT moves the cursor one tile (x + 1, the same axis in both views)', (s.g('cur_x'), s.g('cur_y')) == (cx0 + 1, cy0),
              '%s' % ((s.g('cur_x'), s.g('cur_y')),))
        s.key('down'); s.key('s')
        check('DOWN and S move it along y (y + 2)', (s.g('cur_x'), s.g('cur_y')) == (cx0 + 1, cy0 + 2), '%s' % ((s.g('cur_x'), s.g('cur_y')),))
        s.key('up'); s.key('left'); s.key('a')
        # the gamepad on port 0 moves it too (a d-pad toggle from the prompt)
        c1 = (s.g('cur_x'), s.g('cur_y'))
        s.cmd('gamepad 0 left'); s.run(4); s.cmd('gamepad 0 left'); s.run(4)
        check('the gamepad still moves the cursor', (s.g('cur_x'), s.g('cur_y')) != c1, '%s -> %s' % (c1, (s.g('cur_x'), s.g('cur_y'))))
        s.mouse_tile(25, 23); s.run(2)
        s.key('enter')
        check('Enter bulldozes the zone under the cursor (25,23)', s.tile(25, 23) == 0)
        s.shot('built')

        # ---- scrolling: right drag pans (and does not toggle the info), the edge scrolls
        cam0 = (s.g('cam_x'), s.g('cam_y')); info1 = s.g('info_on')
        s.mouse_to(320, 180)
        s.cmd('mouse down right'); s.run(3)
        s.cmd('mouse move -20 -10'); s.run(8)
        s.cmd('mouse up right'); s.run(4)
        cam1 = (s.g('cam_x'), s.g('cam_y'))
        check('right drag pans the map', cam1 != cam0, '%s -> %s' % (cam0, cam1))
        check('... without toggling the info', s.g('info_on') == info1)
        s.mouse_to(1, 180); s.run(20)
        cam2 = (s.g('cam_x'), s.g('cam_y'))
        check('the left screen edge scrolls the map', cam2[0] < cam1[0], '%s -> %s' % (cam1, cam2))
        s.mouse_to(320, 180); s.run(2)

        # ---- the START menu by keyboard; B / right click go back; Ctrl+S saves
        s.key('m')
        check('M opens the options menu', s.g('menu') == 1)
        s.key('m')
        check('M closes it', s.g('menu') == 0)
        s.key('m'); s.key('backspace')
        check('Backspace closes it too', s.g('menu') == 0)
        s.key('m'); s.cmd('mouse click right'); s.run(6)
        check('right click closes the menu', s.g('menu') == 0)
        s.key('esc')
        check('Escape (the fallback) still opens it', s.g('menu') == 1)
        s.key('esc')
        check('... and closes it', s.g('menu') == 0)
        # a locked tool cannot be picked by the strip, a hotkey or the build menu
        t0 = s.g('tool')
        s.mouse_to(4 + 13 * 20 + 8, 318 + 14); s.click()
        check('click on the locked missile battery (tool 14) does not pick it', s.g('tool') == t0)
        s.cmd('kbd type ['); s.run(4)
        check('the hotkey "[" does not either', s.g('tool') == t0)
        s.mouse_to(320, 180); s.run(2)
        s.cmd('kbd key ctrl+s'); s.run(8)
        s.g('quick_slot'); s.run(30)      # the card file is written a little after the save
        with open(s.card, 'rb') as f: data = f.read()
        magic = int.from_bytes(data[8 + 4 * (24 + 32):8 + 4 * (24 + 32) + 4], 'little')
        check('Ctrl+S saves the colony to slot 1', magic == 0x41525631, hex(magic))
        if view == 'iso': rotation_checks(s)
        s.cmd('kbd type v'); s.run(5)
        check('V toggles the view', s.g('view_mode') == (0 if view == 'iso' else 1))
        s.shot('final')
        check('the devices were seen', s.g('kb_on') != 0 and s.g('mo_on') != s.FALSE)
    finally:
        s.close()


for v in views: session(v)
print('FAILED: %s' % ', '.join(fails) if fails else 'all checks passed')
sys.exit(1 if fails else 0)
