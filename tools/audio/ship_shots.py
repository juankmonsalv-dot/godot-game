#!/usr/bin/env python3
"""The shot of each playable ship, made with the synths of generate_audio.py.
Writes game/assets/audio/sfx/shot_<ship>_<n>.wav and loops/laser_loop_laser.ogg and
appends their bank entries (those already in the bank are kept: delete them to change their settings).

They sound hundreds of times per floor, so all follow the same rules: no harsh highs
(HIGH_CUT), a soft attack, under 0.25 s, five variants, and a loudness that goes down
as the ship fires faster.
Run from the repository root:  python3 tools/audio/ship_shots.py"""

import os

import numpy as np

import bank
import generate_audio as g

HIGH_CUT = 2600.0
VARIANTS = 5
## Loudness (A-weighted RMS over 0.2 s, dB) of a ship that fires 3 shots per second.
LOUDNESS = -26.5
VOLUME_DB = -9.0


def _n(seconds: float) -> int:
    return int(seconds * g.SR)


def _pluck(n: int, attack: float, decay: float) -> np.ndarray:
    """Soft start (raised cosine), then an exponential fall."""
    a = _n(attack)
    env = np.exp(-np.arange(n) / g.SR / decay)
    env[:a] *= 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, a))
    return env


def fighter(p: float) -> np.ndarray:
    """Light machine gun: a round, dry tick."""
    n = _n(0.085)
    body = g.triangle(g.exp_sweep(600 * p, 300 * p, n)) * _pluck(n, 0.004, 0.019)
    return body + g.bandpass(g.noise(n), 500, 1500) * _pluck(n, 0.003, 0.008) * g.rng.uniform(0.3, 0.55)


def tank(p: float) -> np.ndarray:
    """Double heavy cannon: two deep thumps almost together."""
    n, total = _n(0.17), _n(0.22)
    thump = g.sine(g.exp_sweep(260 * p, 95 * p, n)) * _pluck(n, 0.003, 0.05)
    thump += g.lowpass(g.noise(n), 700) * _pluck(n, 0.002, 0.022) * 0.9
    thump = g.highpass(np.tanh(thump * 1.8), 110) * 0.42
    knock = g.bandpass(g.noise(n), 420, 1000) * _pluck(n, 0.002, 0.016) + g.triangle(g.exp_sweep(620 * p, 380 * p, n)) * _pluck(n, 0.002, 0.014) * 0.35
    thump += knock * 0.9
    return g.at(thump, 0, total) + g.at(thump * 0.7, 0.035, total)


def laser(p: float) -> np.ndarray:
    """Only heard when the ship loses its beam: a short warm pulse."""
    n = _n(0.15)
    f = g.exp_sweep(880 * p, 440 * p, n)
    return g.lowpass(g.saw(f) * 0.6 + g.sine(f * 0.5) * 0.5 + g.sine(f * 2) * 0.25, 1700) * _pluck(n, 0.006, 0.045)


def crystal(p: float) -> np.ndarray:
    """Glass cannon: a muted glass note over a small push."""
    n = _n(0.24)
    glass = sum((g.sine(740 * p * ratio, n) + g.sine(740 * p * ratio * 1.013, n)) * 0.5 * gain * _pluck(n, 0.004, decay)
                for ratio, gain, decay in ((1.0, 1.0, 0.045), (1.5, 0.6, 0.035), (2.0, 0.25, 0.02), (2.76, 0.16, 0.012)))
    return glass * 0.7 + g.sine(g.exp_sweep(260 * p, 120 * p, n)) * _pluck(n, 0.002, 0.03) * 0.7


def swarm(p: float) -> np.ndarray:
    """Light cannon of the hive: a tiny double chirp with a wing flutter."""
    n, total = _n(0.055), _n(0.12)
    flutter = 0.65 + 0.35 * np.sin(2 * np.pi * 70 * np.arange(n) / g.SR)
    chirp = g.lowpass(g.square(g.exp_sweep(620 * p, 900 * p, n), duty=0.4), 1700) * flutter * _pluck(n, 0.004, 0.018)
    return g.at(chirp, 0, total) + g.at(chirp * 0.6, 0.05, total)


def drill(p: float) -> np.ndarray:
    """Shard blast: a gravelly crunch with a dull knock."""
    n = _n(0.24)
    grains = np.zeros(n)
    for start in np.sort(np.append(g.rng.uniform(0.0, 0.14, 9), 0.0)):
        m = _n(0.035)
        grit = g.bandpass(g.noise(m), 700 * p, 2000 * p) * _pluck(m, 0.0015, 0.007)
        grains += g.at(grit * (1.0 - start * 5), start, n)
    return grains + g.sine(g.exp_sweep(230 * p, 110 * p, n)) * _pluck(n, 0.002, 0.03) * 0.4


def ghost(p: float) -> np.ndarray:
    """Spectral blades: a breath that goes by, almost without a hit."""
    n = _n(0.22)
    env = np.sin(np.linspace(0, np.pi, n) ** 0.8 * np.pi ** 0.2) ** 2
    air = g.lowpass_sweep(g.highpass(g.noise(n), 350), g.exp_sweep(2000 * p, 500 * p, n))
    tone = g.sine(g.exp_sweep(560 * p, 400 * p, n) * (1 + 0.012 * np.sin(2 * np.pi * 18 * np.arange(n) / g.SR)))
    return g.bandpass(air + tone * 0.22, 500, 2200) * env


def reactor(p: float) -> np.ndarray:
    """Thermal cannon: a puff of flame."""
    n = _n(0.2)
    flame = g.lowpass_sweep(g.noise(n), g.exp_sweep(1700 * p, 350, n)) * _pluck(n, 0.018, 0.055)
    flame *= 0.6 + 0.4 * np.sin(2 * np.pi * 38 * np.arange(n) / g.SR)
    return flame * 1.6 + g.sine(g.exp_sweep(400 * p, 220 * p, n)) * _pluck(n, 0.005, 0.03) * 0.3


def cultist(p: float) -> np.ndarray:
    """Ritual lance: a very short low "om" of two voices a fifth apart."""
    n = _n(0.24)
    voices = sum(g.saw(f * p, n) * a for f, a in ((147, 1.0), (149.5, 0.8), (145.2, 0.6), (221.5, 0.8)))
    mouth = g.bandpass(voices + g.noise(n) * 0.5, 350, 800) + g.lowpass(voices, 300) * 0.35
    return mouth * _pluck(n, 0.012, 0.06)


## ship id -> (synth, shots per second in game/data/ships)
SHIPS = {"fighter": (fighter, 5.5), "tank": (tank, 1.5), "laser": (laser, 3.2), "crystal": (crystal, 3.5),
         "swarm": (swarm, 2.5), "drill": (drill, 1.8), "ghost": (ghost, 3.0), "reactor": (reactor, 3.0),
         "cultist": (cultist, 3.2)}


## Ships with a clear note move over a soft scale instead of repeating it.
TUNING = {"crystal": (1.0, 0.8909, 1.1225, 0.8409, 0.9439), "cultist": (1.0, 0.8909, 1.0595, 0.9439, 1.1225)}


## Last touch against the music (dB): what the songs cover goes up, what stands out goes down.
TRIM = {"tank": -1.5, "drill": -1.0, "laser": 1.0, "ghost": 1.5, "cultist": 1.0}


def a_weighted_db(x: np.ndarray, window: float = 0.2) -> float:
    n = max(x.size, _n(window))
    f2 = np.fft.rfftfreq(n, 1 / g.SR) ** 2
    weight = 1.2589 * 12194 ** 2 * f2 ** 2 / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2))
    power = np.abs(np.fft.rfft(x, n)) ** 2 * weight ** 2
    return 10 * np.log10(2 * power.sum() / n / _n(window) + 1e-12)


def render(ship: str) -> list[np.ndarray]:
    make, rate = SHIPS[ship]
    target = LOUDNESS + TRIM.get(ship, 0.0) - 6 * np.log10(rate / 3.0)
    out = []
    for i in range(VARIANTS):
        x = g.lowpass(make(TUNING.get(ship, (1.0, 0.95, 1.045, 0.975, 1.025))[i]), HIGH_CUT, 4)
        x = g.fade_out(x, 0.06)
        # Half way between a good speaker and a phone, which has nothing under 400 Hz.
        x = x * 10 ** ((target - (a_weighted_db(x) + a_weighted_db(g.highpass(x, 400, 4))) / 2) / 20)
        peak = np.max(np.abs(x))
        if peak > 0.95:
            raise ValueError(f"{ship} {i} clips ({peak:.2f}): lower LOUDNESS")
        out.append(x)
    return out


def loop_laser_ship() -> np.ndarray:
    """The beam of the Láser: a low warm hum that breathes, without the sizzle of laser_loop.
    Whole cycles in 2 s, so it loops without a cut."""
    n = _n(2.0)
    t = np.arange(n) / g.SR
    hum = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((110, 1.0), (110.5, 0.7), (165, 0.5), (220, 0.65), (330.5, 0.6), (440, 0.5), (550, 0.3), (660.5, 0.2)))
    hum = hum * (0.86 + 0.14 * np.sin(2 * np.pi * 3 * t))
    return hum * 10 ** ((-24.0 - a_weighted_db(hum, 2.0)) / 20)


def main() -> None:
    entries = []
    for index, ship in enumerate(SHIPS):
        g.rng = np.random.default_rng(700 + index)
        streams = []
        for i, x in enumerate(render(ship)):
            name = f"shot_{ship}_{i + 1}.wav"
            g.write_wav(os.path.join(g.SFX_DIR, name), x)
            streams.append("sfx/" + name)
        entries.append({"id": f"shot_{ship}", "streams": streams, "volume_db": VOLUME_DB, "pitch_jitter": 0.05,
                        "max_voices": 4, "min_interval": 0.06, "positional": False})
    g.write_ogg(os.path.join(g.LOOP_DIR, "laser_loop_laser.ogg"), loop_laser_ship(), 5)
    entries.append({"id": "laser_loop_laser", "streams": ["loops/laser_loop_laser.ogg"], "volume_db": -10.0,
                    "pitch_jitter": 0.0, "max_voices": 1, "min_interval": 0.0, "positional": False, "loop": True})
    print("bank entries added:", bank.append(entries))


if __name__ == "__main__":
    main()
