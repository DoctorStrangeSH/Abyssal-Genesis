#!/usr/bin/env python3
"""Abyssal Genesis combat foley (procedural, 29.11.2026): swings, material hits, deaths, steps, dungeon ambience.

Writes audio/sfx/ag/<name>_<variant>.ogg (several variants so repeated sounds never feel copied).
A short stone-room reverb is added to everything so the sounds live in the same dungeon.
Run: python3 tools/ag_sfx.py
"""
import os
import subprocess
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "audio", "sfx", "ag")
rng = np.random.default_rng(29112026)


# ------------------------------------------------------------------ helpers
def T(sec):
    return np.arange(int(sec * SR)) / SR


def noise(n):
    return rng.uniform(-1, 1, n)


def filt(x, kind, f, order=2):
    nyq = SR / 2
    if kind == "band":
        sos = butter(order, [max(20, f[0]) / nyq, min(f[1], nyq - 100) / nyq], btype="band", output="sos")
    else:
        sos = butter(order, min(f, nyq - 100) / nyq, btype=kind, output="sos")
    return sosfilt(sos, x)


def sweep_band(x, f0, f1, width=0.6, steps=24):
    """Band-pass whose centre glides from f0 to f1 (whooshes)."""
    out = np.zeros_like(x)
    n = len(x)
    seg = n // steps + 1
    for i in range(steps):
        a, b = i * seg, min(n, (i + 1) * seg + seg // 2)
        if a >= n:
            break
        fc = f0 * (f1 / f0) ** (i / (steps - 1))
        part = filt(x[max(0, a - 512):b], "band", (fc * (1 - width / 2), fc * (1 + width / 2)))[a - max(0, a - 512):]
        w = np.hanning(len(part) * 2)[len(part):] if i == steps - 1 else np.ones(len(part))
        out[a:a + len(part)] += part * w * (0.5 if i else 1.0)
    return out


def tone(f, t, phase=0.0):
    if np.isscalar(f):
        return np.sin(2 * np.pi * f * t + phase)
    return np.sin(2 * np.pi * np.cumsum(f) / SR + phase)


def env_ad(t, a, d):
    return np.minimum(t / max(a, 1e-4), 1.0) * np.exp(-np.maximum(t - a, 0) / d)


def click(f, decay=0.012, length=0.06, gain=1.0):
    t = T(length)
    x = filt(noise(len(t)), "band", (f * 0.7, f * 1.4)) * np.exp(-t / decay)
    return x * gain


def place(dst, src, at):
    i = int(at * SR)
    if i >= len(dst):
        return
    m = min(len(src), len(dst) - i)
    dst[i:i + m] += src[:m]


_IR = None


def room(x, wet=0.18):
    """Small stone room: early reflections + a short bright tail."""
    global _IR
    if _IR is None:
        t = T(0.55)
        ir = noise(len(t)) * np.exp(-t / 0.11)
        ir = filt(ir, "low", 5200)
        for d, g in [(0.011, 0.5), (0.019, 0.35), (0.027, 0.25), (0.041, 0.18)]:
            ir[int(d * SR)] += g
        _IR = ir / np.max(np.abs(ir))
    tail = fftconvolve(x, _IR)[:len(x) + int(0.35 * SR)]
    y = np.zeros(len(tail))
    y[:len(x)] = x
    return y + wet * tail / (np.max(np.abs(tail)) + 1e-9) * np.max(np.abs(x))


def norm(x, peak=0.8):
    return x / (np.max(np.abs(x)) + 1e-9) * peak


def finish(x, peak=0.8, wet=0.18):
    y = room(x, wet)
    n = int(0.02 * SR)
    y[-n:] *= np.linspace(1, 0, n)
    return norm(y, peak)


# ------------------------------------------------------------------ swings
def swing_light(v):
    t = T(0.2 + 0.03 * v)
    x = sweep_band(noise(len(t)), 700 + 150 * v, 2600 + 300 * v, 0.7)
    x *= np.sin(np.pi * np.minimum(t / t[-1], 1.0)) ** 1.5
    return finish(x, 0.55, 0.12)


def swing_heavy(v):
    t = T(0.32 + 0.03 * v)
    x = sweep_band(noise(len(t)), 260 + 40 * v, 1100 + 120 * v, 0.8)
    x *= np.sin(np.pi * t / t[-1]) ** 1.2
    thump = tone(70 + 10 * v, t) * env_ad(t, 0.004, 0.05) * 0.5
    return finish(x + thump, 0.7, 0.14)


def swing_magic(v):
    t = T(0.34)
    x = sweep_band(noise(len(t)), 900, 3400, 0.5) * np.sin(np.pi * t / t[-1]) ** 2
    base = [1046, 1318, 1568][v % 3]
    shimmer = sum(tone(base * k * (1 + 0.004 * np.sin(2 * np.pi * 7 * t)), t) / k for k in (1, 2, 3))
    shimmer *= env_ad(t, 0.03, 0.12) * 0.35
    return finish(x * 0.6 + shimmer, 0.5, 0.25)


def bite(v):
    out = np.zeros(int(0.3 * SR))
    for k, at in enumerate([0.0, 0.06 + 0.01 * v]):
        place(out, click(1800 - 300 * k, 0.008, 0.05, 1.0), at)
    t = T(0.18)
    squish = filt(noise(len(t)), "low", 900) * env_ad(t, 0.01, 0.04) * 0.6
    place(out, squish, 0.03)
    return finish(out, 0.6, 0.1)


# ------------------------------------------------------------------ hits by material
def hit_bone(v):
    out = np.zeros(int(0.22 * SR))
    place(out, click(2100 + 200 * v, 0.01, 0.08, 1.0) + click(3400, 0.006, 0.08, 0.5), 0.0)
    for k in range(4 + v):
        place(out, click(rng.uniform(1500, 4200), 0.004, 0.03, rng.uniform(0.15, 0.4)), 0.02 + rng.uniform(0, 0.12))
    return finish(out, 0.6)


def hit_metal(v):
    t = T(0.45)
    parts = [(520, 1.0, 0.09), (1340, 0.55, 0.07), (2210, 0.3, 0.05), (3170, 0.15, 0.035)]
    k = 1.0 + 0.06 * v
    x = sum(tone(f * k, t) * a * np.exp(-t / d) for f, a, d in parts)
    x += filt(noise(len(t)), "band", (2000, 6000)) * np.exp(-t / 0.006) * 0.4
    return finish(x, 0.55, 0.2)


def hit_stone(v):
    t = T(0.25)
    thud = tone(110 * np.exp(-t * 12) + 55 + 6 * v, t) * env_ad(t, 0.002, 0.05)
    grit = filt(noise(len(t)), "band", (400, 2200)) * np.exp(-t / 0.025) * 0.7
    out = thud + grit
    for _ in range(3 + v):
        place(out, click(rng.uniform(2500, 5000), 0.003, 0.02, 0.25), rng.uniform(0.02, 0.15))
    return finish(out, 0.65)


def hit_slime(v):
    t = T(0.24)
    f = 320 * np.exp(-t * 14) + 90 + 15 * v
    blob = tone(f, t) * env_ad(t, 0.006, 0.06) * (1 + 0.4 * np.sin(2 * np.pi * 35 * t))
    wet = filt(noise(len(t)), "low", 1100) * env_ad(t, 0.004, 0.04) * 0.7
    return finish(blob + wet, 0.6, 0.12)


def hit_body(v):
    t = T(0.2)
    thump = tone(130 * np.exp(-t * 20) + 60 + 8 * v, t) * env_ad(t, 0.002, 0.045)
    cloth = filt(noise(len(t)), "band", (500, 2500)) * np.exp(-t / 0.02) * 0.45
    return finish(thump + cloth, 0.6)


def hit_wood(v):
    t = T(0.22)
    x = sum(tone(f * (1 + 0.05 * v), t) * a * np.exp(-t / d) for f, a, d in [(420, 1.0, 0.05), (870, 0.5, 0.03), (1530, 0.3, 0.02)])
    place(x, click(1200, 0.006, 0.05, 0.6), 0.0)
    return finish(x, 0.6)


def hit_wisp(v):
    t = T(0.3)
    base = [1568, 1760, 1976][v % 3]
    x = tone(base, t) * np.exp(-t / 0.08) + tone(base * 1.5, t) * np.exp(-t / 0.05) * 0.5
    x += filt(noise(len(t)), "high", 4000) * np.exp(-t / 0.01) * 0.3
    return finish(x, 0.45, 0.3)


# ------------------------------------------------------------------ deaths (no gore: rattles, crumbles, fades)
def death_bone(v):
    out = np.zeros(int(0.9 * SR))
    at = 0.0
    gap = 0.07
    for k in range(14 + 2 * v):
        place(out, click(rng.uniform(1400, 4200), 0.006, 0.05, rng.uniform(0.3, 0.9) * (1 - k / 22)), at)
        at += gap * rng.uniform(0.5, 1.3)
        gap *= 0.88
    t = T(0.25)
    place(out, tone(90 * np.exp(-t * 8) + 50, t) * env_ad(t, 0.003, 0.06) * 0.6, 0.3)   # the skull hits the floor
    return finish(out, 0.7)


def death_stone(v):
    t = T(1.0)
    rumble = filt(noise(len(t)), "low", 260) * env_ad(t, 0.02, 0.25) * 1.2
    out = rumble.copy()
    for _ in range(26 + 4 * v):
        place(out, click(rng.uniform(1500, 5500), 0.004, 0.03, rng.uniform(0.15, 0.55)), rng.uniform(0.0, 0.7) ** 1.4)
    place(out, hit_stone(v)[:int(0.2 * SR)] * 0.8, 0.0)
    return finish(out, 0.75, 0.22)


def death_slime(v):
    out = np.zeros(int(0.8 * SR))
    t = T(0.35)
    big = tone(260 * np.exp(-t * 7) + 70, t) * env_ad(t, 0.01, 0.12) * (1 + 0.5 * np.sin(2 * np.pi * 24 * t))
    place(out, big + filt(noise(len(t)), "low", 900) * env_ad(t, 0.005, 0.08) * 0.6, 0.0)
    for k in range(5 + v):   # bubbles popping
        tt = T(0.05)
        f = rng.uniform(500, 1100)
        place(out, tone(f * (1 + 2 * tt), tt) * env_ad(tt, 0.002, 0.012) * 0.35, 0.15 + rng.uniform(0, 0.5))
    return finish(out, 0.65, 0.15)


def death_body(v):
    out = np.zeros(int(0.75 * SR))
    t = T(0.3)
    rustle = filt(noise(len(t)), "band", (800, 3500)) * env_ad(t, 0.05, 0.08) * 0.35
    place(out, rustle, 0.0)
    tt = T(0.35)
    fall = tone(95 * np.exp(-tt * 10) + 48 + 4 * v, tt) * env_ad(tt, 0.003, 0.08)
    fall += filt(noise(len(tt)), "low", 700) * env_ad(tt, 0.002, 0.04) * 0.6
    place(out, fall, 0.22 + 0.03 * v)
    return finish(out, 0.7)


def death_metal(v):
    out = death_body(v) * 0.8
    for k in range(3):
        place(out, hit_metal((v + k) % 3)[:int(0.25 * SR)] * (0.5 - 0.12 * k), 0.24 + 0.06 * k)
    return finish(out, 0.7, 0.1)


def death_wood(v):
    out = np.zeros(int(0.8 * SR))
    t = T(0.4)
    creak = tone(180 + 40 * np.sin(2 * np.pi * 3 * t) + 30 * v, t) * env_ad(t, 0.05, 0.15) * 0.25
    creak = np.sign(creak) * np.abs(creak) ** 0.7 * 0.4
    place(out, filt(creak, "band", (150, 2000)), 0.0)
    place(out, hit_wood(v) * 0.8, 0.3)
    place(out, hit_wood((v + 1) % 3) * 0.5, 0.42)
    return finish(out, 0.65)


def death_wisp(v):
    t = T(1.1)
    notes = [1568, 1318, 1046, 784]
    out = np.zeros(len(t))
    for k, f in enumerate(notes):
        tt = T(0.5)
        place(out, (tone(f * (1 + 0.01 * v), tt) + 0.4 * tone(f * 2, tt)) * env_ad(tt, 0.01, 0.18) * 0.4, k * 0.11)
    out += filt(noise(len(t)), "band", (2000, 5000)) * env_ad(t, 0.1, 0.3) * 0.05
    return finish(out, 0.45, 0.35)


# ------------------------------------------------------------------ steps
def step(v):
    t = T(0.08)
    x = filt(noise(len(t)), "band", (300 + 60 * v, 1800)) * env_ad(t, 0.002, 0.012)
    x += tone(80 + 10 * v, t) * env_ad(t, 0.001, 0.015) * 0.4
    return finish(x, 0.35, 0.08)


def step_metal(v):
    x = step(v) * 0.8
    t = T(0.12)
    jingle = sum(tone(f * (1 + 0.03 * v), t) * np.exp(-t / 0.03) for f in (2900, 4100, 5300)) * 0.12
    x[:len(jingle)] += jingle
    return finish(x, 0.35, 0.08)


# ------------------------------------------------------------------ Flooded Mines
def zap(v):
    """Current through water: a crackling buzz with a hum underneath."""
    t = T(0.45)
    buzz = np.sign(np.sin(2 * np.pi * (110 + 10 * v) * t)) * 0.3
    buzz = filt(buzz, "band", (200, 3000)) * env_ad(t, 0.005, 0.15)
    crack = np.zeros(len(t))
    for _ in range(18 + 4 * v):
        place(crack, click(rng.uniform(2500, 7000), 0.002, 0.012, rng.uniform(0.3, 0.9)), rng.uniform(0, 0.3))
    fizz = filt(noise(len(t)), "high", 3000) * env_ad(t, 0.01, 0.08) * 0.3
    return finish(buzz + crack * 0.6 + fizz, 0.6, 0.2)


def splash(v):
    t = T(0.7)
    body = filt(noise(len(t)), "band", (300, 2500)) * env_ad(t, 0.01, 0.18)
    drops = np.zeros(len(t))
    for _ in range(8 + v):
        tt = T(0.05)
        f = rng.uniform(700, 1600)
        place(drops, tone(f * (1 - 0.3 * tt / 0.05), tt) * env_ad(tt, 0.001, 0.015) * 0.3, rng.uniform(0.1, 0.5))
    gulp = tone(140 * np.exp(-t * 6) + 60, t) * env_ad(t, 0.01, 0.1) * 0.4
    return finish(body * 0.8 + drops + gulp, 0.6, 0.25)


# ------------------------------------------------------------------ ambience (seamless loop)
def amb_dungeon():
    dur = 24.0
    t = T(dur)
    n = len(t)
    wind = filt(noise(n), "low", 180) * (0.7 + 0.3 * np.sin(2 * np.pi * t / dur * 2))
    hum = (tone(55, t) * 0.25 + tone(82.4, t) * 0.12) * (0.6 + 0.4 * np.sin(2 * np.pi * t / dur * 3) ** 2)
    out = wind * 2.0 + hum
    # water drips: short falling plinks with their own echo
    for k in range(9):
        tt = T(0.25)
        f = rng.uniform(1100, 1900)
        drip = tone(f * (1 - 0.35 * np.minimum(tt / 0.04, 1)), tt) * env_ad(tt, 0.001, 0.03) * 0.25
        at = (k + rng.uniform(0.1, 0.9)) * dur / 9
        place(out, drip, at)
        place(out, drip * 0.3, at + 0.17)
    # distant torch crackle
    for _ in range(160):
        place(out, click(rng.uniform(2000, 6000), 0.002, 0.01, rng.uniform(0.01, 0.05)), rng.uniform(0, dur - 0.05))
    # make it loop: crossfade the last second into the first
    fade = int(1.0 * SR)
    w = np.linspace(0, 1, fade)
    out[:fade] = out[:fade] * w + out[-fade:] * (1 - w)
    out = out[:-fade]
    return norm(room(out, 0.25)[:len(out)], 0.5)


# ------------------------------------------------------------------ output
def write(name, x):
    os.makedirs(OUT, exist_ok=True)
    wav = os.path.join(OUT, name + ".wav")
    ogg = os.path.join(OUT, name + ".ogg")
    wavfile.write(wav, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", ogg], check=True)
    os.remove(wav)


VARIANTS = {
    "swing_light": swing_light, "swing_heavy": swing_heavy, "swing_magic": swing_magic, "bite": bite,
    "hit_bone": hit_bone, "hit_metal": hit_metal, "hit_stone": hit_stone, "hit_slime": hit_slime,
    "hit_body": hit_body, "hit_wood": hit_wood, "hit_wisp": hit_wisp,
    "death_bone": death_bone, "death_stone": death_stone, "death_slime": death_slime, "death_body": death_body,
    "death_metal": death_metal, "death_wood": death_wood, "death_wisp": death_wisp,
    "step": step, "step_metal": step_metal, "zap": zap, "splash": splash,
}

if __name__ == "__main__":
    for name, fn in VARIANTS.items():
        for v in range(3):
            write(f"{name}_{v}", fn(v))
    write("amb_dungeon", amb_dungeon())
    print("sfx:", len(VARIANTS) * 3 + 1, "->", os.path.abspath(OUT))
