#!/usr/bin/env python3
"""Writes assets/tiles.png (1024x1024): the sprites of the minimal isometric demo, in cells
laid out on a 64 pixel grid. Every sprite keeps its tile diamond (32 x 16) in its bottom rows;
the hotspot used by the program is the diamond's top vertex.

  region 0  floor plate A     32 x 16   hotspot (16, 0)
  region 1  floor plate B     32 x 16
  region 2  low block         32 x 28   diamond in rows 12..27, hotspot (16, 12)
  region 3  tower             32 x 48   diamond in rows 32..47, hotspot (16, 32)
  region 4  cursor outline    32 x 16
"""
import os
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
img = Image.new('RGBA', (1024, 1024), (0, 0, 0, 0))
d = ImageDraw.Draw(img)

def diamond(ox, oy, fill, outline=None):
    d.polygon([(ox + 16, oy), (ox + 32, oy + 8), (ox + 16, oy + 16), (ox, oy + 8)], fill=fill, outline=outline)

def block(ox, oy, h, top, left, right):
    """a box of height h pixels standing on the diamond whose top vertex is at (ox + 16, oy + h)"""
    by = oy + h                      # top vertex of the ground diamond
    # left and right faces rise h pixels above the ground diamond's edges
    d.polygon([(ox, by + 8 - h), (ox + 16, by + 16 - h), (ox + 16, by + 16), (ox, by + 8)], fill=left)
    d.polygon([(ox + 32, by + 8 - h), (ox + 16, by + 16 - h), (ox + 16, by + 16), (ox + 32, by + 8)], fill=right)
    d.polygon([(ox + 16, by - h), (ox + 32, by + 8 - h), (ox + 16, by + 16 - h), (ox, by + 8 - h)], fill=top)

# 0, 1: floor plates
diamond(0, 0, (40, 90, 100, 255), (20, 60, 70, 255))
diamond(64, 0, (46, 100, 110, 255), (20, 60, 70, 255))
# 2: low block (the diamond plate underneath is part of the sprite)
diamond(128, 12, (40, 90, 100, 255), (20, 60, 70, 255))
block(128, 0, 12, (230, 190, 90, 255), (170, 130, 60, 255), (120, 90, 40, 255))
# 3: tower
diamond(192, 32, (40, 90, 100, 255), (20, 60, 70, 255))
block(192, 0, 32, (150, 220, 255, 255), (80, 150, 200, 255), (50, 100, 150, 255))
# 4: cursor
diamond(256, 0, (255, 255, 255, 60), (255, 255, 255, 255))
os.makedirs(os.path.join(HERE, 'assets'), exist_ok=True)
img.save(os.path.join(HERE, 'assets', 'tiles.png'))
print('tiles.png written')
