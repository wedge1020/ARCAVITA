#!/usr/bin/env python3
"""The DEFEND and SURVIVE modes (src/defend.lua), played headless in v32sim with the gamepad, the keyboard and the mouse.

    python3 tools/defend_test.py [--rom FILE.v32] [--out DIR] [--only NAME] [--lang 0|1|2]

NAME: pad, site, arrows, pace, save, end, survive, kbd, mouse. What it checks: the choice of the mode, the colony that builds itself, what the player can and
cannot do (build, upgrade, sell, mines and beacons outside the dome), the waves (the countdown, calling one early, the
attackers of every site, the commander, the reward, the unlocks, the dome that grows), the core, the end (lost, secured), saving
and loading, and that BUILD is as it was afterwards. Screenshots go to the output folder. Exit status 0 when all pass."""
import os, re, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
rom = os.path.join(ROOT, 'bin', 'ARCAVITAOpt.v32')
out, only, lang = None, None, 0
args = sys.argv[1:]
while args:
    a = args.pop(0)
    if a == '--rom': rom = os.path.abspath(args.pop(0))
    elif a == '--out': out = args.pop(0)
    elif a == '--only': only = args.pop(0)
    elif a == '--lang': lang = int(args.pop(0))
    else: sys.exit(__doc__)
asmf = rom.replace('/bin/', '/obj/').replace('.v32', '.asm')
out = out or tempfile.mkdtemp(prefix='defend_'); os.makedirs(out, exist_ok=True)
ADDR = dict(re.findall(r'^%define\s+var_(\S+)\s+(0x[0-9A-Fa-f]+)\s*$', open(asmf).read(), re.M))
EMPTY, HAB, POWER, AIR, REPAIR, TURRET, PYLON, HUB, MISSILE, FLAK, TESLA, RAIL = 0, 2, 5, 6, 9, 11, 12, 13, 15, 16, 17, 18
fails = []


def check(name, cond, detail=''):
    print('  %-82s %s %s' % (name, 'ok' if cond else 'FAIL', detail if not cond else ''), flush=True)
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
        self.FALSE = self.g('tu_on')
        for _ in range(lang): self.tap('right')

    def cmd(self, line): self.p.stdin.write(line + '\n'); self.p.stdin.flush()
    def run(self, n): self.cmd('run %d' % n)
    def word(self, addr):
        self.cmd('x/d 0x%X' % addr)
        return int(self.p.stdout.readline().split(':')[1])
    def g(self, name): return s32(self.word(int(ADDR[name], 16)) & 0xFFFFFFFF)
    def on(self, name): return self.g(name) != self.FALSE
    def poke(self, name, v): self.cmd('set 0x%08X=0x%08X' % (int(ADDR[name], 16), v & 0xFFFFFFFF))
    def at_index(self, name, i):
        tab = self.word(int(ADDR[name], 16)) & 0x3FFFFF
        return self.word(tab + 2) + i - 1
    def arr(self, name, i): return s32(self.word(self.at_index(name, i)) & 0xFFFFFFFF)
    def poke_arr(self, name, i, v): self.cmd('set 0x%08X=0x%08X' % (self.at_index(name, i), v & 0xFFFFFFFF))
    def tile(self, x, y, name='m_type'): return self.arr(name, y * 48 + x + 1)
    def count(self, t): return self.arr('type_count', t + 1)
    def shot(self, name): self.cmd('screenshot %s' % os.path.join(out, '%s_%s.png' % (self.tag, name))); self.run(1)
    def btn(self, b): self.cmd('gamepad 0 %s' % b)
    def tap(self, b, n=3): self.btn(b); self.run(n); self.btn(b); self.run(4)
    def combo(self, held, b): self.btn(held); self.run(3); self.tap(b); self.btn(held); self.run(4)
    def wait(self, cond, frames, step=10):
        for _ in range(0, frames, step):
            if cond(): return True
            self.run(step)
        return cond()
    def go(self, x, y):
        """the cursor to tile (x, y), by the overhead view's d-pad: one tile at a time"""
        for b, d in (('right', x - self.g('cur_x')), ('left', self.g('cur_x') - x), ('down', y - self.g('cur_y')), ('up', self.g('cur_y') - y)):
            for _ in range(max(0, d)): self.tap(b, 2)
    def tool(self, t):
        for _ in range(20):
            if self.g('tool') == t: return
            self.tap('r')
    def quiet(self):
        """no attackers, and the next wave far away"""
        self.poke('wv_t', 2700)
    def start(self, site=1, mode=1):
        self.tap('a'); self.run(8)
        for _ in range(mode): self.tap('down')
        for _ in range(site - 1): self.tap('right')
        self.shot('site'); self.tap('a'); self.run(30)
    def close(self):
        try: self.cmd('quit'); self.p.wait(timeout=20)
        except Exception: self.p.kill()


def fresh_wave(s):
    """the wave that is being fought is over: nobody is left, nobody is to come"""
    for k in range(1, 25):
        if s.arr('e_on', k) != s.FALSE: s.poke_arr('e_on', k, s.FALSE)
    s.poke('enemy_n', 0); s.poke('wv_left', 0)


def pad():
    s = Sim('pad')
    s.tap('a'); s.run(8)
    check('the site screen starts on BUILD', s.g('mode_sel') == 0)
    s.shot('site_build'); s.tap('down'); check('DOWN chooses DEFEND', s.g('mode_sel') == 1)
    s.tap('down'); check('and again SURVIVE', s.g('mode_sel') == 2); s.tap('down'); check('and round to BUILD', s.g('mode_sel') == 0); s.tap('down'); s.shot('site_defend'); s.tap('a'); s.run(30)
    check('DEFEND has begun', s.g('gs') == 4 and s.g('mode') == 1 and s.on('md_ai') and s.on('md_waves'))
    check('wave 1 is on its way, not here', s.g('wv_n') == 1 and not s.on('wv_on') and s.g('wv_t') > 2000)
    check('the turret is in hand, the cursor inside the dome', s.g('tool') == 12)
    s.shot('start')
    s.wait(lambda: s.g('gv_left') == 0, 2400, 30)
    n = [s.count(t) for t in (HAB, POWER, AIR)]
    check('the colony has built itself', n[0] >= 25 and n[1] >= 3 and n[2] >= 4, n)
    check('and people live in it', s.g('pop') > 500 and s.g('power_ratio') == 100, s.g('pop'))
    s.shot('founded')
    c = s.g('credits'); s.run(200)
    check('the month brings a grant', s.g('credits') > c)
    # building
    s.combo('x', 'up'); s.quiet()
    check('the overhead view', s.g('view_mode') == 0)
    s.poke('credits', 50000); s.run(2)
    s.go(24, 26); s.tap('a')
    check('a turret at the rim', s.tile(24, 26) == TURRET)
    s.run(30); check('it needs no corridor', s.tile(24, 26, 'm_conn') == s.g('net_gen'))
    s.go(24, 20); t = s.tile(24, 20); s.tap('a'); check("the colony's tiles cannot be built over", s.tile(24, 20) == t and t not in (0, 14))
    s.tool(1); s.tap('a'); check('nor sold', s.tile(24, 20) == t)
    s.go(24, 26); c = s.g('credits'); s.shot('sell'); s.tap('a')
    check('the turret can be: for half its price', s.tile(24, 26) == EMPTY and 300 <= s.g('credits') - c < 400, s.g('credits') - c)
    # what is locked
    s.tap('x'); s.run(4); s.shot('menu'); check('X opens the defenses', s.g('menu') == 2 and s.g('tl_n') == 10)
    for _ in range(5): s.tap('down')
    s.tap('a'); check('the railgun is locked in wave 1', s.g('menu') == 2 and s.g('tool') == 1); s.shot('locked'); s.tap('b')
    # outside the dome
    s.tool(18); s.go(24, 28); c = s.g('credits'); s.tap('a')
    check('a mine outside the dome', s.arr('xt_c', 1) == 1 and s.g('credits') - c <= -60, s.g('credits') - c)
    s.tap('a'); check('one to a tile', s.arr('xt_c', 1) == 1)
    s.go(24, 26); s.tap('a'); check('no mine inside it', s.arr('xt_c', 1) == 1 and s.tile(24, 26) == EMPTY)
    s.go(26, 29); s.tool(19); s.tap('a'); check('a beacon', s.arr('xt_c', 2) == 1)
    s.shot('outside')
    s.tool(1); s.tap('a'); check('sold again', s.arr('xt_c', 2) == 0)
    # the wave
    s.combo('x', 'down'); check('back to the isometric view', s.g('view_mode') == 1)
    s.poke('wv_n', 2); s.poke('wv_t', 1500); c = s.g('credits'); s.combo('y', 'a')
    check('Y + A calls the wave, and pays', s.on('wv_on') and s.g('credits') - c >= 100, s.g('credits') - c)
    s.poke('wv_n', 1)
    s.combo('y', 'a'); check('it can only be called once', s.on('wv_on'))
    check('attackers arrive', s.wait(lambda: s.g('enemy_n') >= 3, 600))
    s.shot('wave')
    s.tap('start'); s.run(4); s.shot('options'); check('the options have no tax and no dome: 12 rows', s.g('menu') == 1)
    for _ in range(11): s.tap('down')
    check('12 rows', s.g('menu_sel') == 12); s.tap('down'); check('and around', s.g('menu_sel') == 1); s.tap('b')
    s.poke('df_core', 250); c = s.g('credits'); fresh_wave(s); s.run(4)
    check('a beaten wave: a reward and some of the core back', not s.on('wv_on') and s.g('credits') - c >= 390 and s.g('df_core') == 270, (s.g('credits') - c, s.g('df_core')))
    check('the next one is wave 2', s.g('wv_n') == 2 and s.g('wv_t') > 1300)
    check('it unlocks the flak tower', s.g('unlocked') & 8 == 8 and s.g('unlocked') & 4 == 0, s.g('unlocked'))
    s.poke('wv_n', 4); s.poke('wv_t', 1); s.run(4); r = s.g('dome_r'); s.run(40); fresh_wave(s); s.run(4)
    check('every fourth wave the dome grows', s.g('dome_r') == r + 1, (r, s.g('dome_r')))
    check('Tier 2, the missile and the coil by wave 5', s.g('unlocked') & 21 == 21, s.g('unlocked'))
    check('wave 5 has a commander', s.arr('wg_k', 1) == 12); s.run(60); s.shot('boss_next')
    s.poke('wv_t', 1); s.run(4); s.run(500); s.shot('boss')
    s.close()


def site():
    """every site: a wave with everything in it, and the mines and the beacon at work"""
    for b in (1, 2, 3, 4, 5):
        s = Sim('site%d' % b)
        s.start(b)
        check('site %d' % b, s.g('biome') == b and s.g('mode') == 1)
        s.wait(lambda: s.g('gv_left') == 0, 2400, 30)
        s.poke('wv_n', 10); s.poke('credits', 60000)
        s.poke('wv_t', 1); s.run(6); kinds = set()
        for g, k in enumerate((9, 10, 11, 12), 1): s.poke_arr('wg_k', g, k); s.poke_arr('wg_l', g, 3)
        s.poke('wg_c', 4); s.poke('wv_left', 12)
        a = s.g('wv_dn')
        for _ in range(60):
            s.run(20)
            for k in range(1, 25):
                if s.arr('e_on', k) != s.FALSE: kinds.add(s.arr('e_kind', k))
            if s.g('wv_left') == 0: break
        s.shot('wave')
        check('  swarm, brutes, spitters and a commander have come', {9, 10, 11, 12} <= kinds, kinds)
        sh = s.g('shield')
        s.run(900); s.shot('siege')
        check('  with no guns the shield goes down', s.g('shield') < s.g('shield_max'), (sh, s.g('shield')))
        s.run(700); check('  and the core suffers', s.g('df_core') < 300, s.g('df_core'))
        s.shot('core')
        s.close()


def arrows():
    """the arrows where a wave comes from: lit while somebody is still to come from that side, and never longer"""
    s = Sim('arrows'); s.start(5); s.wait(lambda: s.g('gv_left') == 0, 2400, 30); s.poke('credits', 0)
    due = lambda: [s.arr('wv_sl', k) for k in (1, 2, 3)]
    lit = lambda: [s.arr('wv_sa', k) for k in (1, 2, 3)]
    check('before wave 1: everybody has a side, and none is lit yet', due() == [s.g('wv_left'), 0, 0] and lit() == [0, 0, 0], (due(), lit()))
    s.shot('forecast'); s.poke('wv_t', 1); s.run(6)
    check('the wave begins: its side lights up', lit()[0] > 200 and lit()[1:] == [0, 0], lit()); s.run(30); s.shot('lit')
    check('the last one has come', s.wait(lambda: s.g('wv_left') == 0, 3000, 10)); n = s.g('enemy_n'); s.run(70)
    check('a second later nothing is lit, with the wave still going on', lit() == [0, 0, 0] and s.on('wv_on') and n > 0, (lit(), n)); s.shot('gone')
    s.poke('wv_n', 13); fresh_wave(s); s.run(4)
    check('wave 14 comes from three sides', s.g('wv_n') == 14 and s.g('wv_dn') == 3 and sum(due()) == s.g('wv_left') and min(due()) > 0, due()); s.shot('three')
    s.poke('wv_t', 1); s.run(100); s.poke('speed', 1); real = s.g('enemy_n'); s.poke('enemy_n', 22)
    left = s.g('wv_left'); s.run(260)
    check('a field that is full holds the others up: the arrows go out', s.g('wv_left') == left > 0 and lit() == [0, 0, 0], (left, s.g('wv_left'), lit()))
    s.poke('enemy_n', real); s.run(40); check('and come back with the next one', max(lit()) > 0, lit())
    s.close()


def pace():
    """30 pictures a second under load (src/pace.lua): the same speed, the same buttons"""
    s = Sim('pace'); s.start(2); s.wait(lambda: s.g('gv_left') == 0, 2400, 30); s.poke('wv_t', 2600)
    clock = lambda: s.g('wv_t')
    a = clock(); s.run(240); full = a - clock(); check('at 60 a frame is a step', full == 240 and not s.on('pf_half'), full)
    s.poke('PF_ENTER', -1); s.run(4); s.poke('PF_ENTER', 50); s.poke('PF_CALM', 100000); s.run(4); check('late frames bring 30', s.on('pf_half'))
    a = clock(); s.run(240); half = a - clock(); check('and the game goes on at the same speed', half == 240, half)
    x = s.g('cur_x') + s.g('cur_y')
    for _ in range(6): s.tap('left')
    check('every tap of the d-pad counts', x - s.g('cur_x') - s.g('cur_y') == 6, x - s.g('cur_x') - s.g('cur_y')); s.shot('half')
    s.tap('start'); s.run(3); check('a menu is at 60', s.g('menu') == 1 and not s.on('pf_half')); s.tap('b')
    s.poke('PF_ENTER', -1); s.run(4); s.poke('PF_ENTER', 50); s.poke('PF_CALM', 90); s.run(120); check('30 again, for a while', s.on('pf_half'))
    s.run(120); check('with room to spare it goes back to 60', not s.on('pf_half'))
    s.close()


def save():
    s = Sim('save')
    s.start(3); s.wait(lambda: s.g('gv_left') == 0, 2400, 30)
    s.combo('x', 'up'); s.poke('credits', 30000); s.go(24, 28); s.tool(18); s.tap('a'); s.go(22, 28); s.tool(19); s.tap('a')
    s.poke('wv_n', 7); s.poke('wv_t', 900); s.poke('df_core', 211); s.poke('df_kills', 77); s.run(2)
    s.tap('start')
    for _ in range(3): s.tap('down')
    s.tap('a'); s.run(4); s.tap('a'); s.run(6)
    keep = {k: s.g(k) for k in ('mode', 'biome', 'wv_n', 'wv_seed', 'df_core', 'df_kills', 'dome_r')}
    houses = s.count(HAB); s.run(30); s.shot('saved'); card = s.card; s.close()
    s = Sim('load', card)
    s.tap('down'); s.tap('a'); s.run(10); s.shot('slots'); s.tap('a'); s.run(30)
    now = {k: s.g(k) for k in keep}
    check('a loaded game is the same DEFEND', now == keep, (keep, now))
    check('with its mine and its beacon', s.arr('xt_c', 1) == 1 and s.arr('xt_c', 2) == 1)
    check('and its houses', s.count(HAB) == houses, (houses, s.count(HAB)))
    check('the governor goes on', s.on('md_ai') and s.g('gv_n') > 300 and s.g('gv_left') == 0)
    s.shot('loaded')
    s.tap('start')
    for _ in range(11): s.tap('down')
    s.tap('a'); s.run(10); check('quit to the title', s.g('gs') == 0)
    s.poke('title_sel', 1); s.tap('a'); s.run(8); s.poke('mode_sel', 0); s.tap('a'); s.run(30)
    check('BUILD afterwards is BUILD', s.g('mode') == 0 and not s.on('md_ai') and not s.on('md_waves') and s.g('tl_n') == 16 and s.g('credits') == 20000)
    check('at its own prices', s.arr('BUILD_COST', MISSILE + 1) == 1800 and s.arr('BUILD_COST', TESLA + 1) == 1500)
    check('with no mines about', s.arr('xt_c', 1) == 0)
    s.close()


def end():
    s = Sim('lost'); s.start(1); s.wait(lambda: s.g('gv_left') == 0, 2400, 30)
    s.poke('wv_n', 6); s.poke('wv_t', 1); s.poke('shield', 0); s.run(4); s.poke('df_core', 1)
    check('the core fails: the game is lost', s.wait(lambda: s.g('gs') == 5 or (s.poke('shield', 0) or False), 3000, 20), s.g('gs')); s.run(10); s.shot('lost')
    s.tap('a'); s.run(10); check('A: the title', s.g('gs') == 0)
    s.poke('title_sel', 1); s.tap('a'); s.run(10); s.shot('site_after'); s.close()
    # a lava bomb that misses its place by some pixels still comes down (it flew on for ever once, and the wave never ended)
    s = Sim('fall'); s.start(3, 0)
    for k in range(3):
        s.tap('start')
        for _ in range(4): s.tap('down')
        s.tap('a'); s.tap('a'); check('eruption %d ends' % (k + 1), s.wait(lambda: not s.on('event_active'), 2000, 40) and s.g('enemy_n') == 0, s.g('enemy_n'))
    s.close()
    s = Sim('won'); s.start(2); s.wait(lambda: s.g('gv_left') == 0, 2400, 30)
    s.poke('wv_n', 20); s.poke('wv_t', 1); s.run(30); fresh_wave(s); s.run(6)
    check('twenty waves: the site is secured', s.g('gs') == 6, s.g('gs')); s.tap('a'); check('a press in the first moment is not taken (it was meant for a tile)', s.g('gs') == 6); s.run(50); s.shot('won')
    s.tap('a'); s.run(10); check('A: it goes on with wave 21', s.g('gs') == 4 and s.g('wv_n') == 21)
    s.poke('wv_t', 1); s.run(30); fresh_wave(s); s.run(6); check('once only', s.g('gs') == 4 and s.g('wv_n') == 22)
    check('the best wave is kept', s.arr('df_best', 2) == 21); s.run(10); card = s.card; s.close()
    s = Sim('won2', card); check('also on the card', s.arr('df_best', 2) == 21); s.tap('a'); s.run(6); s.tap('right'); s.tap('down'); s.run(4); s.shot('best'); s.close()

    # the same screen with the keyboard and the mouse: it names their buttons, and they work (it comes once a colony: four colonies)
    for tag, what, cmd, dev, ok in (('won_enter', 'Enter: it goes on', 'kbd key enter', 1, (4, 21)), ('won_back', 'Backspace: the title', 'kbd key backspace', 1, (0, 21)),
                                    ('won_click', 'a click: it goes on', 'mouse click left', 2, (4, 21)), ('won_right', 'a right click: the title', 'mouse click right', 2, (0, 21))):
        s = Sim(tag, devices='--v32kbd=2 --v32mouse=3'); s.start(1); s.wait(lambda: s.g('gv_left') == 0, 2400, 30)
        s.poke('wv_n', 20); s.poke('wv_t', 1); s.run(30); fresh_wave(s); s.run(60)
        s.cmd('kbd key right' if dev == 1 else 'mouse move 20 20'); s.run(8); s.shot('keys')
        check('secured, and this device was used last', s.g('gs') == 6 and s.g('dev_last') == dev, '%d %d' % (s.g('gs'), s.g('dev_last')))
        s.cmd(cmd); s.run(12); check(what, (s.g('gs'), s.g('wv_n')) == ok, (s.g('gs'), s.g('wv_n'))); s.close()


def survive():
    s = Sim('survive'); s.start(3, 2)
    check('SURVIVE: waves, and the colony is the player\'s', s.g('mode') == 2 and s.on('md_waves') and not s.on('md_ai') and s.g('tl_n') == 19)
    check('three minutes to the first wave', 10600 < s.g('wv_t') <= 10800, s.g('wv_t')); check('nothing is built', s.count(HAB) == 0)
    s.poke('credits', 60000); s.combo('x', 'up'); s.go(24, 20); s.tool(2); s.btn('a'); s.run(4)
    for _ in range(6): s.tap('down', 2)
    s.btn('a'); s.run(4); s.shot('start')
    # the railgun: 2,000 colonists and a missile battery
    s.poke('pop_peak', 2500); s.poke('unlocked', 63 - 32); s.run(200); check('2,500 colonists do not bring the railgun', s.g('unlocked') & 32 == 0)
    s.go(25, 24); s.tool(14); s.tap('a'); check('a missile battery', s.tile(25, 24) == MISSILE)
    check('... does', s.wait(lambda: s.g('unlocked') & 32, 600, 20)); s.go(23, 24); s.tool(17); s.tap('a'); check('a railgun', s.tile(23, 24) == RAIL)
    s.go(27, 24); s.tool(12); s.tap('a'); s.run(60)
    check('a gun needs no street', s.tile(27, 24) == TURRET and s.tile(27, 24, 'm_conn') == s.g('net_gen'))
    s.go(27, 22); s.tool(8); s.tap('a'); s.run(60); check('a clinic does', s.tile(27, 22) == 7 and s.tile(27, 22, 'm_conn') != s.g('net_gen'))
    check('guns cost no upkeep, a clinic does', s.arr('UPKEEP', TURRET + 1) == 0 and s.arr('UPKEEP', 8) == 12)
    # outside the dome
    r = s.g('dome_r'); s.go(24, 18 + r + 2); s.tool(18); c = s.g('credits'); s.tap('a'); check('a mine outside', s.arr('xt_c', 1) == 1 and c - s.g('credits') >= 100)
    s.tool(1); s.tap('a'); check('the bulldozer takes it back', s.arr('xt_c', 1) == 0); s.go(27, 24); s.tap('a'); check('and clears a gun inside for its 5 cr', s.tile(27, 24) == EMPTY)
    # the most guns
    n = s.g('tur_n'); s.poke('tur_n', 60); s.tool(12); s.tap('a'); check('no 61st gun', s.tile(27, 24) == EMPTY); s.poke('tur_n', n)
    # saved before the first wave, with more time left than DEFEND ever has
    s.run(30); t = s.g('wv_t'); s.tap('start')
    for _ in range(6): s.tap('down')
    s.tap('a'); s.tap('a'); s.run(20); card = s.card
    s.poke('wv_n', 4); s.poke('wv_t', 1); s.run(30); fresh_wave(s); s.run(6)
    check('wave 4 is beaten, the next one has a longer pause than in DEFEND', s.g('wv_n') == 5 and 3600 < s.g('wv_t') <= 4200, s.g('wv_t'))
    check('the best wave is SURVIVE\'s own', s.arr('sv_best', 3) == 4 and s.arr('df_best', 3) == 0)
    # broke
    s.quiet(); s.poke('tax', 0); s.poke('credits', 5); n = 0
    s.run(1500); check('broke, and it goes on: nothing is owed', s.g('gs') == 4 and 0 <= s.g('credits') <= 400, s.g('credits'))
    # the disasters of the options menu, on call
    for k in range(2, 6):
        s.quiet(); s.poke('credits', 5000); c = s.g('def_kills'); s.tap('start')
        for _ in range(5): s.tap('down')
        s.tap('a'); check('the disasters menu', s.g('menu') == 3, s.g('menu'))
        if k == 2: s.shot('disasters')
        for _ in range(k - 2): s.tap('down')
        s.tap('a'); s.run(5); check('disaster %d of the Ember Moon comes' % (k - 1), s.g('menu') == 0 and s.g('event_kind') > 0); s.run(60); s.shot('dis%d' % (k - 1))
        check('... and ends', s.wait(lambda: s.quiet() or not s.on('event_active'), 6000, 60)); check('the wave is still to come', not s.on('wv_on'))
    s.close()
    s = Sim('survive2', card); check('the best wave is on the card', s.arr('sv_best', 3) == 4 and s.arr('df_best', 3) == 0)
    s.tap('down'); s.tap('a'); s.run(10); s.shot('slots'); s.tap('a'); s.run(20)
    check('the saved game is SURVIVE, with its time', s.g('mode') == 2 and t - 60 <= s.g('wv_t') <= t, (t, s.g('wv_t'))); check('and its railgun', s.tile(23, 24) == RAIL); s.close()


def kbd():
    s = Sim('kbd', None, '--v32kbd=2')
    def key(k): s.cmd('kbd key %s' % k); s.run(8)
    def typ(k): s.cmd('kbd type %s' % k); s.run(8)
    key('enter'); s.run(8); key('down'); check('the down key chooses DEFEND', s.g('mode_sel') == 1); key('enter'); s.run(60)
    check('Enter starts it', s.g('mode') == 1 and s.g('gs') == 4)
    typ('9'); check('9 is the ninth tool: the mine', s.g('tool') == 18, s.g('tool'))
    typ('2'); check('2 the turret', s.g('tool') == 12, s.g('tool'))
    s.shot('hint'); typ('x'); s.shot('menu'); key('backspace')
    typ('n'); check('N calls the wave', s.on('wv_on')); s.close()


def mouse():
    s = Sim('mouse', None, '--v32mouse=3')
    def at(x, y):
        for _ in range(8):
            dx, dy = round((x - s.g('mo_x')) / 3), round((y - s.g('mo_y')) / 3)
            if dx == 0 and dy == 0: return
            s.cmd('mouse move %d %d' % (dx, dy)); s.run(max(abs(dx), abs(dy)) // 5 + 3)
    def click(): s.cmd('mouse click left'); s.run(6)
    s.cmd('mouse move 1 1'); s.run(4)
    at(320, 192); click(); s.run(10); check('a click: the sites', s.g('gs') == 1)
    at(320, 86); click(); check('a click on DEFEND', s.g('mode_sel') == 1 and s.g('gs') == 1, (s.g('mode_sel'), s.g('gs')))
    s.shot('site'); at(320, 200); click(); s.run(60); check('a click starts it', s.g('mode') == 1 and s.g('gs') == 4)
    at(4 + 20 * 8 + 8, 332); s.shot('strip'); click(); check('the strip: the mine', s.g('tool') == 18, s.g('tool'))
    at(320, 34); s.shot('banner'); click(); check('a click on the banner calls the wave', s.on('wv_on')); s.close()


for f in (pad, site, arrows, pace, save, end, survive, kbd, mouse):
    if only in (None, f.__name__):
        print(f.__name__); f()
print('defend_test: %d failed; screenshots in %s' % (len(fails), out))
sys.exit(1 if fails else 0)
