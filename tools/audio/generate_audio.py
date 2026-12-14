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


def resonant_lowpass_sweep(x: np.ndarray, cutoffs: np.ndarray, q: float = 4.0, block: int = 128) -> np.ndarray:
    """Chamberlin state-variable filter in blocks (resonant synth filter)."""
    out = np.empty_like(x)
    low = band = 0.0
    damp = 1.0 / q
    for start in range(0, x.size, block):
        c = float(np.clip(cutoffs[min(start, cutoffs.size - 1)], 30.0, SR * 0.2))
        f = 2.0 * np.sin(np.pi * c / SR)
        chunk = x[start:start + block]
        res = np.empty_like(chunk)
        for i, v in enumerate(chunk):
            low += f * band
            high = v - low - damp * band
            band += f * high
            res[i] = low
        out[start:start + block] = res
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
    return chime([midi_hz(93), midi_hz(100)], 0.45, 0.03, sine, 0.4) * 0.5


def sfx_decision_open() -> np.ndarray:
    n = int(1.8 * SR)
    chord = [midi_hz(m) for m in (45, 52, 57, 60, 64)]
    pad = sum(saw(np.full(n, f * d)) for f in chord for d in (0.995, 1.005)) / 10
    pad = lowpass_sweep(pad, exp_sweep(300, 2500, n)) * env_adsr(n, 0.6, 0.3, 0.7, 0.8)
    bell = at(chime([midi_hz(81)], 1.0, 0, sine, 0.9), 0.4, n) * 0.25
    out = pad + bell
    return out + reverb(out, 1.5) * 0.5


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
                if b in (1, 3) and spec.get("snare", True):
                    tr.place(snare, bar_beat + b, 0.05, 0.55)
            hats_per_beat = 4 if intensity >= 2 else 2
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
    ("ui_hover", sfx_ui_hover, "sfx", "UI", -18.0, 0.04, 2, 0.03, False),
    ("ui_click", sfx_ui_click, "sfx", "UI", -10.0, 0.0, 2, 0.03, False),
    ("ui_back", sfx_ui_back, "sfx", "UI", -10.0, 0.0, 2, 0.03, False),
    ("pause", sfx_pause, "sfx", "UI", -10.0, 0.0, 1, 0.05, False),
]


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
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp_wav, "-c:a", "libvorbis",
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
        entries.append((track_id, ["res://assets/audio/music/%s.ogg" % track_id], "Music", -6.0, 0.0, 1, 0.0, False, True))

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
            rid = "s%d" % len(ext_ids)
            ext_ids[p] = rid
            kind = "AudioStreamOggVorbis" if p.endswith(".ogg") else "AudioStreamWAV"
            ext.append('[ext_resource type="%s" path="%s" id="%s"]' % (kind, p, rid))
    sub_ids = []
    for i, (sid, paths, bus, vol, jitter, voices, interval, positional, loop) in enumerate(entries):
        sub_id = "d%d" % i
        sub_ids.append(sub_id)
        streams = ", ".join('ExtResource("%s")' % ext_ids[p] for p in paths)
        subs.append("\n".join([
            '[sub_resource type="Resource" id="%s"]' % sub_id,
            'script = ExtResource("data_script")',
            'id = &"%s"' % sid,
            'streams = Array[AudioStream]([%s])' % streams,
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
