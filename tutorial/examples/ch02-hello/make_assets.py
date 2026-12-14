#!/usr/bin/env python3
"""Writes assets/logo.png (a 1024x1024 texture with one 128x64 sprite) and assets/beep.wav
(44100 Hz, 16-bit, stereo, as wav2vircon wants). Deterministic."""
import math, os, struct, wave
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__))
os.makedirs(os.path.join(HERE, 'assets'), exist_ok=True)
img = Image.new('RGBA', (1024, 1024), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.rounded_rectangle((0, 0, 127, 63), radius=12, fill=(60, 170, 200, 255), outline=(255, 255, 255, 255), width=3)
d.polygon([(64, 10), (100, 54), (28, 54)], fill=(255, 255, 255, 255))
img.save(os.path.join(HERE, 'assets', 'logo.png'))
sr = 44100
frames = b''
for i in range(sr // 5):
    v = int(12000 * math.sin(2 * math.pi * 880 * i / sr) * (1 - i / (sr / 5)))
    frames += struct.pack('<hh', v, v)
with wave.open(os.path.join(HERE, 'assets', 'beep.wav'), 'wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(sr); w.writeframes(frames)
print('assets written')
