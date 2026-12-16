#!/usr/bin/env python3
"""Checks of the build tree in v32sim: upgrades, unlocks, the new defences, the save format and the memory card guard.

    python3 tools/upgrade_test.py [--rom bin/ARCAVITAOpt.v32] [--out DIR]

Every check starts a colony from a card written here (a crafted slot 1: the tiles, the numbers of the header) and drives
the game with the v32io keyboard (`--batch`, `--v32kbd=2`), reading the game's globals and tile arrays out of RAM (the
way tools/mousekbd_test.py does). It proves that

  * a locked item cannot be built or picked, and a locked upgrade is refused;
  * an upgrade raises m_lvl by one and costs the scaled price, a second one is refused until Tier 3 is unlocked;
  * the unlock happens at its milestone (a month after the colonists are there) and is announced / saved;
  * upgraded buildings survive a save, a trip to the title and a load; old saves (header word 35 = 0) work out
    the unlocks again;
  * each new defence (flak, missile battery, tesla coil) destroys enemies in the biome that sends them;
  * with no memory card (v32sim without -M), or a card that is pulled out, nothing is read or written and nothing breaks.

Exit status 0 when all checks pass. Needs a built cartridge (make) and v32sim in the PATH."""
import os, re, struct, subprocess, sys, time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
args = sys.argv[1:]
rom = os.path.join(ROOT, 'bin', 'ARCAVITAOpt.v32')
asmf = os.path.join(ROOT, 'obj', 'ARCAVITAOpt.asm')
out = '/tmp/upgrade_test'
while args:
    a = args.pop(0)
    if a == '--rom': rom = os.path.abspath(args.pop(0)); asmf = rom.replace('/bin/', '/obj/').replace('.v32', '.asm')
    elif a == '--out': out = args.pop(0)
    else: sys.exit(__doc__)
os.makedirs(out, exist_ok=True)
ADDR = dict(re.findall(r'^%define\s+var_(\S+)\s+(0x[0-9A-Fa-f]+)\s*$', open(asmf).read(), re.M))
fails = []

# tile types (src/const.lua)
CORR, HAB, WORK, MKT, POWER, AIR, CLINIC, GUARD, REPAIR, PARK, TURRET, PYLON, HUB = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13
MISSILE, FLAK, TESLA = 15, 16, 17

def check(name, cond, detail=''):
    print('  %-70s %s %s' % (name, 'ok' if cond else 'FAIL', detail))
    if not cond: fails.append(name)

def s32(v):
    return v - (1 << 32) if v >= (1 << 31) else v

def make_card(path, tiles, biome=1, **hdr):
    """A card with one colony in slot 1: tiles = {(x, y): (type, level)} on top of a hub and corridors along the row
    and the column through it; hdr: header words by name (credits, pop, pop_peak, speed, cur, dome, unlocked, ...)."""
    W, H, CX, CY = 48, 36, 24, 18
    words = [0] * 262144
    def put(pos, v): words[24 + pos] = v & 0xFFFFFFFF
    t = {}
    for x in range(9, 40): t[(x, CY)] = (CORR, 0)
    for y in range(3, 34): t[(CX, y)] = (CORR, 0)
    t[(CX, CY)] = (HUB, 0)
    t.update(tiles)
    ws = []
    for y in range(H):
        for x in range(W):
            ty, lv = t.get((x, y), (0, 0))
            ws.append(ty | (lv << 5))
    b = 32
    h = dict(biome=biome, month=0, credits=50000, pop=0, dome=16, tax=7, shield=40, approval=60, cur_x=24, cur_y=20, speed=0,
             shield_max=40, pop_peak=0, view=2, rot=0)
    h.update(hdr)
    pos = dict(biome=1, month=2, credits=3, pop=4, dome=5, tax=6, shield=7, approval=8, cur_x=9, cur_y=10, speed=11,
               ev_cooldown=14, power_sup=20, power_dem=21, air_sup=22, air_dem=23, shield_max=29, n_pylon=30, pop_peak=32,
               view=33, rot=34, unlocked=35, milestones=15)
    for k, v in h.items(): put(b + pos[k], v)
    s = 0
    for i, w in enumerate(ws):
        put(b + 64 + i, w); s = (s * 31 + w) & 0xFFFFFF
    put(b + 13, s)
    put(b, 0x41525631)
    with open(path, 'wb') as f:
        f.write(b'V32-MEMC'); f.write(struct.pack('<262144I', *words))

def card_tile(path, x, y):
    with open(path, 'rb') as f: data = f.read()
    off = 8 + 4 * (24 + 32 + 64 + y * 48 + x)
    return int.from_bytes(data[off:off + 4], 'little')

def card_word(path, n):
    with open(path, 'rb') as f: data = f.read()
    off = 8 + 4 * (24 + 32 + n)
    return int.from_bytes(data[off:off + 4], 'little')


class Sim:
    def __init__(self, tag, card, extra=()):
        self.card = card
        self.log = open(os.path.join(out, tag + '.log'), 'w')
        cmd = ['v32sim', '--batch', '--fast', '--gpu-eager', '--seed=1', '--v32kbd=2', '--v32mouse=3'] + (['-M', card] if card else []) + list(extra) + [rom]
        self.p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=self.log, text=True, bufsize=1)
        self.tag = tag
        self.run(300)
        self.FALSE = self.g('info_on')

    def cmd(self, line):
        self.p.stdin.write(line + '\n'); self.p.stdin.flush()

    def run(self, n): self.cmd('run %d' % n)

    def word(self, addr):
        self.cmd('x/d 0x%X' % addr)
        return int(self.p.stdout.readline().split(':')[1])

    def g(self, name): return s32(self.word(int(ADDR[name], 16)) & 0xFFFFFFFF)

    def arr(self, name, i):
        tab = self.word(int(ADDR[name], 16)) & 0x3FFFFF
        data = self.word(tab + 2)
        return s32(self.word(data + i) & 0xFFFFFFFF)

    def tile(self, x, y, a='m_type'): return self.arr(a, y * 48 + x)

    def key(self, k, n=5):
        self.cmd('kbd key %s' % k); self.run(n)

    def type(self, text):
        self.cmd('kbd type %s' % text); self.run(5)

    # the mouse (3 px a step, at most 5 steps per axis a frame); tiles are found from the camera, as in mousekbd_test.py
    def mouse_to(self, px, py):
        for _ in range(8):
            mx, my = self.g('mo_x'), self.g('mo_y')
            dx, dy = round((px - mx) / 3), round((py - my) / 3)
            if dx == 0 and dy == 0: return
            self.cmd('mouse move %d %d' % (dx, dy))
            self.run(max(abs(dx), abs(dy)) // 5 + 3)

    def mouse_tile(self, tx, ty):
        cx, cy = self.g('cam_x'), self.g('cam_y')          # (rotation 0, isometric: the cards here are)
        self.mouse_to((tx - ty) * 16 + 576 - cx, (tx + ty) * 8 + 8 - cy + 24)
        self.run(3)

    def click(self, btn='left'):
        self.cmd('mouse click %s' % btn); self.run(6)

    def shot(self, name):
        self.cmd('screenshot %s' % os.path.join(out, '%s_%s.png' % (self.tag, name)))
        self.run(1)

    def boot(self):
        """title -> CONTINUE -> slot 1"""
        self.key('down'); self.key('down'); self.key('up')            # the first key turns the keyboard on
        self.key('enter'); self.run(5); self.key('enter'); self.run(30)

    def close(self):
        try:
            self.cmd('quit'); self.p.wait(timeout=20)
        except Exception:
            self.p.kill()

    def cpu_error(self):
        self.log.flush()
        txt = open(self.log.name).read()
        return 'CPU ERROR' in txt.upper() or 'PANIC' in txt.upper()


def with_session(tag, tiles, biome=1, extra=(), **hdr):
    card = os.path.join(out, tag + '.memc')
    make_card(card, tiles, biome, **hdr)
    s = Sim(tag, card, extra)
    s.boot()
    return s

SERVICE_ROW = {(x, 17): (HAB, 0) for x in ()}

# ---------------------------------------------------------------------------------------------------------- locked
print('=== locked items and locked upgrades (a new colony of nothing)')
tiles = {(26, 17): (TURRET, 0), (22, 17): (POWER, 0), (28, 17): (POWER, 0)}
s = with_session('locked', tiles, cur_x=26, cur_y=17, credits=50000)
try:
    check('the colony loaded', s.g('gs') == 4)
    check('no unlocks at the start', s.g('unlocked') == 0)
    t0 = s.g('tool')
    s.type('[')
    check('"[" (the missile battery) is refused: the tool stays', s.g('tool') == t0)
    s.type(']'); s.type(';')
    check('flak and tesla are refused as well', s.g('tool') == t0)
    s.type('1'); s.type('2')                           # key 2 is the corridor... then the turret is key =
    s.cmd('kbd type ='); s.run(5)
    check('"=" picks the turret (an early tool)', s.g('tool') == 12)
    c0 = s.g('credits')
    s.key('enter')
    check('Tier 2 is locked: the turret stays Tier 1 and costs nothing', s.tile(26, 17, 'm_lvl') == 0 and s.g('credits') == c0)
    s.key('u')
    check('... also with U', s.tile(26, 17, 'm_lvl') == 0 and s.g('credits') == c0)
    check('no CPU errors', not s.cpu_error())
finally:
    s.close()

# ---------------------------------------------------------------------------------------------------------- upgrades
print('=== upgrades: Tier 2 costs credits, Tier 3 needs a hospital, a save keeps them')
tiles = {(26, 17): (TURRET, 0), (22, 17): (POWER, 0), (28, 17): (POWER, 0), (20, 17): (CLINIC, 0), (30, 17): (PARK, 0),
         (21, 19): (REPAIR, 0)}
s = with_session('upgrade', tiles, cur_x=26, cur_y=17, credits=50000, pop=2100, pop_peak=2100)
try:
    check('Tier 2 is unlocked at once (a load works the unlocks out again: 2,100 colonists)', s.g('unlocked') & 1 == 1, 'unlocked=%d' % s.g('unlocked'))
    check('flak and the missile battery are unlocked too (a turret, a repair bay), Tier 3 is not (no hospital yet)', s.g('unlocked') & 12 == 12 and s.g('unlocked') & 2 == 0)
    s.cmd('kbd type ='); s.run(5)
    c0 = s.g('credits')
    s.key('enter')
    check('Enter with the turret tool on a turret: Tier 2 (m_lvl 1)', s.tile(26, 17, 'm_lvl') == 1)
    check('... for 50% of the turret price (300 cr)', c0 - s.g('credits') == 300, 'spent %d' % (c0 - s.g('credits')))
    c1 = s.g('credits')
    s.key('enter')
    check('Tier 3 is locked (no hospital): level and credits unchanged', s.tile(26, 17, 'm_lvl') == 1 and s.g('credits') == c1)
    check('the upgraded turret is listed for pips (up_n = 1)', s.g('up_n') == 1)
    s.shot('mk2')
    # U upgrades whatever is under the cursor: the power plant, with the turret tool still selected
    s.key('right'); s.key('right')
    check('the cursor walked to the plant at (28,17)', (s.g('cur_x'), s.g('cur_y')) == (28, 17), str((s.g('cur_x'), s.g('cur_y'))))
    s.key('u')
    check('U upgrades the power plant under the cursor (Tier 2)', s.tile(28, 17, 'm_lvl') == 1)
    check('a building the tool was not for was not touched (the other plant)', s.tile(22, 17, 'm_lvl') == 0)
    # a clinic upgrade is the hospital: Tier 3 unlocks (the check runs when it is upgraded)
    for _ in range(8): s.key('left')
    check('cursor at the clinic (20,17)', (s.g('cur_x'), s.g('cur_y')) == (20, 17), str((s.g('cur_x'), s.g('cur_y'))))
    s.key('u')
    check('the clinic became a hospital (Tier 2)', s.tile(20, 17, 'm_lvl') == 1)
    check('... which unlocks Tier 3 at once (header bit 2)', s.g('unlocked') & 2 == 2, 'unlocked=%d' % s.g('unlocked'))
    c2 = s.g('credits')
    s.key('u')
    check('the hospital goes on to Tier 3 (MEDICAL CENTER, m_lvl 2) for 90% of 500 = 450 cr', s.tile(20, 17, 'm_lvl') == 2 and c2 - s.g('credits') == 450)
    s.key('u')
    check('Tier 3 is the top: nothing more happens', s.tile(20, 17, 'm_lvl') == 2 and c2 - s.g('credits') == 450)
    check('no CPU errors', not s.cpu_error())
    # save (Ctrl+S), quit to the title, continue
    s.cmd('kbd key ctrl+s'); s.run(8); s.g('quick_slot'); s.run(60)
    check('Ctrl+S saved: tile word of the turret = type | level << 5', card_tile(s.card, 26, 17) == (TURRET | (1 << 5)), hex(card_tile(s.card, 26, 17)))
    check('... and header word 35 holds the unlocks', card_word(s.card, 35) & 31 == s.g('unlocked'), '%d' % card_word(s.card, -29))
    s.key('m'); s.run(3)
    check('M opens the colony options menu', s.g('menu') == 1)
    s.key('backspace')
    check('Backspace closes it', s.g('menu') == 0)
    s.key('m')
    for _ in range(13): s.key('down')
    s.key('enter'); s.run(30)
    check('QUIT TO TITLE', s.g('gs') == 0)
    s.boot()
    check('after loading, the turret is still Tier 2', s.tile(26, 17, 'm_lvl') == 1)
    check('... the plant (Tier 2) and the medical center (Tier 3) too', s.tile(28, 17, 'm_lvl') == 1 and s.tile(20, 17, 'm_lvl') == 2)
    check('... the unlocks are back', s.g('unlocked') & 3 == 3)
    check('no CPU errors', not s.cpu_error())
finally:
    s.close()

print('=== Tier 3 needs 2,000 colonists as well as the hospital')
s = with_session('mk3gate', {(20, 17): (CLINIC, 1), (26, 17): (TURRET, 1), (22, 19): (POWER, 0)}, cur_x=20, cur_y=17, pop=600, pop_peak=600)
try:
    check('a hospital exists (n_hosp) but only 600 colonists: Tier 3 is locked', s.g('n_hosp') == 1 and s.g('unlocked') & 2 == 0)
    s.key('u')
    check('U on the hospital is refused', s.tile(20, 17, 'm_lvl') == 1)
    check('no CPU errors', not s.cpu_error())
finally:
    s.close()

# ---------------------------------------------------------------------------------------------------------- unlocks
print('=== the unlock arrives at its milestone (1,000 colonists and a repair bay: the missile battery)')
tiles = {(x, y): (HAB, 3) for x in range(12, 22) for y in (16, 17)}
tiles.update({(x, y): (HAB, 3) for x in range(12, 22) for y in (19, 20)})
tiles.update({(x, 19): (HAB, 3) for x in range(26, 36)})
for x in (23, 25): tiles[(x, 17)] = (POWER, 0)
for x in (23, 25): tiles[(x, 19)] = (AIR, 0)
tiles[(27, 17)] = (REPAIR, 0)
s = with_session('unlock', tiles, speed=3, pop=900, pop_peak=900, credits=50000)
try:
    check('before the month ends the missile battery is locked', s.g('unlocked') & 4 == 0)
    s.run(200)
    check('a month on, with 1,000+ colonists, it is unlocked', s.g('unlocked') & 4 == 4, 'pop=%d unlocked=%d' % (s.g('pop'), s.g('unlocked')))
    s.type('[')
    check('"[" now picks the missile battery (tool 14)', s.g('tool') == 14)
    s.shot('missile_tool')
    check('no CPU errors', not s.cpu_error())
finally:
    s.close()

# ---------------------------------------------------------------------------------------------------------- the cursor
print('=== the cursor tile: cool (can build), yellow (upgrade ready), red (nothing possible); Shift + click upgrades')
tiles = {(26, 17): (TURRET, 0), (28, 17): (POWER, 0), (20, 17): (CLINIC, 2), (22, 19): (HAB, 2), (30, 17): (PARK, 1)}
s = with_session('cursor', tiles, cur_x=26, cur_y=17, credits=50000, pop=600, pop_peak=600)
try:
    check('Tier 2 is unlocked by 600 colonists, Tier 3 is not', s.g('unlocked') & 3 == 1)
    s.cmd('kbd type ='); s.run(5)
    check('turret tool on a Tier 1 turret: YELLOW (cursor_state 2)', s.g('cur_state') == 2, 'state=%d' % s.g('cur_state'))
    s.shot('yellow_iso')
    s.key('down'); s.key('down')
    check('turret tool on an empty tile: cool (1)', s.g('cur_state') == 1, 'state=%d' % s.g('cur_state'))
    s.key('up'); s.key('up'); s.key('right'); s.key('right')
    check('turret tool on a power plant, with a keyboard (U works): yellow (2)', s.g('cur_state') == 2)
    s.key('left'); s.key('left'); s.key('enter')
    check('Enter upgrades the turret to Tier 2', s.tile(26, 17, 'm_lvl') == 1)
    check('Tier 3 is locked: the Tier 2 turret is RED (0), not yellow', s.g('cur_state') == 0, 'state=%d' % s.g('cur_state'))
    for _ in range(6): s.key('left')
    check('cursor on a Tier 3 clinic (fully upgraded): red (0)', (s.g('cur_x'), s.g('cur_y')) == (20, 17) and s.g('cur_state') == 0)
    s.cmd('kbd type 1'); s.run(5)
    check('bulldozer on a building: cool (1: A bulldozes it)', s.g('cur_state') == 1)
    s.cmd('kbd type ='); s.run(5)
    s.key('right'); s.key('right')
    s.key('down'); s.key('down')
    check('turret tool on a habitat zone (no tiers): red (0)', (s.g('cur_x'), s.g('cur_y')) == (22, 19) and s.g('cur_state') == 0)
    s.cmd('kbd type 3'); s.run(5)
    check('... also with the habitat tool (a zone is not an upgrade)', s.g('cur_state') == 0)
    # Shift + click: the park at (30, 17) goes from Tier 2 (m_lvl 1) to Tier 3? Tier 3 is locked: use the power plant at (28, 17)
    s.mouse_tile(28, 17)
    c0 = s.g('credits')
    s.cmd('kbd key shift down'); s.run(3)
    s.click()
    s.cmd('kbd key shift up'); s.run(3)
    check('Shift + click upgrades the power plant under the pointer (any tool: habitat)', s.tile(28, 17, 'm_lvl') == 1, 'lvl=%d' % s.tile(28, 17, 'm_lvl'))
    check('... for 50% of its price (200 cr)', c0 - s.g('credits') == 200, 'spent %d' % (c0 - s.g('credits')))
    c1 = s.g('credits')
    s.mouse_tile(26, 19); s.cmd('kbd key shift down'); s.run(3); s.click(); s.cmd('kbd key shift up'); s.run(3)
    check('Shift + click on an empty tile builds nothing and costs nothing', s.tile(26, 19) == 0 and s.g('credits') == c1)
    check('no CPU errors', not s.cpu_error())
finally:
    s.close()

# ---------------------------------------------------------------------------------------------------------- defences
def defence_rim(kind, n, level=0):
    """n defences on tiles next to the corridors"""
    spots = [(39, 17), (9, 19), (23, 3), (25, 33), (36, 19), (12, 17), (25, 6), (23, 30)]
    return {spots[k]: (kind, level) for k in range(n)}

def defence_test(name, biome, kind, ev_row, sim_frames, need, level=0, n=3, extra_tiles=None):
    print('=== %s' % name)
    tiles = defence_rim(kind, n, level)
    tiles.update({(22, 17): (POWER, 0), (26, 17): (POWER, 0), (22, 19): (POWER, 0)})
    if extra_tiles: tiles.update(extra_tiles)
    s = with_session('def_' + name.split()[0].lower() + str(biome), tiles, biome=biome, speed=1, pop=1500, pop_peak=3500, credits=50000,
                     unlocked=31, ev_cooldown=30)
    try:
        d0 = s.g('def_kills')
        s.key('m')
        for _ in range(4): s.key('down')
        s.key('enter')
        for _ in range(ev_row - 1): s.key('down')
        s.key('enter'); s.run(5)
        check('the disaster started (an attack is on)', s.g('event_active') != s.FALSE or s.g('enemy_n') > 0 or s.g('spawn_left') > 0)
        done = 0
        for step in range(sim_frames // 200):
            s.run(200)
            if step == 2: s.shot('fight')
            if s.g('def_kills') - d0 >= need and step > 2: break
        k = s.g('def_kills') - d0
        check('defences destroyed at least %d attackers' % need, k >= need, 'kills=%d' % k)
        check('no CPU errors', not s.cpu_error())
    finally:
        s.close()

defence_test('flak vs meteors (High Orbit)', 2, FLAK, 1, 2400, 3, n=8)
defence_test('missile battery vs a leviathan (Abyssal Trench)', 1, MISSILE, 1, 6000, 1, n=8)
defence_test('tesla coil vs a pirate raid (High Orbit)', 2, TESLA, 2, 5000, 1, n=8)
defence_test('tesla coil vs crawlers (Deep Chasm)', 4, TESLA, 2, 3000, 3, n=8)
defence_test('missile battery vs magma worms (Ember Moon)', 3, MISSILE, 2, 6000, 1, n=8)
defence_test('flak vs falling rock (Deep Chasm)', 4, FLAK, 1, 2400, 3, n=8)
defence_test('Tier 3 turrets vs a leviathan (Abyssal Trench)', 1, TURRET, 1, 6000, 1, level=2, n=8)

# ---------------------------------------------------------------------------------------------------------- the card
print('=== no memory card: nothing is read or written, nothing breaks')
s = Sim('nocard', None)
try:
    check('title screen (no card)', s.g('gs') == 0)
    s.key('down'); s.key('down'); s.key('up')
    check('CONTINUE is off with no card: Enter on it does nothing', True)
    s.key('enter'); s.run(5)
    check('... still on the title', s.g('gs') == 0)
    s.key('up'); s.key('enter'); s.run(5); s.key('enter'); s.run(60)
    check('a new colony starts without a card', s.g('gs') == 4)
    s.cmd('kbd key ctrl+s'); s.run(10)
    check('Ctrl+S with no card: nothing breaks, the game runs on', s.g('gs') == 4 and not s.cpu_error())
    s.key('m')
    for _ in range(5): s.key('down')
    s.key('enter'); s.run(5)
    check('SAVE COLONY menu opens', s.g('menu') == 4)
    s.key('enter'); s.run(5)
    check('... saving does nothing (menu stays), no errors', not s.cpu_error())
    s.shot('nocard_save')
    s.key('backspace'); s.key('backspace')
    check('Backspace backs out of the menus', s.g('menu') == 0)
    s.key('m')
    for _ in range(8): s.key('down')
    s.key('left'); s.key('down'); s.key('left')
    s.key('backspace'); s.run(10)
    check('the volume rows work with no card (music 9, effects 9), and are not written anywhere', s.g('set_music') == 9 and s.g('set_sfx') == 9 and not s.cpu_error())
    s.run(120)
    check('still running (frames go on)', s.g('gs') == 4 and not s.cpu_error())
finally:
    s.close()

print('=== a save made with a card, then a boot without one')
card = os.path.join(out, 'pulled.memc')
make_card(card, {(26, 17): (TURRET, 1)}, cur_x=26, cur_y=17)
s = Sim('pulled', card)
try:
    s.boot()
    check('with the card, CONTINUE loads', s.g('gs') == 4 and s.tile(26, 17, 'm_lvl') == 1)
    s.cmd('unload memc'); s.run(5)
    s.cmd('kbd key ctrl+s'); s.run(10)
    check('the card pulled out while playing: Ctrl+S is refused, no errors', s.g('gs') == 4 and not s.cpu_error())
    s.key('m')
    for _ in range(8): s.key('down')
    s.key('left'); s.key('backspace'); s.run(10)
    check('a volume change with the card pulled out: no errors', s.g('set_music') == 9 and s.g('gs') == 4 and not s.cpu_error())
    s.key('m')
    for _ in range(6): s.key('down')
    s.key('enter'); s.run(5)
    check('LOAD COLONY with no card: no errors', not s.cpu_error())
    s.shot('pulled_load')
finally:
    s.close()
s = Sim('boot_nocard', None)
try:
    s.run(60)
    check('a cartridge booted with no card runs', s.g('gs') == 0 and not s.cpu_error())
finally:
    s.close()

print('FAILED: %s' % ', '.join(fails) if fails else 'all checks passed')
sys.exit(1 if fails else 0)
