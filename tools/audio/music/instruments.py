"""Instruments and the Song helper for the theme songs."""
import numpy as np

import base_synth as c
from base_synth import SR, ahr, count, decay, filt, formants, hz, moving_lowpass, saw, sine


def noise(n):
    return c.rng.normal(size=n)


def const(n, m):
    return np.full(n, float(hz(m)))


def ramp(n, a, b):
    return a * (b / a) ** np.linspace(0, 1, n)


# ---------------------------------------------------------------- struck

def partials(m, dur, table, attack=0.002):
    """Sum of decaying sines: (ratio, gain, decay seconds)."""
    n = count(dur)
    f = float(hz(m))
    y = np.zeros(n)
    for ratio, gain, tau in table:
        if f * ratio < 15000:
            y += gain * np.sin(2 * np.pi * f * ratio * np.arange(n) / SR + c.rng.uniform(0, 6)) * decay(n, tau, attack)
    return y * ahr(n, 0.0005, 0.03)


def piano(m, dur=1.8):
    b = 0.0004
    tab = [(k * np.sqrt(1 + b * k * k) * d, 0.5 / k ** 1.15, 1.1 / (1 + 0.35 * k)) for k in range(1, 11)
           for d in (0.9994, 1.0006)]
    return partials(m, dur, tab, 0.003)


def musicbox(m, dur=1.4):
    return partials(m, dur, [(1, 1, 0.5), (2.0, 0.25, 0.3), (5.4, 0.22, 0.07), (8.9, 0.1, 0.03)])


def glass(m, dur=1.6):
    return partials(m, dur, [(1, 1, 0.6), (1.003, 0.6, 0.6), (2.76, 0.35, 0.25), (4.07, 0.15, 0.12), (6.8, 0.08, 0.05)], 0.004)


def church_bell(m, dur=4.0):
    return partials(m, dur, [(0.5, 0.7, 1.8), (1, 1, 1.4), (1.19, 0.6, 1.1), (1.5, 0.4, 0.8), (2, 0.7, 0.7),
                             (2.52, 0.3, 0.4), (3.01, 0.25, 0.3), (4.1, 0.2, 0.15)])


def clank(m, dur=0.6, dark=False):
    """Struck scrap metal."""
    tab = [(1, 1, 0.12), (1.58, 0.8, 0.10), (2.24, 0.7, 0.08), (2.92, 0.5, 0.06), (4.16, 0.45, 0.05), (5.43, 0.3, 0.03)]
    if dark:
        tab = [(r, g, t * 4) for r, g, t in tab]
    n = count(dur)
    return partials(m, dur, tab) + 0.6 * filt(noise(n), "band", [1500, 7000]) * decay(n, 0.012)


def harpsi(m, dur=0.7):
    return filt(c.pluck(m, dur, 0.998), "high", 500) + 0.35 * filt(c.pluck(m + 12, dur, 0.995), "high", 800)


# -------------------------------------------------------------- sustained

def ensemble(midis, dur, cutoff, attack, release, spread=0.09, voices=4):
    n = count(dur)
    x = np.zeros(n)
    t = np.arange(n) / SR
    for m in np.atleast_1d(midis):
        for _ in range(voices):
            vib = 0.05 * np.sin(2 * np.pi * c.rng.uniform(4.5, 6) * t + c.rng.uniform(0, 6))
            x += saw(hz(m + c.rng.uniform(-spread, spread) + vib), c.rng.uniform())
    return filt(x, "low", cutoff) * ahr(n, attack, release)


def strings(midis, dur, attack=0.25):
    y = ensemble(midis, dur, 3000, attack, min(0.4, dur * 0.4))
    return filt(y, "high", 160)


def spiccato(m, dur=0.2):
    n = count(dur)
    y = ensemble([m], dur, 4200, 0.006, 0.08) * decay(n, 0.09, 0.004)
    return y + 0.5 * filt(noise(n), "band", [1800, 5000]) * decay(n, 0.012)


def brass(midis, dur, power=1.0):
    n = count(dur)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for m in np.atleast_1d(midis):
        for d in (-0.06, 0.0, 0.07):
            x += saw(hz(m + d - 0.6 * np.exp(-t / 0.025)), c.rng.uniform())
    cut = 350 + 2600 * power * (np.clip(t / 0.09, 0, 1) * (0.55 + 0.45 * np.exp(-t / 0.25)))
    y = moving_lowpass(x, cut, 1.1)
    return np.tanh(0.5 * y) * ahr(n, 0.03, 0.09)


def organ(midis, dur, bright=1.0):
    n = count(dur)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for m in np.atleast_1d(midis):
        f = float(hz(m))
        for ratio, g in ((0.5, 0.8), (1, 1), (2, 0.7), (3, 0.35 * bright), (4, 0.4 * bright), (6, 0.2 * bright), (8, 0.18 * bright)):
            for d in (0.9985, 1.0015):
                y += g * np.sin(2 * np.pi * f * ratio * d * t + c.rng.uniform(0, 6))
    chiff = filt(noise(n), "band", [900, 3500]) * decay(n, 0.03) * 0.8
    return (y + chiff) * ahr(n, 0.03, 0.12)


VOWELS = {"o": [(450, 90, 1.0), (850, 110, 0.5), (2700, 250, 0.10)], "a": [(750, 120, 1.0), (1200, 140, 0.7), (2850, 260, 0.2)],
          "u": [(330, 80, 1.0), (700, 100, 0.25), (2400, 250, 0.04)], "e": [(480, 90, 1.0), (1750, 160, 0.5), (2600, 250, 0.2)]}


def choir(midis, dur, vowel="a", attack=0.2):
    x = ensemble(midis, dur, 6000, attack, min(0.45, dur * 0.4), 0.13, 5)
    return formants(x, VOWELS[vowel])


def monks(midis, dur, vowel="o"):
    """Low throat chant: a sub-octave rattle under each voice."""
    n = count(dur)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for m in np.atleast_1d(midis):
        for _ in range(4):
            f = hz(m + c.rng.normal(0, 0.09) - 0.5 * np.exp(-t / 0.08))
            x += saw(f, c.rng.uniform()) * (1 + 0.5 * sine(f / 2))
    a, b = VOWELS[vowel], VOWELS["u"]
    w = np.clip(t / dur, 0, 1)
    return (formants(x, a) * (1 - w) + formants(x, b) * w) * ahr(n, 0.09, min(0.25, dur * 0.35))


# ------------------------------------------------------------- melody lines

def curve(phrase, unit, glide):
    m = np.concatenate([np.full(count(b * unit), float(v)) for v, b in phrase])
    since = np.concatenate([np.arange(count(b * unit)) / SR for _, b in phrase])
    k = max(8, count(glide))
    w = np.hanning(k) / np.hanning(k).sum()
    return c.signal.fftconvolve(np.pad(m, k, mode="edge"), w, "same")[k:-k], since


def lead(phrase, unit):
    """Fat analog lead."""
    m, since = curve(phrase, unit, 0.04)
    t = np.arange(m.size) / SR
    m = m + 0.14 * np.sin(2 * np.pi * 5.4 * t) * np.clip(since / 0.3, 0, 1)
    x = saw(hz(m)) + saw(hz(m + 0.08), 0.3) + 0.6 * saw(hz(m - 12), 0.6)
    return moving_lowpass(x, 900 + 2600 * np.exp(-since / 0.25), 1.6) * ahr(m.size, 0.01, 0.1)


def whistle(phrase, unit):
    m, since = curve(phrase, unit, 0.07)
    t = np.arange(m.size) / SR
    f = hz(m + 0.22 * np.sin(2 * np.pi * 5.6 * t) * np.clip(since / 0.25, 0, 1))
    air = filt(noise(m.size), "band", [1200, 5000]) * 0.07
    return (sine(f) + 0.12 * sine(2 * f) + air) * (1 - 0.5 * np.exp(-since / 0.02)) * ahr(m.size, 0.04, 0.12)


def theremin(phrase, unit):
    m, _ = curve(phrase, unit, 0.22)
    t = np.arange(m.size) / SR
    f = hz(m + 0.3 * np.sin(2 * np.pi * 6 * t))
    return (sine(f) + 0.35 * sine(2 * f) + 0.15 * sine(3 * f)) * ahr(m.size, 0.12, 0.25)


def duduk(phrase, unit):
    """Dark double reed with sliding ornaments."""
    m, since = curve(phrase, unit, 0.09)
    t = np.arange(m.size) / SR
    f = hz(m - 0.7 * np.exp(-since / 0.04) + 0.25 * np.sin(2 * np.pi * 5.2 * t) * np.clip((since - 0.15) / 0.3, 0, 1))
    p = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(p) + 0.6 * np.sin(3 * p) + 0.35 * np.sin(5 * p) + 0.3 * np.sin(2 * p) + 0.15 * np.sin(7 * p)
    x += 0.12 * filt(noise(m.size), "band", [700, 3000])
    return (0.5 * x + formants(x, [(520, 150, 0.8), (1300, 260, 0.6)])) * ahr(m.size, 0.05, 0.15)


# ----------------------------------------------------------- electric / synth

def guitar(midis, dur, mute=False, gain=9.0):
    """Distorted power chord through a cabinet."""
    n = count(dur)
    x = np.zeros(n)
    t = np.arange(n) / SR
    for m in np.atleast_1d(midis):
        for d in (-0.04, 0.05):
            x += saw(const(n, m + d), c.rng.uniform())
    x *= np.exp(-t / (0.055 if mute else 1.6))
    if mute:
        x = moving_lowpass(x, 300 + 2500 * np.exp(-t / 0.04), 0.8)
    y = np.tanh(gain * filt(x, "high", 110, 1) / np.sqrt(np.size(midis)))
    y = filt(filt(y, "low", 4200, 4), "high", 75)
    return (y + 0.7 * filt(y, "band", [90, 220])) * ahr(n, 0.002, 0.03)


def twang(m, dur):
    """Surf guitar: bright string through a tremolo amp."""
    y = c.pluck(m, dur, 0.997)
    t = np.arange(y.size) / SR
    return np.tanh(3 * y / np.max(np.abs(y))) * (0.75 + 0.25 * np.sin(2 * np.pi * 9 * t))


def acid(m, dur, cut=1.0, slide=None):
    n = count(dur)
    t = np.arange(n) / SR
    mm = m if slide is None else m + (slide - m) * np.exp(-t / 0.03)
    x = saw(hz(np.full(n, 1.0) * mm))
    y = moving_lowpass(x, 160 + 2600 * cut * np.exp(-t / 0.07), 9.0)
    return np.tanh(1.6 * y) * ahr(n, 0.003, 0.02)


def reese(m, dur, rate=0.7):
    n = count(dur)
    t = np.arange(n) / SR
    x = sum(saw(const(n, m + d), c.rng.uniform()) for d in (-0.22, -0.07, 0.09, 0.2))
    y = moving_lowpass(x, 260 + 900 * (0.5 - 0.5 * np.cos(2 * np.pi * rate * t)), 2.2)
    return np.tanh(0.8 * y + 0.9 * sine(const(n, m))) * ahr(n, 0.006, 0.05)


def bass(m, dur, bright=900):
    n = count(dur)
    t = np.arange(n) / SR
    x = saw(const(n, m)) + 0.7 * saw(const(n, m + 0.06), 0.4) + 1.2 * sine(const(n, m))
    return np.tanh(moving_lowpass(x, 120 + bright * np.exp(-t / 0.12), 1.8)) * ahr(n, 0.005, 0.05)


def synpluck(m, dur=0.35, bright=4000):
    n = count(dur)
    t = np.arange(n) / SR
    x = saw(const(n, m), c.rng.uniform()) + saw(const(n, m + 0.1), c.rng.uniform())
    return moving_lowpass(x, 250 + bright * np.exp(-t / 0.05), 2.5) * decay(n, dur / 3)


def bleep(m, dur=0.09, duty=0.25):
    n = count(dur)
    f = const(n, m)
    return (saw(f) - saw(f, duty)) * ahr(n, 0.001, 0.015)


def pad(midis, dur, dark=700, light=2400):
    n = count(dur)
    x = np.zeros(n)
    t = np.arange(n) / SR
    for m in np.atleast_1d(midis):
        for _ in range(4):
            x += saw(hz(m + c.rng.uniform(-0.1, 0.1) + 0.04 * np.sin(2 * np.pi * c.rng.uniform(0.2, 0.6) * t)), c.rng.uniform())
    return moving_lowpass(x, dark + (light - dark) * np.sin(np.linspace(0, np.pi, n)) ** 2, 0.9) * ahr(n, dur * 0.25, dur * 0.3)


def drone(m, dur):
    n = count(dur)
    t = np.arange(n) / SR
    x = saw(const(n, m)) + saw(const(n, m + 0.07), 0.3) + saw(const(n, m + 7.02), 0.6) * 0.5 + 1.5 * sine(const(n, m))
    return moving_lowpass(x, 220 + 260 * (1 + np.sin(2 * np.pi * 0.17 * t)), 2.5) * ahr(n, 0.7, 0.7)


# ------------------------------------------------------------- percussion

def kick():
    return c.kick(170, 48, 0.36, 0.35)


def kick_hard():
    return np.tanh(3.0 * c.kick(230, 50, 0.32, 0.6))


def taiko():
    n = count(0.9)
    t = np.arange(n) / SR
    y = sine(62 + 55 * np.exp(-t / 0.03)) * decay(n, 0.2) + 0.45 * sine(118 + 60 * np.exp(-t / 0.02)) * decay(n, 0.09)
    return np.tanh(1.6 * (y + 0.6 * filt(noise(n), "low", 1400) * decay(n, 0.018)))


def boom():
    n = count(2.2)
    t = np.arange(n) / SR
    return np.tanh(2 * sine(34 + 60 * np.exp(-t / 0.07)) * decay(n, 0.55) + 0.8 * filt(noise(n), "low", 500) * decay(n, 0.15))


def snare():
    n = count(0.26)
    return 0.7 * sine(ramp(n, 230, 170)) * decay(n, 0.05) + 0.6 * filt(noise(n), "band", [1300, 9000]) * decay(n, 0.065)


def snare_mil():
    n = count(0.2)
    return 0.5 * sine(ramp(n, 330, 280)) * decay(n, 0.025) + 0.8 * filt(noise(n), "band", [2200, 9500]) * decay(n, 0.045)


def snare_big():
    n = count(0.6)
    y = 0.9 * sine(ramp(n, 200, 140)) * decay(n, 0.08) + filt(noise(n), "band", [700, 7000]) * decay(n, 0.12)
    return np.tanh(1.5 * y)


def hat():
    n = count(0.07)
    return filt(noise(n), "high", 7500) * decay(n, 0.014, 0.0005)


def hat_open():
    n = count(0.3)
    return filt(noise(n), "high", 6500) * decay(n, 0.08, 0.0005)


def crash():
    n = count(2.2)
    return filt(noise(n), "high", 3500) * decay(n, 0.5, 0.002)


def shaker():
    n = count(0.09)
    return filt(noise(n), "band", [4500, 11000]) * np.sin(np.linspace(0, np.pi, n)) ** 2


def tom(m=43):
    n = count(0.5)
    t = np.arange(n) / SR
    return np.tanh(1.5 * sine(float(hz(m)) * (1 + 0.7 * np.exp(-t / 0.03))) * decay(n, 0.13))


def dum():
    n = count(0.6)
    t = np.arange(n) / SR
    return sine(78 + 30 * np.exp(-t / 0.03)) * decay(n, 0.15) + 0.4 * filt(noise(n), "low", 900) * decay(n, 0.02)


def tek():
    n = count(0.15)
    return filt(noise(n), "band", [1500, 6000]) * decay(n, 0.018, 0.0005) + 0.4 * sine(np.full(n, 410.0)) * decay(n, 0.02)


def gear():
    n = count(0.05)
    return filt(noise(n), "band", [2500, 9000]) * decay(n, 0.004, 0.0003) + 0.5 * sine(np.full(n, 1870.0)) * decay(n, 0.008)


def press():
    """Hydraulic press: thud, metal and air."""
    n = count(0.55)
    y = np.pad(kick_hard(), (0, n))[:n] + 0.5 * np.pad(clank(50, 0.5), (0, n))[:n]
    s = count(0.12)
    y[s:] += 0.35 * filt(noise(n - s), "high", 3500) * ahr(n - s, 0.03, 0.3)
    return np.tanh(y)


# ---------------------------------------------------------------- textures

def wind(dur, lo=300, hi=1400):
    n = count(dur)
    t = np.arange(n) / SR
    cut = lo + (hi - lo) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.21 * t + c.rng.uniform(0, 6)))
    return filt(moving_lowpass(noise(n), cut, 3.0), "high", 150) * ahr(n, 0.8, 0.8)


def groan(m, dur):
    """Hull metal bending."""
    n = count(dur)
    t = np.linspace(0, 1, n)
    f = hz(m + 3 * np.sin(np.pi * t) + 0.7 * np.sin(2 * np.pi * 2.3 * t + 1))
    x = saw(f) * (0.6 + 0.4 * saw(np.full(n, 23.0))) + 0.4 * noise(n)
    return formants(x, [(310, 25, 1.0), (547, 30, 0.8), (1130, 45, 0.5), (1810, 60, 0.3)]) * ahr(n, dur * 0.3, dur * 0.4)


def static(dur):
    n = count(dur)
    x = filt(noise(n), "band", [900, 5000]) * (0.4 + 0.6 * (np.repeat(c.rng.uniform(0, 1, n // 700 + 1), 700)[:n] > 0.55))
    return x * ahr(n, 0.01, 0.02)


def riser(dur):
    n = count(dur)
    x = moving_lowpass(noise(n), ramp(n, 200, 9000), 3.0)
    return x * np.linspace(0, 1, n) ** 2.2 * ahr(n, 0.01, 0.01)


def crush(x, bits=6, hold=5):
    s = 2 ** (bits - 1)
    y = np.repeat(x[::hold], hold)[:x.size]
    p = np.max(np.abs(y)) or 1
    return np.round(y / p * s) / s * p


def wobble_tape(x, depth=0.0012, rate=0.9):
    """Old tape: pitch drift plus dropouts."""
    n = x.shape[-1]
    t = np.arange(n) / SR
    pos = np.arange(n) + SR * depth * (np.sin(2 * np.pi * rate * t) + 0.4 * np.sin(2 * np.pi * 6.3 * t) * 0.3)
    pos = np.clip(pos, 0, n - 1)
    return np.stack([np.interp(pos, np.arange(n), ch) for ch in np.atleast_2d(x)])


# -------------------------------------------------------------------- song

class Song:
    def __init__(self, bpm, beats_per_bar, bars, tail=1.0):
        self.beat = 60.0 / bpm
        self.bpb = beats_per_bar
        self.bars = bars
        self.mx = c.Mixer(bars * beats_per_bar * self.beat + tail)
        self.hits = []

    def time(self, bar, beat=0.0):
        return (bar * self.bpb + beat) * self.beat

    def dur(self, beats):
        return beats * self.beat

    def put(self, stem, x, bar, beat=0.0, pan=0.0, gain=1.0):
        self.mx.add(stem, x, self.time(bar, beat), pan, gain)

    def wide(self, stem, fn, bar, beat=0.0, width=0.6, gain=1.0):
        """Two independent takes left and right."""
        self.put(stem, fn(), bar, beat, -width, gain)
        self.put(stem, fn(), bar, beat, width, gain)

    def drum(self, stem, fn, pattern, bars, step=0.25, pan=0.0, duck=False, gain=1.0):
        """X accent, x normal, o soft; '.' rest. The pattern restarts every bar."""
        takes = [fn() for _ in range(3)]
        for bar in bars:
            for i, ch in enumerate(pattern):
                g = {"X": 1.0, "x": 0.7, "o": 0.38}.get(ch, 0)
                if g:
                    at = self.time(bar, i * step)
                    self.mx.add(stem, takes[(bar + i) % 3], at, pan, g * gain * c.rng.uniform(0.93, 1.05))
                    if duck:
                        self.hits.append(at)

    def notes(self, stem, fn, seq, bar, beat=0.0, legato=1.0, pan=0.0, gain=1.0):
        """Separate notes from (midi or chord or None, beats)."""
        for m, b in seq:
            if m is not None:
                self.put(stem, fn(m, self.dur(b) * legato), bar, beat, pan, gain)
            beat += b

    def arp(self, stem, fn, midis, bar, step, total, beat=0.0, spread=0.6, accent=0):
        """Loops midis every `step` beats for `total` beats."""
        for i in range(int(round(total / step))):
            m = midis[i % len(midis)]
            if m is not None:
                g = 1.0 if not accent or i % accent == 0 else 0.65
                self.put(stem, fn(m), bar, beat + i * step, spread * np.sin(i * 1.7), g)

    def line(self, stem, fn, seq, bar, beat=0.0, pan=0.0, gain=1.0):
        """Legato melody; None splits it into breaths."""
        part, start = [], beat
        for m, b in list(seq) + [(None, 0)]:
            if m is None:
                if part:
                    self.put(stem, fn(part, self.beat), bar, start, pan, gain)
                part, start = [], beat + b
            else:
                part.append((m, b))
            beat += b

    def render(self, levels, time=1.6, tone=4500, duck=0.5, duck_len=0.18, ducked=("bass", "pad")):
        d = c.ducking(self.mx.n, self.hits, duck, duck_len) if self.hits else None
        return self.mx.render(levels, dict(time=time, tone=tone), d, ducked)
