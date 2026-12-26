#!/usr/bin/env python3
"""Generates every sound effect and music loop of the game by synthesis.

Nothing is sampled: oscillators, noise, filters and envelopes only, so all the
audio is original and free of third-party licences (see
docs/design/audio-licenses.md). The output is deterministic (fixed seeds).

Writes:
  game/assets/audio/sfx/*.wav      short effects (16-bit mono, 44.1 kHz)
  game/assets/audio/loops/*.ogg    looping effects (laser, black hole...)
  game/assets/audio/music/*.ogg    synthwave loops, one per stage + menu + boss
  game/data/audio/sound_bank.tres  the SoundBank the Audio autoload reads

Needs: python3, numpy, scipy, ffmpeg (with libvorbis) in PATH.
Run from the repository root:  python3 tools/audio/generate_audio.py
Only effects:                   python3 tools/audio/generate_audio.py --no-music
"""

from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import wave
import zlib

import numpy as np
from scipy import signal

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GAME = os.path.join(ROOT, "game")
SFX_DIR = os.path.join(GAME, "assets", "audio", "sfx")
LOOP_DIR = os.path.join(GAME, "assets", "audio", "loops")
MUSIC_DIR = os.path.join(GAME, "assets", "audio", "music")
BANK_PATH = os.path.join(GAME, "data", "audio", "sound_bank.tres")

rng = np.random.default_rng(1985)


# ---------------------------------------------------------------- basics

def t_axis(duration: float) -> np.ndarray:
    return np.arange(int(duration * SR)) / SR


def phase_of(freq) -> np.ndarray:
    """Phase (cycles) of a constant or time-varying frequency."""
    return np.cumsum(np.asarray(freq, dtype=np.float64)) / SR


def sine(freq, n: int | None = None) -> np.ndarray:
    freq = _as_curve(freq, n)
    return np.sin(2 * np.pi * phase_of(freq))


def saw(freq, n: int | None = None) -> np.ndarray:
    freq = _as_curve(freq, n)
    p = phase_of(freq) % 1.0
    return 2.0 * p - 1.0


def square(freq, n: int | None = None, duty: float = 0.5) -> np.ndarray:
    freq = _as_curve(freq, n)
    p = phase_of(freq) % 1.0
    return np.where(p < duty, 1.0, -1.0)


def triangle(freq, n: int | None = None) -> np.ndarray:
    freq = _as_curve(freq, n)
    p = phase_of(freq) % 1.0
    return 4.0 * np.abs(p - 0.5) - 1.0


def noise(n: int) -> np.ndarray:
    return rng.uniform(-1.0, 1.0, n)


def _as_curve(freq, n):
    if np.isscalar(freq):
        return np.full(n, float(freq))
    return np.asarray(freq, dtype=np.float64)


def sweep(a: float, b: float, n: int, curve: float = 1.0) -> np.ndarray:
    """From a to b over n samples; curve > 1 falls fast then slow (exponential feel)."""
    x = np.linspace(0.0, 1.0, n) ** curve
    return a + (b - a) * x


def exp_sweep(a: float, b: float, n: int) -> np.ndarray:
    return a * (b / a) ** np.linspace(0.0, 1.0, n)


def env_adsr(n: int, attack: float, decay: float, sustain: float, release: float) -> np.ndarray:
    a = int(attack * SR)
    d = int(decay * SR)
    r = int(release * SR)
    s = max(0, n - a - d - r)
    parts = [np.linspace(0, 1, a, endpoint=False) if a else np.zeros(0),
             np.linspace(1, sustain, d, endpoint=False) if d else np.zeros(0),
             np.full(s, sustain),
             np.linspace(sustain, 0, r) if r else np.zeros(0)]
    e = np.concatenate(parts)
    if e.size < n:
        e = np.pad(e, (0, n - e.size))
    return e[:n]


def env_exp(n: int, decay: float, attack: float = 0.002) -> np.ndarray:
    """Fast attack, exponential decay (decay = seconds to ~-60 dB)."""
    t = np.arange(n) / SR
    e = np.exp(-6.9 * t / max(decay, 1e-4))
    a = int(attack * SR)
    if a > 0:
        e[:a] *= np.linspace(0, 1, a)
    return e


def lowpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    cutoff = min(cutoff, SR * 0.45)
    sos = signal.butter(order, cutoff, "low", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def highpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
    sos = signal.butter(order, cutoff, "high", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def bandpass(x: np.ndarray, low: float, high: float, order: int = 2) -> np.ndarray:
    sos = signal.butter(order, [low, min(high, SR * 0.45)], "band", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def lowpass_sweep(x: np.ndarray, cutoffs: np.ndarray, block: int = 256, q_order: int = 2) -> np.ndarray:
    """Time-varying low-pass: new coefficients every block, state carried over."""
    out = np.empty_like(x)
    zi = None
    for start in range(0, x.size, block):
        c = float(np.clip(cutoffs[min(start, cutoffs.size - 1)], 30.0, SR * 0.45))
        sos = signal.butter(q_order, c, "low", fs=SR, output="sos")
        if zi is None:
            zi = np.zeros((sos.shape[0], 2))
        out[start:start + block], zi = signal.sosfilt(sos, x[start:start + block], zi=zi)
    return out


def comb(x: np.ndarray, delay: float, feedback: float) -> np.ndarray:
    d = max(1, int(delay * SR))
    a = np.zeros(d + 1)
    a[0] = 1.0
    a[d] = -feedback
    return signal.lfilter([1.0], a, x)


def allpass(x: np.ndarray, delay: float, g: float) -> np.ndarray:
    d = max(1, int(delay * SR))
    b = np.zeros(d + 1)
    a = np.zeros(d + 1)
    b[0] = -g
    b[d] = 1.0
    a[0] = 1.0
    a[d] = -g
    return signal.lfilter(b, a, x)


def reverb(x: np.ndarray, size: float = 1.0, damping: float = 5000.0) -> np.ndarray:
    """Small Schroeder reverb (wet only)."""
    combs = [0.0297, 0.0371, 0.0411, 0.0437]
    fb = [0.80, 0.78, 0.76, 0.74]
    wet = sum(comb(x, d * size, f) for d, f in zip(combs, fb)) / 4.0
    wet = allpass(wet, 0.005, 0.7)
    wet = allpass(wet, 0.0017, 0.7)
    return lowpass(wet, damping)


def echo(x: np.ndarray, delay: float, feedback: float, tone: float = 4000.0) -> np.ndarray:
    return lowpass(comb(x, delay, feedback) - x, tone)


def bitcrush(x: np.ndarray, bits: int = 8, hold: int = 2) -> np.ndarray:
    steps = 2 ** (bits - 1)
    y = np.round(x * steps) / steps
    if hold > 1:
        y = np.repeat(y[::hold], hold)[: x.size]
    return y


def drive(x: np.ndarray, amount: float) -> np.ndarray:
    return np.tanh(x * amount) / np.tanh(amount)


def fit(x: np.ndarray, n: int) -> np.ndarray:
    if x.size >= n:
        return x[:n]
    return np.pad(x, (0, n - x.size))


def mix(*parts: np.ndarray) -> np.ndarray:
    n = max(p.size for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: p.size] += p
    return out


def normalize(x: np.ndarray, peak: float = 0.9) -> np.ndarray:
    m = np.max(np.abs(x))
    return x if m == 0 else x * (peak / m)


def fade_out(x: np.ndarray, seconds: float = 0.01) -> np.ndarray:
    n = min(x.size, int(seconds * SR))
    if n > 0:
        x = x.copy()
        x[-n:] *= np.linspace(1, 0, n)
    return x


def at(x: np.ndarray, offset: float, total: int) -> np.ndarray:
    out = np.zeros(total)
    s = int(offset * SR)
    if s < total:
        e = min(total, s + x.size)
        out[s:e] = x[: e - s]
    return out


def note_hz(semitones_from_a4: float) -> float:
    return 440.0 * 2.0 ** (semitones_from_a4 / 12.0)


def midi_hz(m: float) -> float:
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


# ---------------------------------------------------------------- building blocks

def zap(f0: float, f1: float, dur: float, wave_fn=square, duty: float = 0.5, curve: float = 0.35) -> np.ndarray:
    n = int(dur * SR)
    f = exp_sweep(f0, f1, n) if curve is None else sweep(f0, f1, n, curve)
    if wave_fn is square:
        tone = square(f, duty=duty)
    else:
        tone = wave_fn(f)
    return tone * env_exp(n, dur)


def explosion(dur: float, cutoff0: float, cutoff1: float, thump_hz: float, crackle: float = 0.3) -> np.ndarray:
    n = int(dur * SR)
    body = lowpass_sweep(noise(n), exp_sweep(cutoff0, cutoff1, n)) * env_exp(n, dur, 0.001)
    thump = sine(exp_sweep(thump_hz, thump_hz * 0.35, n)) * env_exp(n, dur * 0.5)
    sparks = highpass(noise(n), 3000) * (rng.uniform(0, 1, n) > 0.985) * env_exp(n, dur * 0.6) * crackle * 4
    return drive(body * 1.4 + thump * 0.9 + sparks, 1.6)


def growl_voice(dur: float, f0: float, vowels: list[tuple[float, float, float]],
                vibrato: float = 6.0, rough: float = 0.4, pitch_end: float = 1.0) -> np.ndarray:
    """A synthetic monster voice: rough glottal buzz through moving formants."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    pitch = f0 * sweep(1.0, pitch_end, n) * (1.0 + 0.03 * np.sin(2 * np.pi * vibrato * t))
    pitch *= 1.0 + rough * 0.08 * lowpass(noise(n), 40) * 10  # jitter
    buzz = saw(pitch) * 0.6 + square(pitch * 0.5, duty=0.3) * 0.4
    buzz *= 1.0 + rough * np.sin(2 * np.pi * 31.0 * t)  # ring-mod growl
    out = np.zeros(n)
    k = len(vowels) - 1
    seg = n // max(1, k) if k else n
    # Formants morph between the given vowels (F1, F2, F3).
    for idx in range(max(1, k)):
        a = vowels[idx]
        b = vowels[min(idx + 1, k)]
        s0 = idx * seg
        s1 = n if idx == max(1, k) - 1 else (idx + 1) * seg
        chunk = buzz[s0:s1]
        m = chunk.size
        for f_index, gain in zip(range(3), (1.0, 0.7, 0.35)):
            centers = sweep(a[f_index], b[f_index], m)
            mid = float(np.mean(centers))
            out[s0:s1] += bandpass(chunk, mid * 0.75, mid * 1.3) * gain
    out += lowpass(buzz, 220) * 0.5
    return drive(out, 2.5)


def chime(freqs: list[float], dur: float, spacing: float, tone=triangle, decay: float = 0.35) -> np.ndarray:
    total = int((dur + spacing * len(freqs)) * SR)
    out = np.zeros(total)
    for i, f in enumerate(freqs):
        n = int(dur * SR)
        v = (tone(f, n) * 0.7 + sine(f * 2, n) * 0.3) * env_exp(n, decay)
        out += at(v, i * spacing, total)
    return out


# ---------------------------------------------------------------- sound effects

def sfx_shot() -> np.ndarray:
    a = zap(1500, 420, 0.11, square, duty=0.25, curve=0.3)
    b = zap(3000, 900, 0.05, saw, curve=0.5) * 0.3
    click = highpass(noise(int(0.012 * SR)), 2500) * env_exp(int(0.012 * SR), 0.012) * 0.5
    return lowpass(mix(a, b, click), 7000)


def sfx_shot_charged() -> np.ndarray:
    n = int(0.32 * SR)
    f = exp_sweep(700, 90, n)
    body = (saw(f) * 0.6 + square(f * 1.01, duty=0.4) * 0.5) * env_exp(n, 0.32)
    sub = sine(exp_sweep(160, 45, n)) * env_exp(n, 0.25)
    hiss = highpass(noise(n), 4000) * env_exp(n, 0.08) * 0.4
    return drive(lowpass(body, 3500) + sub + hiss, 2.0)


def sfx_drone_shot() -> np.ndarray:
    n = int(0.28 * SR)
    whoosh = bandpass(noise(n), 600, 5000) * env_adsr(n, 0.01, 0.05, 0.6, 0.2)
    whoosh = lowpass_sweep(whoosh, exp_sweep(1500, 7000, n))
    tone = sine(exp_sweep(320, 900, n)) * env_exp(n, 0.2) * 0.4
    thump = sine(exp_sweep(120, 60, int(0.08 * SR))) * env_exp(int(0.08 * SR), 0.08)
    return mix(whoosh * 0.8, tone, thump * 0.6)


def sfx_hit() -> np.ndarray:
    n = int(0.06 * SR)
    tick = bandpass(noise(n), 900, 4500) * env_exp(n, 0.04)
    knock = sine(exp_sweep(420, 160, n)) * env_exp(n, 0.05)
    return mix(tick * 0.7, knock)


def sfx_hit_guard() -> np.ndarray:
    n = int(0.22 * SR)
    partials = [1870, 2790, 4150, 5600]
    ring = sum(sine(f, n) * g for f, g in zip(partials, (1.0, 0.6, 0.4, 0.25)))
    return ring * env_exp(n, 0.2) * 0.5 + bandpass(noise(n), 2000, 8000) * env_exp(n, 0.02)


def sfx_hit_wall() -> np.ndarray:
    n = int(0.04 * SR)
    return lowpass(noise(n), 1800) * env_exp(n, 0.03)


def sfx_ricochet() -> np.ndarray:
    n = int(0.2 * SR)
    ping = sine(exp_sweep(2600, 1500, n)) * env_exp(n, 0.18)
    ping += sine(exp_sweep(3900, 2300, n)) * env_exp(n, 0.1) * 0.4
    tick = highpass(noise(int(0.01 * SR)), 3000) * 0.6
    return mix(ping * 0.6, tick)


def sfx_fragment() -> np.ndarray:
    n = int(0.08 * SR)
    pops = np.zeros(n)
    for o in (0.0, 0.018, 0.035):
        m = int(0.03 * SR)
        pops += at(zap(2200, 900, 0.03, square, duty=0.5, curve=0.5), o, n)
    return pops * 0.6


def sfx_chain_zap() -> np.ndarray:
    n = int(0.22 * SR)
    # Random-rate square bursts: crackling electricity.
    freq = np.repeat(rng.uniform(300, 2400, n // 220 + 1), 220)[:n]
    crackle = square(freq, duty=0.5) * (rng.uniform(0, 1, n) > 0.35)
    crackle = bandpass(crackle, 400, 9000)
    hum = saw(np.full(n, 120.0)) * 0.3
    return drive((crackle * 0.7 + hum) * env_adsr(n, 0.002, 0.05, 0.6, 0.12), 2.0)


def sfx_laser_hit() -> np.ndarray:
    n = int(0.09 * SR)
    sizzle = highpass(noise(n), 3500) * (0.5 + 0.5 * square(np.full(n, 90.0)))
    return sizzle * env_adsr(n, 0.004, 0.02, 0.5, 0.05) * 0.7


def sfx_enemy_shot() -> np.ndarray:
    n = int(0.1 * SR)
    f = exp_sweep(520, 260, n)
    fm = np.sin(2 * np.pi * phase_of(f + 180 * sine(f * 1.5)))
    return lowpass(fm, 3000) * env_exp(n, 0.1) * 0.8


def sfx_enemy_beam() -> np.ndarray:
    n = int(0.55 * SR)
    t = np.arange(n) / SR
    f = exp_sweep(180, 720, n) * (1.0 + 0.04 * np.sin(2 * np.pi * 22 * t))
    tone = saw(f) * 0.5 + square(f * 1.5, duty=0.3) * 0.3
    return lowpass_sweep(tone, exp_sweep(600, 6000, n)) * env_adsr(n, 0.05, 0.1, 0.8, 0.12)


def sfx_enemy_death(seed_shift: int) -> np.ndarray:
    global rng
    rng = np.random.default_rng(300 + seed_shift)
    boom = explosion(0.32 + 0.04 * seed_shift, 5000, 300, 170 - 15 * seed_shift)
    blip = zap(900 + 150 * seed_shift, 200, 0.12, square, duty=0.5, curve=0.4) * 0.35
    return mix(boom, blip)


def sfx_enemy_death_big() -> np.ndarray:
    a = explosion(0.8, 3500, 120, 110, crackle=0.6)
    b = at(explosion(0.5, 6000, 400, 90), 0.06, int(0.9 * SR))
    return mix(a, b * 0.6)


def sfx_enemy_warp() -> np.ndarray:
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    f = exp_sweep(200, 1600, n)
    shimmer = sine(f) * (0.6 + 0.4 * np.sin(2 * np.pi * 30 * t)) + sine(f * 1.5) * 0.3
    return shimmer * env_adsr(n, 0.2, 0.05, 0.6, 0.1) * 0.5


def sfx_boss_roar() -> np.ndarray:
    n = int(2.0 * SR)
    voice = growl_voice(1.8, 68.0, [(400, 900, 2400), (750, 1150, 2600), (500, 850, 2400), (350, 700, 2300)],
                        vibrato=5.0, rough=0.6, pitch_end=0.8)
    rumble = lowpass(noise(n), 160) * env_adsr(n, 0.3, 0.4, 0.6, 0.8) * 2.0
    voice = fit(voice * env_adsr(voice.size, 0.15, 0.3, 0.8, 0.5), n)
    tail = reverb(voice, 1.4, 3000) * 0.5
    robot = bitcrush(voice, 10, 3) * 0.25
    return mix(voice, rumble, tail, robot)


def sfx_boss_phase() -> np.ndarray:
    n = int(1.4 * SR)
    voice = growl_voice(1.1, 95.0, [(700, 1200, 2700), (800, 1300, 2800), (450, 800, 2300)],
                        vibrato=9.0, rough=0.8, pitch_end=1.25)
    voice = voice * env_adsr(voice.size, 0.05, 0.2, 0.8, 0.4)
    screech = saw(exp_sweep(900, 2200, int(0.6 * SR))) * env_adsr(int(0.6 * SR), 0.1, 0.1, 0.6, 0.3)
    screech = bandpass(screech, 1200, 5000) * 0.25
    return mix(fit(voice, n), at(screech, 0.2, n), reverb(fit(voice, n), 1.2) * 0.4)


def sfx_boss_hit() -> np.ndarray:
    n = int(0.12 * SR)
    clang = (sine(310, n) + sine(523, n) * 0.6 + sine(1120, n) * 0.3) * env_exp(n, 0.11)
    knock = lowpass(noise(n), 1200) * env_exp(n, 0.03)
    return mix(clang * 0.5, knock * 0.8)


def sfx_boss_warn() -> np.ndarray:
    n = int(0.24 * SR)
    a = square(np.full(n, 880.0), duty=0.5) * env_adsr(n, 0.005, 0.02, 0.7, 0.05)
    b = square(np.full(n, 660.0), duty=0.5) * env_adsr(n, 0.005, 0.02, 0.7, 0.05)
    half = n // 2
    tone = np.concatenate([a[:half], b[half:]])
    return lowpass(tone, 4000) * 0.4


def sfx_boss_death() -> np.ndarray:
    total = int(3.2 * SR)
    out = np.zeros(total)
    for i in range(7):
        boom = explosion(0.6 + rng.uniform(0, 0.4), 5000, 200, 90 + rng.uniform(0, 60), crackle=0.6)
        out += at(boom * (0.6 + 0.08 * i), 0.18 * i + rng.uniform(0, 0.05), total)
    voice = growl_voice(1.6, 80.0, [(750, 1150, 2600), (500, 800, 2300), (300, 600, 2200)],
                        vibrato=4.0, rough=0.7, pitch_end=0.45)
    voice *= env_adsr(voice.size, 0.05, 0.3, 0.8, 0.9)
    final = explosion(2.0, 2500, 60, 60, crackle=0.8)
    out += at(voice * 0.7, 0.1, total) + at(final * 1.2, 1.2, total)
    return out + reverb(out, 1.6, 2500) * 0.35


def sfx_player_hurt() -> np.ndarray:
    n = int(0.3 * SR)
    crunch = drive(lowpass(noise(n), 2500) * env_exp(n, 0.15), 3.0)
    alarm = square(exp_sweep(600, 300, n), duty=0.5) * env_exp(n, 0.25) * 0.4
    return mix(crunch * 0.8, lowpass(alarm, 3000))


def sfx_player_death() -> np.ndarray:
    total = int(1.8 * SR)
    boom = explosion(1.2, 4000, 80, 80, crackle=0.7)
    fall = saw(exp_sweep(900, 40, int(1.5 * SR))) * env_adsr(int(1.5 * SR), 0.01, 0.2, 0.7, 0.8)
    fall = lowpass_sweep(fall, exp_sweep(5000, 200, fall.size)) * 0.4
    out = mix(fit(boom, total), fit(fall, total))
    return out + reverb(out, 1.3) * 0.3


def sfx_shield_block() -> np.ndarray:
    n = int(0.3 * SR)
    t = np.arange(n) / SR
    f = exp_sweep(300, 900, n)
    tone = sine(f) * (0.7 + 0.3 * np.sin(2 * np.pi * 40 * t)) + sine(f * 2.01) * 0.3
    return tone * env_exp(n, 0.28) * 0.6 + highpass(noise(n), 5000) * env_exp(n, 0.03) * 0.3


def sfx_crit_hit() -> np.ndarray:
    """Critical hit: a hard metallic snap with a bright ping on top."""
    n = int(0.26 * SR)
    snap = highpass(noise(n), 2500) * env_exp(n, 0.018)
    punch = sine(exp_sweep(420, 110, n)) * env_exp(n, 0.06)
    ping = (sine(1975.0, n) + 0.6 * sine(2960.0, n) + 0.3 * sine(4435.0, n)) * env_exp(n, 0.12)
    return drive(snap * 0.7 + punch * 0.9, 1.6) * 0.7 + ping * 0.35


def sfx_shield_break() -> np.ndarray:
    """Shield gone: glass bursting over a falling tone."""
    n = int(0.6 * SR)
    fall = sine(exp_sweep(1100, 140, n)) * env_exp(n, 0.2) + saw(exp_sweep(550, 70, n)) * env_exp(n, 0.16) * 0.3
    out = fall * 0.6 + highpass(noise(n), 3500) * env_exp(n, 0.07) * 0.6
    for i, f in enumerate((3100.0, 4200.0, 2600.0, 3700.0, 5100.0)):
        m = int(0.12 * SR)
        out = out + at(sine(f, m) * env_exp(m, 0.04), 0.03 + 0.045 * i, n) * 0.22
    return out + fit(reverb(out, 0.6), n) * 0.2


def sfx_shield_recharge() -> np.ndarray:
    """One shield point back: a soft rising hum that locks with a chime."""
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    rise = sine(exp_sweep(260, 780, n)) * np.clip(t / 0.25, 0, 1) * np.clip((0.45 - t) / 0.2, 0, 1)
    m = int(0.22 * SR)
    lock = (sine(1174.7, m) + 0.4 * sine(2349.3, m)) * env_exp(m, 0.09)
    return rise * 0.4 + at(lock, 0.22, n) * 0.5


def sfx_bullet_portal() -> np.ndarray:
    """A bullet goes through a wall: a quick swallow and its mirror image."""
    n = int(0.13 * SR)
    swallow = sine(exp_sweep(900, 260, n)) * env_adsr(n, 0.005, 0.03, 0.7, 0.05)
    total = int(0.3 * SR)
    out = fit(swallow, total) + at(swallow[::-1], 0.12, total)
    return out * 0.7 + fit(bandpass(noise(total), 800, 3000), total) * env_exp(total, 0.1) * 0.15


def sfx_bullet_well() -> np.ndarray:
    """Small singularity: a deep warble that sucks inwards and closes."""
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    body = sine(exp_sweep(180, 48, n) * (1.0 + 0.12 * np.sin(2 * np.pi * 11 * t)))
    air = lowpass_sweep(noise(n), exp_sweep(3000, 150, n)) * 0.5
    return (body + air) * np.clip(t / 0.05, 0, 1) * np.clip((0.9 - t) / 0.35, 0, 1)


def sfx_bullet_split() -> np.ndarray:
    """A bullet divides: two wet little pops, the second one higher."""
    total = int(0.16 * SR)
    n = int(0.07 * SR)
    pop = sine(exp_sweep(320, 900, n)) * env_exp(n, 0.025)
    pop2 = sine(exp_sweep(480, 1350, n)) * env_exp(n, 0.025)
    return fit(pop, total) + at(pop2, 0.05, total) * 0.8


def sfx_web_burn() -> np.ndarray:
    """An enemy crosses a laser beam: a short electric sizzle."""
    n = int(0.12 * SR)
    t = np.arange(n) / SR
    buzz = square(1250.0, n, 0.3) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 95 * t)))
    return lowpass(buzz, 5000) * env_exp(n, 0.05) * 0.5 + highpass(noise(n), 5000) * env_exp(n, 0.04) * 0.35


def sfx_fire_burn() -> np.ndarray:
    """Embers burning an enemy: a breath of flame with crackles."""
    n = int(0.28 * SR)
    flame = bandpass(noise(n), 250, 1800) * env_adsr(n, 0.02, 0.06, 0.5, 0.16)
    crackle = highpass(noise(n), 3000) * (np.random.default_rng(196).random(n) > 0.994) * 2.5
    return flame + lowpass(crackle, 7000) * env_exp(n, 0.18)


def sfx_heal() -> np.ndarray:
    notes = [midi_hz(m) for m in (72, 76, 79, 84)]
    return chime(notes, 0.35, 0.05, sine, 0.3) * 0.5


def sfx_card_play() -> np.ndarray:
    n = int(0.3 * SR)
    whoosh = lowpass_sweep(bandpass(noise(n), 500, 8000), exp_sweep(800, 9000, n)) * env_adsr(n, 0.08, 0.05, 0.4, 0.15)
    ding = chime([midi_hz(84), midi_hz(91)], 0.3, 0.04, triangle, 0.25)
    return mix(whoosh * 0.6, at(ding, 0.06, int(0.45 * SR)) * 0.6)


def sfx_card_reject() -> np.ndarray:
    n = int(0.18 * SR)
    buzz = square(np.full(n, 110.0), duty=0.5) + square(np.full(n, 116.0), duty=0.5)
    return lowpass(buzz, 1200) * env_adsr(n, 0.005, 0.02, 0.8, 0.05) * 0.35


def sfx_item_pickup() -> np.ndarray:
    notes = [midi_hz(m) for m in (69, 73, 76, 81, 85)]
    arp = chime(notes, 0.25, 0.045, lambda f, n: square(np.full(n, f), duty=0.25), 0.2) * 0.35
    sparkle = highpass(noise(int(0.5 * SR)), 6000) * env_exp(int(0.5 * SR), 0.4) * 0.15
    return mix(arp, sparkle)


def sfx_scrap_pickup() -> np.ndarray:
    n = int(0.07 * SR)
    a = square(np.full(n // 2, 1320.0), duty=0.5)
    b = square(np.full(n - n // 2, 1980.0), duty=0.5)
    return np.concatenate([a, b]) * env_exp(n, 0.07) * 0.3


def sfx_floor_start() -> np.ndarray:
    total = int(1.3 * SR)
    chord = [midi_hz(m) for m in (50, 57, 62, 65, 69)]
    n = int(1.0 * SR)
    stab = sum(saw(np.full(n, f * d)) for f in chord for d in (0.996, 1.004)) / 10.0
    stab = lowpass_sweep(stab, exp_sweep(6000, 500, n)) * env_adsr(n, 0.005, 0.25, 0.4, 0.6)
    kick = sine(exp_sweep(150, 40, int(0.3 * SR))) * env_exp(int(0.3 * SR), 0.3)
    out = mix(fit(stab, total), fit(kick, total) * 0.8)
    return out + reverb(out, 1.2) * 0.35


def sfx_wave_clear() -> np.ndarray:
    notes = [midi_hz(m) for m in (62, 66, 69, 74, 78, 81)]
    arp = chime(notes, 0.4, 0.07, lambda f, n: saw(np.full(n, f)) * 0.5 + square(np.full(n, f), 0.5) * 0.3, 0.35)
    arp = lowpass(arp, 5000)
    return arp + echo(arp, 0.21, 0.35) * 0.4


def sfx_reward_claim() -> np.ndarray:
    chord = [midi_hz(m) for m in (64, 68, 71, 76)]
    n = int(0.7 * SR)
    pad = sum(triangle(np.full(n, f)) for f in chord) / 4
    return pad * env_adsr(n, 0.01, 0.2, 0.4, 0.4) * 0.6 + fit(chime([midi_hz(88)], 0.4, 0, sine, 0.3), n) * 0.3


def sfx_event_alarm() -> np.ndarray:
    total = int(1.2 * SR)
    out = np.zeros(total)
    for i in range(3):
        n = int(0.3 * SR)
        f = sweep(700, 1100, n, 1.0)
        tone = (saw(f) * 0.5 + square(f, duty=0.5) * 0.3) * env_adsr(n, 0.01, 0.05, 0.8, 0.08)
        out += at(lowpass(tone, 4000), i * 0.36, total)
    return out * 0.5 + reverb(out, 0.8) * 0.2


def sfx_event_success() -> np.ndarray:
    notes = [midi_hz(m) for m in (67, 71, 74, 79)]
    arp = chime(notes, 0.5, 0.09, triangle, 0.45)
    return arp + echo(arp, 0.18, 0.3) * 0.3


def sfx_event_fail() -> np.ndarray:
    total = int(1.0 * SR)
    out = np.zeros(total)
    for i, m in enumerate((60, 57, 52)):
        n = int(0.35 * SR)
        f = midi_hz(m)
        tone = (saw(np.full(n, f)) + saw(np.full(n, f * 1.01))) * 0.4 * env_adsr(n, 0.01, 0.1, 0.6, 0.2)
        out += at(lowpass(tone, 1800), i * 0.2, total)
    return out


def sfx_meteor_crack() -> np.ndarray:
    n = int(0.35 * SR)
    crack = lowpass(noise(n), 2500) * env_exp(n, 0.25)
    grains = bandpass(noise(n), 800, 3000) * (rng.uniform(0, 1, n) > 0.97) * env_exp(n, 0.3) * 3
    thud = sine(exp_sweep(110, 50, n)) * env_exp(n, 0.2)
    return drive(crack + grains * 0.5 + thud, 1.5)


def sfx_merchant_arrive() -> np.ndarray:
    total = int(1.5 * SR)
    out = np.zeros(total)
    for i, m in enumerate((64, 71, 76)):
        n = int(0.9 * SR)
        f = midi_hz(m)
        horn = (saw(np.full(n, f)) + saw(np.full(n, f * 1.005))) * 0.3
        out += at(lowpass(horn, 2500) * env_adsr(n, 0.08, 0.2, 0.6, 0.5), i * 0.15, total)
    return out + reverb(out, 1.2) * 0.3


def sfx_portal() -> np.ndarray:
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    whirl = bandpass(noise(n), 300, 6000)
    whirl = lowpass_sweep(whirl, exp_sweep(300, 9000, n)) * (0.6 + 0.4 * np.sin(2 * np.pi * sweep(4, 20, n) * t))
    tone = sine(exp_sweep(100, 1400, n)) * 0.4
    return (whirl * 0.7 + tone) * env_adsr(n, 0.3, 0.1, 0.8, 0.3)


def sfx_crystal() -> np.ndarray:
    return chime([midi_hz(88), midi_hz(95)], 0.25, 0.04, sine, 0.22) * 0.5


def sfx_decision_open() -> np.ndarray:
    n = int(1.8 * SR)
    chord = [midi_hz(m) for m in (45, 52, 57, 60, 64)]
    pad = sum(saw(np.full(n, f * d)) for f in chord for d in (0.995, 1.005)) / 10
    pad = lowpass_sweep(pad, exp_sweep(300, 2500, n)) * env_adsr(n, 0.6, 0.3, 0.7, 0.8)
    bell = at(chime([midi_hz(81)], 1.0, 0, sine, 0.9), 0.4, n) * 0.25
    out = pad + bell
    return out + reverb(out, 1.5) * 0.5


# Punch card machine: the codex and the end-of-run report (Juan, 2026-12-21).

def _clack(freq: float = 1800.0, dur: float = 0.045) -> np.ndarray:
    n = int(dur * SR)
    snap = bandpass(noise(n), freq * 0.5, freq * 1.6) * env_exp(n, dur, 0.0005) * 2.0
    return snap + sine(exp_sweep(240, 110, n)) * env_exp(n, dur) * 0.7


def _clacks(parts: list[tuple[float, np.ndarray, float]], dur: float) -> np.ndarray:
    n = int(dur * SR)
    out = np.zeros(n)
    for offset, sound, gain in parts:
        out += at(sound, offset, n) * gain
    return fade_out(out)


def sfx_report_tick() -> np.ndarray:
    return _clack(1700)


def sfx_report_bars() -> np.ndarray:
    return _clacks([(k * 0.05, _clack(1100 + k * 60, 0.03), 0.6 + 0.02 * k) for k in range(20)], 1.1)


def sfx_report_stamp() -> np.ndarray:
    thud = explosion(0.35, 1400, 90, 70, 0.05) * 1.3
    ring = chime([196, 294], 0.6, 0.0, square, 0.3) * 0.25
    return fade_out(mix(thud, _clack(700, 0.12) * 1.4, at(ring, 0.05, int(0.8 * SR))))


def sfx_map_unfold() -> np.ndarray:
    folds = []
    for i, offset in enumerate((0.0, 0.11, 0.2, 0.28)):
        n = int(0.12 * SR)
        paper = bandpass(noise(n), 900 + i * 350, 5200) * env_adsr(n, 0.02, 0.04, 0.4, 0.05)
        folds.append((offset, paper, 0.8 - i * 0.1))
    folds.append((0.34, _clack(900, 0.08), 0.7))
    return _clacks(folds, 0.5)


def sfx_codex_open() -> np.ndarray:
    return _clacks([(0.0, _clack(600, 0.12), 1.2), (0.13, _clack(1400), 0.8), (0.2, _clack(1900), 0.8), (0.27, _clack(2400), 0.8)], 0.42)


def sfx_codex_move() -> np.ndarray:
    return _clacks([(0.0, _clack(2200, 0.03), 0.9), (0.045, _clack(1300, 0.03), 0.6)], 0.09)


def sfx_codex_find() -> np.ndarray:
    punches = [(k * 0.028, _clack(1200 + k * 90, 0.03), 0.6) for k in range(7)]
    bell = chime([440, 660], 0.45, 0.08, square, 0.3) * 0.4
    return _clacks(punches + [(0.21, _clack(700, 0.1), 1.1), (0.22, bell, 1.0)], 0.85)


def sfx_ui_hover() -> np.ndarray:
    n = int(0.03 * SR)
    return sine(np.full(n, 2400.0)) * env_exp(n, 0.03) * 0.3


def sfx_ui_click() -> np.ndarray:
    n = int(0.08 * SR)
    a = square(np.full(n, 1200.0), duty=0.5) * env_exp(n, 0.06)
    b = sine(exp_sweep(800, 1600, n)) * env_exp(n, 0.08)
    return lowpass(a * 0.3 + b * 0.5, 6000)


def sfx_ui_back() -> np.ndarray:
    n = int(0.1 * SR)
    return sine(exp_sweep(1400, 600, n)) * env_exp(n, 0.1) * 0.5


def sfx_menu_open() -> np.ndarray:
    """The menu powers up: a low hum opening its filter and a rising glass arpeggio."""
    n = int(2.2 * SR)
    hum = sum(saw(np.full(n, midi_hz(m) * d)) for m in (33, 45, 52) for d in (0.996, 1.004)) / 6
    hum = lowpass_sweep(hum, exp_sweep(120, 2200, n)) * env_adsr(n, 0.7, 0.4, 0.5, 0.9)
    bells = at(chime([midi_hz(m) for m in (69, 76, 81, 88)], 0.9, 0.11, sine, 0.7), 0.55, n) * 0.22
    out = hum * 0.7 + bells
    return out + reverb(out, 1.6) * 0.4


def sfx_menu_travel() -> np.ndarray:
    """The ship changes course on the menu: a short puff of thrusters and a soft radar ping."""
    n = int(0.42 * SR)
    puff = lowpass_sweep(noise(n), exp_sweep(2600, 260, n)) * env_adsr(n, 0.03, 0.1, 0.35, 0.22)
    ping = sine(np.full(n, midi_hz(81))) * env_exp(n, 0.14) + sine(np.full(n, midi_hz(88))) * env_exp(n, 0.09) * 0.4
    return puff * 0.5 + ping * 0.28


def sfx_menu_gate() -> np.ndarray:
    """The ship dives into the big gate: the field charges, swallows it and leaves a tail."""
    n = int(1.7 * SR)
    t = np.arange(n) / SR
    rise = int(0.55 * SR)
    charge = np.zeros(n)
    f = exp_sweep(70, 900, rise)
    charge[:rise] = (saw(f) * 0.4 + sine(f * 2.0) * 0.3) * np.linspace(0.05, 1.0, rise) ** 1.6
    charge = lowpass(charge, 3500) * (0.75 + 0.25 * np.sin(2 * np.pi * 17 * t))
    boom_n = n - rise
    boom = drive(sine(exp_sweep(150, 32, boom_n)) * env_exp(boom_n, 0.45), 1.6)
    wash = lowpass_sweep(noise(boom_n), exp_sweep(7000, 250, boom_n)) * env_exp(boom_n, 0.5) * 0.5
    out = charge + at(boom + wash, rise / SR, n) + at(chime([midi_hz(76), midi_hz(83)], 0.8, 0.05, sine, 0.6), rise / SR, n) * 0.2
    return out + reverb(out, 1.4) * 0.35


def sfx_holo_project() -> np.ndarray:
    """The holo table draws another ship: a flutter of light that settles on a glassy fifth."""
    n = int(0.75 * SR)
    t = np.arange(n) / SR
    flutter = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * sweep(34, 9, n) * t))
    beam = bandpass(noise(n), 1800, 7000) * flutter * env_exp(n, 0.16) * 0.5
    rise = sine(exp_sweep(320, 1320, n)) * env_adsr(n, 0.04, 0.12, 0.25, 0.4) * 0.35
    glass = at(chime([midi_hz(83), midi_hz(90)], 0.5, 0.03, sine, 0.4), 0.14, n) * 0.35
    out = beam + rise + glass
    return out + echo(out, 0.09, 0.3) * 0.25


def sfx_ship_launch() -> np.ndarray:
    """The chosen ship takes off: engines light up, two confirming notes and a long roar away."""
    n = int(1.5 * SR)
    ignite = drive(sine(exp_sweep(48, 130, n)) + saw(exp_sweep(50, 210, n)) * 0.35, 1.8) * env_adsr(n, 0.12, 0.3, 0.6, 0.8)
    roar = lowpass_sweep(noise(n), exp_sweep(400, 5200, n)) * env_adsr(n, 0.25, 0.3, 0.55, 0.8)
    notes = chime([midi_hz(76), midi_hz(83)], 0.6, 0.1, triangle, 0.5)
    out = lowpass(ignite, 2600) * 0.5 + roar * 0.45 + at(notes, 0.0, n) * 0.35
    return out + reverb(out, 1.2) * 0.25


def sfx_pause() -> np.ndarray:
    n = int(0.25 * SR)
    tone = saw(np.full(n, 220.0)) + saw(np.full(n, 330.0))
    return lowpass_sweep(tone, exp_sweep(4000, 300, n)) * env_adsr(n, 0.005, 0.05, 0.6, 0.15) * 0.35


# ---------------------------------------------------------------- loops

def make_loopable(x: np.ndarray, crossfade: float = 0.08) -> np.ndarray:
    """Crossfades the tail into the head so the loop has no click."""
    c = int(crossfade * SR)
    head = x[:c]
    tail = x[-c:]
    ramp = np.linspace(0, 1, c)
    body = x[c:-c].copy() if x.size > 2 * c else x.copy()
    joined = np.concatenate([tail * (1 - ramp) + head * ramp, body])
    return joined


def loop_laser() -> np.ndarray:
    dur = 1.0
    n = int(dur * SR)
    t = np.arange(n) / SR
    base = 110.0  # 110 Hz * 1 s = whole cycles: seamless.
    hum = saw(np.full(n, base)) * 0.5 + saw(np.full(n, base * 2.0)) * 0.3 + square(np.full(n, base * 3.0), duty=0.5) * 0.12
    hum *= 0.8 + 0.2 * np.sin(2 * np.pi * 8.0 * t)  # 8 Hz wobble, also whole cycles
    hum = lowpass(hum, 2800)
    sizzle = highpass(noise(n), 5000) * 0.18
    out = hum + sizzle
    return make_loopable(np.concatenate([out, out[: int(0.08 * SR)]]), 0.08) * 0.8


def loop_black_hole() -> np.ndarray:
    n = int(3.0 * SR)
    t = np.arange(n) / SR
    rumble = lowpass(noise(n), 90) * 6
    drone = sine(np.full(n, 41.0)) * 0.5 + sine(np.full(n, 61.5)) * 0.3
    swirl = bandpass(noise(n), 200, 900) * (0.5 + 0.5 * np.sin(2 * np.pi * (1 / 1.5) * t)) * 0.4
    out = drive(rumble + drone + swirl, 1.5)
    return make_loopable(np.concatenate([out, out[: int(0.3 * SR)]]), 0.3)


def loop_ion_storm() -> np.ndarray:
    n = int(2.5 * SR)
    crackle = highpass(noise(n), 2000) * (rng.uniform(0, 1, n) > 0.9)
    static = bandpass(noise(n), 1500, 6000) * 0.25
    hum = saw(np.full(n, 50.0)) * 0.15
    out = lowpass(crackle * 0.6 + static, 9000) + lowpass(hum, 400)
    return make_loopable(np.concatenate([out, out[: int(0.2 * SR)]]), 0.2)


# ---------------------------------------------------------------- music

class Track:
    def __init__(self, bpm: float, bars: int):
        self.bpm = bpm
        self.beat = 60.0 / bpm
        self.bars = bars
        self.length = int(self.beat * 4 * bars * SR)
        self.left = np.zeros(self.length)
        self.right = np.zeros(self.length)

    def place(self, x: np.ndarray, beat_pos: float, pan: float = 0.0, gain: float = 1.0) -> None:
        """Adds x at a beat position; anything past the end wraps to the start (seamless loop)."""
        start = int(beat_pos * self.beat * SR) % self.length
        lg = gain * np.sqrt(0.5 * (1 - pan))
        rg = gain * np.sqrt(0.5 * (1 + pan))
        end = start + x.size
        first = min(end, self.length) - start
        self.left[start:start + first] += x[:first] * lg
        self.right[start:start + first] += x[:first] * rg
        rest = x[first:]
        while rest.size:
            k = min(rest.size, self.length)
            self.left[:k] += rest[:k] * lg
            self.right[:k] += rest[:k] * rg
            rest = rest[k:]

    def wrap_add(self, buf: np.ndarray, x: np.ndarray, start: int = 0) -> None:
        pos = start
        rest = x
        while rest.size:
            pos %= self.length
            k = min(rest.size, self.length - pos)
            buf[pos:pos + k] += rest[:k]
            rest = rest[k:]
            pos += k


def drum_kick(punch: float = 1.0) -> np.ndarray:
    n = int(0.4 * SR)
    body = sine(exp_sweep(160 * punch, 42, n)) * env_exp(n, 0.38)
    click = highpass(noise(int(0.006 * SR)), 2000) * 0.4
    return drive(mix(body, click), 1.8)


def drum_snare() -> np.ndarray:
    n = int(0.35 * SR)
    tone = sine(exp_sweep(240, 170, n)) * env_exp(n, 0.12)
    rattle = bandpass(noise(n), 1200, 9000) * env_exp(n, 0.25)
    dry = tone * 0.6 + rattle * 0.8
    # 80s gated reverb: a big room cut short.
    room = reverb(np.pad(dry, (0, int(0.3 * SR))), 1.6, 6000)[: n]
    gate = env_adsr(n, 0.0, 0.0, 1.0, 0.06)
    return dry + room * 1.4 * gate


def drum_hat(open_hat: bool = False) -> np.ndarray:
    dur = 0.22 if open_hat else 0.045
    n = int(dur * SR)
    return highpass(noise(n), 7000) * env_exp(n, dur) * (0.5 if open_hat else 0.35)


def drum_tom(freq: float) -> np.ndarray:
    n = int(0.4 * SR)
    return sine(exp_sweep(freq * 1.6, freq, n)) * env_exp(n, 0.35)


def synth_bass(freq: float, dur: float, cutoff: float, grit: float = 0.0) -> np.ndarray:
    n = int(dur * SR)
    tone = saw(np.full(n, freq)) * 0.6 + square(np.full(n, freq * 0.5), duty=0.5) * 0.5
    env = env_adsr(n, 0.003, 0.08, 0.6, 0.03)
    filt = lowpass_sweep(tone, cutoff * (0.35 + 0.65 * env_exp(n, dur * 0.8)) + 60)
    if grit:
        filt = drive(filt * (1 + grit), 1 + grit * 2)
    return filt * env


def synth_pluck(freq: float, dur: float, bright: float = 4000.0, duty: float = 0.3) -> np.ndarray:
    n = int(dur * SR)
    tone = square(np.full(n, freq), duty=duty) * 0.5 + saw(np.full(n, freq * 1.003)) * 0.4
    return lowpass_sweep(tone, bright * env_exp(n, dur) + 300) * env_exp(n, dur)


def synth_pad(freqs: list[float], dur: float, cutoff: float, attack: float = 0.4) -> np.ndarray:
    n = int(dur * SR)
    out = np.zeros(n)
    for f in freqs:
        for d in (0.993, 0.998, 1.003, 1.008):
            out += saw(np.full(n, f * d))
    out /= len(freqs) * 4
    out = lowpass(out, cutoff, 2)
    return out * env_adsr(n, attack, 0.3, 0.8, min(0.6, dur * 0.3))


def synth_lead(freq: float, dur: float, glide_from: float | None = None) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = np.full(n, freq)
    if glide_from:
        g = min(n, int(0.06 * SR))
        f[:g] = exp_sweep(glide_from, freq, g)
    f = f * (1 + 0.006 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.25, 0, 1))
    tone = saw(f) * 0.5 + saw(f * 1.006) * 0.5
    return lowpass(tone, 3200) * env_adsr(n, 0.01, 0.1, 0.75, 0.08)


# Chords as MIDI note lists (root first).
def triad(root: int, minor: bool) -> list[int]:
    return [root, root + (3 if minor else 4), root + 7]


def render_track(spec: dict) -> np.ndarray:
    global rng
    rng = np.random.default_rng(spec["seed"])
    tr = Track(spec["bpm"], spec["bars"])
    beat = tr.beat
    chords = spec["chords"]  # one per bar group: (root_midi, minor)
    bars_per_chord = spec.get("bars_per_chord", 1)
    pad_l = np.zeros(tr.length)
    pad_r = np.zeros(tr.length)
    bass_buf = np.zeros(tr.length)
    arp_buf = np.zeros(tr.length)
    lead_buf = np.zeros(tr.length)
    duck = np.ones(tr.length)
    kick = drum_kick(spec.get("kick_punch", 1.0))
    snare = drum_snare()
    hat = drum_hat()
    open_hat = drum_hat(True)
    intensity = spec["intensity"]

    for bar in range(tr.bars):
        root, minor = chords[(bar // bars_per_chord) % len(chords)]
        tones = triad(root, minor)
        bar_beat = bar * 4
        start = int(bar_beat * beat * SR)
        section = bar / tr.bars  # 0..1: lets the loop build up inside itself
        # Pad: one long chord per bar.
        if spec.get("pad", True):
            pad = synth_pad([midi_hz(m) for m in [tones[0] - 12] + tones], beat * 4 + 0.6, spec.get("pad_cutoff", 1800))
            tr.wrap_add(pad_l, pad * 0.9, start)
            tr.wrap_add(pad_r, pad * 0.9, start + int(0.011 * SR))
        # Drums.
        drums_on = spec.get("drums_from", 0.0) <= section
        if drums_on:
            for b in range(4):
                if spec.get("four_on_floor", True) or b in (0, 2):
                    tr.place(kick, bar_beat + b, 0.0, 0.9)
                    k0 = int((bar_beat + b) * beat * SR)
                    dl = int(0.22 * SR)
                    seg = np.linspace(0.35, 1.0, dl) ** 0.6
                    idx = (np.arange(dl) + k0) % tr.length
                    duck[idx] = np.minimum(duck[idx], seg)
                if b in spec.get("snare_beats", (1, 3)) and spec.get("snare", True):
                    tr.place(snare, bar_beat + b, 0.05, 0.55)
            hats_per_beat = spec.get("hats_per_beat", 4 if intensity >= 2 else 2)
            for h in range(4 * hats_per_beat):
                pos = bar_beat + h / hats_per_beat
                is_off = (h % hats_per_beat) == hats_per_beat // 2
                tr.place(open_hat if (is_off and intensity >= 3 and h % 4 == 2) else hat,
                         pos, 0.3 if h % 2 else -0.3, 0.6 if is_off else 0.35)
            if spec.get("toms") and bar % 4 == 3:
                for i, f in enumerate((180, 150, 120, 95)):
                    tr.place(drum_tom(f), bar_beat + 3 + i * 0.25, -0.4 + i * 0.25, 0.6)
        # Bass.
        bass_root = midi_hz(tones[0] - 24)
        steps = spec.get("bass_steps", 8)
        step_len = 4.0 / steps
        pattern = spec.get("bass_pattern")
        for s in range(steps):
            mult = 1.0
            if pattern:
                code = pattern[s % len(pattern)]
                if code == ".":
                    continue
                mult = {"r": 1.0, "o": 2.0, "f": 1.5, "m": 2 ** (3 / 12) if minor else 2 ** (4 / 12)}[code]
            b = synth_bass(bass_root * mult, beat * step_len * 0.92, spec.get("bass_cutoff", 900), spec.get("bass_grit", 0.0))
            tr.wrap_add(bass_buf, b, int((bar_beat + s * step_len) * beat * SR))
        # Arpeggio.
        if spec.get("arp", True) and section >= spec.get("arp_from", 0.0):
            arp_steps = spec.get("arp_steps", 16)
            seq = tones + [tones[0] + 12, tones[1] + 12] if intensity >= 2 else tones + [tones[0] + 12]
            order = spec.get("arp_order", "up")
            for s in range(arp_steps):
                i = s % len(seq)
                if order == "updown":
                    cyc = len(seq) * 2 - 2
                    i = s % cyc
                    i = i if i < len(seq) else cyc - i
                m = seq[i] + spec.get("arp_octave", 12)
                p = synth_pluck(midi_hz(m), beat * 4 / arp_steps * 1.6, spec.get("arp_bright", 3500), 0.25 if s % 2 else 0.4)
                tr.wrap_add(arp_buf, p, int((bar_beat + s * 4 / arp_steps) * beat * SR))
        # Lead melody (optional, from the second half).
        melody = spec.get("melody")
        if melody and section >= spec.get("melody_from", 0.5):
            phrase = melody[bar % len(melody)]
            prev = None
            for (pos, length, degree) in phrase:
                m = tones[0] + degree + 12
                f = midi_hz(m)
                tr.wrap_add(lead_buf, synth_lead(f, length * beat, prev), int((bar_beat + pos) * beat * SR))
                prev = f

    # Sidechain the sustained parts against the kick: the synthwave pump.
    pad_l *= duck
    pad_r *= duck
    bass_buf *= 0.55 + 0.45 * duck
    arp_wet_l = echo(arp_buf, beat * 0.75, 0.38, 3500)
    arp_wet_r = echo(arp_buf, beat * 0.5, 0.38, 3500)
    lead_wet = reverb(lead_buf, 1.3, 4000)

    # Stem trims measured on the renders (bass synth is hot, plucks are thin).
    drums = DRUM_TRIM * spec.get("drum_gain", 1.0)
    tr.left *= drums
    tr.right *= drums
    pad_l *= PAD_TRIM
    pad_r *= PAD_TRIM
    bass_buf *= BASS_TRIM
    arp_buf *= ARP_TRIM
    arp_wet_l *= ARP_TRIM
    arp_wet_r *= ARP_TRIM
    g = spec["gains"]
    left = tr.left + pad_l * g["pad"] + bass_buf * g["bass"] + (arp_buf * 0.8 + arp_wet_l * 0.5) * g["arp"] \
        + (lead_buf + lead_wet * 0.6) * g.get("lead", 0.0) * 0.9
    right = tr.right + pad_r * g["pad"] + bass_buf * g["bass"] + (arp_buf * 0.6 + arp_wet_r * 0.6) * g["arp"] \
        + (lead_buf * 0.9 + lead_wet * 0.7) * g.get("lead", 0.0) * 0.9
    # Glue: gentle saturation, then a peak level that leaves room for the effects.
    stereo = np.stack([left, right])
    stereo = np.tanh(stereo * 1.2) / 1.2
    stereo = stereo / np.max(np.abs(stereo)) * 0.85
    return stereo


DRUM_TRIM = 1.4
PAD_TRIM = 1.8
BASS_TRIM = 0.45
ARP_TRIM = 2.5

MUSIC = {
    "music_menu": dict(seed=11, bpm=92, bars=16, intensity=1, bars_per_chord=2,
                       chords=[(57, True), (53, False), (48, False), (55, False)],
                       drums_from=0.5, snare=True, four_on_floor=False, arp_steps=8, arp_order="updown",
                       arp_bright=2500, bass_steps=4, bass_cutoff=600, pad_cutoff=1400,
                       gains=dict(pad=0.9, bass=0.7, arp=0.45)),
    "music_stage1": dict(seed=21, bpm=104, bars=16, intensity=1,
                         chords=[(50, True), (46, False), (53, False), (48, False)],
                         arp_steps=8, bass_steps=8, bass_pattern="rrorrror", arp_from=0.25,
                         gains=dict(pad=0.65, bass=0.8, arp=0.45)),
    "music_stage2": dict(seed=31, bpm=116, bars=16, intensity=2,
                         chords=[(52, True), (48, False), (50, False), (47, True)],
                         arp_steps=16, arp_order="updown", bass_steps=16, bass_pattern="rrrorrrfrrrorrmo",
                         bass_cutoff=1100, melody_from=0.5,
                         melody=[[(0, 1.5, 7), (1.5, 0.5, 5), (2, 2, 3)], [(0, 1, 0), (1, 1, 3), (2, 2, 7)],
                                 [(0, 1.5, 12), (1.5, 0.5, 10), (2, 2, 7)], [(0, 2, 5), (2, 2, 3)]],
                         gains=dict(pad=0.5, bass=0.85, arp=0.4, lead=0.35)),
    "music_stage3": dict(seed=41, bpm=126, bars=16, intensity=3, kick_punch=1.1,
                         chords=[(48, True), (44, False), (41, True), (43, False)],
                         arp_steps=16, bass_steps=16, bass_pattern="rorororororofofo", bass_cutoff=1400,
                         bass_grit=0.4, arp_bright=5000, toms=True, melody_from=0.25,
                         melody=[[(0, 0.5, 12), (0.5, 0.5, 10), (1, 1, 7), (2, 1, 8), (3, 1, 7)],
                                 [(0, 1, 3), (1, 1, 5), (2, 2, 7)],
                                 [(0, 0.5, 12), (0.5, 0.5, 14), (1, 1, 15), (2, 2, 12)],
                                 [(0, 2, 11), (2, 2, 7)]],
                         gains=dict(pad=0.45, bass=0.9, arp=0.4, lead=0.4)),
    "music_boss": dict(seed=51, bpm=140, bars=16, intensity=3, kick_punch=1.2,
                       chords=[(42, True), (43, False), (42, True), (40, False)],
                       arp_steps=16, arp_order="updown", arp_octave=0, bass_steps=16,
                       bass_pattern="rrorrrorrrorrfmo", bass_cutoff=1600, bass_grit=0.9, toms=True,
                       pad_cutoff=1100, arp_bright=6000, melody_from=0.0,
                       melody=[[(0, 1, 12), (1, 1, 13), (2, 2, 12)], [(0, 1, 7), (1, 1, 8), (2, 2, 7)],
                               [(0, 0.5, 12), (0.5, 0.5, 15), (1, 1, 13), (2, 2, 12)], [(0, 2, 10), (2, 2, 13)]],
                       gains=dict(pad=0.4, bass=0.95, arp=0.35, lead=0.4)),
}


# ---------------------------------------------------------------- per-enemy deaths

def death_pop(pitch: float, length: float) -> np.ndarray:
    """Small fast ships: a bright blip and a short burst."""
    blip = zap(1400 * pitch, 260 * pitch, length * 0.5, square, duty=0.35, curve=0.4) * 0.5
    burst = explosion(length, 7000, 600, 220 * pitch, crackle=0.2)
    return mix(burst, blip)


def death_metal(pitch: float, length: float) -> np.ndarray:
    """Armoured ships and turrets: a blast plus inharmonic metal ringing."""
    n = int((length + 0.3) * SR)
    boom = explosion(length, 4500, 200, 130 * pitch, crackle=0.5)
    partials = [523, 811, 1173, 1660, 2390]
    ring = sum(sine(f * pitch * rng.uniform(0.97, 1.03), n) * g for f, g in zip(partials, (1, .7, .5, .35, .2)))
    ring *= env_exp(n, length + 0.25) * 0.35
    debris = bandpass(noise(n), 2000, 7000) * (rng.uniform(0, 1, n) > 0.992) * env_exp(n, length) * 2.5
    return mix(boom, ring, debris)


def death_organic(pitch: float, length: float) -> np.ndarray:
    """Leeches: a wet squelch with a falling 'blorp'."""
    n = int(length * SR)
    t = np.arange(n) / SR
    goo = noise(n)
    centers = exp_sweep(1800 * pitch, 350 * pitch, n)
    goo = lowpass_sweep(goo, centers) * env_exp(n, length * 0.8)
    blorp_f = exp_sweep(260 * pitch, 70 * pitch, n) * (1 + 0.15 * np.sin(2 * np.pi * 18 * t))
    blorp = sine(blorp_f) * env_exp(n, length)
    bubbles = np.zeros(n)
    for _ in range(5):
        m = int(0.04 * SR)
        f0 = rng.uniform(500, 1400) * pitch
        b = sine(exp_sweep(f0, f0 * 1.8, m)) * env_exp(m, 0.04)
        bubbles += at(b, rng.uniform(0, length * 0.7), n)
    return drive(goo * 1.2 + blorp + bubbles * 0.4, 1.8)


def death_boom(pitch: float, length: float) -> np.ndarray:
    """Bombs, mines and missile carriers: a heavy boom with debris."""
    n = int((length + 0.2) * SR)
    a = explosion(length + 0.1, 3000, 90, 85 * pitch, crackle=0.8)
    b = at(explosion(length * 0.6, 6000, 500, 160 * pitch), 0.04, n)
    sub = sine(exp_sweep(70 * pitch, 30, n)) * env_exp(n, length) * 0.8
    return drive(mix(a, b * 0.6, sub), 1.4)


def death_electric(pitch: float, length: float) -> np.ndarray:
    """Energy ships: a crackling short-circuit and a falling whine."""
    n = int(length * SR)
    freq = np.repeat(rng.uniform(400, 3000, n // 180 + 1), 180)[:n] * pitch
    crackle = bandpass(square(freq) * (rng.uniform(0, 1, n) > 0.4), 500, 10000) * env_exp(n, length * 0.7)
    whine = saw(exp_sweep(2400 * pitch, 300 * pitch, n)) * env_exp(n, length) * 0.3
    pop = explosion(length * 0.6, 6000, 800, 200 * pitch, crackle=0.1)
    return mix(crackle * 0.6, lowpass(whine, 6000), fit(pop, n))


def death_phase(pitch: float, length: float) -> np.ndarray:
    """Phasing ships: a reversed swell that pops out of existence."""
    n = int(length * SR)
    t = np.arange(n) / SR
    swell = sine(exp_sweep(300 * pitch, 1800 * pitch, n)) * (np.linspace(0, 1, n) ** 3)
    swell *= 0.6 + 0.4 * np.sin(2 * np.pi * 35 * t)
    shimmer = highpass(noise(n), 4000) * (np.linspace(0, 1, n) ** 4) * 0.4
    pop = zap(2400 * pitch, 400 * pitch, 0.12, square, 0.5, 0.4) * 0.6
    return mix(swell + shimmer, at(pop, length - 0.02, n + int(0.12 * SR)))


DEATH_FAMILIES = {"pop": death_pop, "metal": death_metal, "organic": death_organic,
                  "boom": death_boom, "electric": death_electric, "phase": death_phase}

# enemy id: (family, pitch, length)
ENEMY_DEATHS = {
    "chaser": ("pop", 1.1, 0.25), "missile": ("boom", 1.35, 0.3), "blinker": ("phase", 1.2, 0.35),
    "orbiter": ("pop", 0.95, 0.3), "tracer": ("electric", 1.1, 0.3), "charger": ("metal", 1.05, 0.4),
    "phaser": ("phase", 0.85, 0.45), "leech": ("organic", 1.0, 0.45), "leechling": ("organic", 1.45, 0.25),
    "medic": ("electric", 0.9, 0.4), "bomber": ("boom", 0.9, 0.6), "mine": ("boom", 1.1, 0.45),
    "mine_layer": ("metal", 0.85, 0.5), "missile_pod": ("boom", 0.8, 0.6), "bulwark": ("metal", 0.7, 0.7),
    "warden": ("metal", 0.6, 0.8), "carrier": ("boom", 0.6, 1.0), "turret": ("metal", 0.9, 0.5),
    "scatter_turret": ("metal", 0.8, 0.55), "spiral_turret": ("electric", 0.8, 0.55),
    "sniper": ("electric", 1.25, 0.35), "sweeper": ("electric", 0.95, 0.5), "linker": ("electric", 1.0, 0.4),
    "magnet": ("metal", 0.75, 0.6), "jammer": ("electric", 1.4, 0.35), "siphon": ("phase", 0.7, 0.5),
    "swarmling": ("organic", 1.6, 0.2), "scrapper": ("metal", 1.0, 0.55), "dead_turret": ("metal", 0.75, 0.6),
    "shieldbearer": ("electric", 0.8, 0.45), "wraith": ("phase", 1.05, 0.45),
    # Orden, Culto y Nebulosa (issue 183).
    "centurion": ("metal", 0.95, 0.5), "veiled": ("phase", 1.3, 0.35), "acolyte": ("phase", 0.75, 0.5),
    "monolith": ("metal", 0.55, 0.8), "ringed_star": ("electric", 0.85, 0.5), "anemone": ("organic", 0.9, 0.45),
    "living_hole": ("phase", 0.5, 0.8), "plasma_sail": ("electric", 1.2, 0.35), "comet": ("boom", 1.25, 0.35),
    "geode": ("metal", 1.3, 0.55),
    # Máquinas rebeldes (issue 182).
    "arrow_satellite": ("electric", 1.2, 0.35), "dish_antenna": ("electric", 0.75, 0.55),
    "rotor_drone": ("metal", 1.5, 0.25), "node_station": ("boom", 0.65, 0.9), "laser_spar": ("electric", 0.85, 0.5),
    "ironclad": ("metal", 0.65, 0.75), "ark": ("electric", 0.6, 0.7), "manta": ("boom", 0.7, 0.7),
    "battering_ram": ("metal", 0.8, 0.6), "wallbreaker": ("boom", 0.65, 0.75), "javelin": ("electric", 1.15, 0.45),
    "driller": ("metal", 1.2, 0.5), "dreadnought": ("boom", 0.5, 1.0), "dreadnought_turret": ("metal", 1.1, 0.35),
}


def make_enemy_death(enemy_id: str):
    family, pitch, length = ENEMY_DEATHS[enemy_id]

    def build() -> np.ndarray:
        global rng
        rng = np.random.default_rng(zlib.crc32(enemy_id.encode()))
        x = DEATH_FAMILIES[family](pitch, length)
        if enemy_id == "medic":  # a last hopeful chime
            x = mix(x, at(chime([midi_hz(88)], 0.3, 0, sine, 0.25), 0.05, x.size) * 0.3)
        if enemy_id == "magnet":  # the field collapses
            hum = saw(exp_sweep(120, 30, int(0.6 * SR))) * env_exp(int(0.6 * SR), 0.6) * 0.4
            x = mix(x, lowpass(hum, 600))
        return x
    return build


# ---------------------------------------------------------------- enemy weapons and moves

def sfx_enemy_shot_turret() -> np.ndarray:
    return lowpass(zap(420, 170, 0.13, square, 0.5, 0.35), 2500)


def sfx_enemy_shot_scatter() -> np.ndarray:
    n = int(0.2 * SR)
    blast = lowpass(noise(n), 3500) * env_exp(n, 0.12)
    blips = np.zeros(n)
    for o in (0.0, 0.015, 0.03):
        blips += at(zap(700, 250, 0.08, square, 0.4, 0.4), o, n)
    return mix(blast * 0.8, blips * 0.4)


def sfx_enemy_shot_spiral() -> np.ndarray:
    n = int(0.12 * SR)
    f = exp_sweep(300, 900, n)
    fm = np.sin(2 * np.pi * phase_of(f + 300 * sine(f * 2.0)))
    return fm * env_exp(n, 0.12) * 0.8


def sfx_enemy_shot_sniper() -> np.ndarray:
    n = int(0.4 * SR)
    crack = highpass(noise(int(0.03 * SR)), 2000) * env_exp(int(0.03 * SR), 0.03)
    beam = saw(exp_sweep(3200, 800, n)) * env_exp(n, 0.25) * 0.5
    ring = sine(1900, n) * env_exp(n, 0.35) * 0.25
    return mix(crack, lowpass(beam, 7000), ring)


def sfx_enemy_shot_bomber() -> np.ndarray:
    n = int(0.25 * SR)
    thoonk = sine(exp_sweep(220, 90, n)) * env_exp(n, 0.2)
    air = bandpass(noise(n), 300, 1500) * env_exp(n, 0.1) * 0.4
    return mix(thoonk, air)


def sfx_enemy_dash_windup() -> np.ndarray:
    n = int(0.5 * SR)
    t = np.arange(n) / SR
    f = exp_sweep(200, 1200, n) * (1 + 0.03 * np.sin(2 * np.pi * 30 * t))
    return lowpass(saw(f), 3000) * env_adsr(n, 0.3, 0.05, 0.8, 0.1) * 0.5


def sfx_enemy_dash() -> np.ndarray:
    n = int(0.3 * SR)
    whoosh = lowpass_sweep(bandpass(noise(n), 300, 8000), exp_sweep(6000, 600, n))
    return whoosh * env_adsr(n, 0.01, 0.05, 0.7, 0.2)


def sfx_enemy_blink() -> np.ndarray:
    n = int(0.22 * SR)
    fwip = sine(exp_sweep(3000, 300, n)) * env_exp(n, 0.2)
    sparkle = highpass(noise(n), 6000) * env_exp(n, 0.1) * 0.4
    return mix(fwip * 0.6, sparkle)


def sfx_enemy_heal() -> np.ndarray:
    return chime([midi_hz(m) for m in (79, 83, 86)], 0.3, 0.06, sine, 0.25) * 0.5


def sfx_enemy_spawn() -> np.ndarray:
    n = int(0.25 * SR)
    pod = sine(exp_sweep(180, 420, n)) * env_exp(n, 0.2)
    hiss = bandpass(noise(n), 1500, 6000) * env_adsr(n, 0.01, 0.05, 0.5, 0.15) * 0.4
    return mix(pod, hiss)


# ---------------------------------------------------------------- boss voices

def leech_gurgle(dur: float, f0: float, pitch_end: float, wet: float = 1.0) -> np.ndarray:
    n = int(dur * SR)
    voice = growl_voice(dur, f0, [(300, 700, 2200), (650, 1000, 2400), (400, 750, 2100), (280, 600, 2000)],
                        vibrato=7.0, rough=0.9, pitch_end=pitch_end)
    bubbles = np.zeros(n)
    for _ in range(int(dur * 25)):
        m = int(rng.uniform(0.02, 0.06) * SR)
        f = rng.uniform(250, 900)
        b = sine(exp_sweep(f, f * 2.2, m)) * env_exp(m, m / SR)
        bubbles += at(b, rng.uniform(0, dur - 0.06), n)
    slime = lowpass(noise(n), 500) * (0.5 + 0.5 * np.sin(2 * np.pi * 6 * np.arange(n) / SR)) * 0.8
    return drive(fit(voice, n) + bubbles * 0.35 * wet + slime * 0.5 * wet, 1.6)


def sfx_roar_leech() -> np.ndarray:
    v = leech_gurgle(2.0, 58.0, 0.75)
    v *= env_adsr(v.size, 0.2, 0.3, 0.8, 0.6)
    shriek = bandpass(saw(exp_sweep(700, 1500, v.size)), 900, 4000) * env_adsr(v.size, 0.8, 0.2, 0.5, 0.5) * 0.15
    return v + shriek + reverb(v, 1.5, 2500) * 0.45


def sfx_phase_leech() -> np.ndarray:
    n = int(1.3 * SR)
    v = leech_gurgle(1.2, 90.0, 1.4) * env_adsr(int(1.2 * SR), 0.05, 0.2, 0.8, 0.4)
    splat = death_organic(0.7, 0.5)
    return mix(fit(v, n), splat * 0.7) + reverb(fit(v, n), 1.2) * 0.35


def sfx_death_leech() -> np.ndarray:
    total = int(3.2 * SR)
    out = np.zeros(total)
    v = leech_gurgle(2.4, 75.0, 0.35) * env_adsr(int(2.4 * SR), 0.05, 0.4, 0.8, 1.2)
    out += at(v, 0.0, total)
    for i in range(8):
        out += at(death_organic(rng.uniform(0.5, 1.2), rng.uniform(0.3, 0.6)) * 0.6, 0.15 + i * 0.22, total)
    out += at(explosion(1.6, 2000, 60, 55, crackle=0.3) * 0.9, 1.3, total)
    return out + reverb(out, 1.6, 2200) * 0.3


def sfx_shot_leech() -> np.ndarray:
    n = int(0.22 * SR)
    spit = bandpass(noise(n), 700, 4000) * env_exp(n, 0.1)
    blorp = sine(exp_sweep(380, 150, n)) * env_exp(n, 0.18)
    return mix(spit * 0.7, blorp)


def robot_voice(dur: float, f0: float, pitch_end: float, crush: int = 7) -> np.ndarray:
    """A machine 'voice': buzzing pulse through formants, quantized and gated."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    pitch = f0 * sweep(1.0, pitch_end, n)
    buzz = square(pitch, duty=0.2) * 0.7 + saw(pitch * 2.0) * 0.3
    out = np.zeros(n)
    for center, gain in ((600, 1.0), (1300, 0.8), (2600, 0.5)):
        wobble = center * (1 + 0.25 * np.sin(2 * np.pi * 3.0 * t + gain))
        out += lowpass_sweep(highpass(buzz, center * 0.6), wobble * 1.3) * gain
    gate = (np.sin(2 * np.pi * 9.0 * t) > -0.6).astype(float)
    gate = lowpass(gate, 60)
    return bitcrush(drive(out * gate, 2.0), crush, 2)


def servo(dur: float, f0: float, f1: float) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = sweep(f0, f1, n)
    grind = saw(f) * (0.6 + 0.4 * square(np.full(n, 23.0)))
    return bandpass(grind, 200, 3000) * env_adsr(n, 0.05, 0.1, 0.8, 0.1)


def sfx_roar_fortress(pitch: float = 1.0, grit: float = 1.0) -> np.ndarray:
    total = int(2.4 * SR)
    voice = robot_voice(1.6, 55.0 * pitch, 0.7) * env_adsr(int(1.6 * SR), 0.1, 0.3, 0.8, 0.4)
    siren_n = int(1.8 * SR)
    t = np.arange(siren_n) / SR
    siren = saw(500 * pitch + 250 * pitch * np.sin(2 * np.pi * 0.9 * t)) * env_adsr(siren_n, 0.3, 0.2, 0.6, 0.6)
    siren = lowpass(siren, 2500) * 0.25
    out = at(servo(0.5, 80 * pitch, 200 * pitch) * 0.5, 0.0, total) + at(voice, 0.35, total) + at(siren, 0.4, total)
    out += at(lowpass(noise(int(1.5 * SR)), 120) * env_adsr(int(1.5 * SR), 0.1, 0.3, 0.6, 0.6) * 1.5, 0.3, total)
    out = lowpass(drive(out, 1.0 + 0.8 * grit), 6500)
    return out + reverb(out, 1.4, 3000) * 0.4


def sfx_phase_fortress(pitch: float = 1.0, grit: float = 1.0) -> np.ndarray:
    total = int(1.6 * SR)
    out = np.zeros(total)
    for i in range(3):  # klaxon
        n = int(0.32 * SR)
        k = (square(np.full(n, 330.0 * pitch), 0.5) + square(np.full(n, 415.0 * pitch), 0.5)) * 0.3
        out += at(lowpass(k, 2200) * env_adsr(n, 0.01, 0.05, 0.8, 0.06), i * 0.4, total)
    hiss = highpass(noise(int(0.6 * SR)), 3000) * env_adsr(int(0.6 * SR), 0.01, 0.1, 0.5, 0.4) * 0.4
    clank = death_metal(0.8 * pitch, 0.3) * 0.5
    out += at(hiss, 0.15, total) + at(clank, 0.0, total) + at(robot_voice(0.7, 70 * pitch, 1.3) * 0.6, 0.5, total)
    return drive(out, 1.0 + 0.6 * grit)


def sfx_death_fortress(pitch: float = 1.0, grit: float = 1.0) -> np.ndarray:
    total = int(3.6 * SR)
    out = np.zeros(total)
    for i in range(6):
        out += at(death_metal(rng.uniform(0.6, 1.0) * pitch, rng.uniform(0.4, 0.7)) * 0.7, i * 0.25, total)
    pd_n = int(2.5 * SR)
    power_down = saw(exp_sweep(800 * pitch, 25, pd_n)) * env_adsr(pd_n, 0.02, 0.3, 0.8, 1.0)
    power_down = lowpass_sweep(power_down, exp_sweep(6000, 150, pd_n)) * 0.5
    out += at(power_down, 0.3, total)
    out += at(explosion(2.0, 3000, 60, 50 * pitch, crackle=0.9) * 1.1, 1.4, total)
    out = drive(out, 1.0 + 0.5 * grit)
    return out + reverb(out, 1.7, 2500) * 0.3


def sfx_shot_fortress(pitch: float = 1.0) -> np.ndarray:
    n = int(0.3 * SR)
    thump = sine(exp_sweep(160 * pitch, 50, n)) * env_exp(n, 0.25)
    crack = bandpass(noise(n), 800, 6000) * env_exp(n, 0.06)
    clink = sine(1400 * pitch, n) * env_exp(n, 0.08) * 0.2
    return drive(mix(thump, crack * 0.6, clink), 1.5)


def ship_bell(pitch: float = 1.0, dur: float = 1.8) -> np.ndarray:
    n = int(dur * SR)
    partials = ((1.0, 1.0), (2.0, .6), (2.76, .45), (5.4, .25), (8.9, .12))
    return sum(sine(420 * pitch * f, n) * g * env_exp(n, dur / f ** 0.4) for f, g in partials) * 0.5


def chain_rattle(dur: float, rate: float, pitch: float = 1.0) -> np.ndarray:
    n = int(dur * SR)
    out = np.zeros(n)
    for i in range(int(dur * rate)):
        m = int(0.05 * SR)
        f = rng.uniform(1700, 3200) * pitch
        link = (sine(f, m) + sine(f * 1.47, m) * 0.6 + bandpass(noise(m), 1500, 7000) * 0.6) * env_exp(m, 0.045)
        out += at(link * rng.uniform(0.5, 1.0), i / rate + rng.uniform(0, 0.012), n)
    return out * 0.5


def cannon(pitch: float = 1.0) -> np.ndarray:
    return explosion(0.7, 4200, 120, 120 * pitch, crackle=0.4)


def choir(dur: float, chord: list[float], vowel=(500, 900, 2500), detune: float = 0.008) -> np.ndarray:
    """Dark voices: detuned buzz chords through fixed formants."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    buzz = np.zeros(n)
    for m in chord:
        for k in (-1, 0, 1):
            vib = 1 + 0.006 * np.sin(2 * np.pi * (4.6 + 0.5 * k) * t + m)
            buzz += saw(midi_hz(m) * (1 + k * detune) * vib)
    return sum(bandpass(buzz, f * 0.85, f * 1.18) * g for f, g in zip(vowel, (1.0, .7, .3))) / len(chord)


def hammer(pitch: float = 1.0) -> np.ndarray:
    n = int(1.4 * SR)
    ring = sum(sine(f * pitch, n) * g * env_exp(n, d) for f, g, d in
               ((196, 1, 1.2), (523, .6, 1.0), (1187, .5, .7), (2311, .3, .4), (3620, .2, .25)))
    return drive(mix(explosion(0.6, 3500, 90, 90 * pitch, crackle=0.6), ring * 0.55), 1.8)


def shatter(dur: float = 1.0, pitch: float = 1.0) -> np.ndarray:
    n = int(dur * SR)
    out = highpass(noise(n), 3500) * env_exp(n, 0.16) * 0.6
    for _ in range(int(34 * dur)):
        m = int(rng.uniform(0.05, 0.22) * SR)
        ping = sine(rng.uniform(1800, 6800) * pitch, m) * env_exp(m, m / SR)
        out += at(ping * rng.uniform(0.1, 0.35), rng.uniform(0, dur * 0.7) ** 1.3, n)
    return out


def sfx_roar_corsair(bell: bool = True) -> np.ndarray:
    """a: ship's bell, anchor chain and a horn. b: a full broadside with the horn on top."""
    total = int(2.8 * SR)
    n = int(1.6 * SR)
    f = 82 * (1 + 0.012 * np.sin(2 * np.pi * 5 * np.arange(n) / SR))
    horn = lowpass(saw(f) + saw(f * 1.5) * 0.6 + saw(f * 2.01) * 0.4, 900) * env_adsr(n, 0.12, 0.2, 0.8, 0.5) * 0.7
    out = at(horn, 0.7 if bell else 0.95, total)
    if bell:
        out += at(ship_bell(1.0), 0.0, total) * 0.8 + at(ship_bell(1.0), 0.32, total) * 0.8
        out += at(chain_rattle(1.2, 24), 0.5, total) * 0.7
    else:
        for i in range(4):
            out += at(cannon(rng.uniform(0.85, 1.15)), i * 0.2, total) * 0.9
    return drive(out, 1.4) + reverb(out, 1.4, 3200) * 0.35


def sfx_phase_corsair() -> np.ndarray:
    total = int(1.6 * SR)
    out = at(ship_bell(1.2, 1.0), 0, total) + at(ship_bell(1.2, 1.2), 0.18, total) + at(chain_rattle(0.8, 30), 0.3, total)
    return out + at(cannon(0.9), 0.35, total)


def sfx_death_corsair() -> np.ndarray:
    total = int(3.6 * SR)
    out = np.zeros(total)
    for i in range(7):
        out += at(cannon(rng.uniform(0.7, 1.2)), i * 0.21 + rng.uniform(0, .06), total) * 0.6
    n = int(1.6 * SR)
    creak = bandpass(saw(exp_sweep(95, 38, n) * (1 + 0.2 * lowpass(noise(n), 14) * 12)), 200, 1600) * env_adsr(n, 0.2, 0.2, 0.8, 0.6)
    out += at(creak, 0.6, total) * 1.2 + at(explosion(1.9, 2600, 50, 48, crackle=0.8), 1.6, total) * 1.2
    out += at(ship_bell(0.55, 1.8), 1.75, total) * 0.6
    return out + reverb(out, 1.7, 2500) * 0.3


def sfx_shot_corsair() -> np.ndarray:
    return fit(cannon(1.3), int(0.35 * SR)) * env_exp(int(0.35 * SR), 0.32)


def sfx_corsair_anchor() -> np.ndarray:
    """The anchor flies out: launch, chain paying out and the bite."""
    total = int(1.3 * SR)
    whip = lowpass_sweep(noise(int(0.3 * SR)), exp_sweep(6000, 500, int(0.3 * SR))) * env_exp(int(0.3 * SR), 0.28)
    return at(cannon(1.5) * 0.7, 0, total) + at(whip, 0, total) * 0.6 + at(chain_rattle(0.7, 42), 0.05, total) + at(hammer(1.5) * 0.5, 0.75, total)


def sfx_roar_oracle(chant: bool = True) -> np.ndarray:
    """a: a low choir that swells over a gong. b: reversed whispers sucked into the void."""
    total = int(3.0 * SR)
    if chant:
        n = int(2.4 * SR)
        voices = choir(2.4, [38, 45, 50, 51]) * env_adsr(n, 0.7, 0.2, 0.9, 0.7) * 2.4
        gong = ship_bell(0.22, 2.6)
        out = at(gong, 0, total) * 0.8 + at(voices, 0.15, total)
    else:
        n = int(1.9 * SR)
        t = np.arange(n) / SR
        rise = np.linspace(0, 1, n) ** 2.5
        whisper = bandpass(noise(n), 1200, 5200) * (0.5 + 0.5 * np.sin(2 * np.pi * 11 * t)) * rise
        pull = sine(exp_sweep(60, 420, n)) * rise
        out = at(whisper * 0.8 + pull, 0, total) + at(explosion(1.0, 1500, 50, 55, 0.1), 1.9, total)
        out += at(choir(1.0, [38, 39, 44]) * env_exp(int(1.0 * SR), 0.9) * 2.0, 1.9, total)
    return out + reverb(out, 1.9, 3000) * 0.6


def sfx_phase_oracle() -> np.ndarray:
    total = int(1.8 * SR)
    out = at(shatter(0.9, 0.8), 0, total) + at(choir(1.4, [45, 46, 52]) * env_adsr(int(1.4 * SR), 0.1, 0.2, 0.8, 0.7) * 2.0, 0.1, total)
    return out + reverb(out, 1.6, 3500) * 0.4


def sfx_death_oracle() -> np.ndarray:
    total = int(3.8 * SR)
    n = int(2.2 * SR)
    t = np.arange(n) / SR
    buzz = sum(saw(midi_hz(m) * exp_sweep(1.0, 0.35, n)) for m in (50, 57, 58)) / 3
    fall = (bandpass(buzz, 350, 750) + bandpass(buzz, 900, 1400) * 0.6) * (1 + 0.3 * np.sin(2 * np.pi * 7 * t)) * env_adsr(n, 0.05, 0.3, 0.9, 0.8) * 1.8
    out = at(shatter(1.4), 0, total) * 0.8 + at(fall, 0.1, total) + at(explosion(1.6, 1800, 45, 45, 0.2), 2.1, total)
    return out + reverb(out, 2.0, 2800) * 0.5


def sfx_shot_oracle() -> np.ndarray:
    n = int(0.35 * SR)
    hum = sine(exp_sweep(620, 340, n)) + sine(exp_sweep(930, 505, n)) * 0.5
    return hum * env_adsr(n, 0.015, 0.05, 0.6, 0.2) * 0.7 + bandpass(noise(n), 2000, 5000) * env_exp(n, 0.1) * 0.25


def sfx_oracle_reflect() -> np.ndarray:
    n = int(0.45 * SR)
    ping = sum(sine(f, n) * env_exp(n, d) * g for f, d, g in ((1568, .4, .6), (2349, .3, .4), (3729, .2, .25)))
    return ping + sine(exp_sweep(500, 1500, n)) * env_exp(n, 0.2) * 0.4


def sfx_roar_forge(strikes: bool = True) -> np.ndarray:
    """a: three hammer blows that light the furnace. b: a machine siren over pistons."""
    total = int(3.0 * SR)
    out = np.zeros(total)
    n = int(1.7 * SR)
    fire = lowpass_sweep(noise(n), np.concatenate([exp_sweep(150, 2600, n // 2), exp_sweep(2600, 300, n - n // 2)])) * env_adsr(n, 0.5, 0.2, 0.8, 0.7)
    if strikes:
        for i, p in enumerate((1.0, 1.0, 0.75)):
            out += at(hammer(p), i * 0.45, total) * (0.8 + 0.2 * i)
        out += at(fire, 1.0, total) * 1.3
    else:
        t = np.arange(n) / SR
        siren = lowpass(saw(180 * 2 ** (np.minimum(t / 0.9, 1.0)) + 5 * np.sin(2 * np.pi * 6 * t)), 1800) * env_adsr(n, 0.1, 0.2, 0.8, 0.6)
        for i in range(6):
            out += at(hammer(1.3), i * 0.24, total) * 0.35
        out += at(siren, 0.5, total) * 0.8 + at(fire, 0.8, total) * 0.7 + at(robot_voice(1.3, 44, 0.8), 1.1, total) * 0.6
    return drive(out, 1.3) + reverb(out, 1.5, 3000) * 0.35


def sfx_phase_forge() -> np.ndarray:
    total = int(1.7 * SR)
    hiss = highpass(noise(int(1.0 * SR)), 2500) * env_adsr(int(1.0 * SR), 0.02, 0.2, 0.5, 0.6) * 0.5
    return at(hammer(0.85), 0, total) + at(hammer(1.1), 0.22, total) * 0.8 + at(hiss, 0.3, total) + at(servo(0.7, 60, 190), 0.5, total) * 0.7


def sfx_death_forge() -> np.ndarray:
    total = int(4.2 * SR)
    out = np.zeros(total)
    for i in range(6):
        out += at(hammer(rng.uniform(0.7, 1.4)), i * 0.27, total) * 0.5
    n = int(2.0 * SR)
    power_down = lowpass(saw(exp_sweep(420, 22, n)), 1500) * env_adsr(n, 0.02, 0.3, 0.8, 0.8)
    out += at(power_down, 0.6, total) * 0.6 + at(explosion(2.3, 3400, 45, 42, crackle=1.0), 1.8, total) * 1.4
    return drive(out, 1.4) + reverb(out, 1.9, 2300) * 0.35


def sfx_shot_forge() -> np.ndarray:
    n = int(0.3 * SR)
    return drive(bandpass(noise(n), 300, 2600) * env_exp(n, 0.16) + sine(exp_sweep(240, 70, n)) * env_exp(n, 0.25), 1.6)


def sfx_forge_hammer() -> np.ndarray:
    total = int(1.6 * SR)
    out = at(hammer(0.62), 0, total) * 1.2 + at(explosion(1.2, 900, 40, 46, crackle=0.9), 0.0, total)
    return out + reverb(out, 1.4, 2400) * 0.3


def sfx_roar_mirror(glass: bool = True) -> np.ndarray:
    """a: glass that un-shatters into your ship. b: your engine, slowed and bent."""
    total = int(2.6 * SR)
    if glass:
        out = at(shatter(1.5)[::-1], 0, total) * 1.2
        n = int(1.1 * SR)
        out += at((sine(220, n) + sine(233, n) + sine(329, n) * 0.6) * env_exp(n, 1.1), 1.45, total) * 0.6
        out += at(zap(300, 1500, 0.25, square) * 0.5, 1.45, total)
    else:
        n = int(2.1 * SR)
        engine = saw(np.concatenate([exp_sweep(45, 160, n // 2), exp_sweep(160, 70, n - n // 2)]))
        engine = lowpass(engine + np.roll(engine, 900) * 0.8, 1300) * env_adsr(n, 0.3, 0.2, 0.9, 0.6)
        out = at(bitcrush(engine, 5, 5), 0, total) + at(sfx_shot()[::-1], 0.9, total) * 0.5 + at(sfx_shot()[::-1], 1.15, total) * 0.5
    return out + reverb(out, 1.3, 5000) * 0.35


def sfx_phase_mirror() -> np.ndarray:
    total = int(1.4 * SR)
    return at(shatter(0.8), 0, total) + at(shatter(0.7, 0.7)[::-1], 0.6, total) + at(zap(1200, 200, 0.4, square) * 0.4, 0, total)


def sfx_death_mirror() -> np.ndarray:
    total = int(3.2 * SR)
    out = at(shatter(0.8, 0.8), 0, total) + at(shatter(1.0), 0.5, total) + at(shatter(1.6, 1.2), 1.1, total) * 1.4
    out += at(explosion(1.4, 5000, 80, 70, 0.4), 1.1, total)
    return out + reverb(out, 1.8, 6000) * 0.4


def sfx_shot_mirror() -> np.ndarray:
    x = sfx_shot()
    return bitcrush(np.interp(np.arange(0, x.size, 0.62), np.arange(x.size), x), 5, 3)


# --- El Eco: your own ship, heard again. Everything repeats, later and duller each time.

def repeats(x: np.ndarray, gap: float, times: int, total: int) -> np.ndarray:
    out = np.zeros(total)
    for i in range(times):
        out += at(lowpass(x, 7000 / (1 + i)) * 0.6 ** i, gap * i, total)
    return out


def sfx_roar_echo() -> np.ndarray:
    """A victory fanfare played backwards, then forwards, chased by its echoes."""
    total = int(2.8 * SR)
    fanfare = chime([midi_hz(m) for m in (57, 64, 69, 73)], 0.7, 0.11, saw, 0.4)
    fanfare = lowpass(fanfare, 2600)
    out = at(fanfare[::-1] * 0.7, 0, total)
    out += at(repeats(fanfare, 0.32, 4, int(1.9 * SR)), 0.9, total)
    n = int(1.2 * SR)
    out += at(saw(exp_sweep(160, 50, n)) * env_exp(n, 0.6) * 0.5, 0.9, total)
    return out + reverb(out, 1.4, 4500) * 0.35


def sfx_phase_echo() -> np.ndarray:
    total = int(1.4 * SR)
    call = chime([midi_hz(m) for m in (69, 73, 81)], 0.3, 0.07, square, 0.2) * 0.6
    return repeats(call, 0.22, 4, total) + at(zap(1400, 260, 0.4, square) * 0.4, 0, total)


def sfx_death_echo() -> np.ndarray:
    """The blast repeats, fading, and the fanfare finally ends on its low note."""
    total = int(3.4 * SR)
    out = repeats(explosion(1.0, 5000, 90, 50, 0.4), 0.42, 5, total)
    out += at(chime([midi_hz(m) for m in (81, 73, 69, 57)], 1.0, 0.16, sine, 0.6), 0.5, total) * 0.8
    return out + reverb(out, 1.8, 5000) * 0.4


def sfx_shot_echo() -> np.ndarray:
    x = sfx_shot()
    x = np.interp(np.arange(0, x.size, 0.8), np.arange(x.size), x)
    return repeats(x, 0.055, 3, x.size + int(0.13 * SR))


# ---------------------------------------------------------------- cards

def card_whoosh(dur: float = 0.25) -> np.ndarray:
    n = int(dur * SR)
    return lowpass_sweep(bandpass(noise(n), 500, 8000), exp_sweep(800, 9000, n)) * env_adsr(n, 0.06, 0.05, 0.4, 0.12) * 0.4


def sfx_card_patch_hull() -> np.ndarray:
    n = int(0.6 * SR)
    weld = highpass(noise(n), 2500) * (rng.uniform(0, 1, n) > 0.8) * env_adsr(n, 0.01, 0.1, 0.6, 0.3) * 0.5
    up = chime([midi_hz(m) for m in (72, 76, 79, 84)], 0.3, 0.06, sine, 0.25) * 0.6
    return mix(card_whoosh(), weld, at(up, 0.15, int(0.9 * SR)))


def sfx_card_heavy_rounds() -> np.ndarray:
    total = int(0.6 * SR)
    clack = bandpass(noise(int(0.03 * SR)), 1500, 6000) * 0.8
    clunk = sine(exp_sweep(180, 70, int(0.25 * SR))) * env_exp(int(0.25 * SR), 0.2)
    return mix(card_whoosh(), at(clack, 0.05, total), at(clack * 0.7, 0.16, total), at(clunk, 0.17, total))


def sfx_card_overclock() -> np.ndarray:
    n = int(0.7 * SR)
    t = np.arange(n) / SR
    whine = saw(exp_sweep(300, 2400, n)) * (0.7 + 0.3 * np.sin(2 * np.pi * sweep(8, 40, n) * t))
    whine = lowpass(whine, 5000) * env_adsr(n, 0.4, 0.05, 0.7, 0.2) * 0.4
    zapx = sfx_chain_zap() * 0.4
    return mix(card_whoosh(), whine, at(zapx, 0.45, int(0.8 * SR)))


def sfx_card_plasma_core() -> np.ndarray:
    n = int(0.8 * SR)
    t = np.arange(n) / SR
    hum = (sine(exp_sweep(80, 160, n)) + saw(exp_sweep(160, 320, n)) * 0.3) * (0.7 + 0.3 * np.sin(2 * np.pi * 12 * t))
    hum = lowpass(hum, 2000) * env_adsr(n, 0.5, 0.05, 0.8, 0.2)
    flare = at(zap(2000, 600, 0.2, saw, curve=0.4) * 0.4, 0.55, n)
    return mix(card_whoosh(), hum * 0.7, flare)


def sfx_card_rapid_fire() -> np.ndarray:
    total = int(0.6 * SR)
    out = card_whoosh()
    gap = 0.09
    pos = 0.05
    for i in range(7):
        out = mix(out, at(zap(1800 + 120 * i, 700, 0.04, square, 0.3, 0.4) * 0.35, pos, total))
        pos += gap
        gap *= 0.8
    return out


def sfx_card_thrusters() -> np.ndarray:
    n = int(0.6 * SR)
    jet = lowpass_sweep(noise(n), exp_sweep(400, 5000, n)) * env_adsr(n, 0.05, 0.1, 0.8, 0.3)
    rumble = sine(exp_sweep(60, 110, n)) * env_adsr(n, 0.05, 0.1, 0.8, 0.3) * 0.6
    return mix(card_whoosh(), jet * 0.7, rumble)


def sfx_card_ammo_belt() -> np.ndarray:
    total = int(0.55 * SR)
    out = card_whoosh()
    clack = bandpass(noise(int(0.02 * SR)), 2000, 7000) * 0.6
    for i in range(4):
        out = mix(out, at(clack * (0.6 + 0.1 * i), 0.06 + 0.07 * i, total))
    return mix(out, at(zap(1400, 900, 0.06, square, 0.3, 0.4) * 0.3, 0.34, total))


def sfx_card_emergency_boost() -> np.ndarray:
    n = int(0.45 * SR)
    jet = lowpass_sweep(noise(n), exp_sweep(800, 9000, n)) * env_adsr(n, 0.01, 0.05, 0.7, 0.2)
    kick = sine(exp_sweep(140, 50, int(0.15 * SR))) * env_exp(int(0.15 * SR), 0.1)
    return mix(card_whoosh(), jet * 0.6, at(kick * 0.7, 0.0, n))


def sfx_card_field_repairs() -> np.ndarray:
    n = int(0.5 * SR)
    weld = highpass(noise(n), 3000) * (rng.uniform(0, 1, n) > 0.85) * env_adsr(n, 0.01, 0.1, 0.5, 0.2) * 0.4
    up = chime([midi_hz(m) for m in (76, 79, 83)], 0.25, 0.05, sine, 0.2) * 0.5
    return mix(card_whoosh(), weld, at(up, 0.1, int(0.8 * SR)))


def sfx_card_focus_lens() -> np.ndarray:
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    tone = sine(exp_sweep(600, 1800, n)) * (0.8 + 0.2 * np.sin(2 * np.pi * 18 * t))
    tone = tone * env_adsr(n, 0.25, 0.05, 0.6, 0.25) * 0.35
    ping = chime([midi_hz(91)], 0.3, 0.0, sine, 0.3) * 0.4
    return mix(card_whoosh(), tone, at(ping, 0.3, int(0.8 * SR)))


def sfx_card_overdrive() -> np.ndarray:
    n = int(0.8 * SR)
    t = np.arange(n) / SR
    roar = saw(exp_sweep(110, 880, n)) * (0.7 + 0.3 * np.sin(2 * np.pi * sweep(10, 30, n) * t))
    roar = lowpass(roar, 4000) * env_adsr(n, 0.35, 0.05, 0.8, 0.2) * 0.4
    hum = sine(exp_sweep(70, 140, n)) * env_adsr(n, 0.3, 0.05, 0.8, 0.2) * 0.5
    return mix(card_whoosh(), roar, hum, at(sfx_chain_zap() * 0.3, 0.5, int(0.9 * SR)))


# Combat cards from items (issue #71).

def sfx_card_maneuver() -> np.ndarray:
    n = int(0.45 * SR)
    jet = lowpass_sweep(noise(n), exp_sweep(600, 7000, n)) * env_adsr(n, 0.01, 0.08, 0.5, 0.2) * 0.5
    swish = at(zap(500, 1600, 0.12, triangle, curve=0.5) * 0.3, 0.12, n)
    return mix(card_whoosh(0.2), jet, swish, at(zap(500, 1600, 0.12, triangle, curve=0.5) * 0.25, 0.26, n))


def sfx_card_rail_coil() -> np.ndarray:
    n = int(0.8 * SR)
    charge = saw(exp_sweep(200, 3200, n)) * env_adsr(n, 0.45, 0.02, 0.6, 0.1)
    charge = lowpass(charge, 6000) * 0.3
    crack = at(zap(4000, 300, 0.18, square, 0.3, 0.3) * 0.6, 0.48, n)
    return mix(card_whoosh(), charge, crack)


def sfx_card_heavy_slug() -> np.ndarray:
    total = int(0.6 * SR)
    m = int(0.35 * SR)
    boom = sine(exp_sweep(120, 45, m)) * env_exp(m, 0.25)
    clank = bandpass(noise(int(0.05 * SR)), 600, 3000) * 0.7
    return mix(card_whoosh(), at(clank, 0.08, total), at(boom, 0.12, total))


def sfx_card_phase_shift() -> np.ndarray:
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    shimmer = sine(exp_sweep(1200, 300, n)) * (0.5 + 0.5 * np.sin(2 * np.pi * 22 * t))
    shimmer = echo(shimmer * env_adsr(n, 0.05, 0.1, 0.5, 0.3) * 0.4, 0.07, 0.4)
    return mix(card_whoosh(), fit(shimmer, n))


def sfx_card_ballast() -> np.ndarray:
    total = int(0.7 * SR)
    m = int(0.4 * SR)
    thud = sine(exp_sweep(90, 40, m)) * env_exp(m, 0.3)
    chain = bandpass(noise(int(0.25 * SR)), 1500, 6000) * (rng.uniform(0, 1, int(0.25 * SR)) > 0.7) * 0.3
    return mix(card_whoosh(), at(chain, 0.05, total), at(thud, 0.2, total))


def sfx_card_prism_burst() -> np.ndarray:
    total = int(0.7 * SR)
    out = card_whoosh()
    for i, m in enumerate((79, 83, 86)):
        out = mix(out, at(chime([midi_hz(m)], 0.25, 0.0, triangle, 0.2) * 0.35, 0.15 + 0.05 * i, total))
    return mix(out, at(zap(2400, 1200, 0.1, square, 0.3, 0.4) * 0.25, 0.3, total))


def sfx_card_borrowed_beam() -> np.ndarray:
    n = int(0.8 * SR)
    t = np.arange(n) / SR
    beam = saw(np.full(n, 220.0)) * (0.6 + 0.4 * np.sin(2 * np.pi * 30 * t))
    beam = lowpass_sweep(beam, exp_sweep(400, 6000, n)) * env_adsr(n, 0.3, 0.05, 0.8, 0.2) * 0.4
    return mix(card_whoosh(), beam)


def sfx_card_swarm() -> np.ndarray:
    total = int(0.8 * SR)
    out = card_whoosh()
    for i in range(4):
        out = mix(out, at(sfx_drone_shot() * 0.3, 0.2 + 0.1 * i, total))
    return out


def sfx_card_emergency_shield() -> np.ndarray:
    total = int(0.8 * SR)
    n = int(0.5 * SR)
    hum = sine(exp_sweep(200, 600, n)) * env_adsr(n, 0.2, 0.05, 0.6, 0.2) * 0.4
    ring = chime([midi_hz(m) for m in (76, 83)], 0.35, 0.05, sine, 0.3) * 0.4
    return mix(card_whoosh(), at(hum, 0.05, total), at(ring, 0.35, total))


def sfx_card_power_surge() -> np.ndarray:
    total = int(0.8 * SR)
    n = int(0.4 * SR)
    buzz = square(exp_sweep(60, 180, n), 0.3) * env_adsr(n, 0.1, 0.05, 0.7, 0.2) * 0.3
    return mix(card_whoosh(), at(lowpass(buzz, 2500), 0.05, total), at(sfx_chain_zap() * 0.5, 0.4, total))


def sfx_card_heat_flare() -> np.ndarray:
    n = int(0.7 * SR)
    hiss = highpass(noise(n), 2000) * env_adsr(n, 0.02, 0.1, 0.6, 0.4) * 0.35
    pop = at(zap(300, 1400, 0.08, square, 0.5, 0.5) * 0.4, 0.05, n)
    beep = at(chime([midi_hz(88)], 0.12, 0.0, sine, 0.1) * 0.3, 0.35, n)
    return mix(card_whoosh(), hiss, pop, beep)


def sfx_card_emp_burst() -> np.ndarray:
    n = int(0.8 * SR)
    thump = at(zap(180, 50, 0.25, sine) * 0.6, 0.05, n)
    crackle = highpass(noise(n), 3000) * env_adsr(n, 0.01, 0.05, 0.3, 0.5) * 0.25
    sweep = at(zap(2400, 300, 0.45, triangle, curve=0.4) * 0.3, 0.08, n)
    return mix(card_whoosh(), thump, crackle, sweep)


def sfx_card_repulsor() -> np.ndarray:
    n = int(0.5 * SR)
    puff = at(zap(900, 250, 0.18, triangle, curve=0.5) * 0.35, 0.04, n)
    hiss = highpass(noise(n), 2500) * env_adsr(n, 0.01, 0.05, 0.2, 0.25) * 0.15
    return mix(card_whoosh(0.2), puff, hiss)


def sfx_card_overpressure() -> np.ndarray:
    # Sobrepresión: a pump building pressure, then a low thump.
    n = int(0.55 * SR)
    rise = at(zap(180, 520, 0.28, triangle, curve=0.6) * 0.3, 0.0, n)
    thump = at(zap(140, 45, 0.22, sine, curve=0.4) * 0.6, 0.26, n)
    hiss = highpass(noise(n), 1800) * env_adsr(n, 0.2, 0.05, 0.2, 0.2) * 0.12
    return mix(card_whoosh(0.2), rise, thump, hiss)


def sfx_card_ready() -> np.ndarray:
    # A card's cooldown ended: short soft double blip.
    total = int(0.18 * SR)
    blip = chime([midi_hz(84)], 0.08, 0.0, sine, 0.08) * 0.35
    return mix(at(blip, 0.0, total), at(chime([midi_hz(91)], 0.08, 0.0, sine, 0.08) * 0.3, 0.06, total))


def sfx_card_jam() -> np.ndarray:
    n = int(0.35 * SR)
    static = bitcrush(bandpass(noise(n), 800, 5000), 4, 6) * env_adsr(n, 0.01, 0.05, 0.7, 0.15)
    buzz = square(np.full(n, 90.0), 0.5) * env_adsr(n, 0.01, 0.05, 0.6, 0.15) * 0.3
    return mix(static * 0.6, lowpass(buzz, 1200))


# ---------------------------------------------------------------- items by rarity

def sfx_item_r1() -> np.ndarray:
    return chime([midi_hz(76), midi_hz(83)], 0.22, 0.05, lambda f, n: square(np.full(n, f), 0.25), 0.18) * 0.35


def sfx_item_r2() -> np.ndarray:
    return sfx_item_pickup()


def sfx_item_r3() -> np.ndarray:
    notes = [midi_hz(m) for m in (64, 68, 71, 76, 80, 83, 88)]
    arp = chime(notes, 0.35, 0.05, lambda f, n: square(np.full(n, f), 0.3) * 0.6 + saw(np.full(n, f)) * 0.3, 0.3) * 0.35
    n = int(1.0 * SR)
    chord = sum(saw(np.full(n, midi_hz(m) * d)) for m in (64, 71, 76) for d in (0.996, 1.004)) / 6
    chord = lowpass(chord, 3000) * env_adsr(n, 0.02, 0.3, 0.4, 0.5) * 0.4
    out = mix(arp, at(chord, 0.3, n + int(0.3 * SR)))
    return out + echo(out, 0.15, 0.3) * 0.35


def sfx_item_r4() -> np.ndarray:
    total = int(2.4 * SR)
    rise_n = int(0.7 * SR)
    rise = lowpass_sweep(bandpass(noise(rise_n), 300, 9000), exp_sweep(400, 9000, rise_n)) * np.linspace(0, 1, rise_n) ** 2 * 0.5
    chord_n = int(1.7 * SR)
    t = np.arange(chord_n) / SR
    chord = np.zeros(chord_n)
    for m in (52, 59, 64, 68, 71, 76):
        for d in (0.994, 1.0, 1.006):
            chord += saw(np.full(chord_n, midi_hz(m) * d))
    chord /= 18
    # "Choir": formant-filtered saws give an 'aah'.
    choir = bandpass(chord, 600, 1300) + bandpass(chord, 2300, 3200) * 0.5 + lowpass(chord, 500) * 0.6
    choir *= env_adsr(chord_n, 0.08, 0.3, 0.7, 0.9) * (1 + 0.05 * np.sin(2 * np.pi * 5 * t))
    bells = chime([midi_hz(m) for m in (88, 92, 95, 100)], 0.8, 0.09, sine, 0.7) * 0.4
    sparkle = highpass(noise(chord_n), 7000) * (rng.uniform(0, 1, chord_n) > 0.97) * env_exp(chord_n, 1.4) * 1.5
    out = at(rise, 0.0, total) + at(choir * 1.4, 0.65, total) + at(bells, 0.7, total) + at(sparkle, 0.65, total)
    return out + reverb(out, 1.5, 6000) * 0.4


# ---------------------------------------------------------------- events

def sonar_ping(freq: float = 1400.0) -> np.ndarray:
    n = int(0.9 * SR)
    p = sine(np.full(n, freq)) * env_exp(n, 0.8) * 0.6
    return p + echo(p, 0.28, 0.4, 3000) * 0.5


def sfx_event_space() -> np.ndarray:
    total = int(1.6 * SR)
    return at(sonar_ping(1400), 0.0, total) + at(sonar_ping(1050), 0.5, total)


def sfx_event_objective() -> np.ndarray:
    total = int(1.2 * SR)
    chirp = bandpass(noise(int(0.08 * SR)), 1000, 4000) * 0.5
    out = at(chirp, 0.0, total)
    for i in range(3):
        n = int(0.1 * SR)
        out += at(square(np.full(n, 1320.0), 0.5) * env_adsr(n, 0.005, 0.01, 0.8, 0.02) * 0.3, 0.12 + i * 0.16, total)
    out += at(chime([midi_hz(84), midi_hz(91)], 0.4, 0.06, triangle, 0.35) * 0.5, 0.62, total)
    return out


def sfx_event_encounter() -> np.ndarray:
    total = int(1.2 * SR)
    comm = bitcrush(bandpass(noise(int(0.2 * SR)), 600, 3000), 5, 4) * 0.4
    tones = chime([midi_hz(m) for m in (69, 76, 81)], 0.5, 0.12, triangle, 0.4) * 0.5
    return at(comm, 0.0, total) + at(tones, 0.18, total)


def sfx_event_black_hole() -> np.ndarray:
    n = int(2.2 * SR)
    sub = sine(exp_sweep(90, 28, n)) * env_adsr(n, 0.4, 0.3, 0.8, 0.8)
    suck = lowpass_sweep(noise(n), exp_sweep(6000, 80, n)) * env_adsr(n, 0.05, 0.3, 0.7, 0.9) * 0.6
    return drive(sub + suck, 1.5) + reverb(suck, 1.8, 1500) * 0.4


def sfx_event_meteor() -> np.ndarray:
    total = int(2.2 * SR)
    out = lowpass(noise(total), 150) * env_adsr(total, 0.5, 0.5, 0.6, 0.8) * 3.0
    for i in range(4):
        n = int(0.7 * SR)
        whistle = sine(exp_sweep(rng.uniform(2200, 3000), rng.uniform(500, 800), n)) * env_adsr(n, 0.2, 0.1, 0.6, 0.3) * 0.2
        out += at(whistle, 0.2 + i * 0.35, total)
    return out


def sfx_event_solar() -> np.ndarray:
    n = int(1.8 * SR)
    flare = lowpass_sweep(noise(n), exp_sweep(500, 12000, n)) * env_adsr(n, 0.8, 0.2, 0.6, 0.6) * 0.6
    crackle = highpass(noise(n), 3000) * (rng.uniform(0, 1, n) > 0.95) * env_adsr(n, 0.5, 0.2, 0.8, 0.6)
    tone = saw(exp_sweep(110, 440, n)) * env_adsr(n, 0.8, 0.1, 0.5, 0.6) * 0.2
    return flare + crackle + lowpass(tone, 2000)


def sfx_event_ion() -> np.ndarray:
    n = int(1.6 * SR)
    static = bitcrush(bandpass(noise(n), 500, 7000), 5, 3) * env_adsr(n, 0.05, 0.2, 0.6, 0.6) * 0.5
    garble = robot_voice(1.0, 140.0, 0.8, crush=5) * 0.4
    return mix(static, at(garble, 0.25, n))


def sfx_event_chase() -> np.ndarray:
    n = int(1.6 * SR)
    t = np.arange(n) / SR
    f = exp_sweep(60, 220, n)
    engine = (saw(f) + square(f * 0.5, 0.5) * 0.5) * (0.8 + 0.2 * np.sin(2 * np.pi * 25 * t))
    engine = lowpass_sweep(engine, exp_sweep(400, 3000, n)) * env_adsr(n, 0.2, 0.1, 0.8, 0.4)
    return mix(engine * 0.6, fit(sfx_event_alarm(), n) * 0.4)


def sfx_event_asteroids() -> np.ndarray:
    total = int(1.6 * SR)
    out = at(sonar_ping(900), 0.0, total)
    for i in range(6):
        out += at(sfx_meteor_crack() * 0.25, 0.3 + rng.uniform(0, 1.0), total)
    return out


def sfx_event_distress() -> np.ndarray:
    # S O S in morse.
    code = [0.08, 0.08, 0.08, 0.24, 0.24, 0.24, 0.08, 0.08, 0.08]
    total = int(2.6 * SR)
    out = np.zeros(total)
    pos = 0.0
    for i, d in enumerate(code):
        n = int(d * SR)
        out += at(sine(np.full(n, 880.0)) * env_adsr(n, 0.005, 0.01, 0.9, 0.01) * 0.5, pos, total)
        pos += d + (0.08 if i not in (2, 5) else 0.2)
    radio = bandpass(noise(total), 1000, 3500) * 0.05
    return out + radio


def sfx_event_portal() -> np.ndarray:
    return sfx_portal()


def sfx_event_survive() -> np.ndarray:
    total = int(1.6 * SR)
    out = np.zeros(total)
    for i in range(3):
        n = int(0.12 * SR)
        out += at(square(np.full(n, 660.0), 0.5) * env_adsr(n, 0.005, 0.02, 0.8, 0.03) * 0.3, i * 0.35, total)
    n = int(0.5 * SR)
    go = (saw(np.full(n, 990.0)) + saw(np.full(n, 1485.0))) * 0.3 * env_adsr(n, 0.005, 0.1, 0.6, 0.3)
    out += at(lowpass(go, 4000), 1.05, total) + at(drum_kick(1.2) * 0.8, 1.05, total)
    return out


def sfx_event_crystals() -> np.ndarray:
    notes = [midi_hz(m) for m in (88, 95, 91, 100, 96)]
    c = chime(notes, 0.6, 0.11, sine, 0.55) * 0.5
    return c + reverb(c, 1.3, 8000) * 0.5


def sfx_event_core() -> np.ndarray:
    n = int(1.5 * SR)
    hum = (saw(exp_sweep(40, 110, n)) + sine(exp_sweep(80, 220, n))) * env_adsr(n, 0.6, 0.1, 0.8, 0.3)
    return mix(lowpass(hum, 1500) * 0.5, at(sfx_event_alarm() * 0.4, 0.5, n))


def sfx_event_hunt() -> np.ndarray:
    n = int(1.6 * SR)
    t = np.arange(n) / SR
    siren = saw(700 + 300 * np.sin(2 * np.pi * 1.6 * t)) * env_adsr(n, 0.05, 0.1, 0.8, 0.3)
    return lowpass(siren, 3000) * 0.4


def sfx_event_merchant() -> np.ndarray:
    return sfx_event_encounter()


# ---------------------------------------------------------------- decisions

def stinger_pad(notes: list[int], dur: float, cutoff: float, attack: float = 0.3) -> np.ndarray:
    n = int(dur * SR)
    pad = sum(saw(np.full(n, midi_hz(m) * d)) for m in notes for d in (0.995, 1.005)) / (2 * len(notes))
    return lowpass(pad, cutoff) * env_adsr(n, attack, 0.3, 0.7, dur * 0.4)


def sfx_dec_clinic() -> np.ndarray:
    total = int(2.0 * SR)
    pad = stinger_pad([57, 60, 63, 66], 2.0, 1400, 0.5) * 0.6  # diminished: uneasy
    out = at(pad, 0.0, total)
    for i in range(4):  # heart monitor
        n = int(0.08 * SR)
        out += at(sine(np.full(n, 1000.0)) * env_adsr(n, 0.002, 0.01, 0.8, 0.02) * 0.35, 0.2 + i * 0.45, total)
    return out + reverb(out, 1.3) * 0.3


def sfx_dec_black_market() -> np.ndarray:
    total = int(2.0 * SR)
    bass = sum(at(synth_bass(midi_hz(m), 0.3, 700) * 0.6, i * 0.3, total) for i, m in enumerate((40, 43, 45, 46, 45)))
    chord = at(stinger_pad([62, 65, 69, 72, 76], 1.4, 2200, 0.05) * 0.5, 0.6, total)  # minor 9
    return bass + chord + reverb(chord, 1.2) * 0.3


def sfx_dec_bounty() -> np.ndarray:
    total = int(1.6 * SR)
    cock = at(bandpass(noise(int(0.03 * SR)), 1500, 7000) * 0.8, 0.0, total) + at(bandpass(noise(int(0.04 * SR)), 900, 5000) * 0.8, 0.14, total)
    sting = at(stinger_pad([50, 53, 57, 61], 1.2, 2500, 0.01) * 0.7, 0.35, total)
    return cock + sting + at(drum_kick() * 0.6, 0.35, total)


def sfx_dec_pod() -> np.ndarray:
    total = int(2.0 * SR)
    hollow = bandpass(noise(total), 200, 600) * env_adsr(total, 0.6, 0.3, 0.6, 0.8) * 0.4
    return at(sonar_ping(700), 0.1, total) + hollow + at(sonar_ping(700) * 0.6, 1.0, total)


def sfx_dec_casino() -> np.ndarray:
    total = int(1.8 * SR)
    out = np.zeros(total)
    for i in range(10):  # slot reels
        out += at(zap(1500 + 80 * (i % 4), 900, 0.03, square, 0.5, 0.5) * 0.3, i * 0.06, total)
    jingle = chime([midi_hz(m) for m in (72, 76, 79, 84, 79, 84, 88)], 0.25, 0.08, lambda f, n: square(np.full(n, f), 0.25), 0.2)
    out += at(jingle * 0.4, 0.65, total)
    return out


def sfx_dec_reactor() -> np.ndarray:
    n = int(2.0 * SR)
    t = np.arange(n) / SR
    hum = saw(exp_sweep(55, 75, n)) * (0.6 + 0.4 * np.sin(2 * np.pi * sweep(2, 9, n) * t))
    hum = lowpass(hum, 900) * env_adsr(n, 0.3, 0.2, 0.8, 0.5)
    geiger = highpass(noise(n), 3000) * (rng.uniform(0, 1, n) > 0.996) * 4
    return hum * 0.6 + geiger * 0.4


def sfx_dec_pirate() -> np.ndarray:
    total = int(2.0 * SR)
    out = np.zeros(total)
    for i, m in enumerate((45, 45, 52)):
        n = int((0.35 if i < 2 else 1.1) * SR)
        f = midi_hz(m)
        horn = (saw(np.full(n, f)) + saw(np.full(n, f * 1.007)) + square(np.full(n, f * 0.5), 0.5) * 0.5) * 0.3
        out += at(lowpass(horn, 1500) * env_adsr(n, 0.04, 0.1, 0.8, 0.2), i * 0.4, total)
    return out + reverb(out, 1.3) * 0.3


def sfx_dec_rogue_ai() -> np.ndarray:
    total = int(2.0 * SR)
    voice = robot_voice(1.2, 110.0, 1.6, crush=4) * 0.5
    blips = np.zeros(total)
    for i in range(14):
        n = int(0.03 * SR)
        blips += at(square(np.full(n, rng.choice([660, 880, 1320, 1760, 2640])), 0.5) * 0.2, i * 0.07, total)
    return at(voice, 0.2, total) + blips


def sfx_dec_graveyard() -> np.ndarray:
    n = int(2.4 * SR)
    t = np.arange(n) / SR
    wind = bandpass(noise(n), 300, 1200) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.4 * t)) * env_adsr(n, 0.8, 0.2, 0.7, 0.8)
    out = wind * 0.6
    for i in range(3):  # creaking hull
        m = int(0.4 * SR)
        creak = saw(exp_sweep(rng.uniform(70, 110), rng.uniform(50, 80), m)) * env_adsr(m, 0.05, 0.1, 0.6, 0.2)
        out += at(bandpass(creak, 200, 1800) * 0.3, 0.3 + i * 0.6, n)
    return out + reverb(out, 1.6) * 0.4


def sfx_dec_derelict() -> np.ndarray:
    # Abandoned ship: hull creaks in the dark, then its computer wakes up and
    # reads out three coordinates (three rising beeps).
    n = int(2.4 * SR)
    t = np.arange(n) / SR
    hum = bandpass(noise(n), 150, 700) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.3 * t)) * env_adsr(n, 0.6, 0.2, 0.6, 0.8)
    out = hum * 0.45
    m = int(0.5 * SR)
    creak = saw(exp_sweep(90, 60, m)) * env_adsr(m, 0.05, 0.1, 0.6, 0.25)
    out += at(bandpass(creak, 200, 1600) * 0.3, 0.1, n)
    for i, note in enumerate((76, 79, 83)):
        k = int(0.14 * SR)
        beep = square(np.full(k, midi_hz(note)), duty=0.3) * env_adsr(k, 0.005, 0.03, 0.5, 0.06)
        out += at(lowpass(beep, 3000) * 0.22, 0.9 + i * 0.28, n)
    return out + reverb(out, 1.4) * 0.35


def sfx_dec_void_altar() -> np.ndarray:
    n = int(2.6 * SR)
    t = np.arange(n) / SR
    chord = np.zeros(n)
    for m in (38, 45, 50, 53, 57):
        for d in (0.993, 1.0, 1.007):
            chord += saw(np.full(n, midi_hz(m) * d))
    chord /= 15
    choir = (bandpass(chord, 400, 900) + bandpass(chord, 900, 1300) * 0.6 + lowpass(chord, 300)) * (1 + 0.05 * np.sin(2 * np.pi * 4.5 * t))
    choir *= env_adsr(n, 0.9, 0.3, 0.8, 0.9)
    sub = sine(np.full(n, midi_hz(38))) * env_adsr(n, 1.0, 0.2, 0.8, 0.8) * 0.12
    bell = at(chime([midi_hz(74)], 1.6, 0, sine, 1.5), 0.5, n) * 0.25
    out = highpass(choir, 120) * 2.2 + sub + bell
    return out + reverb(out, 1.8, 3000) * 0.5


def sfx_decision_choose() -> np.ndarray:
    return chime([midi_hz(76), midi_hz(83), midi_hz(88)], 0.35, 0.05, triangle, 0.3) * 0.5


# ---------------------------------------------------------------- run moments

def sfx_shockwave() -> np.ndarray:
    n = int(0.6 * SR)
    whomp = sine(exp_sweep(120, 40, n)) * env_exp(n, 0.5)
    air = lowpass_sweep(noise(n), exp_sweep(4000, 300, n)) * env_exp(n, 0.4) * 0.6
    ring = sine(exp_sweep(900, 300, n)) * env_exp(n, 0.3) * 0.2
    return drive(whomp + air + ring, 1.5)


def sfx_merchant_angry() -> np.ndarray:
    total = int(1.4 * SR)
    out = np.zeros(total)
    for i, m in enumerate((64, 61, 57)):
        n = int(0.4 * SR)
        f = midi_hz(m)
        horn = (saw(np.full(n, f)) + saw(np.full(n, f * 1.02))) * 0.3
        out += at(lowpass(horn, 1500) * env_adsr(n, 0.02, 0.1, 0.7, 0.2), i * 0.3, total)
    return out + at(robot_voice(0.5, 80.0, 0.6) * 0.3, 0.8, total)


def sfx_game_over() -> np.ndarray:
    total = int(3.5 * SR)
    out = np.zeros(total)
    for i, chord in enumerate(([57, 60, 64], [53, 57, 60], [52, 55, 59], [45, 52, 57, 60])):
        dur = 0.7 if i < 3 else 2.0
        out += at(stinger_pad(chord, dur + 0.3, 1600, 0.05) * 0.7, i * 0.6, total)
    out = lowpass_sweep(out, exp_sweep(4000, 600, total))
    return out + reverb(out, 1.6, 3000) * 0.5


def sfx_victory() -> np.ndarray:
    total = int(2.8 * SR)
    out = np.zeros(total)
    seq = [(0.0, 0.15, 67), (0.15, 0.15, 71), (0.3, 0.15, 74), (0.45, 0.6, 79), (1.1, 1.4, 83)]
    for pos, dur, m in seq:
        out += at(synth_lead(midi_hz(m), dur + 0.1) * 0.5, pos, total)
    chord = stinger_pad([55, 62, 67, 71, 74], 1.8, 3000, 0.05) * 0.6
    out += at(chord, 1.1, total) + at(drum_snare() * 0.5, 1.1, total) + at(drum_kick() * 0.7, 1.1, total)
    return out + reverb(out, 1.4, 5000) * 0.4


EXTRA_SOUNDS = [
    # Enemy moves
    ("enemy_shot_turret", sfx_enemy_shot_turret, "sfx", "SFX", -16.0, 0.08, 3, 0.06, True),
    ("enemy_shot_scatter_turret", sfx_enemy_shot_scatter, "sfx", "SFX", -14.0, 0.08, 3, 0.08, True),
    ("enemy_shot_spiral_turret", sfx_enemy_shot_spiral, "sfx", "SFX", -18.0, 0.1, 3, 0.06, True),
    ("enemy_shot_sniper", sfx_enemy_shot_sniper, "sfx", "SFX", -11.0, 0.04, 2, 0.1, True),
    ("enemy_shot_bomber", sfx_enemy_shot_bomber, "sfx", "SFX", -14.0, 0.1, 3, 0.08, True),
    ("enemy_dash_windup", sfx_enemy_dash_windup, "sfx", "SFX", -17.0, 0.08, 2, 0.1, True),
    ("enemy_dash", sfx_enemy_dash, "sfx", "SFX", -15.0, 0.1, 2, 0.08, True),
    ("enemy_blink", sfx_enemy_blink, "sfx", "SFX", -14.0, 0.1, 2, 0.08, True),
    ("enemy_heal", sfx_enemy_heal, "sfx", "SFX", -16.0, 0.05, 2, 0.2, True),
    ("enemy_spawn", sfx_enemy_spawn, "sfx", "SFX", -16.0, 0.1, 2, 0.12, True),
    # Boss voices: one set per boss id (fallback: boss_roar, boss_phase...)
    ("boss_roar_mother_leech", sfx_roar_leech, "sfx", "SFX", -3.0, 0.0, 1, 0.5, False),
    ("boss_phase_mother_leech", sfx_phase_leech, "sfx", "SFX", -4.0, 0.0, 1, 0.5, False),
    ("boss_death_mother_leech", sfx_death_leech, "sfx", "SFX", -2.0, 0.0, 1, 1.0, False),
    ("boss_shot_mother_leech", sfx_shot_leech, "sfx", "SFX", -15.0, 0.1, 3, 0.07, True),
    ("boss_roar_fortress", sfx_roar_fortress, "sfx", "SFX", -3.0, 0.0, 1, 0.5, False),
    ("boss_phase_fortress", sfx_phase_fortress, "sfx", "SFX", -4.0, 0.0, 1, 0.5, False),
    ("boss_death_fortress", sfx_death_fortress, "sfx", "SFX", -2.0, 0.0, 1, 1.0, False),
    ("boss_shot_fortress", sfx_shot_fortress, "sfx", "SFX", -14.0, 0.08, 3, 0.07, True),
    ("boss_roar_fortress_elite", lambda: sfx_roar_fortress(0.8, 1.8), "sfx", "SFX", -3.0, 0.0, 1, 0.5, False),
    ("boss_phase_fortress_elite", lambda: sfx_phase_fortress(0.8, 1.8), "sfx", "SFX", -4.0, 0.0, 1, 0.5, False),
    ("boss_death_fortress_elite", lambda: sfx_death_fortress(0.8, 1.8), "sfx", "SFX", -2.0, 0.0, 1, 1.0, False),
    ("boss_shot_fortress_elite", lambda: sfx_shot_fortress(0.8), "sfx", "SFX", -14.0, 0.08, 3, 0.07, True),
    ("boss_roar_corsair", sfx_roar_corsair, "sfx", "SFX", -3.0, 0.0, 1, 0.5, False),
    ("boss_phase_corsair", sfx_phase_corsair, "sfx", "SFX", -4.0, 0.0, 1, 0.5, False),
    ("boss_death_corsair", sfx_death_corsair, "sfx", "SFX", -2.0, 0.0, 1, 1.0, False),
    ("boss_shot_corsair", sfx_shot_corsair, "sfx", "SFX", -15.0, 0.08, 3, 0.07, True),
    ("boss_roar_oracle", sfx_roar_oracle, "sfx", "SFX", -3.0, 0.0, 1, 0.5, False),
    ("boss_phase_oracle", sfx_phase_oracle, "sfx", "SFX", -4.0, 0.0, 1, 0.5, False),
    ("boss_death_oracle", sfx_death_oracle, "sfx", "SFX", -2.0, 0.0, 1, 1.0, False),
    ("boss_shot_oracle", sfx_shot_oracle, "sfx", "SFX", -15.0, 0.08, 3, 0.07, True),
    ("boss_roar_forge", sfx_roar_forge, "sfx", "SFX", -3.0, 0.0, 1, 0.5, False),
    ("boss_phase_forge", sfx_phase_forge, "sfx", "SFX", -4.0, 0.0, 1, 0.5, False),
    ("boss_death_forge", sfx_death_forge, "sfx", "SFX", -2.0, 0.0, 1, 1.0, False),
    ("boss_shot_forge", sfx_shot_forge, "sfx", "SFX", -15.0, 0.08, 3, 0.07, True),
    ("boss_roar_mirror", sfx_roar_mirror, "sfx", "SFX", -3.0, 0.0, 1, 0.5, False),
    ("boss_phase_mirror", sfx_phase_mirror, "sfx", "SFX", -4.0, 0.0, 1, 0.5, False),
    ("boss_death_mirror", sfx_death_mirror, "sfx", "SFX", -2.0, 0.0, 1, 1.0, False),
    ("boss_shot_mirror", sfx_shot_mirror, "sfx", "SFX", -15.0, 0.08, 3, 0.07, True),
    ("boss_roar_ship_echo", sfx_roar_echo, "sfx", "SFX", -3.0, 0.0, 1, 0.5, False),
    ("boss_phase_ship_echo", sfx_phase_echo, "sfx", "SFX", -4.0, 0.0, 1, 0.5, False),
    ("boss_death_ship_echo", sfx_death_echo, "sfx", "SFX", -2.0, 0.0, 1, 1.0, False),
    ("boss_shot_ship_echo", sfx_shot_echo, "sfx", "SFX", -15.0, 0.08, 3, 0.07, True),
    ("corsair_anchor", sfx_corsair_anchor, "sfx", "SFX", -6.0, 0.03, 1, 0.2, True),
    ("oracle_reflect", sfx_oracle_reflect, "sfx", "SFX", -12.0, 0.08, 3, 0.06, True),
    ("forge_hammer", sfx_forge_hammer, "sfx", "SFX", -4.0, 0.04, 2, 0.1, True),
    ("mirror_shatter", lambda: shatter(0.7), "sfx", "SFX", -9.0, 0.08, 2, 0.1, True),
    ("boss_shot", sfx_shot_fortress, "sfx", "SFX", -15.0, 0.08, 3, 0.07, True),
    # Cards
    ("card_play_patch_hull", sfx_card_patch_hull, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_heavy_rounds", sfx_card_heavy_rounds, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_overclock", sfx_card_overclock, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_plasma_core", sfx_card_plasma_core, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_rapid_fire", sfx_card_rapid_fire, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_thrusters", sfx_card_thrusters, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_ammo_belt", sfx_card_ammo_belt, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_emergency_boost", sfx_card_emergency_boost, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_field_repairs", sfx_card_field_repairs, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_focus_lens", sfx_card_focus_lens, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_overdrive", sfx_card_overdrive, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_maneuver", sfx_card_maneuver, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_rail_coil", sfx_card_rail_coil, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_heavy_slug", sfx_card_heavy_slug, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_phase_shift", sfx_card_phase_shift, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_ballast", sfx_card_ballast, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_prism_burst", sfx_card_prism_burst, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_borrowed_beam", sfx_card_borrowed_beam, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_swarm", sfx_card_swarm, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_emergency_shield", sfx_card_emergency_shield, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_power_surge", sfx_card_power_surge, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_heat_flare", sfx_card_heat_flare, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_emp_burst", sfx_card_emp_burst, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_repulsor", sfx_card_repulsor, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_overpressure", sfx_card_overpressure, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_ready", sfx_card_ready, "sfx", "UI", -12.0, 0.05, 3, 0.05, False),
    ("card_jam", sfx_card_jam, "sfx", "SFX", -9.0, 0.0, 1, 0.2, False),
    # Items by rarity (1 relleno, 2 mejora, 3 clave, 4 legendario)
    ("item_pickup_r1", sfx_item_r1, "sfx", "SFX", -8.0, 0.03, 1, 0.1, False),
    ("item_pickup_r2", sfx_item_r2, "sfx", "SFX", -6.0, 0.0, 1, 0.1, False),
    ("item_pickup_r3", sfx_item_r3, "sfx", "SFX", -5.0, 0.0, 1, 0.1, False),
    ("item_pickup_r4", sfx_item_r4, "sfx", "SFX", -3.0, 0.0, 1, 0.1, False),
    # Event starts: by category, then by event id
    ("event_start_hazard", sfx_event_alarm, "sfx", "SFX", -9.0, 0.0, 1, 1.0, False),
    ("event_start_space", sfx_event_space, "sfx", "SFX", -8.0, 0.0, 1, 1.0, False),
    ("event_start_objective", sfx_event_objective, "sfx", "SFX", -8.0, 0.0, 1, 1.0, False),
    ("event_start_encounter", sfx_event_encounter, "sfx", "SFX", -8.0, 0.0, 1, 1.0, False),
    ("event_start_black_hole", sfx_event_black_hole, "sfx", "SFX", -5.0, 0.0, 1, 1.0, False),
    ("event_start_meteor_shower", sfx_event_meteor, "sfx", "SFX", -6.0, 0.0, 1, 1.0, False),
    ("event_start_solar_storm", sfx_event_solar, "sfx", "SFX", -7.0, 0.0, 1, 1.0, False),
    ("event_start_ion_storm", sfx_event_ion, "sfx", "SFX", -7.0, 0.0, 1, 1.0, False),
    ("event_start_chase", sfx_event_chase, "sfx", "SFX", -7.0, 0.0, 1, 1.0, False),
    ("event_start_asteroid_field", sfx_event_asteroids, "sfx", "SFX", -8.0, 0.0, 1, 1.0, False),
    ("event_start_distress", sfx_event_distress, "sfx", "SFX", -8.0, 0.0, 1, 1.0, False),
    ("event_start_unstable_portal", sfx_event_portal, "sfx", "SFX", -7.0, 0.0, 1, 1.0, False),
    ("event_start_survive", sfx_event_survive, "sfx", "SFX", -8.0, 0.0, 1, 1.0, False),
    ("event_start_crystal_harvest", sfx_event_crystals, "sfx", "SFX", -8.0, 0.0, 1, 1.0, False),
    ("event_start_defend_core", sfx_event_core, "sfx", "SFX", -7.0, 0.0, 1, 1.0, False),
    ("event_start_hunt", sfx_event_hunt, "sfx", "SFX", -9.0, 0.0, 1, 1.0, False),
    ("event_start_merchant", sfx_event_merchant, "sfx", "SFX", -8.0, 0.0, 1, 1.0, False),
    # Decision events: one sting per event id
    ("decision_open_back_alley_clinic", sfx_dec_clinic, "sfx", "UI", -6.0, 0.0, 1, 0.5, False),
    ("decision_open_black_market", sfx_dec_black_market, "sfx", "UI", -6.0, 0.0, 1, 0.5, False),
    ("decision_open_bounty_contract", sfx_dec_bounty, "sfx", "UI", -6.0, 0.0, 1, 0.5, False),
    ("decision_open_drifting_pod", sfx_dec_pod, "sfx", "UI", -6.0, 0.0, 1, 0.5, False),
    ("decision_open_orbital_casino", sfx_dec_casino, "sfx", "UI", -6.0, 0.0, 1, 0.5, False),
    ("decision_open_overloaded_reactor", sfx_dec_reactor, "sfx", "UI", -6.0, 0.0, 1, 0.5, False),
    ("decision_open_pirate_toll", sfx_dec_pirate, "sfx", "UI", -6.0, 0.0, 1, 0.5, False),
    ("decision_open_rogue_ai", sfx_dec_rogue_ai, "sfx", "UI", -6.0, 0.0, 1, 0.5, False),
    ("decision_open_ship_graveyard", sfx_dec_graveyard, "sfx", "UI", -6.0, 0.0, 1, 0.5, False),
    ("decision_open_derelict_ship", sfx_dec_derelict, "sfx", "UI", -6.0, 0.0, 1, 0.5, False),
    ("decision_open_void_altar", sfx_dec_void_altar, "sfx", "UI", -5.0, 0.0, 1, 0.5, False),
    ("decision_choose", sfx_decision_choose, "sfx", "UI", -9.0, 0.0, 1, 0.1, False),
    # Run moments
    ("shockwave", sfx_shockwave, "sfx", "SFX", -8.0, 0.06, 2, 0.1, True),
    ("merchant_angry", sfx_merchant_angry, "sfx", "SFX", -7.0, 0.0, 1, 1.0, False),
    ("game_over", sfx_game_over, "sfx", "SFX", -5.0, 0.0, 1, 2.0, False),
    ("victory", sfx_victory, "sfx", "SFX", -6.0, 0.0, 1, 2.0, False),
] + [("enemy_death_%s" % eid, make_enemy_death(eid), "sfx", "SFX", -10.0 if ENEMY_DEATHS[eid][2] < 0.6 else -8.0,
      0.06, 4 if ENEMY_DEATHS[eid][2] < 0.6 else 2, 0.03 if ENEMY_DEATHS[eid][2] < 0.6 else 0.08, True)
     for eid in ENEMY_DEATHS]

# ---------------------------------------------------------------- more ship and run sounds

def loop_low_hull() -> np.ndarray:
    """Heartbeat-like warning while the hull is almost gone (1 s, loops)."""
    n = int(1.0 * SR)
    out = np.zeros(n)
    for pos, g in ((0.0, 1.0), (0.22, 0.7)):
        m = int(0.18 * SR)
        beat = sine(exp_sweep(90, 45, m)) * env_exp(m, 0.18) * g
        out += at(beat, pos, n)
    blip = sine(np.full(int(0.06 * SR), 1760.0)) * env_exp(int(0.06 * SR), 0.06) * 0.15
    return out + at(blip, 0.5, n)


def sfx_energy_full() -> np.ndarray:
    n = int(0.35 * SR)
    up = sine(exp_sweep(600, 1800, n)) * env_adsr(n, 0.15, 0.05, 0.5, 0.15) * 0.5
    return mix(up, at(chime([midi_hz(91)], 0.3, 0, triangle, 0.25) * 0.4, 0.15, n))


def sfx_card_draw() -> np.ndarray:
    n = int(0.12 * SR)
    swish = lowpass_sweep(bandpass(noise(n), 1000, 9000), exp_sweep(2000, 9000, n)) * env_adsr(n, 0.03, 0.02, 0.5, 0.06)
    return swish * 0.6


def sfx_solar_stripe() -> np.ndarray:
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    buzz = saw(np.full(n, 220.0)) * (0.5 + 0.5 * np.sin(2 * np.pi * 14 * t))
    return lowpass_sweep(buzz, exp_sweep(800, 5000, n)) * env_adsr(n, 0.2, 0.1, 0.7, 0.2) * 0.5


EXTRA_SOUNDS += [
    ("low_hull_loop", loop_low_hull, "loop", "SFX", -10.0, 0.0, 1, 0.0, False),
    ("energy_full", sfx_energy_full, "sfx", "UI", -14.0, 0.0, 1, 0.5, False),
    ("card_draw", sfx_card_draw, "sfx", "UI", -16.0, 0.08, 2, 0.08, False),
    ("solar_stripe", sfx_solar_stripe, "sfx", "SFX", -12.0, 0.05, 2, 0.3, False),
]

def sfx_ship_ability_dash() -> np.ndarray:
    # Caza "Impulso": fast rising whoosh with a bright tail.
    n = int(0.4 * SR)
    whoosh = bandpass(noise(n), 900, 5000) * env_adsr(n, 0.01, 0.08, 0.3, 0.25) * 0.5
    rise = zap(300, 1800, 0.22, triangle, curve=0.6) * 0.35
    return mix(whoosh, at(rise, 0.0, n))


def sfx_ship_ability_shockwave() -> np.ndarray:
    # Tanque "Onda de choque": heavy boom and a rolling low sweep.
    n = int(0.9 * SR)
    boom = at(zap(140, 35, 0.5, sine) * 0.8, 0.0, n)
    rumble = lowpass(noise(n), 400) * env_exp(n, 0.35) * 0.5
    ring = at(zap(900, 200, 0.4, triangle, curve=0.5) * 0.2, 0.02, n)
    return mix(boom, rumble, ring)


def sfx_ship_ability_overcharge() -> np.ndarray:
    # Láser "Sobrecarga": electric charge that climbs and buzzes.
    n = int(0.7 * SR)
    climb = zap(200, 1400, 0.55, saw, curve=0.8) * 0.3
    buzz = square(sweep(60, 120, n)) * env_adsr(n, 0.05, 0.1, 0.5, 0.3) * 0.12
    crackle = highpass(noise(n), 4000) * env_adsr(n, 0.2, 0.1, 0.3, 0.2) * 0.15
    return mix(at(climb, 0.0, n), lowpass(buzz, 2000), crackle)


def sfx_ship_ability_phase() -> np.ndarray:
    # Cristal "Refracción": glassy shimmer chord that fades.
    n = int(0.8 * SR)
    env = env_exp(n, 0.4, attack=0.01)
    chord = (sine(1320, n) + sine(1760, n) * 0.7 + sine(2640, n) * 0.4) * env * 0.25
    shimmer = highpass(noise(n), 6000) * env * 0.08
    return echo(mix(chord, shimmer), 0.09, 0.35)


EXTRA_SOUNDS += [
    ("ship_ability_dash", sfx_ship_ability_dash, "sfx", "SFX", -8.0, 0.05, 2, 0.1, False),
    ("ship_ability_shockwave", sfx_ship_ability_shockwave, "sfx", "SFX", -6.0, 0.03, 2, 0.1, False),
    ("ship_ability_overcharge", sfx_ship_ability_overcharge, "sfx", "SFX", -8.0, 0.0, 1, 0.1, False),
    ("ship_ability_phase", sfx_ship_ability_phase, "sfx", "SFX", -8.0, 0.0, 1, 0.1, False),
]


# --- Unlockable content (meta progression) -----------------------------------

def sfx_card_ace_rush() -> np.ndarray:
    # Caza "Ráfaga de as": fast rising whoosh with two quick blips.
    n = int(0.7 * SR)
    rise = at(zap(300, 1800, 0.3, saw, curve=0.6) * 0.25, 0.05, n)
    blips = at(chime([midi_hz(84), midi_hz(91)], 0.08, 0.07, square, 0.1) * 0.2, 0.3, n)
    return mix(card_whoosh(), lowpass(rise, 5000), blips)


def sfx_card_reactive_plating() -> np.ndarray:
    # Tanque "Blindaje reactivo": heavy metal clank and a low hum.
    n = int(0.9 * SR)
    clank = at(bandpass(noise(int(0.06 * SR)), 600, 3000) * 0.8, 0.06, n)
    hum = sine(sweep(70, 90, n)) * env_adsr(n, 0.05, 0.1, 0.6, 0.4) * 0.35
    return mix(card_whoosh(), clank, at(drum_kick() * 0.5, 0.06, n), hum)


def sfx_card_total_focus() -> np.ndarray:
    # Láser "Foco total": narrowing high whine that locks on.
    n = int(0.8 * SR)
    whine = at(zap(2400, 900, 0.45, triangle, curve=0.5) * 0.25, 0.05, n)
    lock = at(chime([midi_hz(93)], 0.15, 0.0, sine, 0.12) * 0.3, 0.5, n)
    return mix(card_whoosh(), whine, lock)


def sfx_card_prismatic_refraction() -> np.ndarray:
    # Cristal "Refracción prismática": glass arpeggio with shimmer.
    n = int(0.9 * SR)
    arp = at(chime([midi_hz(m) for m in (84, 88, 91, 96)], 0.12, 0.06, sine, 0.25) * 0.3, 0.05, n)
    shimmer = highpass(noise(n), 6500) * env_exp(n, 0.3, attack=0.02) * 0.07
    return echo(mix(card_whoosh(), arp, shimmer), 0.08, 0.3)


def sfx_dec_card_smuggler() -> np.ndarray:
    total = int(1.8 * SR)
    shuffle = sum(at(bandpass(noise(int(0.03 * SR)), 2000, 8000) * 0.5, i * 0.07, total) for i in range(6))
    chord = at(stinger_pad([57, 60, 64, 67], 1.2, 2400, 0.05) * 0.5, 0.45, total)
    return shuffle + chord + reverb(chord, 1.0) * 0.25


def sfx_dec_cloning_bay() -> np.ndarray:
    total = int(2.0 * SR)
    bubbles = sum(at(sonar_ping(500 + 120 * i) * 0.25, 0.2 + i * 0.22, total) for i in range(4))
    pad = at(stinger_pad([60, 64, 67, 71], 1.4, 1800, 0.3) * 0.45, 0.3, total)
    return bubbles + pad


def sfx_dec_smuggler_beacon() -> np.ndarray:
    total = int(2.0 * SR)
    beeps = sum(at(chime([midi_hz(81)], 0.08, 0.0, square, 0.08) * 0.25, t, total) for t in (0.0, 0.15, 0.3, 0.75, 0.9))
    sting = at(stinger_pad([48, 51, 55, 58], 1.2, 2200, 0.05) * 0.6, 0.5, total)
    return beeps + sting + reverb(sting, 1.1) * 0.25


EXTRA_SOUNDS += [
    ("card_play_ace_rush", sfx_card_ace_rush, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_reactive_plating", sfx_card_reactive_plating, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_total_focus", sfx_card_total_focus, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_prismatic_refraction", sfx_card_prismatic_refraction, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("decision_open_card_smuggler", sfx_dec_card_smuggler, "sfx", "UI", -6.0, 0.0, 1, 0.5, False),
    ("decision_open_cloning_bay", sfx_dec_cloning_bay, "sfx", "UI", -6.0, 0.0, 1, 0.5, False),
    ("decision_open_smuggler_beacon", sfx_dec_smuggler_beacon, "sfx", "UI", -6.0, 0.0, 1, 0.5, False),
]


# ---------------------------------------------------------------- items, batch 2

def sfx_item_cargo_net() -> np.ndarray:
    n = int(0.6 * SR)
    pull = bandpass(noise(n), 500, 3500) * env_adsr(n, 0.25, 0.1, 0.4, 0.2) * 0.35
    clinks = sum(at(chime([f], 0.12, 0, triangle, 0.07) * 0.35, 0.12 + 0.07 * i, n)
                 for i, f in enumerate((1900, 2300, 1700, 2600, 2900)))
    return mix(pull, clinks)


def sfx_item_flight_recorder() -> np.ndarray:
    n = int(0.4 * SR)
    beeps = sum(at(chime([1250], 0.07, 0, square, 0.06) * 0.3, t, n) for t in (0.0, 0.1))
    return mix(beeps, at(zap(300, 900, 0.18, triangle) * 0.35, 0.18, n))


def sfx_item_flight_medal() -> np.ndarray:
    x = chime([midi_hz(m) for m in (79, 83, 86, 91)], 0.7, 0.08, triangle, 0.3) * 0.5
    return x + reverb(x, 0.8) * 0.25


def sfx_item_launch_catapult() -> np.ndarray:
    n = int(0.75 * SR)
    clank = at(chime([210, 317, 489], 0.18, 0, square, 0.07) * 0.35, 0.0, n)
    roar = lowpass_sweep(noise(n), exp_sweep(400, 7000, n)) * env_adsr(n, 0.12, 0.1, 0.5, 0.45) * 0.5
    return mix(clank, roar, at(zap(90, 420, 0.5, saw, curve=0.7) * 0.18, 0.06, n))


def sfx_item_taximeter() -> np.ndarray:
    n = int(0.22 * SR)
    click = highpass(noise(n), 3000) * env_exp(n, 0.012) * 0.4
    return mix(click, at(chime([2100, 2800], 0.16, 0.03, triangle, 0.1) * 0.4, 0.03, n))


def sfx_item_last_bell() -> np.ndarray:
    # Boxing bell: two inharmonic strikes.
    n = int(1.3 * SR)
    m = int(1.0 * SR)
    strike = sum(sine(620 * r, m) * env_exp(m, 0.42 / (1 + i * 0.5)) * a
                 for i, (r, a) in enumerate(((1, 0.5), (2.0, 0.35), (2.74, 0.3), (4.1, 0.18), (5.4, 0.1))))
    return mix(at(strike * 0.6, 0.0, n), at(strike * 0.7, 0.24, n))


def sfx_item_return_coil() -> np.ndarray:
    n = int(0.35 * SR)
    hum = saw(sweep(110, 330, n)) * env_adsr(n, 0.05, 0.08, 0.4, 0.15) * 0.2
    return mix(lowpass(hum, 1800), at(zap(500, 1500, 0.2, sine) * 0.4, 0.08, n))


def sfx_item_scrap_compactor() -> np.ndarray:
    n = int(0.75 * SR)
    hiss = highpass(noise(n), 2500) * env_adsr(n, 0.01, 0.12, 0.1, 0.1) * 0.25
    crunch = at(bitcrush(explosion(0.4, 2600, 200, 70, 0.6), 5, 6) * 0.7, 0.1, n)
    metal = at(chime([180, 271, 433], 0.35, 0, square, 0.12) * 0.25, 0.1, n)
    return mix(hiss, crunch, metal)


def sfx_item_ticket_punch() -> np.ndarray:
    n = int(0.2 * SR)
    press = bandpass(noise(n), 700, 2600) * env_exp(n, 0.02) * 0.6
    snap = at(highpass(noise(int(0.08 * SR)), 3500) * env_exp(int(0.08 * SR), 0.014) * 0.7, 0.07, n)
    return mix(press, snap, at(chime([1568], 0.1, 0, triangle, 0.06) * 0.25, 0.08, n))


def sfx_item_plasma_wake() -> np.ndarray:
    n = int(0.9 * SR)
    flame = lowpass_sweep(noise(n), exp_sweep(5500, 500, n)) * env_adsr(n, 0.02, 0.2, 0.45, 0.5) * 0.55
    crackle = highpass(noise(n), 5000) * (noise(n) > 0.985) * env_exp(n, 0.5) * 0.6
    return mix(flame, crackle, at(zap(180, 60, 0.4, saw) * 0.25, 0.0, n))


def sfx_item_spiked_bumper() -> np.ndarray:
    n = int(0.45 * SR)
    hit = at(explosion(0.3, 3200, 300, 95, 0.2) * 0.6, 0.0, n)
    return mix(hit, chime([390, 733, 1187, 1621], 0.45, 0, triangle, 0.13) * 0.4)


def sfx_item_streak_counter() -> np.ndarray:
    n = int(0.45 * SR)
    tick = highpass(noise(n), 2500) * env_exp(n, 0.01) * 0.3
    return mix(tick, chime([midi_hz(m) for m in (69, 76, 81)], 0.4, 0.05, square, 0.14) * 0.28)


def sfx_item_decoy_projector() -> np.ndarray:
    n = int(0.6 * SR)
    t = np.arange(n) / SR
    beam = sine(exp_sweep(420, 1300, n)) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 26 * t))) * env_adsr(n, 0.03, 0.1, 0.5, 0.25) * 0.4
    return echo(mix(beam, highpass(noise(n), 6000) * env_exp(n, 0.2) * 0.1), 0.07, 0.3)


def sfx_item_chrono_brake() -> np.ndarray:
    # Tape stop, then slow ticks.
    n = int(1.1 * SR)
    stop = saw(exp_sweep(700, 45, n)) * env_adsr(n, 0.005, 0.2, 0.5, 0.6) * 0.35
    ticks = sum(at(chime([1700 - 150 * i], 0.05, 0, square, 0.02) * 0.3, t, n)
                for i, t in enumerate((0.05, 0.2, 0.42, 0.72)))
    return mix(lowpass_sweep(stop, exp_sweep(4000, 300, n)), ticks)


def sfx_item_laser_guillotine() -> np.ndarray:
    n = int(0.32 * SR)
    fall = zap(3200, 500, 0.12, saw, curve=0.5) * 0.3
    slice_ = at(highpass(noise(int(0.16 * SR)), 3000) * env_exp(int(0.16 * SR), 0.04) * 0.5, 0.08, n)
    return mix(at(fall, 0.0, n), slice_, at(zap(220, 70, 0.14, sine) * 0.5, 0.09, n))


def sfx_item_twin_reactor() -> np.ndarray:
    n = int(0.5 * SR)
    hum = lowpass(square(sweep(70, 140, n)), 900) * env_adsr(n, 0.1, 0.1, 0.5, 0.2) * 0.25
    return mix(hum, chime([midi_hz(74), midi_hz(81)], 0.4, 0.1, triangle, 0.2) * 0.4)


def sfx_item_salvage_drone() -> np.ndarray:
    n = int(0.18 * SR)
    servo = square(sweep(500, 760, n), duty=0.3) * env_adsr(n, 0.01, 0.03, 0.4, 0.06) * 0.12
    return mix(servo, at(chime([2350], 0.1, 0, triangle, 0.05) * 0.35, 0.05, n))


def sfx_item_pocket_hole() -> np.ndarray:
    n = int(1.4 * SR)
    t = np.arange(n) / SR
    suck = lowpass_sweep(noise(n), exp_sweep(200, 2600, n)) * env_adsr(n, 0.9, 0.05, 0.6, 0.3) * 0.4
    drone = sine(48 + 10 * np.sin(2 * np.pi * 3 * t)) * env_adsr(n, 0.1, 0.1, 0.8, 0.4) * 0.6
    return mix(suck, drone, at(zap(1200, 90, 0.5, sine) * 0.25, 0.0, n))


def sfx_item_chronos_heart() -> np.ndarray:
    # One slow heartbeat under a glassy tick.
    n = int(0.8 * SR)
    beat = at(zap(75, 42, 0.18, sine) * 0.8, 0.0, n) + at(zap(66, 38, 0.22, sine) * 0.6, 0.22, n)
    return mix(beat, at(chime([1046, 1568], 0.5, 0.0, sine, 0.25) * 0.16, 0.02, n))


def sfx_item_golden_hull() -> np.ndarray:
    n = int(0.6 * SR)
    clang = chime([523, 1244, 1871, 2690], 0.5, 0, triangle, 0.2) * 0.4
    coins = sum(at(chime([f], 0.1, 0, triangle, 0.05) * 0.3, 0.16 + 0.06 * i, n)
                for i, f in enumerate((2637, 3136, 2349, 2794)))
    return mix(clang, coins)


def sfx_item_combat_ai() -> np.ndarray:
    n = int(0.45 * SR)
    chatter = sum(at(chime([f], 0.05, 0, square, 0.04) * 0.22, 0.045 * i, n)
                  for i, f in enumerate((880, 1320, 990, 1760, 1180)))
    return mix(bitcrush(chatter, 6, 3), at(zap(600, 1900, 0.16, triangle) * 0.35, 0.24, n))


def sfx_item_star_forge() -> np.ndarray:
    # Hammer on the anvil, then the star rings.
    n = int(1.4 * SR)
    hammer = chime([310, 822, 1377, 2210], 0.35, 0, triangle, 0.1) * 0.45
    x = mix(at(hammer, 0.0, n), at(hammer, 0.18, n),
            at(chime([midi_hz(m) for m in (72, 79, 84, 88, 91)], 0.95, 0.05, sine, 0.45) * 0.4, 0.36, n))
    return x + reverb(x, 1.0)[:n] * 0.25


ITEM_SOUNDS = [
    # name, volume, voices, min_interval
    ("cargo_net", sfx_item_cargo_net, -9.0, 1, 0.3),
    ("flight_recorder", sfx_item_flight_recorder, -10.0, 1, 0.1),
    ("flight_medal", sfx_item_flight_medal, -9.0, 1, 0.3),
    ("launch_catapult", sfx_item_launch_catapult, -8.0, 1, 0.3),
    ("taximeter", sfx_item_taximeter, -13.0, 2, 0.05),
    ("last_bell", sfx_item_last_bell, -9.0, 1, 0.3),
    ("return_coil", sfx_item_return_coil, -12.0, 1, 0.1),
    ("scrap_compactor", sfx_item_scrap_compactor, -8.0, 2, 0.1),
    ("ticket_punch", sfx_item_ticket_punch, -9.0, 1, 0.1),
    ("plasma_wake", sfx_item_plasma_wake, -9.0, 1, 0.2),
    ("spiked_bumper", sfx_item_spiked_bumper, -7.0, 2, 0.05),
    ("streak_counter", sfx_item_streak_counter, -11.0, 1, 0.1),
    ("decoy_projector", sfx_item_decoy_projector, -10.0, 1, 0.2),
    ("chrono_brake", sfx_item_chrono_brake, -8.0, 1, 0.3),
    ("laser_guillotine", sfx_item_laser_guillotine, -12.0, 4, 0.05),
    ("twin_reactor", sfx_item_twin_reactor, -12.0, 1, 0.2),
    ("salvage_drone", sfx_item_salvage_drone, -16.0, 2, 0.06),
    ("pocket_hole", sfx_item_pocket_hole, -9.0, 1, 0.3),
    ("chronos_heart", sfx_item_chronos_heart, -12.0, 1, 0.8),
    ("golden_hull", sfx_item_golden_hull, -7.0, 1, 0.1),
    ("combat_ai", sfx_item_combat_ai, -11.0, 1, 0.2),
    ("star_forge", sfx_item_star_forge, -8.0, 1, 0.3),
]
EXTRA_SOUNDS += [("item_" + name, fn, "sfx", "SFX", volume, 0.04, voices, interval, False)
                 for name, fn, volume, voices, interval in ITEM_SOUNDS]
def sfx_ship_ability_dive() -> np.ndarray:
    # Enjambre "Al ataque": digital order and the low buzz of the drones.
    n = int(1.0 * SR)
    wobble = 1.0 + 0.6 * np.sin(2.0 * np.pi * 28.0 * np.arange(n) / SR)
    buzz = lowpass(saw(sweep(110, 190, n), n) * wobble, 1800) * env_adsr(n, 0.08, 0.2, 0.7, 0.3)
    return mix(buzz * 0.5, at(chime([880, 1320, 1760], 0.3, 0.06) * 0.5, 0.0, n))


def sfx_ship_ability_charge() -> np.ndarray:
    # Taladro "Embestida": a giant excavator. Deep diesel, gravel under the teeth, ground hit.
    n = int(1.3 * SR)
    t = np.arange(n) / SR
    teeth = 0.45 + 0.55 * np.abs(np.sin(np.pi * 13.0 * t)) ** 2
    diesel = drive(lowpass(saw(sweep(34, 58, n), n) + 0.7 * square(sweep(51, 87, n), n, 0.4), 420), 3.0)
    engine = diesel * env_adsr(n, 0.05, 0.15, 0.85, 0.45) * teeth
    gravel = bandpass(noise(n), 90, 900) * teeth * env_adsr(n, 0.08, 0.1, 0.8, 0.5)
    hit = at(zap(85, 28, 0.6, sine), 0.0, n)
    return mix(engine * 0.6, gravel * 0.55, hit * 0.7)


def sfx_ship_ability_decoy_jump() -> np.ndarray:
    # Fantasma "Salto y señuelo": air sucked in and a snap.
    n = int(0.75 * SR)
    m = int(0.28 * SR)
    suction = bandpass(noise(m), 500, 3500) * np.linspace(0.0, 1.0, m) ** 3
    return mix(at(suction * 0.8, 0.0, n), at(zap(2200, 160, 0.2, sine), 0.28, n), at(noise(int(0.03 * SR)) * 0.4, 0.28, n))


def sfx_ship_decoy_burst() -> np.ndarray:
    # The decoy goes off: hollow boom with a glassy tail.
    n = int(0.8 * SR)
    tail = at(chime([740, 1110], 0.35, 0.04, sine) * 0.25, 0.05, n)
    return mix(at(explosion(0.5, 3200, 160, 60, 0.3) * 0.8, 0.0, n), echo(tail, 0.09, 0.4)[:n])


def sfx_card_hive_frenzy() -> np.ndarray:
    n = int(0.9 * SR)
    swarm = [at(zap(260 + 50 * i, 700 + 80 * i, 0.3, square, 0.25) * 0.16, 0.05 + 0.05 * i, n) for i in range(6)]
    return mix(card_whoosh(), *swarm)


def sfx_card_deep_core() -> np.ndarray:
    n = int(1.0 * SR)
    grind = bandpass(noise(n), 80, 600) * env_adsr(n, 0.05, 0.1, 0.6, 0.5) * 0.5
    return mix(card_whoosh(), at(zap(100, 32, 0.5, sine) * 0.8, 0.06, n), grind)


def sfx_card_ambush() -> np.ndarray:
    n = int(0.9 * SR)
    m = int(0.35 * SR)
    breath = highpass(noise(m), 1500) * np.linspace(0.0, 1.0, m) ** 2 * 0.35
    return mix(card_whoosh(), at(breath, 0.05, n), at(chime([466, 698], 0.35, 0.05, sine) * 0.4, 0.4, n))


EXTRA_SOUNDS += [
    ("ship_ability_dive", sfx_ship_ability_dive, "sfx", "SFX", -8.0, 0.0, 1, 0.1, False),
    ("ship_ability_charge", sfx_ship_ability_charge, "sfx", "SFX", -5.0, 0.03, 2, 0.1, False),
    ("ship_ability_decoy_jump", sfx_ship_ability_decoy_jump, "sfx", "SFX", -7.0, 0.03, 2, 0.1, False),
    ("ship_decoy_burst", sfx_ship_decoy_burst, "sfx", "SFX", -7.0, 0.05, 2, 0.1, False),
    ("card_play_hive_frenzy", sfx_card_hive_frenzy, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_deep_core", sfx_card_deep_core, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_ambush", sfx_card_ambush, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
]


def sfx_ship_ability_purge() -> np.ndarray:
    # Reactor "Purga": steam valve blowing open.
    n = int(1.2 * SR)
    return mix(at(explosion(0.6, 5000, 180, 48, 0.3), 0.0, n), highpass(noise(n), 2500) * env_exp(n, 0.45) * 0.5)


def sfx_reactor_warning() -> np.ndarray:
    n = int(0.35 * SR)
    return mix(at(zap(700, 700, 0.09, square) * 0.4, 0.0, n), at(zap(880, 880, 0.12, square) * 0.4, 0.13, n))


def sfx_reactor_overheat() -> np.ndarray:
    # The weapons lock: power dying down and a hiss.
    n = int(1.1 * SR)
    return mix(at(zap(520, 55, 0.7, saw, curve=0.6) * 0.45, 0.0, n), bandpass(noise(n), 2500, 8000) * env_exp(n, 0.35) * 0.4)


def sfx_ship_ability_blood_pact() -> np.ndarray:
    # Cultista "Pacto de sangre": two heartbeats and a low choir.
    n = int(1.3 * SR)
    beat = zap(110, 38, 0.2, sine)
    choir = sum(lowpass(saw(np.full(n, hz), n), 900) for hz in (110.0, 130.8, 164.8)) * env_adsr(n, 0.3, 0.2, 0.7, 0.5)
    return mix(at(beat, 0.0, n), at(beat * 0.8, 0.22, n), choir * 0.22)


def sfx_blood_heal() -> np.ndarray:
    n = int(0.5 * SR)
    return mix(at(zap(95, 40, 0.18, sine) * 0.7, 0.0, n), at(chime([330, 392, 494], 0.25, 0.05, sine) * 0.4, 0.05, n))


def sfx_card_open_core() -> np.ndarray:
    n = int(0.9 * SR)
    roar = lowpass(noise(n), 900) * env_adsr(n, 0.1, 0.1, 0.6, 0.4) * 0.6
    return mix(card_whoosh(), roar, at(zap(120, 480, 0.4, saw, curve=0.6) * 0.25, 0.05, n))


def sfx_card_dark_offering() -> np.ndarray:
    n = int(1.2 * SR)
    bell = (sine(196.0, n) * env_exp(n, 0.5) + sine(541.0, n) * env_exp(n, 0.3) * 0.5 + sine(1058.0, n) * env_exp(n, 0.15) * 0.3)
    return mix(card_whoosh(), bell * 0.4)


EXTRA_SOUNDS += [
    ("ship_ability_purge", sfx_ship_ability_purge, "sfx", "SFX", -6.0, 0.03, 2, 0.1, False),
    ("ship_ability_blood_pact", sfx_ship_ability_blood_pact, "sfx", "SFX", -7.0, 0.0, 1, 0.1, False),
    ("reactor_warning", sfx_reactor_warning, "sfx", "SFX", -14.0, 0.0, 1, 0.3, False),
    ("reactor_overheat", sfx_reactor_overheat, "sfx", "SFX", -8.0, 0.0, 1, 0.3, False),
    ("blood_heal", sfx_blood_heal, "sfx", "SFX", -10.0, 0.03, 2, 0.1, False),
    ("card_play_open_core", sfx_card_open_core, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
    ("card_play_dark_offering", sfx_card_dark_offering, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
]


EXTRA_MUSIC = {
    # Second versions of the stage tracks (other chords and grooves).
    "music_stage1__b": dict(seed=22, bpm=100, bars=16, intensity=1,
                            chords=[(45, True), (41, False), (48, False), (43, False)],
                            arp_steps=8, arp_order="updown", bass_steps=8, bass_pattern="rrrorrfo", arp_from=0.0,
                            arp_bright=3000, gains=dict(pad=0.7, bass=0.8, arp=0.45)),
    "music_stage2__b": dict(seed=32, bpm=112, bars=16, intensity=2,
                            chords=[(47, True), (43, False), (45, False), (42, True)],
                            arp_steps=16, bass_steps=16, bass_pattern="r.rrorr.r.rrofmo", bass_cutoff=1000,
                            melody_from=0.25,
                            melody=[[(0, 1, 7), (1, 1, 10), (2, 2, 12)], [(0, 2, 10), (2, 2, 7)],
                                    [(0, 1, 3), (1, 1, 5), (2, 2, 7)], [(0, 3, 5), (3, 1, 3)]],
                            gains=dict(pad=0.5, bass=0.85, arp=0.4, lead=0.35)),
    "music_stage3__b": dict(seed=42, bpm=130, bars=16, intensity=3, kick_punch=1.15,
                            chords=[(46, True), (42, False), (49, False), (44, False)],
                            arp_steps=16, arp_order="updown", bass_steps=16, bass_pattern="rorororororofmfo",
                            bass_cutoff=1500, bass_grit=0.6, arp_bright=5500, toms=True, melody_from=0.5,
                            melody=[[(0, 0.5, 15), (0.5, 0.5, 14), (1, 1, 12), (2, 2, 10)],
                                    [(0, 1, 7), (1, 1, 10), (2, 2, 12)]],
                            gains=dict(pad=0.45, bass=0.9, arp=0.4, lead=0.4)),

    "music_boss_mother_leech": dict(seed=61, bpm=118, bars=16, intensity=2, kick_punch=0.9,
                                    chords=[(45, True), (46, False), (45, True), (41, False)],
                                    four_on_floor=False, snare_beats=(2,), hats_per_beat=3,
                                    arp_steps=12, arp_order="updown", arp_octave=12, arp_bright=2500,
                                    bass_steps=8, bass_pattern="r.rrr.of", bass_cutoff=700, bass_grit=0.6,
                                    pad_cutoff=900, melody_from=0.0,
                                    melody=[[(0, 2, 13), (2, 2, 12)], [(0, 1, 8), (1, 1, 7), (2, 2, 3)],
                                            [(0, 2, 13), (2, 1, 15), (3, 1, 13)], [(0, 4, 12)]],
                                    gains=dict(pad=0.6, bass=0.9, arp=0.35, lead=0.35)),
    "music_boss_fortress": dict(seed=71, bpm=136, bars=16, intensity=3, kick_punch=1.3,
                                chords=[(40, True), (40, True), (43, False), (38, False)],
                                arp_steps=16, arp_octave=0, bass_steps=16, bass_pattern="rrrrorrrrrrrofor",
                                bass_cutoff=1800, bass_grit=1.2, toms=True, pad_cutoff=1000, arp_bright=7000,
                                melody_from=0.5,
                                melody=[[(0, 0.5, 12), (0.5, 0.5, 12), (1, 1, 15), (2, 2, 14)],
                                        [(0, 1, 12), (1, 1, 10), (2, 2, 7)]],
                                drum_gain=1.2, gains=dict(pad=0.35, bass=1.0, arp=0.35, lead=0.35)),
    "music_decision": dict(seed=81, bpm=80, bars=8, intensity=1, bars_per_chord=2,
                           chords=[(50, True), (46, False), (43, True), (45, False)],
                           drums_from=2.0, arp_steps=8, arp_order="updown", arp_bright=1800,
                           bass_steps=1, bass_cutoff=400, pad_cutoff=1200,
                           gains=dict(pad=1.0, bass=0.6, arp=0.5)),
}


# ---------------------------------------------------------------- special beacons and harvest orbs

def _notes(*midi: float) -> list[float]:
    return [midi_hz(m) for m in midi]


def sfx_beacon_drifter() -> np.ndarray:
    return reverb(chime(_notes(76, 83, 81, 88), 0.4, 0.13, sine, 0.4), 1.0)


def sfx_beacon_guarded() -> np.ndarray:
    total = int(1.1 * SR)
    n = int(0.25 * SR)
    m = int(0.2 * SR)
    thud = lowpass(noise(n), 700) * env_exp(n, 0.12) * 1.4
    latch = bandpass(noise(m), 1500, 4000) * env_exp(m, 0.06)
    return mix(thud, at(latch, 0.22, total), at(chime(_notes(57, 64, 69), 0.6, 0.03, saw, 0.4) * 0.5, 0.38, total))


def sfx_beacon_pulse() -> np.ndarray:
    total = int(1.4 * SR)
    n = int(0.45 * SR)
    rise = sine(sweep(120, 900, n)) * env_adsr(n, 0.3, 0.02, 0.9, 0.05) * 0.5
    return mix(rise, at(explosion(0.8, 5000, 200, 70, 0.1), 0.45, total), at(zap(1400, 90, 0.6, sine), 0.45, total) * 0.6)


def sfx_beacon_aid() -> np.ndarray:
    return mix(chime(_notes(72, 76, 79, 84, 88), 0.5, 0.09, sine, 0.45) * 0.7,
               at(chime(_notes(60, 67), 0.9, 0.02, triangle, 0.7), 0.1, int(1.3 * SR)) * 0.4)


def sfx_beacon_corsair() -> np.ndarray:
    n = int(0.9 * SR)
    horn = saw(110 * (1 + 0.05 * np.sin(2 * np.pi * 7 * t_axis(0.9)))) * env_adsr(n, 0.05, 0.1, 0.8, 0.3)
    call = chime(_notes(62, 65, 68), 0.3, 0.12, lambda f, k: square(np.full(k, f), duty=0.3), 0.25)
    return mix(call * 0.5, at(drive(horn, 2.5) * 0.5, 0.4, int(1.5 * SR)))


def sfx_orb_gold() -> np.ndarray:
    n = int(0.3 * SR)
    coin = chime(_notes(83, 88), 0.4, 0.07, lambda f, k: square(np.full(k, f), duty=0.5), 0.3)
    return mix(coin * 0.4, at(highpass(noise(n), 7000) * env_exp(n, 0.2) * 0.15, 0.07, int(0.5 * SR)))


def sfx_orb_cluster() -> np.ndarray:
    return chime(_notes(84, 88, 91, 88, 91, 96), 0.22, 0.055, sine, 0.2)


def sfx_orb_swift() -> np.ndarray:
    n = int(0.35 * SR)
    whoosh = bandpass(noise(n), 1500, 8000) * env_adsr(n, 0.15, 0.05, 0.5, 0.12)
    return mix(whoosh * 0.5, at(zap(700, 2400, 0.22, triangle), 0.12, int(0.5 * SR)) * 0.7)


def sfx_orb_volatile() -> np.ndarray:
    return mix(zap(300, 1500, 0.14, square) * 0.4, at(explosion(0.7, 6000, 250, 80, 0.4), 0.13, int(0.95 * SR)))


def sfx_orb_corrupt() -> np.ndarray:
    n = int(0.7 * SR)
    env = env_exp(n, 0.5)
    return bitcrush(mix(saw(sweep(260, 60, n)) * env * 0.6, square(sweep(277, 55, n)) * env * 0.4), 5, 6)


EXTRA_SOUNDS += [
    ("beacon_drifter", sfx_beacon_drifter, "sfx", "SFX", -9.0, 0.0, 1, 0.3, False),
    ("beacon_guarded", sfx_beacon_guarded, "sfx", "SFX", -8.0, 0.0, 1, 0.3, False),
    ("beacon_pulse", sfx_beacon_pulse, "sfx", "SFX", -6.0, 0.0, 1, 0.3, False),
    ("beacon_aid", sfx_beacon_aid, "sfx", "SFX", -9.0, 0.0, 1, 0.3, False),
    ("beacon_corsair", sfx_beacon_corsair, "sfx", "SFX", -8.0, 0.0, 1, 0.5, False),
    ("orb_gold", sfx_orb_gold, "sfx", "SFX", -11.0, 0.05, 2, 0.06, False),
    ("orb_cluster", sfx_orb_cluster, "sfx", "SFX", -10.0, 0.05, 2, 0.06, False),
    ("orb_swift", sfx_orb_swift, "sfx", "SFX", -10.0, 0.05, 2, 0.06, False),
    ("orb_volatile", sfx_orb_volatile, "sfx", "SFX", -8.0, 0.05, 2, 0.06, False),
    ("orb_corrupt", sfx_orb_corrupt, "sfx", "SFX", -9.0, 0.05, 2, 0.06, False),
]


# ---------------------------------------------------------------- bank

# id: (generator, kind, bus, volume_db, pitch_jitter, max_voices, min_interval, positional)
# kind: "sfx" (wav), "loop" (ogg looping effect), "music" (ogg loop on the Music bus)
SOUNDS = [
    # Player weapons
    ("shot", sfx_shot, "sfx", "SFX", -9.0, 0.06, 4, 0.035, False),
    ("shot_charged", sfx_shot_charged, "sfx", "SFX", -5.0, 0.04, 2, 0.05, False),
    ("drone_shot", sfx_drone_shot, "sfx", "SFX", -13.0, 0.08, 3, 0.06, True),
    ("fragment", sfx_fragment, "sfx", "SFX", -16.0, 0.1, 3, 0.05, True),
    ("chain_zap", sfx_chain_zap, "sfx", "SFX", -10.0, 0.1, 3, 0.06, True),
    ("ricochet", sfx_ricochet, "sfx", "SFX", -15.0, 0.12, 3, 0.05, True),
    ("laser_loop", loop_laser, "loop", "SFX", -10.0, 0.0, 1, 0.0, False),
    ("laser_hit", sfx_laser_hit, "sfx", "SFX", -16.0, 0.15, 2, 0.07, True),
    # Hits
    ("hit", sfx_hit, "sfx", "SFX", -13.0, 0.12, 5, 0.025, True),
    ("hit_guard", sfx_hit_guard, "sfx", "SFX", -14.0, 0.06, 2, 0.06, True),
    ("hit_wall", sfx_hit_wall, "sfx", "SFX", -22.0, 0.15, 2, 0.06, True),
    # Enemies
    ("enemy_shot", sfx_enemy_shot, "sfx", "SFX", -17.0, 0.1, 4, 0.05, True),
    ("enemy_beam", sfx_enemy_beam, "sfx", "SFX", -12.0, 0.05, 2, 0.15, True),
    ("enemy_death", [lambda: sfx_enemy_death(0), lambda: sfx_enemy_death(1), lambda: sfx_enemy_death(2)],
     "sfx", "SFX", -10.0, 0.08, 6, 0.03, True),
    ("enemy_death_big", sfx_enemy_death_big, "sfx", "SFX", -7.0, 0.05, 2, 0.1, True),
    ("enemy_warp", sfx_enemy_warp, "sfx", "SFX", -18.0, 0.1, 2, 0.2, True),
    # Bosses
    ("boss_roar", sfx_boss_roar, "sfx", "SFX", -3.0, 0.0, 1, 0.5, False),
    ("boss_phase", sfx_boss_phase, "sfx", "SFX", -4.0, 0.03, 1, 0.5, False),
    ("boss_hit", sfx_boss_hit, "sfx", "SFX", -14.0, 0.08, 3, 0.05, True),
    ("boss_warn", sfx_boss_warn, "sfx", "SFX", -12.0, 0.0, 2, 0.12, False),
    ("boss_death", sfx_boss_death, "sfx", "SFX", -2.0, 0.0, 1, 1.0, False),
    # Player
    ("player_hurt", sfx_player_hurt, "sfx", "SFX", -5.0, 0.04, 1, 0.1, False),
    ("player_death", sfx_player_death, "sfx", "SFX", -3.0, 0.0, 1, 1.0, False),
    ("shield_block", sfx_shield_block, "sfx", "SFX", -8.0, 0.05, 1, 0.1, False),
    ("crit_hit", sfx_crit_hit, "sfx", "SFX", -11.0, 0.08, 3, 0.05, True),
    ("shield_break", sfx_shield_break, "sfx", "SFX", -7.0, 0.04, 1, 0.1, False),
    ("shield_recharge", sfx_shield_recharge, "sfx", "SFX", -12.0, 0.02, 1, 0.1, False),
    ("bullet_portal", sfx_bullet_portal, "sfx", "SFX", -17.0, 0.1, 2, 0.08, True),
    ("bullet_well", sfx_bullet_well, "sfx", "SFX", -11.0, 0.06, 2, 0.2, True),
    ("bullet_split", sfx_bullet_split, "sfx", "SFX", -20.0, 0.12, 2, 0.07, True),
    ("web_burn", sfx_web_burn, "sfx", "SFX", -18.0, 0.1, 2, 0.09, True),
    ("fire_burn", sfx_fire_burn, "sfx", "SFX", -17.0, 0.12, 2, 0.12, True),
    ("heal", sfx_heal, "sfx", "SFX", -10.0, 0.0, 1, 0.2, False),
    # Cards, items, loot
    ("card_play", sfx_card_play, "sfx", "SFX", -7.0, 0.04, 2, 0.05, False),
    ("card_reject", sfx_card_reject, "sfx", "UI", -9.0, 0.0, 1, 0.1, False),
    ("item_pickup", sfx_item_pickup, "sfx", "SFX", -6.0, 0.0, 1, 0.1, False),
    ("scrap_pickup", sfx_scrap_pickup, "sfx", "SFX", -16.0, 0.12, 3, 0.04, False),
    # Run flow
    ("floor_start", sfx_floor_start, "sfx", "SFX", -7.0, 0.0, 1, 0.5, False),
    ("wave_clear", sfx_wave_clear, "sfx", "SFX", -8.0, 0.0, 1, 0.5, False),
    ("reward_claim", sfx_reward_claim, "sfx", "UI", -8.0, 0.0, 1, 0.2, False),
    # Events
    ("event_alarm", sfx_event_alarm, "sfx", "SFX", -9.0, 0.0, 1, 1.0, False),
    ("event_success", sfx_event_success, "sfx", "SFX", -7.0, 0.0, 1, 0.5, False),
    ("event_fail", sfx_event_fail, "sfx", "SFX", -7.0, 0.0, 1, 0.5, False),
    ("meteor_crack", sfx_meteor_crack, "sfx", "SFX", -12.0, 0.12, 3, 0.06, True),
    ("merchant_arrive", sfx_merchant_arrive, "sfx", "SFX", -8.0, 0.0, 1, 1.0, False),
    ("portal", sfx_portal, "sfx", "SFX", -8.0, 0.0, 1, 0.5, False),
    ("crystal", sfx_crystal, "sfx", "SFX", -10.0, 0.08, 2, 0.06, False),
    ("decision_open", sfx_decision_open, "sfx", "UI", -6.0, 0.0, 1, 0.5, False),
    ("black_hole_loop", loop_black_hole, "loop", "SFX", -6.0, 0.0, 1, 0.0, False),
    ("ion_storm_loop", loop_ion_storm, "loop", "SFX", -14.0, 0.0, 1, 0.0, False),
    # UI
    ("report_tick", sfx_report_tick, "sfx", "UI", -14.0, 0.03, 3, 0.02, False),
    ("report_bars", sfx_report_bars, "sfx", "UI", -13.0, 0.0, 1, 0.1, False),
    ("report_stamp", sfx_report_stamp, "sfx", "UI", -7.0, 0.0, 1, 0.1, False),
    ("map_unfold", sfx_map_unfold, "sfx", "UI", -9.0, 0.03, 1, 0.1, False),
    ("codex_open", sfx_codex_open, "sfx", "UI", -10.0, 0.02, 1, 0.1, False),
    ("codex_move", sfx_codex_move, "sfx", "UI", -15.0, 0.05, 2, 0.03, False),
    ("codex_find", sfx_codex_find, "sfx", "UI", -10.0, 0.02, 2, 0.05, False),
    ("ui_hover", sfx_ui_hover, "sfx", "UI", -18.0, 0.04, 2, 0.03, False),
    ("ui_click", sfx_ui_click, "sfx", "UI", -10.0, 0.0, 2, 0.03, False),
    ("ui_back", sfx_ui_back, "sfx", "UI", -10.0, 0.0, 2, 0.03, False),
    ("menu_open", sfx_menu_open, "sfx", "UI", -14.0, 0.0, 1, 1.0, False),
    ("menu_travel", sfx_menu_travel, "sfx", "UI", -17.0, 0.05, 2, 0.08, False),
    ("menu_gate", sfx_menu_gate, "sfx", "UI", -8.0, 0.0, 1, 0.5, False),
    ("holo_project", sfx_holo_project, "sfx", "UI", -14.0, 0.03, 2, 0.08, False),
    ("ship_launch", sfx_ship_launch, "sfx", "UI", -9.0, 0.0, 1, 0.5, False),
    ("pause", sfx_pause, "sfx", "UI", -10.0, 0.0, 1, 0.05, False),
]


# ---------------------------------------------------------------- floor events of issue #209

def _timeline(total: float, *hits) -> np.ndarray:
    """Mixes (sound, offset in seconds) pairs into one clip of `total` seconds."""
    n = int(total * SR)
    return sum(at(x, offset, n) for x, offset in hits)


def _roomy(x: np.ndarray, amount: float = 0.35, size: float = 1.2, tail: float = 0.6) -> np.ndarray:
    x = np.pad(x, (0, int(tail * SR)))
    return x + reverb(x, size) * amount


def _horn(freqs: list[float], dur: float) -> np.ndarray:
    n = int(dur * SR)
    voices = sum(lowpass(saw(f * np.linspace(0.97, 1.0, n)), 1400) for f in freqs) / len(freqs)
    return voices * env_adsr(n, 0.05, 0.1, 0.8, 0.25)


def _clank(freq: float) -> np.ndarray:
    n = int(0.25 * SR)
    return (sine(freq, n) + 0.6 * sine(freq * 2.76, n) + 0.4 * sine(freq * 5.4, n)) * env_exp(n, 0.12)


def _bell(freq: float, dur: float) -> np.ndarray:
    n = int(dur * SR)
    return sum(sine(freq * k, n) * a for k, a in ((1.0, 1.0), (2.01, 0.5), (3.02, 0.25))) * env_exp(n, dur * 0.5, 0.02)


def _squelch(freq: float) -> np.ndarray:
    n = int(0.12 * SR)
    return lowpass(noise(n), 700) * env_exp(n, 0.06) * 1.2 + sine(exp_sweep(freq, 90, n)) * env_exp(n, 0.07)


def sfx_event_cargo_train() -> np.ndarray:
    """Two horn blasts, then the wheels."""
    chord = [233.0, 277.0, 349.0]
    wheels = [(_clank(320) * 0.3, 1.5 + i * 0.16) for i in range(6)]
    return _roomy(_timeline(2.6, (_horn(chord, 0.45), 0.0), (_horn(chord, 0.9), 0.55), *wheels))


def sfx_event_sealed_vault() -> np.ndarray:
    """The dial clicks round and a heavy bolt falls."""
    clicks = [(_clank(900) * 0.3, i * 0.09) for i in range(9)]
    bolt = mix(_clank(140), explosion(0.4, 700, 120, 70, 0.0) * 0.7)
    return _roomy(_timeline(2.2, *clicks, (bolt, 0.95), (chime([523, 659, 784], 0.4, 0.09) * 0.5, 1.25)))


def sfx_event_abandoned_turrets() -> np.ndarray:
    """A servo spins up, beeps and fires twice."""
    n = int(0.6 * SR)
    servo = lowpass(saw(exp_sweep(80, 520, n)), 1800) * env_adsr(n, 0.2, 0.1, 0.8, 0.1) * 0.6
    shot = zap(1400, 400, 0.12) * 0.5
    return _roomy(_timeline(1.7, (servo, 0.0), (chime([660, 990], 0.25, 0.1, square) * 0.35, 0.6),
                            (_clank(260) * 0.6, 0.62), (shot, 1.0), (shot, 1.14)))


def sfx_event_orbital_strike() -> np.ndarray:
    """Three rising bells and a distant blast."""
    bells = [(_bell(f, 1.4) * 0.4, i * 0.35) for i, f in enumerate((196.0, 294.0, 392.0))]
    return _roomy(_timeline(2.7, *bells, (explosion(0.9, 1800, 80, 50, 0.1), 1.4)), 0.6, 1.6, 1.0)


def sfx_event_nests() -> np.ndarray:
    beats = [(_squelch(180.0 + i * 30.0), t) for i, t in enumerate((0.0, 0.17, 0.5, 0.66, 0.95, 1.05, 1.14))]
    n = int(0.5 * SR)
    return _roomy(_timeline(2.0, *beats, (lowpass(noise(n), 1600) * env_exp(n, 0.2), 1.3)))


def sfx_event_ring_race() -> np.ndarray:
    n = int(0.6 * SR)
    whoosh = highpass(noise(n), 1200) * np.hanning(n) * 0.35
    return _roomy(_timeline(1.6, (chime([784, 988, 1175, 1568], 0.4, 0.08) * 0.6, 0.0), (whoosh, 0.35),
                            (chime([1175, 1568, 1976], 0.4, 0.07) * 0.5, 0.7)), 0.5)


def sfx_event_frigate_assault() -> np.ndarray:
    """Brass fanfare over a huge engine."""
    n = int(2.0 * SR)
    call = [147.0, 220.0, 294.0]
    engine = lowpass(noise(n), 130) * 1.3 * np.hanning(n)
    return _roomy(_timeline(2.2, (_horn(call, 0.3), 0.0), (_horn(call, 0.3), 0.35),
                            (_horn([196.0, 294.0, 392.0], 1.3), 0.7), (engine, 0.0)), 0.55, 1.6, 0.9)


def sfx_vault_lock() -> np.ndarray:
    return _roomy(_timeline(0.7, (_clank(700) * 0.5, 0.0), (mix(_clank(140), explosion(0.3, 700, 120, 70, 0.0) * 0.6), 0.1),
                            (chime([659, 988], 0.3, 0.08) * 0.4, 0.2)), 0.25, 1.0, 0.3)


def sfx_turret_online() -> np.ndarray:
    n = int(0.35 * SR)
    servo = lowpass(saw(exp_sweep(90, 520, n)), 1800) * env_adsr(n, 0.1, 0.05, 0.8, 0.08) * 0.6
    return _timeline(0.8, (servo, 0.0), (chime([660, 990], 0.25, 0.1, square) * 0.35, 0.33))


def sfx_relay_on() -> np.ndarray:
    return _roomy(_bell(294.0, 0.7), 0.4, 1.4, 0.4)


def sfx_orbital_blast() -> np.ndarray:
    n = int(0.35 * SR)
    fall = lowpass(saw(exp_sweep(1400, 90, n)), 3000) * env_exp(n, 0.3) * 0.5
    return _roomy(_timeline(1.5, (fall, 0.0), (explosion(1.1, 3000, 80, 55, 0.4), 0.25)), 0.4, 1.5, 0.6)


def sfx_nest_hatch() -> np.ndarray:
    n = int(0.4 * SR)
    return _timeline(0.8, (lowpass(noise(n), 1800) * env_exp(n, 0.15), 0.0), (_squelch(320.0), 0.12), (_squelch(260.0), 0.24),
                     (_squelch(380.0), 0.38))


def sfx_race_ring() -> np.ndarray:
    n = int(0.3 * SR)
    whoosh = highpass(noise(n), 1500) * np.hanning(n) * 0.3
    return _timeline(0.6, (chime([1175, 1568], 0.35, 0.06) * 0.6, 0.0), (whoosh, 0.0))


EXTRA_SOUNDS += [
    ("event_start_cargo_train", sfx_event_cargo_train, "sfx", "SFX", -7.0, 0.0, 1, 1.0, False),
    ("event_start_sealed_vault", sfx_event_sealed_vault, "sfx", "SFX", -7.0, 0.0, 1, 1.0, False),
    ("event_start_abandoned_turrets", sfx_event_abandoned_turrets, "sfx", "SFX", -7.0, 0.0, 1, 1.0, False),
    ("event_start_orbital_strike", sfx_event_orbital_strike, "sfx", "SFX", -7.0, 0.0, 1, 1.0, False),
    ("event_start_nests", sfx_event_nests, "sfx", "SFX", -7.0, 0.0, 1, 1.0, False),
    ("event_start_ring_race", sfx_event_ring_race, "sfx", "SFX", -7.0, 0.0, 1, 1.0, False),
    ("event_start_frigate_assault", sfx_event_frigate_assault, "sfx", "SFX", -7.0, 0.0, 1, 1.0, False),
    ("vault_lock", sfx_vault_lock, "sfx", "SFX", -5.0, 0.0, 1, 0.1, False),
    ("turret_online", sfx_turret_online, "sfx", "SFX", -7.0, 0.0, 2, 0.1, False),
    ("relay_on", sfx_relay_on, "sfx", "SFX", -7.0, 0.0, 3, 0.05, False),
    ("orbital_blast", sfx_orbital_blast, "sfx", "SFX", -3.0, 0.0, 1, 0.3, False),
    ("nest_hatch", sfx_nest_hatch, "sfx", "SFX", -6.0, 0.05, 3, 0.05, True),
    ("race_ring", sfx_race_ring, "sfx", "SFX", -7.0, 0.0, 2, 0.05, False),
]


SOUNDS += EXTRA_SOUNDS
MUSIC.update(EXTRA_MUSIC)


# ---------------------------------------------------------------- enemies of issue 211: skills and deaths

def _n(seconds: float) -> int:
    return int(seconds * SR)


def sfx_skill_boarder() -> np.ndarray:
    """Cadena que sale, golpe metalico, cabrestante."""
    n = _n(1.1)
    x = at(sfx_enemy_dash() * .5, 0, n)
    for i in range(14):
        x += at(bandpass(noise(_n(.03)), 2500, 7000) * env_exp(_n(.03), .03), .04 + i * .028, n) * .7
    x += at(sum(sine(f, _n(.4)) for f in (620, 947, 1510)) * env_exp(_n(.4), .3) * .35, .45, n)
    m = _n(.6)
    return x + at(lowpass(saw(sweep(70, 130, m)), 900) * env_adsr(m, .05, .1, .7, .2) * .5, .5, n)


def sfx_skill_broadsider() -> np.ndarray:
    """Cuatro canonazos seguidos."""
    n = _n(1.0)
    x = np.zeros(n)
    for i in range(4):
        x += at(explosion(.4, 3200, 150, 110 - i * 6, .3), i * .11, n) * .7
    return x


def sfx_skill_spore_larva() -> np.ndarray:
    """Bolsa que revienta y soplido."""
    n = _n(1.2)
    x = at(death_organic(.8, .4), 0, n)
    m = _n(1.0)
    return x + at(bandpass(noise(m), 400, 2200) * env_adsr(m, .1, .2, .5, .6) * .5, .15, n)


def sfx_skill_salvager() -> np.ndarray:
    """Arco de soldadura y maquina que arranca."""
    n = _n(1.4)
    m = _n(.8)
    f = np.repeat(rng.uniform(80, 240, m // 300 + 1), 300)[:m]
    x = at(bandpass(square(f) * (rng.uniform(0, 1, m) > .35), 700, 8000) * .5, 0, n)
    k = _n(.6)
    return x + at(lowpass(saw(exp_sweep(50, 260, k)), 1400) * env_adsr(k, .1, .1, .7, .2) * .7, .75, n)


def sfx_skill_alarm_buoy() -> np.ndarray:
    """Sirena de dos tonos."""
    x = np.concatenate([lowpass(square(f, _n(.22), .35), 2600) * env_adsr(_n(.22), .01, .03, .8, .04) for f in (740, 520) * 3])
    return x * .5 + fit(reverb(x), x.size) * .25


def sfx_skill_patroller() -> np.ndarray:
    """Tres disparos a la vez, limpios."""
    n = _n(.5)
    return sum(at(zap(2100 * k, 700 * k, .22, triangle), i * .006, n) for i, k in enumerate((1, 1.25, 1.5))) * .5


def sfx_skill_inquisitor() -> np.ndarray:
    """Campana y zumbido de zona."""
    n = _n(1.6)
    x = at(sum(sine(f, _n(1.2)) * a for f, a in ((392, 1), (588, .6), (1047, .35), (1570, .2))) * env_exp(_n(1.2), 1.1) * .5, 0, n)
    m = _n(1.0)
    return x + at(lowpass(square(110, m, .3), 900) * env_adsr(m, .3, .1, .7, .4) * .35, .5, n)


def sfx_skill_powder_keg() -> np.ndarray:
    """Racimo de bombas: un golpe grave y dos secundarios."""
    n = _n(1.1)
    x = at(death_boom(.7, .8), 0, n)
    for i in range(2):
        x += at(explosion(.35, 4000, 300, 120, .4), .12 + i * .1, n) * .5
    return x


def sfx_skill_urchin() -> np.ndarray:
    """Rebote: golpe seco de caparazon y muelle corto."""
    n = _n(.35)
    t = np.arange(n) / SR
    boing = triangle(exp_sweep(170, 330, n) * (1 + .06 * np.sin(2 * np.pi * 22 * t))) * env_exp(n, .3) * .7
    return boing + at(lowpass(noise(_n(.06)), 1800) * env_exp(_n(.06), .05), 0, n)


def sfx_skill_assembler() -> np.ndarray:
    """Chapa que se atornilla: golpe metalico y dos giros de llave."""
    n = _n(.6)
    m = _n(.12)
    x = at(sum(sine(f, _n(.3)) for f in (480, 733, 1210)) * env_exp(_n(.3), .22) * .35, 0, n)
    for i in range(2):
        x += at(lowpass(saw(sweep(140, 320, m)), 2400) * env_adsr(m, .01, .02, .7, .04) * .5, .16 + i * .16, n)
    return x


def sfx_skill_custodian() -> np.ndarray:
    """Muro de luz: barrido ascendente y acorde que queda vibrando."""
    n = _n(1.6)
    m = _n(1.0)
    k = _n(.6)
    x = at(lowpass(saw(exp_sweep(90, 520, m)), 1800) * np.linspace(.05, 1, m) * .4, 0, n)
    chord = sum(sine(f, k) for f in (523, 784, 1047)) * (1 + .3 * np.sin(np.arange(k) / SR * 70))
    return x + at(chord * env_exp(k, .5) * .3, 1.0, n)


# ---------------------------------------------------------------- faction items

def sfx_item_ore_cart() -> np.ndarray:
    # Iron wheels over a joint and the clang of the bucket.
    n = int(0.5 * SR)
    clang = chime([233, 587, 941], 0.3, 0.0, triangle, 0.1) * 0.5
    return mix(at(clang, 0.0, n), at(clang * 0.6, 0.09, n), lowpass(noise(n), 500) * env_exp(n, 0.2) * 0.7)


def sfx_item_sticky_charge() -> np.ndarray:
    n = int(0.4 * SR)
    slap = lowpass(noise(n), 900) * env_exp(n, 0.05) * 0.8
    return mix(slap, at(zap(1500, 1500, 0.05, square) * 0.3, 0.12, n), at(zap(1500, 1500, 0.05, square) * 0.3, 0.24, n))


def sfx_item_mother_lode() -> np.ndarray:
    # The rock cracks and the gold rings.
    n = int(1.1 * SR)
    return mix(at(explosion(0.5, 2600, 140, 55, 0.5) * 0.7, 0.0, n),
               at(chime([1319, 1661, 1976, 2637], 0.7, 0.05, sine, 0.25) * 0.35, 0.12, n))


def sfx_item_prize_ticket() -> np.ndarray:
    n = int(1.3 * SR)
    bell = sum(at(chime([1568, 3140], 0.12, 0.0, triangle, 0.06) * 0.4, 0.07 * i, n) for i in range(8))
    return mix(bell, at(chime([midi_hz(m) for m in (72, 76, 79, 84)], 0.6, 0.08, square, 0.25) * 0.2, 0.55, n))


def sfx_item_cotton_candy() -> np.ndarray:
    n = int(0.35 * SR)
    puff = bandpass(noise(n), 500, 2600) * env_adsr(n, 0.05, 0.05, 0.5, 0.2) * 0.4
    return mix(puff, at(zap(420, 760, 0.12, sine) * 0.4, 0.02, n))


def sfx_item_rubber_ball() -> np.ndarray:
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    boing = sine(260 + 140 * np.exp(-6 * t) * np.sin(2 * np.pi * 17 * t)) * env_exp(n, 0.3)
    return mix(boing * 0.7, lowpass(noise(n), 700) * env_exp(n, 0.04) * 0.6)


def sfx_item_ringmaster_hat() -> np.ndarray:
    # Drum roll, cymbal and an out-of-tune organ chord.
    n = int(1.5 * SR)
    roll = sum(at(lowpass(noise(int(0.05 * SR)), 1500) * env_exp(int(0.05 * SR), 0.03) * (0.2 + 0.03 * i), 0.045 * i, n)
               for i in range(14))
    organ = sum(square(midi_hz(m) * d, int(0.6 * SR), 0.35) for m, d in ((60, 1.0), (64, 1.007), (67, 0.994), (72, 1.004)))
    return mix(roll, at(highpass(noise(int(0.7 * SR)), 5000) * env_exp(int(0.7 * SR), 0.3) * 0.35, 0.65, n),
               at(organ * env_adsr(int(0.6 * SR), 0.01, 0.1, 0.6, 0.3) * 0.1, 0.65, n))


def sfx_item_spare_mainspring() -> np.ndarray:
    # Four ticks, one second in all, and the spring lets go.
    n = int(1.5 * SR)
    ticks = sum(at(zap(2300 if i % 2 == 0 else 1800, 1500, 0.03, square) * 0.4, 0.25 * i, n) for i in range(4))
    return mix(ticks, at(zap(300, 1400, 0.35, triangle) * 0.5, 1.0, n))


def sfx_item_borrowed_minute() -> np.ndarray:
    # The hit is sucked away and a clock starts.
    n = int(1.0 * SR)
    m = int(0.3 * SR)
    pull = lowpass_sweep(noise(m), exp_sweep(3000, 300, m)) * np.linspace(1.0, 0.0, m) * 0.6
    ticks = sum(at(zap(1700, 1200, 0.03, square) * 0.4, t, n) for t in (0.35, 0.55, 0.75))
    return mix(at(pull, 0.0, n), ticks)


def sfx_item_midnight_bell() -> np.ndarray:
    n = int(1.6 * SR)
    bell = sum(sine(196.0 * r, n) * env_exp(n, d) * a
               for r, d, a in ((0.5, 1.2, 0.4), (1.0, 1.0, 0.5), (1.19, 0.7, 0.3), (2.0, 0.5, 0.25), (2.74, 0.3, 0.2)))
    return mix(bell * 0.7, highpass(noise(n), 2500) * env_exp(n, 0.02) * 0.4)


def sfx_item_cap_shield() -> np.ndarray:
    n = int(0.5 * SR)
    return mix(lowpass(noise(n), 1100) * env_exp(n, 0.12) * 0.8, at(zap(240, 90, 0.2, sine) * 0.7, 0.0, n),
               at(bandpass(noise(int(0.3 * SR)), 1500, 4000) * env_exp(int(0.3 * SR), 0.15) * 0.25, 0.08, n))


def sfx_item_root_network() -> np.ndarray:
    # Dry roots creaking as they stretch.
    n = int(0.6 * SR)
    creak = sum(at(bandpass(noise(int(0.03 * SR)), 300 + 90 * i, 1500 + 150 * i) * 0.7, 0.045 * i, n) for i in range(8))
    return mix(creak, lowpass(saw(exp_sweep(70, 120, n)), 500) * env_adsr(n, 0.05, 0.1, 0.5, 0.3) * 0.3)


def sfx_item_fruiting_body() -> np.ndarray:
    n = int(0.45 * SR)
    pop = at(zap(180, 520, 0.12, sine) * 0.7, 0.0, n)
    return mix(pop, at(chime([523, 784], 0.3, 0.05, sine, 0.15) * 0.2, 0.08, n))


def sfx_item_own_shadow() -> np.ndarray:
    n = int(0.16 * SR)
    return lowpass(zap(900, 260, 0.16, triangle), 1200)[:n] * 0.6


def sfx_item_total_eclipse() -> np.ndarray:
    # A low choir, then everything goes quiet at once.
    n = int(2.0 * SR)
    m = int(1.1 * SR)
    choir = sum(lowpass(saw(midi_hz(k) * d, m), 700) for k in (38, 45, 50, 53) for d in (0.996, 1.004))
    choir = choir * np.linspace(0.1, 1.0, m) * 0.09
    x = mix(at(choir, 0.0, n), at(zap(90, 34, 0.7, sine) * 0.8, 1.05, n))
    return x + reverb(x, 1.2)[:n] * 0.3


def sfx_item_white_noise() -> np.ndarray:
    n = int(0.14 * SR)
    return bitcrush(highpass(noise(n), 1200), 5, 6) * env_exp(n, 0.06) * 0.5


def sfx_item_homemade_antenna() -> np.ndarray:
    # Tuning in: static that turns into a clean tone.
    n = int(0.7 * SR)
    fade = np.linspace(1.0, 0.0, n)
    return mix(bandpass(noise(n), 800, 4000) * fade ** 2 * 0.4,
               sine(exp_sweep(500, 1047, n)) * (1.0 - fade) * env_adsr(n, 0.02, 0.1, 0.7, 0.2) * 0.4)


def sfx_item_backup_copy() -> np.ndarray:
    # Drive spinning up, then a broken picture appears.
    n = int(0.9 * SR)
    chatter = sum(at(zap(700 + 250 * (i * 7 % 5), 500, 0.04, square) * 0.25, 0.05 * i, n) for i in range(8))
    return bitcrush(mix(chatter, at(zap(160, 960, 0.35, saw) * 0.4, 0.4, n)), 6, 4)


def sfx_item_unknown_source() -> np.ndarray:
    # A voice-like tone played backwards, cut dry.
    n = int(1.1 * SR)
    t = np.arange(n) / SR
    voice = lowpass(saw(180 + 40 * np.sin(2 * np.pi * 3.1 * t)), 1400) * env_exp(n, 0.4)
    return mix(voice[::-1] * 0.5, bandpass(noise(n), 1800, 3200) * (np.sin(2 * np.pi * 9 * t) > 0.4) * 0.12)


FACTION_ITEM_SOUNDS = [
    # name, volume, voices, min_interval
    ("ore_cart", sfx_item_ore_cart, -10.0, 2, 0.1),
    ("sticky_charge", sfx_item_sticky_charge, -10.0, 2, 0.1),
    ("mother_lode", sfx_item_mother_lode, -7.0, 2, 0.1),
    ("prize_ticket", sfx_item_prize_ticket, -8.0, 1, 0.3),
    ("cotton_candy", sfx_item_cotton_candy, -15.0, 2, 0.1),
    ("rubber_ball", sfx_item_rubber_ball, -10.0, 2, 0.1),
    ("ringmaster_hat", sfx_item_ringmaster_hat, -8.0, 1, 0.3),
    ("spare_mainspring", sfx_item_spare_mainspring, -11.0, 1, 0.3),
    ("borrowed_minute", sfx_item_borrowed_minute, -7.0, 1, 0.1),
    ("midnight_bell", sfx_item_midnight_bell, -9.0, 1, 0.3),
    ("cap_shield", sfx_item_cap_shield, -9.0, 1, 0.2),
    ("root_network", sfx_item_root_network, -12.0, 2, 0.15),
    ("fruiting_body", sfx_item_fruiting_body, -13.0, 2, 0.1),
    ("own_shadow", sfx_item_own_shadow, -19.0, 2, 0.08),
    ("total_eclipse", sfx_item_total_eclipse, -7.0, 1, 0.5),
    ("white_noise", sfx_item_white_noise, -17.0, 2, 0.08),
    ("homemade_antenna", sfx_item_homemade_antenna, -13.0, 1, 0.5),
    ("backup_copy", sfx_item_backup_copy, -10.0, 1, 0.2),
    ("unknown_source", sfx_item_unknown_source, -9.0, 1, 0.3),
]
SOUNDS += [("item_" + name, fn, "sfx", "SFX", volume, 0.04, voices, interval, False)
           for name, fn, volume, voices, interval in FACTION_ITEM_SOUNDS]


def _seeded(name: str, fn):
    """Same noise every time it is generated, whatever was rendered before."""
    def build() -> np.ndarray:
        global rng
        rng = np.random.default_rng(zlib.crc32(name.encode()))
        return fn()
    return build


NEW_ENEMY_DEATHS = {
    "boarder": ("metal", 0.95, 0.5), "broadsider": ("boom", 0.75, 0.75), "powder_keg": ("boom", 0.95, 0.4),
    "spore_larva": ("organic", 0.8, 0.5), "urchin": ("organic", 1.2, 0.4), "salvager": ("electric", 0.7, 0.5),
    "assembler": ("metal", 0.85, 0.55), "cargo_pod": ("metal", 0.6, 0.7), "alarm_buoy": ("electric", 1.1, 0.4),
    "patroller": ("pop", 1.3, 0.3), "inquisitor": ("metal", 1.1, 0.6), "custodian": ("metal", 1.25, 0.6),
}
ENEMY_DEATHS.update(NEW_ENEMY_DEATHS)
NEW_ENEMY_SOUNDS = [("enemy_death_%s" % eid, make_enemy_death(eid), "sfx", "SFX", -10.0, 0.06, 3, 0.04, True)
                    for eid in NEW_ENEMY_DEATHS]
NEW_ENEMY_SOUNDS += [(sound_id, _seeded(sound_id, fn), "sfx", "SFX", vol, 0.05, 2, 0.1, True) for sound_id, fn, vol in (
    ("enemy_skill_boarder", sfx_skill_boarder, -11.0), ("enemy_skill_broadsider", sfx_skill_broadsider, -11.0),
    ("enemy_skill_powder_keg", sfx_skill_powder_keg, -8.0), ("enemy_skill_spore_larva", sfx_skill_spore_larva, -12.0),
    ("enemy_skill_urchin", sfx_skill_urchin, -14.0), ("enemy_skill_salvager", sfx_skill_salvager, -12.0),
    ("enemy_skill_assembler", sfx_skill_assembler, -13.0), ("enemy_skill_alarm_buoy", sfx_skill_alarm_buoy, -11.0),
    ("enemy_shot_patroller", sfx_skill_patroller, -14.0), ("enemy_skill_inquisitor", sfx_skill_inquisitor, -12.0),
    ("enemy_skill_custodian", sfx_skill_custodian, -12.0))]
SOUNDS += NEW_ENEMY_SOUNDS


# ---------------------------------------------------------------- secret stage (issue #249)

def _transmission(freqs: list[float], step: float, dur: float) -> np.ndarray:
    """A call from far away: pure tones in order, each ringing over the next."""
    total = int(dur * SR)
    out = np.zeros(total)
    for i, f in enumerate(freqs):
        n = int(0.9 * SR)
        out += at((sine(f, n) + sine(f * 2.01, n) * 0.35) * env_exp(n, 0.35), i * step, total) * 0.5
    return out + reverb(out, 1.4, 4500) * 0.5


def sfx_signal_fragment() -> np.ndarray:
    call = _transmission([587, 880, 784, 1175], 0.16, 1.9)
    n = int(0.5 * SR)
    static = bandpass(noise(n), 1500, 5000) * env_adsr(n, 0.02, 0.1, 0.4, 0.3) * 0.25
    return call + at(static, 0.0, len(call))


def sfx_rift_open() -> np.ndarray:
    total = int(3.4 * SR)
    n = int(1.6 * SR)
    tear = lowpass_sweep(noise(n), exp_sweep(120, 6500, n)) * np.linspace(0, 1, n) ** 2
    out = at(tear, 0.0, total) * 0.9 + at(sine(exp_sweep(38, 150, n)) * np.linspace(0, 1, n), 0.0, total)
    out += at(explosion(1.7, 2400, 34, 50, crackle=0.4), 1.55, total) * 1.1
    out += at(_transmission([294, 440, 587, 880], 0.18, 1.8), 1.6, total) * 0.8
    return drive(out, 1.2) + reverb(out, 1.9, 3000) * 0.4


def sfx_roar_singular() -> np.ndarray:
    """Space bending: a backwards bell, a falling choir and one very low pulse."""
    total = int(3.4 * SR)
    n = int(1.5 * SR)
    bell = sum(sine(f, n) * env_exp(n, d) * g for f, d, g in ((196, 0.9, 0.6), (311, 0.7, 0.5), (466, 0.5, 0.4), (739, 0.4, 0.3)))
    m = int(2.0 * SR)
    choir = sum(lowpass(saw(exp_sweep(f, f * 0.42, m)), 900) for f in (233, 247, 349)) * env_adsr(m, 0.05, 0.4, 0.7, 0.9)
    low = sine(exp_sweep(90, 26, m)) * env_exp(m, 0.9)
    out = at(bell[::-1], 0.0, total) + at(choir, 1.45, total) * 0.35 + at(low, 1.45, total) * 1.2
    return drive(out, 1.4) + reverb(out, 2.0, 2600) * 0.45


def sfx_phase_singular() -> np.ndarray:
    total = int(1.9 * SR)
    n = int(0.7 * SR)
    pull = lowpass_sweep(noise(n), exp_sweep(3500, 160, n)) * np.linspace(0.1, 1, n)
    m = int(1.0 * SR)
    crack = sum(sine(f, m) * env_exp(m, 0.3) for f in (523, 831, 1244)) * 0.35
    out = at(pull, 0.0, total) * 0.8 + at(crack, 0.7, total) + at(explosion(1.1, 1800, 42, 48), 0.7, total)
    return out + reverb(out, 1.5, 3000) * 0.35


def sfx_death_singular() -> np.ndarray:
    """It swallows itself, holds its breath and lets everything go."""
    total = int(5.0 * SR)
    n = int(2.0 * SR)
    swallow = lowpass_sweep(noise(n), exp_sweep(6000, 90, n)) * np.linspace(0.15, 1, n) + sine(exp_sweep(700, 28, n)) * np.linspace(0.2, 0.9, n)
    out = at(fade_out(swallow, 0.02), 0.0, total) * 0.8
    out += at(explosion(2.6, 4200, 30, 55, crackle=0.7), 2.3, total) * 1.5
    out += at(_transmission([294, 440, 587, 880, 1175], 0.22, 2.4), 2.5, total) * 0.8
    return drive(out, 1.3) + reverb(out, 2.2, 3000) * 0.4


def sfx_shot_singular() -> np.ndarray:
    n = int(0.28 * SR)
    return sine(exp_sweep(520, 190, n)) * env_exp(n, 0.12) + sine(exp_sweep(1040, 390, n)) * env_exp(n, 0.07) * 0.4


def sfx_singular_collapse() -> np.ndarray:
    n = int(1.3 * SR)
    ramp = np.linspace(0.05, 1, n) ** 1.6
    wobble = 1 + 0.35 * np.sin(2 * np.pi * np.cumsum(np.linspace(4, 18, n)) / SR)
    return fade_out((sine(exp_sweep(55, 240, n)) + lowpass_sweep(noise(n), exp_sweep(200, 3000, n)) * 0.5) * ramp * wobble, 0.03)


def sfx_singular_eject() -> np.ndarray:
    total = int(1.5 * SR)
    out = at(explosion(1.2, 3000, 40, 60, crackle=0.3), 0.0, total) + at(zap(1400, 160, 0.4, square) * 0.35, 0.0, total)
    return out + reverb(out, 1.3, 3500) * 0.35


def sfx_item_event_horizon() -> np.ndarray:
    total = int(1.1 * SR)
    n = int(0.35 * SR)
    suck = lowpass_sweep(noise(n), exp_sweep(400, 4500, n)) * np.linspace(0, 1, n) ** 2 * 0.5
    m = int(0.7 * SR)
    burst = sine(exp_sweep(260, 50, m)) * env_exp(m, 0.3) + bandpass(noise(m), 400, 3000) * env_exp(m, 0.12) * 0.5
    return at(suck, 0.0, total) + at(burst, 0.35, total)


SECRET_SOUNDS = [(sound_id, _seeded(sound_id, fn), "sfx", "SFX", vol, jitter, voices, interval, positional)
                 for sound_id, fn, vol, jitter, voices, interval, positional in (
    ("signal_fragment", sfx_signal_fragment, -5.0, 0.0, 1, 0.1, False),
    ("rift_open", sfx_rift_open, -3.0, 0.0, 1, 0.5, False),
    ("boss_roar_singular", sfx_roar_singular, -3.0, 0.0, 1, 0.5, False),
    ("boss_phase_singular", sfx_phase_singular, -4.0, 0.0, 1, 0.5, False),
    ("boss_death_singular", sfx_death_singular, -2.0, 0.0, 1, 1.0, False),
    ("boss_shot_singular", sfx_shot_singular, -17.0, 0.08, 3, 0.07, True),
    ("singular_collapse", sfx_singular_collapse, -6.0, 0.0, 1, 0.3, True),
    ("singular_eject", sfx_singular_eject, -4.0, 0.03, 2, 0.1, True),
    ("item_event_horizon", sfx_item_event_horizon, -8.0, 0.03, 1, 0.3, True))]
SOUNDS += SECRET_SOUNDS

SECRET_MUSIC = {
    "music_stage4": dict(seed=91, bpm=96, bars=16, intensity=2, bars_per_chord=2, kick_punch=1.0,
                         chords=[(38, True), (46, False), (43, True), (45, False)],
                         four_on_floor=False, snare_beats=(2,), drums_from=0.25,
                         arp_steps=12, arp_order="updown", arp_octave=12, arp_bright=3800,
                         bass_steps=8, bass_pattern="r..rr.of", bass_cutoff=800, bass_grit=0.5,
                         pad_cutoff=1100, melody_from=0.0,
                         melody=[[(0, 1, 12), (1, 1, 19), (2, 2, 17)], [(0, 4, 24)],
                                 [(0, 1, 12), (1, 1, 15), (2, 2, 14)], [(0, 4, 7)]],
                         gains=dict(pad=0.75, bass=0.85, arp=0.35, lead=0.35)),
    "music_boss_singular": dict(seed=101, bpm=144, bars=16, intensity=3, kick_punch=1.3,
                                chords=[(38, True), (39, False), (38, True), (46, False)],
                                arp_steps=16, arp_order="updown", arp_octave=12, bass_steps=16,
                                bass_pattern="rrorrrorrrorrofo", bass_cutoff=1700, bass_grit=1.0, toms=True,
                                pad_cutoff=1300, arp_bright=6000, melody_from=0.0,
                                melody=[[(0, 1, 12), (1, 1, 19), (2, 2, 17)], [(0, 2, 13), (2, 2, 12)],
                                        [(0, 1, 12), (1, 1, 15), (2, 1, 14), (3, 1, 10)], [(0, 4, 7)]],
                                drum_gain=1.15, gains=dict(pad=0.45, bass=1.0, arp=0.35, lead=0.42)),
}
MUSIC.update(SECRET_MUSIC)


def write_wav(path: str, x: np.ndarray) -> None:
    x = np.clip(x, -1.0, 1.0)
    data = (x * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1 if x.ndim == 1 else x.shape[0])
        w.setsampwidth(2)
        w.setframerate(SR)
        if x.ndim == 1:
            w.writeframes(data.tobytes())
        else:
            w.writeframes(data.T.copy().tobytes())


def write_ogg(path: str, x: np.ndarray, quality: int) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        tmp_wav = os.path.join(tmp, "x.wav")
        write_wav(tmp_wav, x)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp_wav, "-c:a", "libvorbis", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-serial_offset", "1",
                        "-q:a", str(quality), path], check=True)


def render_sfx(fn) -> np.ndarray:
    x = fn()
    x = highpass(x, 25)  # no DC or sub rumble the speakers cannot play
    return fade_out(normalize(x, 0.9), 0.006)


def main() -> None:
    with_music = "--no-music" not in sys.argv
    for d in (SFX_DIR, LOOP_DIR, MUSIC_DIR, os.path.dirname(BANK_PATH)):
        os.makedirs(d, exist_ok=True)

    entries = []  # (id, [res paths], bus, volume, jitter, voices, interval, positional, loop)
    for sound_id, gen, kind, bus, vol, jitter, voices, interval, positional in SOUNDS:
        gens = gen if isinstance(gen, list) else [gen]
        paths = []
        for i, g in enumerate(gens):
            suffix = "" if len(gens) == 1 else "_%d" % (i + 1)
            name = sound_id + suffix
            if kind == "loop":
                file_path = os.path.join(LOOP_DIR, name + ".ogg")
                x = g()
                x = normalize(highpass(x, 25), 0.9)
                write_ogg(file_path, x, 5)
                paths.append("res://assets/audio/loops/%s.ogg" % name)
            else:
                file_path = os.path.join(SFX_DIR, name + ".wav")
                write_wav(file_path, render_sfx(g))
                paths.append("res://assets/audio/sfx/%s.wav" % name)
            print("  %-18s %s" % (name, os.path.relpath(file_path, ROOT)))
        entries.append((sound_id, paths, bus, vol, jitter, voices, interval, positional, kind == "loop"))

    for track_id, spec in MUSIC.items():
        path = os.path.join(MUSIC_DIR, track_id + ".ogg")
        if with_music or not os.path.exists(path):
            print("  %-18s rendering..." % track_id, flush=True)
            write_ogg(path, render_track(spec), 5)
        # "music_stage1__b" is a second version of music_stage1: one of them is
        # picked each time the track starts.
        base_id = track_id.split("__")[0]
        res = "res://assets/audio/music/%s.ogg" % track_id
        for e in entries:
            if e[0] == base_id:
                e[1].append(res)
                break
        else:
            entries.append((base_id, [res], "Music", -6.0, 0.0, 1, 0.0, False, True))

    write_bank(entries)
    print("Bank: %s (%d sounds)" % (os.path.relpath(BANK_PATH, ROOT), len(entries)))


def write_bank(entries) -> None:
    lines = []
    ext = []
    subs = []
    ext_ids = {}
    ext.append('[ext_resource type="Script" path="res://systems/audio/sound_bank.gd" id="bank_script"]')
    ext.append('[ext_resource type="Script" path="res://systems/audio/sound_data.gd" id="data_script"]')
    for e in entries:
        for p in e[1]:
            if "/music/" in p:
                continue  # songs are kept as paths and loaded when they play
            rid = "s%d" % len(ext_ids)
            ext_ids[p] = rid
            kind = "AudioStreamOggVorbis" if p.endswith(".ogg") else "AudioStreamWAV"
            ext.append('[ext_resource type="%s" path="%s" id="%s"]' % (kind, p, rid))
    sub_ids = []
    for i, (sid, paths, bus, vol, jitter, voices, interval, positional, loop) in enumerate(entries):
        sub_id = "d%d" % i
        sub_ids.append(sub_id)
        if all("/music/" in p for p in paths):
            audio = 'files = PackedStringArray(%s)' % ", ".join('"%s"' % p for p in paths)
        else:
            audio = 'streams = Array[AudioStream]([%s])' % ", ".join('ExtResource("%s")' % ext_ids[p] for p in paths)
        subs.append("\n".join([
            '[sub_resource type="Resource" id="%s"]' % sub_id,
            'script = ExtResource("data_script")',
            'id = &"%s"' % sid,
            audio,
            'bus = &"%s"' % bus,
            'volume_db = %s' % repr(float(vol)),
            'pitch_jitter = %s' % repr(float(jitter)),
            'max_voices = %d' % voices,
            'min_interval = %s' % repr(float(interval)),
            'positional = %s' % ("true" if positional else "false"),
            'loop = %s' % ("true" if loop else "false"),
        ]))
    header = '[gd_resource type="Resource" script_class="SoundBank" load_steps=%d format=3]' % (len(ext) + len(subs) + 1)
    lines.append(header)
    lines.append("")
    lines.extend(ext)
    lines.append("")
    for s in subs:
        lines.append(s)
        lines.append("")
    lines.append("[resource]")
    lines.append('script = ExtResource("bank_script")')
    lines.append("sounds = Array[ExtResource(\"data_script\")]([%s])" % ", ".join('SubResource("%s")' % s for s in sub_ids))
    lines.append("")
    with open(BANK_PATH, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))


if __name__ == "__main__":
    main()
