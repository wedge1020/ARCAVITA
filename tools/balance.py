#!/usr/bin/env python3
"""Bots play the DEFEND mode (or SURVIVE), to see what a change of its numbers (src/defend.lua) does.

    python3 tools/balance.py [--survive] [--bot careful|careless|builder|both] [--site 1..5|all] [--seeds 1,2,3] [--frames N] [--waves] [--jobs N]
    python3 tools/balance.py --late WAVE FILE.v32 [--site N] [--bot careful] [--opt O1|O3] [--rich] [--keep DIR]

The careful bot guards the sides the next wave comes from, buys every kind of gun and upgrades; the careless one puts turrets
anywhere and never upgrades (tools/balance_bot.lua). A line a game: the wave it was lost in, or how far it got, and the
core's lowest in each wave (percent). --survive: SURVIVE, where the bots run a town as well, and where
there is a third, the builder, who plays it as if it were BUILD. --pace N: frames between two things they do there
(default 60; a person is slower). --set NAME=VALUE: try another value for a number
of src/defend.lua (may be repeated). --waves: a table a game. --frames: how long a game may run (a frame is 30 of the game's; default 6000).

--late builds a cartridge that plays itself into the middle of WAVE and is then an ordinary game: for a look at a late
wave, or for v32sim --frame-stats. (If the bot loses first, the cartridge stays on the last frame.) --rich: the bot never runs out
of credits, so it has all its 60 guns by then: the heaviest case there is for the CPU. --keep: the assembly goes to DIR (for a profile).

Needs v32lua, v32as, packrom and v32sim in the PATH, and the converted art of a build in obj/: run make first. The
copies are built in a temporary folder, without the music."""
import os, re, shutil, struct, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FIELDS = ('wave', 'core', 'lowest', 'credits', 'guns', 'people', 'secs', 'kills', 'shield', 'dome', 'net', 'power', 'air')      # as in balance_bot.lua
BT_CARD, BT_END = 30000, 9999
BOTS = {'careless': 0, 'careful': 1, 'builder': 2}
MUSIC = ('abyss', 'orbit', 'ember', 'title', 'chasm')

bots, sites, seeds, frames, waves, jobs, late, opt = ['careful', 'careless'], [1, 2, 3, 4, 5], [1], 6000, False, os.cpu_count() or 1, None, None
rich, keep, mode, sets, pace = False, None, 1, {}, 60
args = sys.argv[1:]
try:
    while args:
        a = args.pop(0)
        if a == '--bot': v = args.pop(0); bots = ['careful', 'careless'] if v == 'both' else [v]; BOTS[bots[0]]
        elif a == '--site': v = args.pop(0); sites = [1, 2, 3, 4, 5] if v == 'all' else [int(v)]
        elif a == '--seeds': seeds = [int(v) for v in args.pop(0).split(',')]
        elif a == '--frames': frames = int(args.pop(0))
        elif a == '--waves': waves = True
        elif a == '--jobs': jobs = int(args.pop(0))
        elif a == '--late': late = (int(args.pop(0)), os.path.abspath(args.pop(0)))
        elif a == '--rich': rich = True
        elif a == '--survive': mode = 2
        elif a == '--pace': pace = int(args.pop(0))
        elif a == '--set': n, v = args.pop(0).split('='); sets[n] = v
        elif a == '--keep': keep = args.pop(0)
        elif a == '--opt': opt = args.pop(0).lstrip('-')
        else: raise ValueError
except (ValueError, IndexError, KeyError): sys.exit(__doc__)
for t in ('v32lua', 'v32as', 'packrom', 'v32sim') + (('v32opt',) if opt else ()):
    if not shutil.which(t): sys.exit('%s is not in the PATH' % t)


def tool(cmd, cwd):
    r = subprocess.run(cmd, cwd=cwd, stdin=subprocess.DEVNULL, capture_output=True, text=True)
    if r.returncode: sys.exit('%s failed:\n%s%s' % (cmd[0], r.stdout, r.stderr))


def replaced(s, old, new):
    if s.count(old) != 1: sys.exit('ARCAVITA.lua has changed: %r is not there once; see build() in tools/balance.py' % old)
    return s.replace(old, new)


def build(tmp, site, bot, stop=9999):
    """a cartridge of the current source with the bot in it: its path"""
    d = os.path.join(tmp, '%s%d' % (bot, site)); obj = os.path.join(d, 'obj'); os.makedirs(obj)
    shutil.copytree(os.path.join(ROOT, 'src'), os.path.join(d, 'src'))
    shutil.copy(os.path.join(ROOT, 'tools', 'balance_bot.lua'), os.path.join(d, 'src'))
    os.symlink(os.path.join(ROOT, 'assets'), os.path.join(d, 'assets'))
    for n, v in sets.items():                                                      # --set: another value for a number of defend.lua
        p = os.path.join(d, 'src', 'defend.lua'); t, c = re.subn(r'(?m)^%s = \S+' % n, '%s = %s' % (n, v), open(p, encoding='utf-8').read())
        if c != 1: sys.exit('%s is not a number of src/defend.lua' % n)
        open(p, 'w', encoding='utf-8').write(t)
    s = open(os.path.join(ROOT, 'ARCAVITA.lua'), encoding='utf-8').read()
    s = replaced(s, '--#include "src/screens.lua"\n', '--#include "src/screens.lua"\nBOT_SITE = %d\nBOT_KIND = %d\nBOT_STOP = %d\nBOT_RICH = %s\nBOT_MODE = %d\nBOT_PACE = %d\n'
                 '--#include "src/balance_bot.lua"\n' % (site, BOTS[bot], stop, str(rich).lower(), mode, pace))
    s = replaced(s, '    if not pf_draws then anim = anim + 1 end\n', '    if not pf_draws then anim = anim + 1 end\n    bot_loop()\n    if gs ~= GS_TITLE and not bt_show then return end\n')
    with open(os.path.join(d, 'ARCAVITA.lua'), 'w', encoding='utf-8') as f: f.write(s)
    tool(['v32lua', '--no-build-scripts', '-o', 'obj/ARCAVITA.asm', 'ARCAVITA.lua'], d)
    if opt:
        tool(['v32opt', '-L', 'lua', '-' + opt, '-o', 'obj/o.asm', 'obj/ARCAVITA.asm'], d)
        os.replace(os.path.join(obj, 'o.asm'), os.path.join(obj, 'ARCAVITA.asm'))
    tool(['v32as', 'obj/ARCAVITA.asm', '-o', 'obj/ARCAVITA.vbin'], d)
    for f in re.findall(r'path="([^"]+\.(?:vtex|vsnd))"', open(os.path.join(obj, 'ARCAVITA.xml')).read()):
        src = os.path.join(ROOT, 'obj', 'click.vsnd' if f.split('.')[0] in MUSIC else f)
        if not os.path.exists(src): sys.exit('%s is missing: run make first' % os.path.relpath(src, ROOT))
        os.symlink(src, os.path.join(obj, f))
    tool(['packrom', 'obj/ARCAVITA.xml', '-o', 'bot.v32'], d)
    return os.path.join(d, 'bot.v32')


def play(rom, seed):
    card = '%s.%d.memc' % (rom, seed)
    with open(card, 'wb') as f: f.write(b'V32-MEMC' + bytes(262144 * 4))
    subprocess.run(['v32sim', '--turbo', '--seed=%d' % seed, '-x', '-r', '-M', card, '--max-frames=%d' % frames, rom],
                   stdin=subprocess.DEVNULL, capture_output=True)
    data = open(card, 'rb').read()[8 + 4 * (24 + BT_CARD):]                       # (24 words: the card's title)
    w = struct.unpack('<4000i', data[:16000]); rec = []; i = 0; n = len(FIELDS)
    while w[i] not in (0, BT_END): rec.append(w[i:i + n]); i += n
    return rec, w[i + 1] if w[i] == BT_END else 0


def report(site, bot, seed, rec, lost):
    if not rec and not lost: return 'site %d  %-8s seed %d:  nothing was recorded (too few --frames?)' % (site, bot, seed)
    last = dict(zip(FIELDS, rec[-1])) if rec else dict.fromkeys(FIELDS, 0)
    s = 'site %d  %-8s seed %d:  %-14s guns %2d  kills %4d  people %4d  core %s' % (
        site, bot, seed, 'LOST in %d' % lost if lost else 'beat %d' % last['wave'], last['guns'], last['kills'], last['people'],
        ' '.join(str(r[FIELDS.index('lowest')]) for r in rec))
    if waves:
        s += '\n    ' + ' '.join('%7s' % f for f in FIELDS)
        for r in rec: s += '\n    ' + ' '.join('%7d' % v for v in r)
    return s


with tempfile.TemporaryDirectory(prefix='balance_') as tmp:
    if late:
        rom = build(tmp, sites[0], bots[0], late[0]); shutil.copy(rom, late[1])
        if keep: os.makedirs(keep, exist_ok=True); shutil.copy(os.path.join(os.path.dirname(rom), 'obj', 'ARCAVITA.asm'), keep); shutil.copy(os.path.join(os.path.dirname(rom), 'obj', 'ARCAVITA.vbin.debug'), keep) if os.path.exists(os.path.join(os.path.dirname(rom), 'obj', 'ARCAVITA.vbin.debug')) else None
        print('%s: site %d, the %s bot, into wave %d' % (late[1], sites[0], bots[0], late[0]))
        sys.exit()
    with ThreadPoolExecutor(jobs) as ex:
        roms = {(s, b): ex.submit(build, tmp, s, b) for b in bots for s in sites}
        roms = {k: f.result() for k, f in roms.items()}
        games = [(s, b, n, ex.submit(play, roms[s, b], n)) for b in bots for s in sites for n in seeds]
        for s, b, n, f in games: print(report(s, b, n, *f.result()), flush=True)
