#!/usr/bin/env python3
"""The language option: v32sim driven through its batch prompt (the same way as mousekbd_test.py), the keyboard on port 2.

    python3 tools/langtest.py [--rom bin/ARCAVITAOpt.v32] [--out DIR]

  * on the title RIGHT / LEFT step the language (English -> Spanish -> French -> English, and back), set_lang follows, the
    accents are defined for ES / FR only (accents_ready), and the card's settings record (word 1, bits 12-15) holds it;
  * a new run on the same card boots in that language (settings_load) without touching the volumes;
  * the START menu's LANGUAGE row (13) changes it in the middle of a colony, and a restart finds the new value;
  * with no card the language works for the session (and nothing breaks).
Exit status 0 when every check passes."""
import os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
args = sys.argv[1:]
rom = os.path.join(ROOT, 'bin', 'ARCAVITAOpt.v32')
asmf = os.path.join(ROOT, 'obj', 'ARCAVITAOpt.asm')
out = '/tmp/langtest'
while args:
    a = args.pop(0)
    if a == '--rom': rom = os.path.abspath(args.pop(0)); asmf = rom.replace('/bin/', '/obj/').replace('.v32', '.asm')
    elif a == '--out': out = args.pop(0)
    else: sys.exit(__doc__)
os.makedirs(out, exist_ok=True)
ADDR = dict(re.findall(r'^%define\s+var_(\S+)\s+(0x[0-9A-Fa-f]+)\s*$', open(asmf).read(), re.M))
fails = []


def check(name, cond, detail=''):
    print('  %-70s %s %s' % (name, 'ok' if cond else 'FAIL', detail))
    if not cond: fails.append(name)


def card_word(path, n):
    with open(path, 'rb') as f: data = f.read()
    off = 8 + 4 * (24 + n)
    return int.from_bytes(data[off:off + 4], 'little')


def s32(v): return v - (1 << 31 << 1) if v >= (1 << 31) else v


class Sim:
    def __init__(self, tag, card=None):
        cmd = ['v32sim', '--batch', '--fast', '--gpu-eager', '--seed=1', '--v32kbd=2'] + (['-M', card] if card else []) + [rom]
        self.log = open(os.path.join(out, tag + '.log'), 'w')
        self.p = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=self.log, text=True, bufsize=1)
        self.cmd('kbd sync on')
        self.run(330)
        self.FALSE = self.g('info_on')           # the word of a boolean false

    def cmd(self, line): self.p.stdin.write(line + '\n'); self.p.stdin.flush()
    def run(self, n): self.cmd('run %d' % n)

    def g(self, name):
        self.cmd('x/d 0x%X' % int(ADDR[name], 16))
        return s32(int(self.p.stdout.readline().split(':')[1]) & 0xFFFFFFFF)

    def key(self, k): self.cmd('kbd key %s' % k); self.run(6)
    def shot(self, name): self.cmd('screenshot %s' % os.path.join(out, name + '.png')); self.run(1)

    def close(self):
        try: self.cmd('quit'); self.p.wait(timeout=20)
        except Exception: self.p.kill()


def card_lang(card): return (card_word(card, 1) >> 12) & 15


def step(s, k, want, card=None):
    s.key(k); s.run(10)
    check('title %s: set_lang %d%s' % (k.upper(), want, ', on the card too' if card else ''),
          s.g('set_lang') == want and (card is None or card_lang(card) == want), '%d' % s.g('set_lang'))


card = os.path.join(out, 'lang.memc')
with open(card, 'wb') as f: f.write(b'V32-MEMC' + bytes(262144 * 4))

print('=== the title selector, with a card')
s = Sim('a', card)
try:
    check('English at first, no accents defined', s.g('set_lang') == 0 and s.g('accents_ready') == s.FALSE)
    step(s, 'right', 1, card)
    check('Spanish: the accented letters are defined', s.g('accents_ready') != s.FALSE)
    s.shot('title_es')
    step(s, 'right', 2, card)
    s.shot('title_fr')
    step(s, 'right', 0, card)
    step(s, 'left', 2, card)
    check('word 0 of the card is the settings magic "ARS1"', card_word(card, 0) == 0x41525331, hex(card_word(card, 0)))
    check('the volumes are still music 10, effects 10, click 0 (word 1 bits 0-11)', card_word(card, 1) & 0xFFF == (10 | (10 << 4)), hex(card_word(card, 1)))
finally:
    s.close()

print('=== a restart on the same card')
s = Sim('b', card)
try:
    check('the card says French: set_lang 2, the accents defined', s.g('set_lang') == 2 and s.g('accents_ready') != s.FALSE)
    check('... volumes untouched', (s.g('set_music'), s.g('set_sfx'), s.g('set_click')) == (10, 10, 0))
    # a colony: NEW COLONY, the site, START
    s.key('enter'); s.run(10); s.key('enter'); s.run(30)
    check('a colony is running (gs 4)', s.g('gs') == 4, '%d' % s.g('gs'))
    s.key('m'); s.run(3)
    check('the START menu is open', s.g('menu') == 1)
    for _ in range(12): s.key('down')
    check('the LANGUAGE row is 13', s.g('menu_sel') == 13)
    s.shot('menu_fr')
    s.key('right')
    check('RIGHT on it: French -> English', s.g('set_lang') == 0 and s.g('accents_ready') != s.FALSE)
    s.key('right')
    check('RIGHT again: Spanish', s.g('set_lang') == 1)
    s.shot('menu_es')
    s.key('backspace'); s.run(10)
    check('the menu is closed', s.g('menu') == 0)
    check('the card now holds Spanish', card_lang(card) == 1, '%d' % card_lang(card))
finally:
    s.close()

print('=== a second restart')
s = Sim('c', card)
try:
    check('Spanish after the restart', s.g('set_lang') == 1)
    s.key('left'); s.run(10)
    check('LEFT on the title: English', s.g('set_lang') == 0 and card_lang(card) == 0, '%d %d' % (s.g('set_lang'), card_lang(card)))
finally:
    s.close()

print('=== no card')
s = Sim('d')
try:
    check('English at first', s.g('set_lang') == 0)
    s.key('right'); s.key('right'); s.run(10)
    check('RIGHT twice: French for the session', s.g('set_lang') == 2)
    s.key('enter'); s.run(10); s.key('enter'); s.run(30)
    check('a colony starts in French, no card', s.g('gs') == 4)
    s.key('m'); s.run(3)
    for _ in range(12): s.key('down')
    s.key('right'); s.run(10)
    check('the LANGUAGE row works with no card (English)', s.g('set_lang') == 0 and s.g('menu') == 1)
finally:
    s.close()

print('FAILED: %s' % ', '.join(fails) if fails else 'all checks passed')
sys.exit(1 if fails else 0)
