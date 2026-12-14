#!/usr/bin/env python3
"""Run Arcavita headless in v32sim and print globals at the end.

    python3 tools/peek.py FRAMES INPUTFILE var1 var2 ... [--card FILE] [--heap] [--plain]

Runs bin/arcavitaOpt.v32 (bin/arcavita.v32 with --plain).

Reads the global addresses from obj/arcavita.asm (%define var_NAME ADDR) and
dumps them as signed integers after FRAMES cartridge frames (integer mode)."""
import os, re, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
args = sys.argv[1:]
card = None
heap = False
rom = os.path.join(ROOT, 'bin', 'arcavitaOpt.v32')
asmf = os.path.join(ROOT, 'obj', 'arcavitaOpt.asm')
if '--plain' in args:
    args.remove('--plain')
    rom = os.path.join(ROOT, 'bin', 'arcavita.v32'); asmf = os.path.join(ROOT, 'obj', 'arcavita.asm')
if '--card' in args:
    k = args.index('--card'); card = args[k + 1]; del args[k:k + 2]
if '--heap' in args:
    args.remove('--heap'); heap = True
frames, inp, names = int(args[0]), args[1], args[2:]
asm = open(asmf).read()
addr = dict(re.findall(r'^%define\s+var_(\S+)\s+(0x[0-9A-Fa-f]+)\s*$', asm, re.M))
cmd = tempfile.NamedTemporaryFile('w', suffix='.cmd', delete=False)
for n in names:
    if n not in addr: sys.exit('no global ' + n)
    cmd.write('d/d %s %s\n' % (addr[n], n))
cmd.close()
if card is None:
    card = tempfile.mktemp(suffix='.memc')
    open(card, 'wb').write(b'V32-MEMC' + bytes(262144 * 4))
v = ['v32sim', '--turbo', '-x', '-r', '-M', card, '--max-frames=%d' % frames, '-C', cmd.name]
if inp != '-': v.append('--input=' + open(inp).read().strip())
if heap: v.append('--heap=' + asmf)
v.append(rom)
out = subprocess.run(v, stdin=subprocess.DEVNULL, capture_output=True, text=True).stdout
for line in out.splitlines():
    if any(n in line for n in names) or line.startswith('HEAP PEAK') or line.startswith('HEAP END'):
        print(line)
