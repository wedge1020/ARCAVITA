#!/usr/bin/env python3
"""Writes assets/font.png: 95 glyphs (ASCII 32..126) of 8x12 pixels in a 16-column grid.
The sheet is white on transparent, 1024x1024 like every Vircon32 texture."""
import os
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
font = None
for p in ('/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf', '/usr/share/fonts/dejavu/DejaVuSansMono.ttf'):
    if os.path.exists(p):
        font = ImageFont.truetype(p, 10); break
if font is None:
    font = ImageFont.load_default()
img = Image.new('RGBA', (1024, 1024), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
for c in range(32, 127):
    k = c - 32
    d.text(((k % 16) * 8, (k // 16) * 12 - 2), chr(c), font=font, fill=(255, 255, 255, 255))
# a solid pixel block for the background bars (region 95: 4x4 at the sheet's lower left)
d.rectangle((0, 100, 3, 103), fill=(255, 255, 255, 255))
os.makedirs(os.path.join(HERE, 'assets'), exist_ok=True)
img.save(os.path.join(HERE, 'assets', 'font.png'))
print('font.png written')
