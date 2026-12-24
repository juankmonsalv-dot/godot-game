"""Voices made for the faction songs."""
import numpy as np

import base_synth as c
import instruments as k
from base_synth import SR, ahr, count, decay, filt, formants, hz, moving_lowpass, saw, sine


def clean(midis, dur, attack=0.01, release=0.15, bright=2600):
    """Pure, polished synth tone."""
    n = count(dur)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for m in np.atleast_1d(midis):
        for d in (-0.03, 0.03):
            y += saw(hz(np.full(n, m + d)), c.rng.uniform())
    return moving_lowpass(y, 300 + bright * np.exp(-t / 0.5), 0.8) * ahr(n, attack, release)


def snare_tight():
    n = count(0.13)
    return 0.6 * sine(k.ramp(n, 260, 190)) * decay(n, 0.02) + filt(k.noise(n), "band", [2500, 8000]) * decay(n, 0.02) * ahr(n, 0.0005, 0.03)


def chant(s, seq, low=True, bar=0, start=0.0, fifth=False, vowels="oaeo"):
    """The litany's voices: slow vowels, an octave deep."""
    beat = start
    for i, (m, d) in enumerate(seq):
        if m is not None:
            for w in (-.5, .5):
                notes = [m, m - 12] if low else [m]
                s.put("monks", k.monks(notes + ([m + 7] if fifth else []), s.dur(d) * 1.03, vowels[i % len(vowels)]), bar, beat, w)
        beat += d


def jackhammer(dur, rate=22.0):
    """Pneumatic hammer: a burst of dull metal knocks with escaping air."""
    n = count(dur)
    y = np.zeros(n)
    hit = filt(k.noise(count(.05)), "band", [250, 2600]) * decay(count(.05), .010) + .8 * sine(np.full(count(.05), 95.0)) * decay(count(.05), .018)
    for i in range(int(dur * rate)):
        at = count(i / rate)
        m = min(hit.size, n - at)
        y[at:at + m] += hit[:m] * c.rng.uniform(.8, 1)
    return y * ahr(n, .01, .04)


def pick(m=62):
    """Pickaxe on rock: a short ring over a crunch."""
    n = count(.5)
    return .7 * k.clank(m, .5) + filt(k.noise(n), "band", [400, 2500]) * decay(n, .03)


def quarry_horn(m, dur):
    """Old air horn that takes a moment to reach its pitch."""
    n = count(dur)
    t = np.arange(n) / SR
    x = sum(saw(hz(m + d - 5 * np.exp(-t / .12))) for d in (0, .12, 3.05))
    return formants(x, [(420, 120, 1.0), (900, 200, .8), (1900, 300, .3)]) * ahr(n, .08, .35)


def blast():
    """Dynamite: crack, body and falling rubble."""
    n = count(2.4)
    y = np.pad(k.boom(), (0, n))[:n] + .8 * filt(k.noise(n), "low", 1800) * decay(n, .22)
    for _ in range(26):
        at, m = count(c.rng.uniform(.25, 1.9)), count(.05)
        y[at:at + m] += filt(k.noise(m), "band", [300, 1800]) * decay(m, .012) * c.rng.uniform(.1, .4)
    return np.tanh(1.3 * y)


def calliope(midis, dur, sour=.16):
    """Steam fairground organ, each pipe a little out of tune."""
    n = count(dur)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for m in np.atleast_1d(midis):
        for d in (c.rng.uniform(-sour, 0), c.rng.uniform(0, sour)):
            p = 2 * np.pi * np.cumsum(hz(m + d + .1 * np.sin(2 * np.pi * 6.2 * t) - .4 * np.exp(-t / .02))) / SR
            y += np.sin(p) + .32 * np.sin(2 * p) + .22 * np.sin(3 * p) + .08 * np.sin(5 * p)
    return (y + .25 * filt(k.noise(n), "band", [1500, 6000]) * decay(n, .04)) * ahr(n, .012, .05)


def tick(high=True):
    n = count(.09)
    f = 2300.0 if high else 1650.0
    return sine(np.full(n, f)) * decay(n, .006, .0004) + .6 * sine(np.full(n, f * .37)) * decay(n, .012) + .5 * filt(k.noise(n), "band", [3000, 9000]) * decay(n, .003, .0003)


def ratchet(dur, first=9.0, last=26.0):
    """A spring being wound tighter: clicks that speed up and climb."""
    n = count(dur)
    y = np.zeros(n)
    at = 0.0
    while at < dur - .06:
        u = at / dur
        m = count(.05)
        s = count(at)
        y[s:s + m] += (sine(np.full(m, 900.0 + 1300 * u)) + .8 * filt(k.noise(m), "band", [2000, 7000])) * decay(m, .006, .0004) * (.4 + .6 * u)
        at += 1 / (first + (last - first) * u)
    return y


def flash():
    """Light swallowed and released: reversed air into a bright hit."""
    a, b = k.crash()[::-1], k.crash()
    return np.concatenate([a[-count(1.3):] * np.linspace(0, 1, count(1.3)) ** 2, b])


def stutter(x, start, piece, times, gap=0.0):
    """Repeats one slice in place, like a stuck transmission."""
    s, p = count(start), count(piece)
    cut = x[..., s:s + p] * ahr(p, .002, .002)
    for i in range(1, times):
        a = s + i * p
        m = min(p, x.shape[-1] - a)
        if m > 0:
            x[..., a:a + m] = cut[..., :m] * (1 - gap * i)
    return x


def drill_on_stone(dur, low=78.0, bite=0.25):
    """Motor spinning free, then the bit bites the rock: the pitch bogs down and it grinds and screeches."""
    n = count(dur)
    t = np.arange(n) / SR
    contact = 1 / (1 + np.exp(-(t - bite) / 0.025))
    strain = 1 + 0.05 * np.sin(2 * np.pi * 2.7 * t) + 0.03 * np.sin(2 * np.pi * 7.1 * t)
    f = low * (2.1 - 1.1 * contact) * strain
    motor = moving_lowpass(saw(f) + 0.5 * saw(f * 1.503), 500 + 900 * contact, 1.2)
    # Stick-slip: the grit only sounds while the bit slips, once per motor pulse.
    slip = (0.5 + 0.5 * saw(f / 2)) ** 3
    grit = filt(k.noise(n), "band", [500, 5200]) * (0.25 + slip)
    screech = formants(grit + 0.3 * saw(f * 6), [(1240 * 1.0, 45, 1.0), (2310, 60, 0.8), (3620, 90, 0.45)])
    y = 0.8 * motor / np.max(np.abs(motor)) + contact * (0.8 * grit / np.max(np.abs(grit)) + 0.55 * screech / np.max(np.abs(screech)))
    return np.tanh(1.3 * y) * ahr(n, 0.03, 0.12)


def honk(m, dur, fall=19.0, hold=0.28, wobble=0.0):
    """The drop: a rubber-bulb horn that sinks and tears itself apart on the way down."""
    n = count(dur)
    t = np.arange(n) / SR
    u = np.clip((t - hold) / max(0.05, dur - hold), 0, 1)
    f = hz(m - 2.5 * np.exp(-t / 0.03) - fall * u ** 0.7)
    x = saw(f) - 0.8 * saw(f, 0.32) + 0.5 * saw(f * 1.012, 0.5)
    nasal = formants(x, [(520, 110, 1.0), (1150, 160, 0.9), (2600, 300, 0.35)])
    nasal /= np.max(np.abs(nasal))
    torn = np.tanh((1.5 + 14 * u) * (nasal + 0.3 * u * k.noise(n) * nasal))
    crushed = k.crush(torn, 5, 6)
    y = torn * (1 - 0.6 * u) + crushed * 0.6 * u + 1.1 * u ** 0.5 * sine(np.maximum(f / 2, 34.0))
    if wobble:
        y = moving_lowpass(y, 260 + 3200 * (0.5 + 0.5 * np.cos(2 * np.pi * wobble * t)) ** 2, 2.5)
    return np.tanh(1.2 * y) * ahr(n, 0.008, min(0.2, dur * 0.3))


def echo_line(x, delay, repeats, bits=8):
    """Each repeat of a stereo stem comes back later, quieter and more broken."""
    out = x.copy()
    d = count(delay)
    for i in range(1, repeats + 1):
        worn = np.stack([k.crush(ch, max(3, bits - 2 * i), 2 + 3 * i) for ch in x])
        out[:, i * d:] += worn[:, :-i * d] * 0.62 ** i
    return out
