"""Rave engine: circular song buffer (loops are seamless by construction), analog-style voices, sidechain."""
import numpy as np, pyloudnorm
from numba import njit
from scipy.signal import lfilter, iirpeak
SR = 44100
TAU = 2 * np.pi
rng = np.random.default_rng(7)
NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def hz(n):
    m = n if not isinstance(n, str) else NOTE[n[:-1]] + 12 * (int(n[-1]) + 1)
    return 440 * 2 ** ((m - 69) / 12)


def T(d):
    return np.arange(int(d * SR)) / SR


@njit(cache=True)
def _saw(f, ph, duty):
    out = np.empty(len(f))
    for i in range(len(f)):
        dt = f[i] / 44100
        ph += dt
        if ph >= 1: ph -= 1
        def blep(p):
            if p < dt:
                p /= dt; return p + p - p * p - 1
            if p > 1 - dt:
                p = (p - 1) / dt; return p * p + p + p + 1
            return 0.0
        v = 2 * ph - 1 - blep(ph)
        if duty > 0:
            q = ph + duty
            if q >= 1: q -= 1
            v -= 2 * q - 1 - blep(q)
        out[i] = v
    return out


def saw(f, n=None, ph=None, duty=0.):
    f = np.full(n, float(f)) if np.isscalar(f) else np.asarray(f, float)
    return _saw(f, rng.random() if ph is None else ph, duty)


@njit(cache=True)
def ladder(x, fc, k, drive):
    """4-pole ladder, saturating, 2x oversampled; feedback is high-passed like a 303."""
    a = b = c = d = h = 0.0
    out = np.empty(len(x)); px = 0.0
    for i in range(len(x)):
        g = 1 - np.exp(-2 * np.pi * min(max(fc[i], 20), 17000) / 88200)
        for s in (0.5, 1.0):
            u = (px + (x[i] - px) * s) * drive
            h += 0.01 * (d - h)
            u = np.tanh(u - k * (d - h))
            a += g * (u - a); b += g * (a - b); c += g * (b - c); d += g * (np.tanh(c) - d)
        px = x[i]
        out[i] = d
    return out


@njit(cache=True)
def _svf(x, fc, q, mode):
    s1 = s2 = 0.0; out = np.empty(len(x))
    for i in range(len(x)):
        g = np.tan(np.pi * min(max(fc[i], 20), 18000) / 44100)
        h = (x[i] - (1 / q + g) * s1 - s2) / (1 + g / q + g * g)
        b = g * h + s1; s1 = g * h + b
        l = g * b + s2; s2 = g * b + l
        out[i] = l if mode == 0 else h
    return out


def svf_loop(x, fc, q=.8, mode=0):
    return np.stack([_svf(np.tile(c, 2), np.tile(fc, 2), q, mode)[len(c):] for c in x])


@njit(cache=True)
def _glue(e2, thr, ratio, att, rel):
    g = np.empty(len(e2)); s = 0.0
    for i in range(len(e2)):
        s += (att if e2[i] > s else rel) * (e2[i] - s)
        db = 10 * np.log10(s + 1e-12)
        g[i] = 10 ** (-(max(db - thr, 0) * (1 - 1 / ratio)) / 20)
    return g


def shape(x, fn):
    """Zero-phase circular EQ: fn(freqs) -> gain."""
    n = x.shape[-1]
    return np.fft.irfft(np.fft.rfft(x) * fn(np.maximum(np.fft.rfftfreq(n, 1 / SR), .1)), n)


hp = lambda x, f, o=4: shape(x, lambda w: 1 / np.sqrt(1 + (f / w) ** (2 * o)))
lp = lambda x, f, o=4: shape(x, lambda w: 1 / np.sqrt(1 + (w / f) ** (2 * o)))
bell = lambda x, f, db, width=.5: shape(x, lambda w: 10 ** (db / 20 * np.exp(-(np.log2(w / f) / width) ** 2)))


def pad(x, a=.002, r=.01):
    x = x.copy(); n = x.shape[-1]
    i, j = min(int(a * SR), n // 2), min(int(r * SR), n // 2)
    x[..., :i] *= np.linspace(0, 1, i); x[..., n - j:] *= np.linspace(1, 0, j)
    return x


class Song:
    def __init__(s, bpm, bars=40, swing=.54, kick_note="F1"):
        s.bpm, s.swing, s.st = bpm, swing, 15 / bpm
        s.bars = round(bpm / 4); s.cut = (40, 40)  # songs are written on a 40-bar template; arrange() builds the minute
        s.L = 16 * s.st * SR; s.n = int(round(40 * s.L)); s.b, s.kicks = {}, []; s.kf = hz(kick_note)
        s.defer, s.kd, s.trip = [], {}, False

    def raw(s, step):
        i = int(np.floor(step + 1e-9))
        return (step + (2 * s.swing - 1 if i % 2 else 0)) * s.st

    def sec(s, step):
        a, b = s.cut; bar = step / 16
        if bar >= b - 1e-9: return s.raw(step) - (b - a) * 16 * s.st
        return min(s.raw(step), s.raw(a * 16))

    def lost(s, step):
        """Seconds of an event that fall inside the cut, 0 when it starts outside."""
        a, b = s.cut
        return s.raw(b * 16) - s.raw(step) if a * 16 <= step < b * 16 - 1e-6 else 0

    def bus(s, name):
        return s.b.setdefault(name, np.zeros((2, s.n)))

    def add(s, bus, x, step, g=1., pan=0., late=0.):
        x = np.asarray(x)
        if x.ndim == 1: x = np.stack([x * np.sqrt((1 - pan) / 2), x * np.sqrt((1 + pan) / 2)]) * np.sqrt(2)
        k = s.lost(step)
        if k:
            k = int(k * SR)
            if x.shape[1] <= k + 2000: return
            x = x[:, k:].copy(); x[:, :400] *= np.linspace(0, 1, 400)
        i = int(round((s.sec(step) + late) * SR)) % s.n
        b, L = s.bus(bus), x.shape[1]
        assert L <= s.n
        k = min(L, s.n - i)
        b[:, i:i + k] += x[:, :k] * g
        if k < L: b[:, :L - k] += x[:, k:] * g

    def curve(s, pts):
        """Automation over bars: [(bar, value), ...], geometric interpolation."""
        b, v = zip(*pts)
        bar = np.arange(s.n) / s.L; bar = np.where(bar >= s.cut[0], bar + s.cut[1] - s.cut[0], bar)
        return np.exp(np.interp(bar, b, np.log(v)))

    def kick(s, step, g=1., **k):
        s.kd = k; s.kicks.append((s.sec(step), g)); s.add("kick", kick(s.kf, **k), step, g)

    def duck(s, depth=.9, rel=.8):
        """Sidechain curve: drops under each kick and swells back before the next one."""
        g = np.ones(s.n); L = int(4 * s.st * rel * SR); a = int(.004 * SR)
        c = np.concatenate([np.linspace(1, 1 - depth, a), 1 - depth * (1 - np.linspace(0, 1, L) ** 1.6)])
        for t, v in s.kicks:
            i = (int(t * SR) - a + np.arange(len(c))) % s.n
            g[i] = np.minimum(g[i], 1 - (1 - c) * min(v, 1))
        return g

    def verb(s, x, dur=1.8, pre=.02, lo=250, hi=7000):
        t = T(dur); ir = np.random.default_rng(3).normal(size=(2, len(t))) * np.exp(-6.9 * t / dur)
        ir = np.concatenate([np.zeros((2, int(pre * SR))), ir], 1); buf = np.zeros((2, s.n)); buf[:, :ir.shape[1]] = ir / np.sqrt((ir ** 2).sum(1, keepdims=True))
        return lp(hp(np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(buf), s.n), lo, 2), hi, 1)

    def delay(s, x, steps=3, fb=.5, taps=6, lo=400, hi=4500):
        out = np.zeros_like(x); m = x.mean(0)
        for i in range(1, taps + 1):
            out[i % 2] += np.roll(m, int(round(i * steps * s.st * SR))) * fb ** i
        return lp(hp(out, lo, 2), hi, 2)

    def mix(s, levels, depth, lufs=-9.8):
        """levels: LUFS target of each bus while it plays. depth: sidechain depth per bus."""
        meter = pyloudnorm.Meter(SR); out = np.zeros((2, s.n)); s.rep = {}; mids = {}
        hole = 1.; drop = slice(s.n * 11 // 20, s.n * 17 // 20)
        for k, x in s.b.items():
            if np.abs(x).max() < 1e-4: continue
            if k not in ("kick", "bass", "rumble", "sub"): x = hp(x, 130 if k != "honk" else 80)
            if k in ("bass", "sub", "rumble", "kick"):  # mono lows
                mid = x.mean(0); side = hp((x[0] - x[1]) / 2, 160); x = np.stack([mid + side, mid - side])
            if k in depth: x = x * s.duck(depth[k])
            if k not in ('vox', 'honk', 'rev'): x = x * hole
            l = meter.integrated_loudness(x.T); y = lp(hp(x[:, drop], 300), 4000) * 10 ** ((levels[k] - l) / 20); mids[k] = (y ** 2).mean(); out += x * 10 ** ((levels[k] - l) / 20); s.rep[k] = round(l, 1)
        t = sum(mids.values()); s.mids = {k: int(100 * v / t + .5) for k, v in mids.items() if v / t > .02}
        out = hp(out, 28, 3)
        e = np.tile((out ** 2).mean(0), 2); l = meter.integrated_loudness(out.T); out *= 10 ** ((-12 - l) / 20); e *= 10 ** ((-12 - l) / 10)
        out *= _glue(e, -11., 2., 1 / (.02 * SR), 1 / (.14 * SR))[s.n:]
        out = shape(out, lambda w: 10 ** ((3.5 * np.exp(-(np.log2(w / 3500) / 1.5) ** 2) - 1.5 * np.exp(-(np.log2(w / 330) / .8) ** 2)) / 20))
        g = 1.
        for _ in range(5):  # one soft clip, driven until the loop reaches the wanted loudness
            g *= 10 ** ((lufs - meter.integrated_loudness(np.tanh(out * g).T)) / 20)
        s.drive = 20 * np.log10(np.abs(out * g).max()); out = np.tanh(out * g)
        return np.clip(out, -.95, .95)


# ---------- drums
def kick(f=43.6, dur=.3, drive=3.2, punch=1.):
    t = T(dur); fr = f + 95 * punch * np.exp(-t / .028) + 380 * punch * np.exp(-t / .0055)
    x = np.sin(TAU * np.cumsum(fr) / SR) * np.exp(-(t / (dur * .72)) ** 2.4)
    x = np.tanh(x * drive) / np.tanh(drive)
    c = rng.normal(size=len(t)) * np.exp(-t / .0025) * .35
    return pad(x + np.diff(c, prepend=0), .0004, .02)


_r = np.random.default_rng(1)
def metal(dur, lo=6500, base=317.):
    t = T(dur); x = sum(np.sign(np.sin(TAU * base * r * t + p)) for r, p in zip((1, 1.483, 1.932, 2.546, 2.63, 3.897), _r.random(6) * 6))
    x = x / 6 + _r.normal(size=len(t)) * .5
    return hp(np.pad(x, (0, 400)), lo)[:len(t)]
_M = metal(2.2); _R = metal(2.2, 4200, 431)
def hat(d=.035): t = T(d * 6); i = rng.integers(0, 4000); return pad(_M[i:i + len(t)] * np.exp(-t / d), .0005)
def ohat(d=.11): t = T(.26); return pad(_M[:len(t)] * np.exp(-(t / (d * 1.8)) ** 2), .001, .02)
def ride(d=.25): t = T(.7); return pad((_R[:len(t)] + .1 * np.sin(TAU * 3170 * t)) * np.exp(-t / d), .001, .05)
def crash(d=1.9): t = T(d); return np.stack([pad(hp(rng.normal(size=len(t)) * .6 + _R[:len(t)] * .5, 2500) * np.exp(-t / (d * .3)), .002, .1) for _ in "lr"])
def clap(tail=.09):
    t = T(.35); e = sum((t >= o) * np.exp(-np.maximum(t - o, 0) / .006) for o in (0, .011, .021)) * .8 + (t >= .03) * np.exp(-np.maximum(t - .03, 0) / tail)
    b, a = iirpeak(1150, 1.1, SR); x = np.stack([lfilter(b, a, rng.normal(size=len(t))) + .12 * rng.normal(size=len(t)) for _ in "lr"]); return pad(x * e, .0003, .03)
def snare(g=1): t = T(.18); return pad(np.tanh(2 * (np.sin(TAU * (185 * t + 3 * (1 - np.exp(-t / .02)))) * np.exp(-t / .05) + rng.normal(size=len(t)) * .5 * np.exp(-t / .06))), .0004)
def shaker(): t = T(.07); return hp(np.pad(rng.normal(size=len(t)), (0, 300)), 7500)[:len(t)] * np.sin(np.pi * np.minimum(t / .05, 1)) ** 1.5
def conga(f=210, d=.11, slap=0.): t = T(.35); return pad(np.tanh(1.6 * (np.sin(TAU * np.cumsum(f * (1 + .35 * np.exp(-t / .012))) / SR) * np.exp(-t / d) + slap * rng.normal(size=len(t)) * np.exp(-t / .008))), .0006)
def clank(f=410, d=.16):
    t = T(.7); return pad(np.tanh(1.5 * sum(np.sin(TAU * f * r * t + i) * np.exp(-t / (d / (1 + i * .35))) / (1 + i * .4) for i, r in enumerate((1, 1.51, 2.32, 2.83, 4.17, 5.43)))), .0006, .1)
def riser(d): 
    t = T(d); u = t / d
    return np.stack([_svf(rng.normal(size=len(t)), 300 * 40 ** u, 2.5, 0) * u ** 1.7 for _ in "lr"]) + saw(120 * 6 ** u) * u ** 2 * .12
def impact(): t = T(1.6); return np.tanh(3 * np.sin(TAU * np.cumsum(34 + 90 * np.exp(-t / .12)) / SR)) * np.exp(-t / .45) + lp(rng.normal(size=len(t)), 900, 2) * np.exp(-t / .3)


# ---------- synths
def bass(n, dur, cut=900, env=2200, k=1.6, dec=.09, sq=.35, sub=.8):
    f = hz(n); t = T(dur); L = len(t)
    x = saw(f, L, .0) * (1 - sq) + saw(f * 1.004, L, .5, .5) * sq
    y = ladder(x, cut + env * np.exp(-t / dec), k, 1.8) + sub * .5 * np.sin(TAU * f * t)
    return pad(np.tanh(1.7 * y), .003, .018)
def fmbass(n, dur, idx=5., dec=.07, ratio=2.):
    """The 'donk': hollow FM pipe with a knock."""
    f = hz(n); t = T(dur); m = np.sin(TAU * f * ratio * t) * idx * np.exp(-t / dec)
    return pad(np.tanh(1.8 * (np.sin(TAU * f * t + m) + .35 * np.sin(TAU * 2 * f * t + m * .6) * np.exp(-t / .12))), .001, .02)
def supersaw(n, dur, cut=6000, env=0, dec=.2, k=.5, det=.011, voices=7, rel=.03, att=.003):
    f = hz(n); t = T(dur); fc = cut + env * np.exp(-t / dec); out = []
    for _ in "lr":
        x = sum(saw(f * (1 + det * d), len(t)) for d in np.linspace(-1, 1, voices)) / np.sqrt(voices)
        out.append(ladder(x, fc, k, .55))
    return pad(np.stack(out), att, rel)
def stab(chord, dur=.16, cut=1200, env=6500, dec=.06):
    return np.tanh(1.4 * sum(supersaw(c, dur, cut, env, dec, 1., .007, 3) for c in chord) / np.sqrt(len(chord)))
def hoover(n, dur, prev=None):
    """Mentasm: PWM + saws an octave down, scooped pitch, chorus and drive."""
    f = hz(n); t = T(dur); start = hz(prev) / f if prev else .55
    bend = 1 + (start - 1) * np.exp(-t / (.02 if prev else .035)); out = []
    for ch in (0, 1):
        x = 0
        for d, o, g in ((-.012, 1, .8), (.012, 1, .8), (0, .5, 1.), (.006, 2, .45), (-.007, .5, .7)):
            lfo = 1 + .0045 * np.sin(TAU * (5.1 + d * 40) * t + ch * 1.6 + d * 300)
            x = x + g * saw(f * o * (1 + d) * bend * lfo, duty=.5 + .0 if o == .5 else .3)
        out.append(np.tanh(.75 * ladder(x, 700 + 6800 * (1 - np.exp(-t / .05)), 1.1, .5) * 2.4))
    return pad(np.stack(out), .004, .03)
def pipe(n, dur, chiff=.25):
    f = hz(n); t = T(dur); v = 1 + .006 * np.sin(TAU * 6.3 * t) * np.minimum(t / .15, 1); p = TAU * np.cumsum(f * v) / SR
    x = np.sin(p) + .42 * np.sin(2 * p) + .3 * np.sin(3 * p) + .16 * np.sin(4 * p) + .1 * np.sin(6 * p)
    return pad(x + chiff * rng.normal(size=len(t)) * np.exp(-t / .018), .004, .04)
def honk(n, dur, fall=0., drive=4.):
    """Clown horn; fall = semitones it sinks (the 'bajonazo')."""
    f = hz(n); t = T(dur); u = t / dur; fr = f * 2 ** (-fall / 12 * u ** 1.5) * (1 + .12 * np.exp(-t / .02)) * (1 + .012 * np.sin(TAU * 27 * t))
    x = saw(fr, duty=.22) + .5 * saw(fr * 1.007); y = 0
    for fq, q, g in ((520, 3, 1), (1150, 4, .9), (2300, 4, .5)):
        b, a = iirpeak(fq, q, SR); y = y + g * lfilter(b, a, x)
    return pad(np.tanh(drive * (y + .25 * x)), .006, .04)
VOWEL = {"a": ((680, 1, 90), (1080, .55, 100), (2550, .3, 140), (3300, .2, 180)), "o": ((430, 1, 70), (780, .5, 90), (2450, .16, 140), (2900, .12, 170)),
         "e": ((480, 1, 80), (1750, .4, 110), (2500, .3, 150), (3300, .18, 180))}
def choir(n, dur, v="o", voices=8, att=.03, rel=.12, scoop=.4):
    f = hz(n); t = T(dur + rel); out = np.zeros((2, len(t)))
    for i in range(voices):
        wob = np.cumsum(rng.normal(size=len(t) // 800 + 2)); wob = np.interp(np.arange(len(t)), np.arange(len(wob)) * 800, wob - wob.mean()) * .0012
        fr = f * (1 + rng.normal() * .005 + wob + .005 * np.sin(TAU * rng.uniform(4.6, 5.8) * t + rng.random() * 6)) * 2 ** (-scoop / 12 * np.exp(-t / .05))
        x = lp(np.pad(saw(fr), (0, 500)), 2200, 1)[:len(t)] + .02 * rng.normal(size=len(t)); y = 0
        for fq, g, bw in VOWEL[v]:
            b, a = iirpeak(fq * rng.uniform(.95, 1.05), fq / bw, SR); y = y + g * lfilter(b, a, x)
        p = rng.uniform(-.8, .8); out += np.stack([y * np.sqrt(1 - p), y * np.sqrt(1 + p)])
    return pad(out / np.sqrt(voices), att, rel)
def shout(n="A3", dur=.2, v="e"):
    t = T(dur + .05); x = choir(n, dur, v, 5, .004, .05, -5); return np.tanh(5 * x * np.exp(-t[:x.shape[1]] / .12))


def acid(s, bus, bars, pat, root, fc, res=3.6, drive=6., wave=0., env=3.2, dec=.16, gain=None):
    """303 line. pat: list of bars, each 16 tokens: '.' rest, semitone + flags ('!' accent, '~' slide into next, '-' tie)."""
    N = s.n; f = np.zeros(N); amp = np.zeros(N); e = np.zeros(N); last = hz(root); slide = False; note_at = None
    L = len(pat)
    for i, bar in enumerate(bars):
        for j, tok in enumerate(pat[i % L].split()):
            if s.lost(bar * 16 + j): continue
            a = int(s.sec(bar * 16 + j) * SR); z = min(int(s.sec(bar * 16 + j + 1) * SR), N); m = z - a; t = np.arange(m) / SR
            if tok == ".":
                f[a:z] = last; slide = False; continue
            acc, sl = "!" in tok, "~" in tok; fr = hz(root) * 2 ** (int(tok.strip("!~")) / 12)
            f[a:z] = fr + (last - fr) * np.exp(-t / .018) if slide else fr
            v = 1.25 if acc else .8; g = np.full(m, v)
            if not slide:
                g[:130] *= np.linspace(0, 1, 130)
                e[a:z] = np.exp(-t / (dec * (.6 if acc else 1))) * (1.35 if acc else .75)
            else: e[a:z] = e[a - 1] * np.exp(-t / dec)
            if not sl:
                h = int(m * .58); r = min(400, m - h); g[h:h + r] *= np.linspace(1, 0, r); g[h + r:] = 0
            amp[a:z] = g; last = fr; slide = sl
    f[f == 0] = hz(root)
    f2, c = np.tile(f, 2), np.tile(np.clip(fc * 2 ** (env * e), 60, 13000), 2)
    x = saw(f2, None, 0., duty=.5 if wave else 0.)
    y = ladder(x * 1.1, c, res, 1.5) * np.tile(amp, 2)
    y = np.tanh(drive * y); y = y + .25 * np.tanh(2.5 * y ** 2 * np.sign(y)); y = y[N:]
    if gain is not None: y = y * gain
    y = lp(hp(y, 90, 2), 9000, 2)
    s.bus(bus)[:] += np.stack([y, np.roll(y, int(.0004 * SR))])


def reese(n, dur, cut=500, drive=2.5, move=1.5):
    f = hz(n); t = T(dur); out = []
    for ch in (0, 1):
        x = sum(saw(f * (1 + d), len(t)) for d in (-.009, .004, .011)) + .8 * saw(f / 2, len(t), None, .5)
        out.append(np.tanh(drive * ladder(x, cut * (1 + move * np.sin(np.pi * np.minimum(t / dur, 1) + ch * .3) ** 2), 1.2, .5)))
    return pad(np.stack(out), .008, .04)
def accordion(n, dur):
    f = hz(n); t = T(dur); y = np.stack([sum(saw(f * o * (1 + d), len(t), None, .3) * g for d, o, g in ((-.006, 1, 1), (.007 + .001 * c, 1, 1), (.002, 2, .5))) for c in (0, 1)])
    b, a = iirpeak(1500, .7, SR); return pad(np.tanh(.6 * (y * .4 + lfilter(b, a, y))) * (1 - .25 * np.exp(-t / .05)), .012, .04)
def glass(n, dur, ring=.5):
    f = hz(n); t = T(dur + ring); m = np.sin(TAU * f * 3.5 * t) * 1.6 * np.exp(-t / .12); e = np.exp(-t / (.18 + ring * .5))
    return pad(np.stack([(np.sin(TAU * f * (1 + d) * t + m) + .35 * np.sin(TAU * 2 * f * (1 - d) * t)) * e for d in (.0015, -.0015)]), .0015, .08)
def pluck(n, dur, cut=700, env=6500): return supersaw(n, max(dur, .12), cut, env, .055, 1.4, .006, 4)
def brass(n, dur):
    t = T(dur); y = supersaw(n, dur, 500, 0, .1, .3, .008, 5) ; z = supersaw(n, dur, 5200, 0, .1, .5, .01, 5)
    e = np.minimum(t / .06, 1) * (.65 + .35 * np.exp(-t / .2)); return pad(np.tanh(1.8 * (y + z * e)), .012, .05)
def squelch(n, dur, prev=None):
    f = hz(n); t = T(dur); fr = f * (1 + ((hz(prev) / f if prev else .8) - 1) * np.exp(-t / .022)); x = saw(fr) + .5 * saw(fr * 1.003, duty=.5)
    return pad(np.tanh(3 * ladder(x, 500 + 3600 * np.exp(-t / .07) + 1300 * np.sin(TAU * 11 * t) ** 2, 3.4, 1.2)), .002, .02)
def bleep(n, dur, crush=5):
    f = hz(n); t = T(dur); x = np.tanh(6 * np.sin(TAU * f * t)) * .7 + .3 * np.sin(TAU * f * 2 * t); x = np.round(np.repeat(x[::crush], crush)[:len(t)] * 10) / 10
    return pad(x, .001, .008)
def drill(d, bite=1.):
    t = T(d); u = t / d; f = 95 + 60 * np.minimum(u * 3, 1) - 45 * bite * (u > .35) * (u < .9) + 6 * np.sin(TAU * 13 * t)
    x = np.sign(saw(f)) * .4 + rng.normal(size=len(t)) * (.35 + .5 * (saw(f * 2) > .3)); b, a = iirpeak(1900, 2, SR); c, e = iirpeak(3300, 6, SR)
    return pad(np.tanh(2 * (lfilter(b, a, x) + .7 * lfilter(c, e, x) + .15 * x)), .03, .06)
def tick(hi=True): t = T(.05); return pad(np.sin(TAU * (3100 if hi else 2200) * t) * np.exp(-t / .006) + .5 * rng.normal(size=len(t)) * np.exp(-t / .002), .0003)
def sink(n, dur, semis=12): 
    f = hz(n); t = T(dur); return pad(np.tanh(3 * np.sin(TAU * np.cumsum(f * 2 ** (-semis / 12 * (t / dur) ** 1.3)) / SR)) * (1 - .4 * t / dur), .004, .05)
def chitter(d=.12): t = T(d); return pad(rng.normal(size=len(t)) * (np.sin(TAU * 62 * t) > .2) * np.sin(TAU * rng.uniform(2400, 4200) * t) * np.sin(np.pi * t / d), .002, .01)
def static(d=.1): t = T(d); return pad(np.repeat(rng.normal(size=len(t) // 9 + 1), 9)[:len(t)] * (np.repeat(rng.random(len(t) // 700 + 1), 700)[:len(t)] > .4), .001, .005)

def anvil(f=1396.9, power=1., ring=1.):
    """Smith's hammer on a steel anvil: bright KLING, about 70 % of the energy above 2 kHz, gone in a second."""
    g = np.random.default_rng(int(f)); t = T(1.25); x = np.zeros((2, len(t)))
    for k, a, d in ((1, .30, .30), (1.52, .42, .34), (2, .75, .42), (2.76, .85, .36), (3.01, .6, .30), (3.74, .8, .26), (4.49, .65, .21), (5.4, .6, .16), (6.33, .5, .12), (7.1, .42, .09), (8.4, .3, .06)):
        if f * k > 15500: continue
        for ch in (0, 1):  # every mode is a close pair that beats, a bit different in each ear
            x[ch] += a * np.exp(-t / (d * ring)) * (np.sin(TAU * f * k * t + g.random() * 6) + .55 * np.sin(TAU * f * k * (1.0016 + .0012 * g.random()) * t))
    n = hp(np.pad(g.normal(size=len(t)), (0, 400)), 3500)[:len(t)]
    hit = 1.6 * n * np.exp(-t / .0035) + .35 * n * np.exp(-t / .03) + .7 * power * np.sin(TAU * (420 * t + 1.2 * (1 - np.exp(-t / .008)))) * np.exp(-t / .022)
    return pad(np.tanh(.55 * power * (x * .8 + hit * 1.6)), .0003, .25)
def quench(d=1.6):
    """Red-hot blade into the water."""
    t = T(d); u = t / d; g = np.random.default_rng(9); bub = np.interp(t, np.arange(0, d + .02, .018), g.random(len(np.arange(0, d + .02, .018))))
    return np.stack([pad(_svf(g.normal(size=len(t)), 7500 * .35 ** u, .9, 1) * (.35 + .65 * bub) * np.minimum(t / .03, 1) * np.exp(-2.6 * u), .003, .3) for _ in "lr"])
def titan(n, dur):
    """Giant: root, fifth and octave of slow saws that swell open."""
    t = T(dur); m = n if not isinstance(n, str) else None; f = hz(n); out = []
    for ch in (0, 1):
        x = sum(g * saw(f * k * (1 + d), len(t)) for k, g in ((.5, 1.), (1, 1.), (1.4983, .55), (2, .4)) for d in (-.006, .001, .008))
        out.append(np.tanh(.9 * ladder(x * .5, 450 + 3800 * np.minimum(t / .22, 1) ** 1.5 * np.exp(-t / 1.6), .7, .6) * 2))
    return pad(np.stack(out), .01, .06)

import functools
def _memo(f):
    c = {}
    @functools.wraps(f)
    def g(*a, **k):
        key = repr((a, sorted(k.items())))
        if key not in c: c[key] = f(*a, **k)
        return c[key]
    return g
for _n in "anvil quench titan bass fmbass supersaw stab hoover pipe honk choir shout reese accordion glass pluck brass squelch bleep sink kick".split(): globals()[_n] = _memo(globals()[_n])
