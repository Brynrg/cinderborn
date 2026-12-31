#!/usr/bin/env python3
"""Synthesize short sound effects for the Cinderborn slice. No sample packs."""
from __future__ import annotations

import math
import os
import wave

import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "godot", "assets", "audio")
SR = 22050


def write_wav(name: str, samples: np.ndarray) -> None:
    os.makedirs(OUT, exist_ok=True)
    samples = np.clip(samples, -1.0, 1.0)
    pcm = (samples * 32767.0).astype(np.int16)
    path = os.path.join(OUT, name)
    with wave.open(path, "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print("wrote", path, f"{len(samples) / SR:.2f}s")


def env(n, attack=0.01, release=0.08):
    t = np.arange(n) / SR
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    r = np.clip((t[-1] - t) / max(release, 1e-4), 0, 1)
    return a * r


def noise(n, seed=1):
    rng = np.random.default_rng(seed)
    return rng.uniform(-1, 1, n)


def tone(n, freq, decay=8.0):
    t = np.arange(n) / SR
    return np.sin(2 * math.pi * freq * t) * np.exp(-decay * t)


def lowpass(x, alpha=0.08):
    y = np.zeros_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = acc + alpha * (v - acc)
        y[i] = acc
    return y


def sword():
    n = int(SR * 0.22)
    t = np.arange(n) / SR
    whoosh = lowpass(noise(n, 3), 0.2) * np.exp(-10 * t)
    ring = tone(n, 880, 14) * 0.25 + tone(n, 1320, 18) * 0.12
    return (whoosh * 0.7 + ring) * env(n, 0.004, 0.06)


def hit():
    n = int(SR * 0.16)
    t = np.arange(n) / SR
    body = lowpass(noise(n, 9), 0.35) * np.exp(-18 * t)
    thud = tone(n, 140, 16) * 0.6
    return (body * 0.8 + thud) * env(n, 0.002, 0.05)


def firebrand():
    n = int(SR * 0.45)
    t = np.arange(n) / SR
    roar = lowpass(noise(n, 4), 0.12) * (0.4 + 0.6 * np.sin(2 * math.pi * 7 * t))
    roar *= np.exp(-3.2 * t)
    crackle = noise(n, 12) * (np.sin(2 * math.pi * 40 * t) > 0.7) * np.exp(-5 * t) * 0.25
    return (roar * 0.7 + crackle + tone(n, 220, 4) * 0.15) * env(n, 0.02, 0.12)


def mend():
    n = int(SR * 0.5)
    t = np.arange(n) / SR
    a = np.sin(2 * math.pi * 523 * t) * np.exp(-3 * t)
    b = np.sin(2 * math.pi * 659 * t) * np.exp(-3.4 * t)
    c = np.sin(2 * math.pi * 784 * t) * np.exp(-4 * t)
    return (a * 0.35 + b * 0.28 + c * 0.22) * env(n, 0.02, 0.15)


def dash():
    n = int(SR * 0.2)
    t = np.arange(n) / SR
    sweep = np.sin(2 * math.pi * (400 + 900 * t) * t) * np.exp(-8 * t)
    air = lowpass(noise(n, 6), 0.25) * np.exp(-12 * t)
    return (sweep * 0.35 + air * 0.5) * env(n, 0.005, 0.05)


def footstep():
    n = int(SR * 0.09)
    t = np.arange(n) / SR
    return lowpass(noise(n, 21), 0.4) * np.exp(-28 * t) * 0.7


def ui():
    n = int(SR * 0.08)
    return tone(n, 660, 20) * 0.35


def growl():
    n = int(SR * 0.4)
    t = np.arange(n) / SR
    base = np.sin(2 * math.pi * (90 + 20 * np.sin(2 * math.pi * 8 * t)) * t)
    grit = lowpass(noise(n, 8), 0.15)
    return (base * 0.4 + grit * 0.35) * env(n, 0.04, 0.12) * np.exp(-1.5 * t)


def telegraph():
    n = int(SR * 0.18)
    return (tone(n, 180, 8) * 0.4 + tone(n, 90, 6) * 0.3) * env(n, 0.01, 0.06)


def death():
    n = int(SR * 0.55)
    t = np.arange(n) / SR
    fall = np.sin(2 * math.pi * (180 - 90 * t) * t) * np.exp(-3 * t)
    return (fall * 0.4 + lowpass(noise(n, 15), 0.1) * np.exp(-4 * t) * 0.3) * env(n, 0.02, 0.15)


def campfire_loop():
    n = int(SR * 2.0)
    t = np.arange(n) / SR
    bed = lowpass(noise(n, 2), 0.06) * 0.35
    crack = np.zeros(n)
    rng = np.random.default_rng(44)
    for _ in range(18):
        i = int(rng.integers(0, n - 400))
        burst = int(rng.integers(80, 280))
        crack[i : i + burst] += noise(burst, int(rng.integers(1, 999))) * np.linspace(0.5, 0, burst)
    # Crossfade ends for a loop.
    fade = int(SR * 0.08)
    w = np.linspace(0, 1, fade)
    out = bed + crack * 0.45
    out[:fade] = out[:fade] * w + out[-fade:] * (1 - w)
    out[-fade:] = out[:fade]
    return out * 0.7


def wind_loop():
    n = int(SR * 3.0)
    bed = lowpass(noise(n, 19), 0.03) * 0.45
    fade = int(SR * 0.12)
    w = np.linspace(0, 1, fade)
    bed[:fade] = bed[:fade] * w + bed[-fade:] * (1 - w)
    bed[-fade:] = bed[:fade]
    return bed


def main():
    write_wav("sword.wav", sword())
    write_wav("hit.wav", hit())
    write_wav("firebrand.wav", firebrand())
    write_wav("mend.wav", mend())
    write_wav("dash.wav", dash())
    write_wav("footstep.wav", footstep())
    write_wav("ui.wav", ui())
    write_wav("growl.wav", growl())
    write_wav("telegraph.wav", telegraph())
    write_wav("death.wav", death())
    write_wav("campfire.wav", campfire_loop())
    write_wav("wind.wav", wind_loop())


if __name__ == "__main__":
    main()
