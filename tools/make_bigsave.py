#!/usr/bin/env python3
"""Write a memory card with a maxed-out colony in slot 1 (dome radius 16, every
tile built): the worst case for drawing, the simulation and loading.
    python3 tools/make_bigsave.py card.memc [biome 1..5 [view iso|top [rotation 0..3 [speed 0..3 [radius 7..16 [zoom 1..5]]]]]]]"""
import struct, sys, random
card, biome = sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 1
view = 1 if len(sys.argv) > 3 and sys.argv[3] == 'top' else 2     # header word 33: 1 top-down, 2 isometric
rot = int(sys.argv[4]) if len(sys.argv) > 4 else 0              # header word 34: the isometric view's rotation
speed = int(sys.argv[5]) if len(sys.argv) > 5 else 3            # header word 11: 0 paused (for measuring), 1..3
W, H, CX, CY = 48, 36, 24, 18
R = int(sys.argv[6]) if len(sys.argv) > 6 else 16               # the dome's radius (header word 5): a smaller colony with the same density
zoom = int(sys.argv[7]) if len(sys.argv) > 7 else 0              # header word 36: the zoom level 1..5 (1/2x, 3/4x, 1x, 5/4x, 3/2x; 0: 1x)
words = [0] * 262144
def put(pos, v): words[24 + pos] = v & 0xFFFFFFFF
rnd = random.Random(5)
tiles = []
for y in range(H):
    for x in range(W):
        dx, dy = x - CX, y - CY
        inside = dx * dx + dy * dy <= R * R + R
        t, l = 0, 0
        if inside:
            if (x, y) == (CX, CY): t = 13
            elif y % 3 == 0 or x == CX: t = 1                          # corridors
            elif dx * dx + dy * dy >= (R - 1) * (R - 1) and rnd.random() < 0.25: t = 11   # turrets near the rim
            else:
                r = rnd.random()
                if r < 0.04: t = 5
                elif r < 0.09: t = 6
                elif r < 0.12: t = 7
                elif r < 0.15: t = 8
                elif r < 0.17: t = 9
                elif r < 0.20: t = 10
                elif r < 0.22: t = 12
                elif r < 0.55: t, l = 2, 3
                elif r < 0.80: t, l = 3, rnd.randint(1, 3)
                else: t, l = 4, rnd.randint(1, 3)
        tiles.append(t | (l << 5) | (rnd.randint(0, 6) // 6 << 11))
b = 32
hdr = {1: biome, 2: 120, 3: 50000, 4: 8000, 5: R, 6: 7, 7: 100, 8: 60, 9: CX, 10: CY + 2, 11: speed,
       12: 0, 14: 0, 15: 0, 16: 0, 17: 4800, 18: 3000, 19: 1500, 20: 9000, 21: 8000, 22: 9000,
       23: 8000, 24: 0, 25: 0, 26: 0, 27: 900, 28: 800, 29: 400, 30: 9, 31: 0, 32: 8000, 33: view, 34: rot, 36: zoom}
for k, v in hdr.items(): put(b + k, v)
s = 0
for i, w in enumerate(tiles):
    put(b + 64 + i, w); s = (s * 31 + w) & 0xFFFFFF
put(b + 13, s)
put(b, 0x41525631)
with open(card, 'wb') as f:
    f.write(b'V32-MEMC'); f.write(struct.pack('<262144I', *words))
print('built tiles:', sum(1 for w in tiles if w & 31))
