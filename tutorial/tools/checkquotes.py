#!/usr/bin/env python3
"""checkquotes.py: check that the code excerpts of the chapters match the game's sources.

    python3 tools/checkquotes.py [--game DIR]        (default DIR: the folder above tutorial/)

A fenced block whose first line is a comment naming a game file, such as `-- src/util.lua`
(Lua) or `# tools/make_iso.py` (Python), is an excerpt of that file. Every other line of the
block must occur in the file, in the same order, with the same indentation. Lines that are
only `...` after the comment mark (`-- ...`, `# ...`) stand for skipped code. Exit status 1
when a line is missing."""
import os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
TUT = os.path.dirname(HERE)
game = os.path.dirname(TUT)
if '--game' in sys.argv:
    game = sys.argv[sys.argv.index('--game') + 1]
HEAD = re.compile(r'^(?:--|#)\s+((?:src|tools)/[\w./-]+|ARCAVITA\.lua)\s*(?:\(.*\))?\s*$')
bad = 0
blocks = 0
for fn in sorted(os.listdir(TUT)):
    if not fn.endswith('.md'):
        continue
    lines = open(os.path.join(TUT, fn), encoding='utf-8').read().split('\n')
    i = 0
    while i < len(lines):
        if lines[i].startswith('```') and len(lines[i]) > 3:
            j = i + 1
            while j < len(lines) and not lines[j].startswith('```'):
                j += 1
            body = lines[i + 1:j]
            m = HEAD.match(body[0]) if body else None
            if m:
                blocks += 1
                src = open(os.path.join(game, m.group(1)), encoding='utf-8').read().split('\n')
                src = [s.rstrip() for s in src]
                pos = 0
                for k, line in enumerate(body[1:], 2):
                    line = line.rstrip()
                    if not line.strip() or re.match(r'^\s*(--|#)?\s*\.\.\.\s*$', line):
                        continue
                    try:
                        pos = src.index(line, pos) + 1
                    except ValueError:
                        print('%s:%d: not in %s (in order): %s' % (fn, i + k, m.group(1), line.strip()))
                        bad += 1
                        break
            i = j
        i += 1
print('%d excerpts checked, %d problems' % (blocks, bad))
sys.exit(1 if bad else 0)
