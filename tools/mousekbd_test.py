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

def card_word(path, n):
    """word n of the card (positions count from the settings record at 0; the slots start at 32)"""
    with open(path, 'rb') as f: data = f.read()
    off = 8 + 4 * (24 + n)
    return int.from_bytes(data[off:off + 4], 'little')


def s32(v):
    return v - (1 << 32) if v >= (1 << 31) else v


class Sim:
    def __init__(self, tag, card=None):
        self.card = card or os.path.join(out, tag + '.memc')
        if not card:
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
        cx, cy, vm, zq = self.g('cam_x'), self.g('cam_y'), self.g('view_mode'), self.g('zm_q')
        if vm == 1:
            # the tile's place (u, v) in the view's rotated frame (src/iso.lua, iso_uv); the zoom scales the steps: a tile is
            # 4 zq wide and 2 zq high on each side (zm_q: quarters, 4 = 1x)
            rot = self.g('iso_rot')
            u, v = [(tx, ty), (35 - ty, tx), (47 - tx, 35 - ty), (ty, 47 - tx)][rot]
            ox = 4 * zq * (48 if rot & 1 else 36)
            return ((u - v) * 4 * zq + ox - cx, (u + v) * 2 * zq + 2 * zq - cy + 24)
        return (tx * 5 * zq + 5 * zq // 2 - cx, ty * 5 * zq + 5 * zq // 2 - cy + 24)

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


def zoom_checks(s, view):
    """zoom: the keys R / F, the strip's ZOOM + / - buttons, Tab + click; hover must pick the right tile at every level"""
    s.mouse_to(320, 180); s.run(2)
    check('zoom starts at 1x (level 3, zm_q 4)', s.g('zm_lv') == 3 and s.g('zm_q') == 4)
    for k, lv in [('r', 4), ('f', 3), ('f', 2), ('f', 1), ('f', 1), ('r', 2), ('r', 3)]:
        s.key(k); s.run(30)
        check('key %s: zoom level %d' % (k.upper(), lv), s.g('zm_lv') == lv, 'got %d' % s.g('zm_lv'))
        cx, cy = s.g('cur_x'), s.g('cur_y')
        for dx, dy in [(0, 0), (2, 1), (-2, -1), (1, -2)]:
            tx, ty = cx + dx, cy + dy
            px, py = s.tile_px(tx, ty)
            if not (4 < px < 580 and 30 < py < 310): continue
            s.mouse_tile(tx, ty); s.run(3)
            got = (s.g('cur_x'), s.g('cur_y'))
            check('level %d: hover on (%d,%d) picks it' % (lv, tx, ty), got == (tx, ty), 'got %s' % (got,))
        s.shot('zoom%d' % lv)
    s.mouse_to(613, strip_y(8)); s.run(2)
    check('the pointer over the ZOOM + button (mo_btn 9)', s.g('mo_btn') == 9)
    s.click()
    check('ZOOM + zooms in', s.g('zm_lv') == 4)
    s.mouse_to(613, strip_y(9)); s.click(); s.click()
    check('ZOOM - twice zooms out to 3/4x', s.g('zm_lv') == 2)
    s.mouse_to(613, strip_y(8)); s.click()
    check('... and ZOOM + back to 1x', s.g('zm_lv') == 3)
    info0 = s.g('info_on'); t_before = [s.tile(x, 19) for x in range(27, 31)]
    s.mouse_to(320, 180); s.run(2)
    s.cmd('kbd key tab down'); s.run(3)
    s.click()
    check('Tab + left click zooms in', s.g('zm_lv') == 4)
    s.click('right')
    check('Tab + right click zooms out (and shows no info)', s.g('zm_lv') == 3 and s.g('info_on') == info0)
    s.cmd('kbd key tab up'); s.run(3)
    check('... and built nothing', [s.tile(x, 19) for x in range(27, 31)] == t_before)


def strip_y(k): return 28 + k * 17 + 7          # the middle of button k (0..7) of the strip at the side of the map


def scheme_checks(s, view):
    """the strip of buttons at the side of the map, Tab + pointer pans, Ctrl + click builds, volume rows, settings"""
    s.mouse_to(320, 180); s.run(2)
    # ---- Tab is not "next tool" any more; Tab + moving the pointer pans, the cursor and the clicks rest
    tool0 = s.g('tool')
    t_before = [s.tile(x, 19) for x in range(27, 31)]
    s.key('tab')
    check('a tap of Tab no longer changes the tool', s.g('tool') == tool0)
    cam0 = (s.g('cam_x'), s.g('cam_y')); cur0 = (s.g('cur_x'), s.g('cur_y'))
    s.cmd('kbd key tab down'); s.run(3)
    s.cmd('mouse move -20 -10'); s.run(8)
    cam1 = (s.g('cam_x'), s.g('cam_y'))
    cur1 = (s.g('cur_x'), s.g('cur_y'))
    check('Tab held + moving the pointer pans the view (the map follows the pointer)', cam1[0] > cam0[0] and cam1[1] > cam0[1], '%s -> %s' % (cam0, cam1))
    check('... and the tile cursor rests', cur1 == cur0, '%s -> %s' % (cur0, cur1))
    s.click()
    check('... and a click while Tab is held builds nothing', [s.tile(x, 19) for x in range(27, 31)] == t_before)
    s.cmd('kbd key tab up'); s.run(3)
    cam2 = (s.g('cam_x'), s.g('cam_y'))
    s.cmd('mouse move 10 10'); s.run(6)
    check('with Tab up the pointer no longer pans', (s.g('cam_x'), s.g('cam_y')) == cam2)

    # ---- click mode: a plain click builds (default) or only selects; Ctrl + click always builds
    s.mouse_to(320, 180); s.run(2)
    check('the plain click mode is BUILDS at first (set_click 0)', s.g('set_click') == 0)
    s.cmd('kbd type 2'); s.run(4)
    s.mouse_tile(28, 19); s.run(3); s.click()
    check('plain click builds a corridor (CLICK: BUILDS)', s.tile(28, 19) == 1)
    s.key('m')
    check('M opens the options menu', s.g('menu') == 1)
    for _ in range(10): s.key('down')
    check('ten DOWN: the MOUSE CLICK row (11)', s.g('menu_sel') == 11)
    s.key('right')
    check('RIGHT changes it to SELECTS (set_click 1)', s.g('set_click') == 1)
    s.shot('menu_click')
    s.key('m')
    check('M closes the menu', s.g('menu') == 0)
    s.mouse_tile(29, 19); s.run(3); s.click()
    check('SELECTS: a plain click only chooses the tile', s.tile(29, 19) == 0 and (s.g('cur_x'), s.g('cur_y')) == (29, 19))
    s.cmd('kbd key ctrl down'); s.run(3)
    s.click()
    s.cmd('kbd key ctrl up'); s.run(3)
    check('... Ctrl + click builds', s.tile(29, 19) == 1)
    s.cmd('kbd key ctrl down'); s.run(3)
    s.cmd('mouse down left'); s.run(3)
    for x in (30, 31): s.mouse_tile(x, 19)
    s.cmd('mouse up left'); s.run(3)
    s.cmd('kbd key ctrl up'); s.run(3)
    check('... and Ctrl + drag paints', s.tile(30, 19) == 1 and s.tile(31, 19) == 1, '%s' % [s.tile(x, 19) for x in (30, 31)])

    # ---- volume rows (MUSIC row 9, SOUND FX row 10), saved on the card
    s.key('m')
    for _ in range(8): s.key('down')
    check('the MUSIC row is 9', s.g('menu_sel') == 9)
    check('music starts at 10', s.g('set_music') == 10)
    s.key('left'); s.key('left')
    check('LEFT twice: music 8', s.g('set_music') == 8)
    s.key('right')
    check('RIGHT: music 9', s.g('set_music') == 9)
    s.key('enter'); s.key('enter')
    check('Enter steps up and wraps: 9 -> 10 -> 0', s.g('set_music') == 0)
    s.key('right'); s.key('right'); s.key('right'); s.key('right'); s.key('right'); s.key('right'); s.key('right')
    check('RIGHT seven times: music 7', s.g('set_music') == 7)
    s.key('down')
    check('the SOUND FX row is 10', s.g('menu_sel') == 10)
    s.key('left'); s.key('left'); s.key('left')
    check('LEFT three times: sound effects 7', s.g('set_sfx') == 7)
    s.shot('menu_volume')
    s.key('backspace'); s.run(10)
    check('Backspace closes the menu', s.g('menu') == 0)
    magic = card_word(s.card, 0)
    word = card_word(s.card, 1)
    check('the settings are on the card: word 0 is the magic "ARS1"', magic == 0x41525331, hex(magic))
    check('... and word 1 holds music 7, effects 7, click 1', word == (7 | (7 << 4) | (1 << 8)), hex(word))
    check('... and the colony saved before (Ctrl+S) is still in slot 1', card_word(s.card, 32) == 0x41525631)

    # (last, because walking the pointer to the strip leaves the cursor far from the colony)
    s.cmd('kbd type 2'); s.run(4)
    # ---- the strip: where it is, that a click on it does not build, its buttons
    info0 = s.g('info_on')
    s.mouse_to(613, strip_y(2)); s.run(2)
    check('the pointer over the INFO button of the side strip (mo_btn 3)', s.g('mo_btn') == 3)
    s.shot('strip')
    s.click()
    check('a click on INFO toggles the info panels', s.g('info_on') != info0)
    s.click()
    check('... and back', s.g('info_on') == info0)
    t_before = [s.tile(x, 19) for x in range(27, 31)]
    s.mouse_to(613, strip_y(3)); s.click(); s.click()                       # LAYER twice (cycles the overlay)
    check('clicks on the strip build nothing', [s.tile(x, 19) for x in range(27, 31)] == t_before)
    rot0 = s.g('iso_rot')
    s.mouse_to(613, strip_y(7)); s.click()
    if view == 'iso':
        check('TURN > turns the isometric view right', s.g('iso_rot') == (rot0 + 1) % 4)
        s.mouse_to(613, strip_y(6)); s.click()
        check('TURN < turns it back', s.g('iso_rot') == rot0)
        s.shot('strip_iso')
    else:
        check('in the overhead view TURN > does not turn it', s.g('iso_rot') == rot0 and s.g('view_mode') == 0)


def reload_check(card):
    """a new run on the same card: the settings come back at boot"""
    s = Sim('reload', card)
    try:
        s.run(330)
        check('after a restart the music volume is 7, effects 7, click SELECTS', (s.g('set_music'), s.g('set_sfx'), s.g('set_click')) == (7, 7, 1),
              '%s' % ((s.g('set_music'), s.g('set_sfx'), s.g('set_click')),))
    finally:
        s.close()


def session(view):
    print('=== %s view' % view)
    s = Sim(view)
    try:
        s.run(330)
        s.cmd('gamepad 0 connect'); s.cmd('kbd sync on')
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
            s.mouse_to(300, 28 + 26 + 7 * 16 + 5); s.run(2)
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
        zoom_checks(s, view)
        scheme_checks(s, view)
        s.cmd('kbd type v'); s.run(5)
        check('V toggles the view', s.g('view_mode') == (0 if view == 'iso' else 1))
        s.shot('final')
        check('the devices were seen', s.g('kb_on') != 0 and s.g('mo_on') != s.FALSE)
    finally:
        s.close()


for v in views: session(v)
if 'iso' in views: reload_check(os.path.join(out, 'iso.memc'))
print('FAILED: %s' % ', '.join(fails) if fails else 'all checks passed')
sys.exit(1 if fails else 0)
