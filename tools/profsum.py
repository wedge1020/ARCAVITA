#!/usr/bin/env python3
"""Sum a v32sim --profile-by=function report by enclosing Lua function.
    python3 tools/profsum.py prof.txt obj/ARCAVITAOpt.asm"""
import re, sys
owner = {}; fn = '(start)'
for line in open(sys.argv[2]):
    m = re.match(r'^([A-Za-z_][A-Za-z0-9_]*):', line)
    if m:
        lab = m.group(1)
        if lab.startswith('__function_'): fn = lab[11:]
        elif lab.startswith('__builtin') or (lab.startswith('__') and not any(lab.startswith('__' + p) for p in ('v32opt',))):
            pass
        owner[lab] = fn
tot = {}; total = 0
for line in open(sys.argv[1]):
    m = re.match(r'\s+(\d+)\s+[\d.]+%\s+\d+ addresses\s+(\S+)', line)
    if not m: continue
    c, lab = int(m.group(1)), m.group(2)
    f = owner.get(lab, lab)
    if lab.startswith('__builtin') or lab.startswith('__str') or lab.startswith('__gc') or lab.startswith('__malloc') or lab.startswith('__ftoa') or lab.startswith('__arith'):
        f = 'RT:' + lab
    tot[f] = tot.get(f, 0) + c; total += c
for f, c in sorted(tot.items(), key=lambda kv: -kv[1])[:28]:
    print('%6.2f%%  %s' % (100 * c / total, f))
