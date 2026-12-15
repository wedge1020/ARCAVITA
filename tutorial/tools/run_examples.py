#!/usr/bin/env python3
"""Runs every built example headless in v32sim, scripted with a gamepad input, takes a
screenshot into images/ and checks that the run ends without a CPU error.

    python3 tools/run_examples.py            (from the tutorial folder, after `make`)

v32sim's exit status with -x: 0 = frame limit reached with every screenshot taken, 2 = frame
limit, 3 = system (CPU) error, 1 = a check or option failed. 0 and 2 are a pass here."""
import os, struct, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, 'images')
os.makedirs(IMG, exist_ok=True)
failed = []

def blank_card(path):
    with open(path, 'wb') as f:
        f.write(b'V32-MEMC' + bytes(262144 * 4))

def run(name, rom, frames, shot, inp, card, out):
    cmd = ['v32sim', '--turbo', '-x', '-r', '-M', card, '--max-frames=%d' % frames,
           '--screenshot-at=%d' % shot, '--screenshot-file=' + out.replace('.png', '%05d.png'), '--noextra']
    if inp:
        cmd.append('--input=' + inp)
    cmd.append(os.path.join(ROOT, rom))
    r = subprocess.run(cmd, stdin=subprocess.DEVNULL, capture_output=True, text=True)
    shot_file = out.replace('.png', '%05d.png' % shot)
    ok = r.returncode in (0, 2) and os.path.exists(shot_file)
    if ok:
        os.replace(shot_file, out)
    print('%-28s %s (exit %d)' % (name, 'ok' if ok else 'FAILED', r.returncode))
    if not ok:
        failed.append(name)
        sys.stdout.write(r.stdout[-600:] + r.stderr[-600:])

tmp = tempfile.mkdtemp()
card = os.path.join(tmp, 'card.memc')

def fresh():
    blank_card(card)
    return card

taps = ','.join('A@%d-%d' % (30 + i * 12, 30 + i * 12) for i in range(15))
run('ch02-hello', 'examples/ch02-hello/bin/hello.v32', 100, 60, 'A@20-20,RIGHT@30-50', fresh(), IMG + '/ex-hello.png')
run('ch04-input', 'examples/ch04-input/bin/input.v32', 1000, 900, 'START@5-5,' + taps, fresh(), IMG + '/ex-input.png')
run('ch05-intmath', 'examples/ch05-intmath/bin/intmath.v32', 120, 60, '', fresh(), IMG + '/ex-intmath.png')
run('ch07-glyphs', 'examples/ch07-glyphs/bin/glyphs.v32', 120, 80, '', fresh(), IMG + '/ex-glyphs.png')
walk = ','.join('RIGHT@%d-%d' % (30 + i * 4, 31 + i * 4) for i in range(7)) + ',A@70-72'
run('ch08-network', 'examples/ch08-network/bin/network.v32', 200, 150, walk, fresh(), IMG + '/ex-network.png')
# ch13: run 1 paints and saves; run 2 starts again on the same card and loads; run 3 loads a card
# with one flipped bit in a cell word, which the checksum must refuse
c = fresh()
run('ch13-save (save)', 'examples/ch13-save/bin/save.v32', 200, 120,
    'A@20-20,RIGHT@25-26,A@30-30,A@33-33,DOWN@38-39,B@42-42,RIGHT@46-47,A@50-50,X@60-60', c, IMG + '/ex-save-1.png')
good = open(c, 'rb').read()
run('ch13-save (load)', 'examples/ch13-save/bin/save.v32', 100, 60, 'Y@20-20', c, IMG + '/ex-save-2.png')
bad = bytearray(good)
off = 8 + (24 + 32 + 8 + 5) * 4          # file header 8 bytes, 24 words before data position 0, base 32, header 8, cell 5
bad[off] ^= 1
open(c, 'wb').write(bad)
run('ch13-save (damaged)', 'examples/ch13-save/bin/save.v32', 100, 60, 'Y@20-20', c, IMG + '/ex-save-3.png')
run('ch14-asmpass', 'examples/ch14-asmpass/bin/asmpass.v32', 100, 60, '', fresh(), IMG + '/ex-asmpass.png')
iso = 'RIGHT@30-31,RIGHT@36-37,A@45-45,LEFT@50-51,R@60-60,UP@66-67,A@75-75,DOWN@80-81,A@85-85'
run('ch15-iso', 'examples/ch15-iso/bin/iso.v32', 200, 120, iso, fresh(), IMG + '/ex-iso.png')
if failed:
    print('FAILED:', ', '.join(failed))
    sys.exit(1)
print('all examples ran')
