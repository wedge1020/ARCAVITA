#!/usr/bin/env python3
"""Arcavita sound generator: writes assets/sfx/*.wav and assets/music/*.wav
(44100 Hz, 16-bit stereo, as wav2vircon wants). Deterministic.

    python3 tools/make_sounds.py
"""
import os, wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SR = 44100
rng = np.random.default_rng(1234)

def t_(sec): return np.arange(int(sec * SR)) / SR

def env(n, a=0.005, r=0.1, sus=None):
    e = np.ones(n)
    na = max(1, int(a * SR)); e[:na] = np.linspace(0, 1, na)
    nr = max(1, int(r * SR))
    if nr < n: e[-nr:] *= np.linspace(1, 0, nr) ** 2
    return e

def write(path, left, right=None):
    if right is None: right = left
    st = np.stack([left, right], axis=1)
    peak = np.max(np.abs(st)) or 1
    st = st / max(peak, 1.0) * 0.9 if peak > 1 else st * 0.9
    data = (np.clip(st, -1, 1) * 32767).astype('<i2').tobytes()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data)

def sweep(f0, f1, sec, shape='sine'):
    t = t_(sec); f = np.geomspace(f0, f1, len(t)); ph = 2 * np.pi * np.cumsum(f) / SR
    if shape == 'square': return np.sign(np.sin(ph)) * 0.5
    if shape == 'saw': return ((ph / (2 * np.pi)) % 1) * 2 - 1
    return np.sin(ph)

def tone(f, sec, harm=(1,), decay=None):
    t = t_(sec); s = sum(np.sin(2 * np.pi * f * (k + 1) * t) * a for k, a in enumerate(harm))
    if decay: s *= np.exp(-t / decay)
    return s

def noise(sec): return rng.uniform(-1, 1, int(sec * SR))

def lowpass(x, a):
    y = np.empty_like(x); acc = 0.0
    for i, v in enumerate(x): acc += a * (v - acc); y[i] = acc
    return y

S = {}
S['click'] = tone(1800, 0.03, (1, 0.3)) * env(int(0.03 * SR), 0.001, 0.025) * 0.5
S['select'] = np.concatenate([tone(880, 0.05, (1, 0.4)), tone(1320, 0.08, (1, 0.4))]) * env(int(0.13 * SR), 0.002, 0.08) * 0.5
b = noise(0.12) * np.exp(-t_(0.12) / 0.03) * 0.5 + tone(220, 0.12, (1, 0.5, 0.25), decay=0.05) * 0.7
S['build'] = b * env(len(b), 0.001, 0.05)
d = lowpass(noise(0.35), 0.08) * np.exp(-t_(0.35) / 0.1) * 1.5 + sweep(160, 50, 0.35) * np.exp(-t_(0.35) / 0.12) * 0.6
S['demolish'] = d
S['error'] = (sweep(220, 200, 0.18, 'square') * 0.5) * env(int(0.18 * SR), 0.002, 0.05)
al = np.concatenate([sweep(500, 900, 0.35, 'square'), sweep(900, 500, 0.35, 'square')] * 2) * 0.35
S['alarm'] = al * env(len(al), 0.01, 0.1)
bm = lowpass(noise(0.9), 0.05) * np.exp(-t_(0.9) / 0.25) * 2.2 + sweep(90, 30, 0.9) * np.exp(-t_(0.9) / 0.3) * 0.8
S['boom'] = bm
S['laser'] = sweep(2400, 500, 0.12, 'saw') * 0.35 * env(int(0.12 * SR), 0.001, 0.06)
sh = sweep(300, 1200, 0.25) * 0.4 + tone(600, 0.25, (1, 0.5), decay=0.1) * 0.3
S['shield'] = sh * env(len(sh), 0.005, 0.15)
ch = np.concatenate([tone(1046, 0.12, (1, 0.3), decay=0.08), tone(1568, 0.25, (1, 0.3), decay=0.12)]) * 0.45
S['month'] = ch * env(len(ch), 0.002, 0.1)
rr = sweep(60, 35, 1.2, 'saw') * 0.5 + lowpass(noise(1.2), 0.03) * 1.2
S['roar'] = rr * env(len(rr), 0.08, 0.5)

ORDER = ['click', 'select', 'build', 'demolish', 'error', 'alarm', 'boom', 'laser', 'shield', 'month', 'roar']
for k in ORDER:
    write(os.path.join(ROOT, 'assets', 'sfx', k + '.wav'), S[k])

# ---------------------------------------------------------------- ambient loops
def pad(freqs, sec, bright, det=0.003):
    t = t_(sec); out_l = np.zeros_like(t); out_r = np.zeros_like(t)
    for f in freqs:
        for dd, side in [(1 - det, 0), (1 + det, 1)]:
            s = np.zeros_like(t)
            for h in range(1, 5):
                s += np.sin(2 * np.pi * f * dd * h * t + h) * (bright ** (h - 1)) / h
            if side == 0: out_l += s
            else: out_r += s
    return out_l, out_r

def music(name, prog, arp_scale, base, sec_per_chord, bright, arp_wave, bpm_div, seed):
    r = np.random.default_rng(seed)
    L = []; R = []
    for chord in prog:
        l, rr = pad([base * 2 ** (n / 12) for n in chord], sec_per_chord, bright)
        e = env(len(l), 0.8, 0.8)
        L.append(l * e); R.append(rr * e)
    L = np.concatenate(L) * 0.12; R = np.concatenate(R) * 0.12
    n = len(L); step = int(SR * sec_per_chord / bpm_div)
    for i in range(0, n - step, step):
        if r.random() < 0.3: continue
        note = base * 4 * 2 ** (r.choice(arp_scale) / 12)
        tt = t_(step / SR * 1.8)
        if arp_wave == 'bell': s = (np.sin(2 * np.pi * note * tt) + 0.4 * np.sin(2 * np.pi * note * 2.76 * tt)) * np.exp(-tt / 0.5)
        elif arp_wave == 'pluck': s = np.sign(np.sin(2 * np.pi * note * tt)) * np.exp(-tt / 0.12) * 0.5
        else: s = np.sin(2 * np.pi * note * tt) * np.exp(-tt / 0.3)
        m = min(len(s), n - i); pan = r.uniform(0.25, 0.75)
        L[i:i + m] += s[:m] * 0.10 * (1 - pan); R[i:i + m] += s[:m] * 0.10 * pan
    # fold the tail into the head for a seamless loop
    fade = int(0.8 * SR)
    write(os.path.join(ROOT, 'assets', 'music', name + '.wav'), L, R)

music('abyss', [[0, 7, 15, 22], [-4, 3, 10, 15], [-2, 5, 10, 17], [-5, 2, 10, 14]], [0, 3, 7, 10, 12, 15], 65.4, 4.0, 0.35, 'bell', 8, 1)
music('orbit', [[0, 7, 14, 16], [5, 12, 16, 21], [-3, 4, 11, 16], [2, 9, 14, 17]], [0, 2, 4, 7, 9, 12, 14], 73.4, 4.0, 0.5, 'sine', 16, 2)
music('ember', [[0, 7, 12, 15], [1, 8, 13, 16], [0, 7, 12, 15], [-2, 5, 10, 13]], [0, 1, 5, 7, 8, 12], 55.0, 4.0, 0.6, 'pluck', 8, 3)
print('sounds written:', ', '.join(ORDER), '+ 3 music loops')
music('title', [[0, 7, 16, 23], [-3, 4, 12, 19], [5, 12, 16, 21], [7, 14, 17, 23]], [0, 4, 7, 11, 12, 16], 65.4, 4.0, 0.45, 'bell', 8, 4)
print('title loop written; drop your own assets/music/<name>.m4a beside a .wav to replace it')
