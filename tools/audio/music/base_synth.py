"""Oscillators, filters, the stereo mixer and basic instruments for the theme songs.
`rng` is reseeded per song by theme_songs.py, so every render is identical."""
import numpy as np
from scipy import signal

SR = 44100
rng = np.random.default_rng(7)


def hz(m):
    return 440.0 * 2.0 ** ((np.asarray(m, dtype=float) - 69) / 12)


def count(sec):
    return int(sec * SR)


def filt(x, kind, freq, order=2):
    return signal.sosfilt(signal.butter(order, freq, kind, fs=SR, output="sos"), x)


def saw(freq, phase=0.0):
    """Band-limited saw (polyBLEP) from a per-sample frequency curve."""
    dt = freq / SR
    p = (np.cumsum(dt) + phase) % 1.0
    y = 2 * p - 1
    lo = p < dt
    hi = p > 1 - dt
    a = p[lo] / dt[lo]
    y[lo] -= a + a - a * a - 1
    b = (p[hi] - 1) / dt[hi]
    y[hi] -= b * b + b + b + 1
    return y


def sine(freq):
    return np.sin(2 * np.pi * np.cumsum(freq) / SR)


def ahr(n, attack, release):
    """Attack - hold - release with rounded edges."""
    a, r = min(count(attack), n // 2), min(count(release), n // 2)
    e = np.ones(n)
    e[:a] = np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    e[n - r:] = np.cos(np.linspace(0, np.pi / 2, r)) ** 2
    return e


def decay(n, seconds, attack=0.002):
    t = np.arange(n) / SR
    return np.exp(-t / seconds) * np.clip(t / attack, 0, 1)


def formants(x, peaks):
    """Parallel resonators: (centre Hz, bandwidth Hz, gain)."""
    out = np.zeros_like(x)
    for f, bw, g in peaks:
        b, a = signal.iirpeak(f, f / bw, fs=SR)
        out += g * signal.lfilter(b, a, x)
    return out


def moving_lowpass(x, cutoff, q=2.0, block=64):
    """Resonant low-pass whose cutoff follows a curve."""
    out = np.empty_like(x)
    zi = np.zeros(2)
    for s in range(0, x.size, block):
        w = 2 * np.pi * min(cutoff[s], 16000) / SR
        al, c = np.sin(w) / (2 * q), np.cos(w)
        a0 = 1 + al
        b = np.array([(1 - c) / 2, 1 - c, (1 - c) / 2]) / a0
        out[s:s + block], zi = signal.lfilter(b, [1, -2 * c / a0, (1 - al) / a0], x[s:s + block], zi=zi)
    return out


class Mixer:
    """Named stereo stems with a reverb send each."""

    def __init__(self, seconds):
        self.n = count(seconds)
        self.stems = {}

    def add(self, stem, x, when, pan=0.0, gain=1.0):
        buf = self.stems.setdefault(stem, np.zeros((2, self.n)))
        s = max(0, count(when))
        k = min(x.size, self.n - s)
        if k > 0:
            ang = (pan + 1) * np.pi / 4
            buf[0, s:s + k] += x[:k] * gain * np.cos(ang)
            buf[1, s:s + k] += x[:k] * gain * np.sin(ang)

    def render(self, levels, room, duck=None, ducked=()):
        ir_n = count(room["time"] * 1.3)
        t = np.arange(ir_n) / SR
        ir = rng.normal(size=(2, ir_n)) * np.exp(-6.9 * t / room["time"])
        ir = filt(filt(ir, "low", room["tone"], 1), "high", 220)
        ir = np.pad(ir, ((0, 0), (count(0.018), 0)))
        ir /= np.sqrt(np.sum(ir ** 2, axis=1, keepdims=True))
        dry = np.zeros((2, self.n))
        send = np.zeros((2, self.n))
        for name, (db, wet) in levels.items():
            x = self.stems[name]
            # Levels are set by loudness of the active part, not by raw amplitude.
            active = np.abs(x) > 1e-3 * np.max(np.abs(x))
            x = x / np.sqrt(np.mean(x[active] ** 2)) * 10 ** (db / 20)
            if name in ducked and duck is not None:
                x = x * duck
            dry += x
            send += x * wet
        out = dry + signal.fftconvolve(send, ir, axes=1)[:, :self.n]
        out = filt(out, "high", 28)
        out *= 0.17 / np.sqrt(np.mean(out ** 2))
        out = np.tanh(out * 1.25) / 1.25
        fade = count(0.9)
        out[:, -fade:] *= np.cos(np.linspace(0, np.pi / 2, fade)) ** 2
        return out / np.max(np.abs(out)) * 0.89


def ducking(n, hits, depth, length):
    d = np.ones(n)
    k = count(length)
    shape = 1 - depth * np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    for h in hits:
        s = count(h)
        e = min(n, s + k)
        if s < n:
            d[s:e] = np.minimum(d[s:e], shape[:e - s])
    return d


def kick(f_top=150, f_low=46, length=0.4, click=0.3):
    n = count(length)
    t = np.arange(n) / SR
    y = sine(f_low + (f_top - f_low) * np.exp(-t / 0.03)) * decay(n, length / 3.2, 0.001)
    c = count(0.012)
    y[:c] += click * rng.normal(size=c) * np.linspace(1, 0, c)
    return np.tanh(1.6 * y)


# ------------------------------------------------------------- creatures

def heart(strong):
    n = count(0.5)
    t = np.arange(n) / SR
    y = sine(44 + 50 * np.exp(-t / 0.035)) * decay(n, 0.13 if strong else 0.09, 0.004)
    thud = filt(rng.normal(size=n), "low", 260) * decay(n, 0.04)
    return np.tanh(1.5 * y + thud) * (1.0 if strong else 0.65)


def flesh_bass(m_from, m_to, dur, beat):
    """Growling bass whose mouth opens and closes with the beat."""
    n = count(dur)
    t = np.arange(n) / SR
    m = m_to + (m_from - m_to) * np.exp(-t / 0.06)
    f = hz(m)
    x = saw(f) + 0.7 * saw(f * 1.007, 0.3) + 0.9 * sine(f)
    wob = 0.5 - 0.5 * np.cos(2 * np.pi * t / (beat * 0.75))
    y = moving_lowpass(x, 130 + 1100 * wob ** 2, 4.5)
    return np.tanh(0.8 * y) * ahr(n, 0.01, 0.08)


def bone(m, length=0.32):
    """Hollow marimba-like knock with a slight pitch drop."""
    n = count(length)
    t = np.arange(n) / SR
    f = hz(m) * (1 + 0.05 * np.exp(-t / 0.012))
    fm = 1.6 * np.exp(-t / 0.03) * np.sin(2 * np.pi * np.cumsum(f * 3.9) / SR)
    return np.sin(2 * np.pi * np.cumsum(f) / SR + fm) * decay(n, length / 3.5)


def bubble(f0):
    n = count(rng.uniform(0.05, 0.12))
    t = np.linspace(0, 1, n)
    return sine(f0 * (1 + 1.6 * t ** 2)) * np.sin(np.pi * t) ** 0.7


def chitter():
    """Burst of tiny shell clicks that speeds up."""
    y = np.zeros(count(0.3))
    pos = 0.0
    gap = 0.042
    while pos < 0.24:
        c = count(0.012)
        s = count(pos)
        y[s:s + c] += filt(rng.normal(size=c), "band", [2600, 6500]) * decay(c, 0.0025, 0.0003)
        pos += gap
        gap *= 0.84
    return y


def squelch():
    n = count(0.24)
    t = np.arange(n) / SR
    x = rng.normal(size=n) + 0.5 * saw(np.full(n, 90.0))
    y = moving_lowpass(x, 300 + 3200 * np.exp(-t / 0.045), 5.0)
    return y * decay(n, 0.06, 0.003)


def moan(notes, beat):
    """Whale-like voice gliding through (midi, beats)."""
    m = np.concatenate([np.full(count(b * beat), float(v)) for v, b in notes])
    k = count(0.16)
    m = signal.fftconvolve(np.pad(m, k, mode="edge"), np.hanning(k) / np.hanning(k).sum(), "same")[k:-k]
    n = m.size
    t = np.arange(n) / SR
    m += 0.28 * np.sin(2 * np.pi * 5.1 * t) * np.clip(t / 0.6, 0, 1)
    f = hz(m)
    mod = np.sin(2 * np.pi * np.cumsum(f * 1.003) / SR) * (0.9 + 0.5 * np.sin(2 * np.pi * 0.7 * t))
    y = np.sin(2 * np.pi * np.cumsum(f) / SR + mod)
    y += 0.10 * filt(rng.normal(size=n), "band", [900, 2600])
    return y * ahr(n, 0.12, 0.3)


def throat_pad(midis, dur):
    """Choir that morphs from a closed 'oo' to an open 'ah' and back, like breathing."""
    n = count(dur)
    x = np.zeros(n)
    for m in midis:
        for d in (-0.09, 0.0, 0.08):
            drift = d + 0.05 * np.sin(2 * np.pi * rng.uniform(0.15, 0.4) * np.arange(n) / SR + rng.uniform(0, 6))
            x += saw(hz(m + drift), rng.uniform())
    x += 0.8 * rng.normal(size=n)
    closed = formants(x, [(320, 90, 1.0), (800, 110, 0.35), (2300, 200, 0.05)])
    opened = formants(x, [(700, 130, 1.0), (1150, 140, 0.6), (2600, 220, 0.18)])
    w = np.sin(np.linspace(0, np.pi, n)) ** 2
    return (closed * (1 - w) + opened * w) * ahr(n, 0.5, 0.7)


def accordion(m, dur, bright=3200):
    """Three detuned reeds (musette) with a bellows swell."""
    n = count(dur)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for det, octave, g in ((-0.13, 0, 1), (0.0, 0, 1), (0.14, 0, 1), (0.02, -12, 0.55)):
        f = np.full(n, hz(m + det + octave))
        ph = rng.uniform()
        x += g * (saw(f, ph) - 0.8 * saw(f, ph + 0.35))  # narrow pulse = reed
    y = filt(x, "low", bright) + 0.5 * formants(x, [(1100, 400, 1.0)])
    return y * ahr(n, 0.018, 0.045) * (0.82 + 0.18 * np.exp(-t / 0.12))


def pluck(m, dur=0.6, damp=0.994):
    """Karplus-Strong string, doubled like a bouzouki course."""
    n = count(dur)
    out = np.zeros(n)
    for det in (-0.05, 0.06):
        period = SR / hz(m + det) - 0.5
        p = int(period)
        frac = period - p  # fractional delay keeps high strings in tune
        a = np.zeros(p + 3)
        a[0] = 1
        a[p:p + 3] = -damp * np.convolve([0.5, 0.5], [1 - frac, frac])
        exc = np.zeros(n)
        exc[:p] = rng.uniform(-1, 1, p)
        out += signal.lfilter([1], a, exc)
    return filt(out, "high", 150) * ahr(n, 0.001, 0.05)


def drive_bass(m, dur):
    n = count(dur)
    t = np.arange(n) / SR
    f = np.full(n, hz(m))
    x = saw(f) + 0.8 * saw(f * 1.005, 0.4) + 1.0 * sine(f)
    return np.tanh(1.3 * moving_lowpass(x, 180 + 1500 * np.exp(-t / 0.07), 1.6)) * ahr(n, 0.004, 0.03)


def fiddle(phrase, unit):
    """Electric violin: glided saw with vibrato, body resonances and a bit of grit."""
    m = np.concatenate([np.full(count(b * unit), float(v)) for v, b in phrase])
    gate = np.concatenate([1 - 0.55 * np.exp(-np.arange(count(b * unit)) / SR / 0.018) for _, b in phrase])
    k = count(0.028)
    win = np.hanning(k) / np.hanning(k).sum()
    m = signal.fftconvolve(np.pad(m, k, mode="edge"), win, "same")[k:-k]
    t = np.arange(m.size) / SR
    f = hz(m + 0.16 * np.sin(2 * np.pi * 5.8 * t))
    x = saw(f) + 0.35 * saw(f * 1.004, 0.2)
    x += 0.12 * filt(rng.normal(size=m.size), "band", [2000, 6000])
    y = 0.5 * filt(x, "low", 5200) + formants(x, [(480, 160, 0.8), (1250, 300, 0.9), (2900, 700, 0.7)])
    return np.tanh(1.2 * y) * gate * ahr(m.size, 0.02, 0.06)


def crew(midis, dur, vowel):
    """Rough male choir: several detuned voices per note."""
    n = count(dur)
    t = np.arange(n) / SR
    out = np.zeros(n)
    peaks = {"o": [(430, 90, 1.0), (820, 110, 0.6), (2500, 250, 0.12)],
             "a": [(680, 110, 1.0), (1100, 130, 0.7), (2550, 260, 0.2)]}[vowel]
    for m in midis:
        for _ in range(4):
            scoop = -1.2 * np.exp(-t / rng.uniform(0.03, 0.06))
            wob = 0.12 * np.sin(2 * np.pi * rng.uniform(4.5, 6) * t + rng.uniform(0, 6))
            v = saw(hz(m + rng.normal(0, 0.1) + scoop + wob), rng.uniform())
            lag = count(rng.uniform(0, 0.022))
            out[lag:] += v[:n - lag]
    out += 1.2 * rng.normal(size=n) * np.exp(-t / 0.04)  # the "h"
    return formants(out, peaks) * ahr(n, 0.025, 0.1)


def stomp():
    """Boots on a metal deck."""
    n = count(0.45)
    y = 0.9 * kick(110, 55, 0.3, 0.6)
    y = np.pad(y, (0, n - y.size))
    for f, g in ((311, 0.16), (523, 0.10), (887, 0.07)):
        y += g * sine(np.full(n, float(f))) * decay(n, 0.07)
    return y + 0.5 * filt(rng.normal(size=n), "band", [150, 900]) * decay(n, 0.03)


def clap():
    n = count(0.25)
    y = np.zeros(n)
    for _ in range(6):
        s = count(rng.uniform(0, 0.024))
        y[s:] += rng.uniform(0.5, 1) * rng.normal(size=n - s) * decay(n - s, 0.022, 0.0005)
    return filt(y, "band", [900, 5200])


def tambourine(accent):
    n = count(0.12)
    x = filt(rng.normal(size=n), "high", 6500)
    for f in (7100.0, 8650.0, 10200.0):
        x += 0.4 * sine(np.full(n, f))
    return x * decay(n, 0.035 if accent else 0.016)
