#!/usr/bin/env python3
"""Sounds of the talent tree, made with the synths of generate_audio.py.
Writes game/assets/audio/sfx/talent_*.wav. The bank entries are at the end of
game/data/audio/sound_bank.tres.
Run from the repository root:  python3 tools/audio/talent_sounds.py"""

import os

import numpy as np

import generate_audio as g


def rank() -> np.ndarray:
    """A plug that clicks in and lights up."""
    n = int(0.05 * g.SR)
    click = g.bandpass(g.noise(n), 900, 5000) * g.env_exp(n, 0.012) * 0.8
    return g.mix(click, g.at(g.chime([g.midi_hz(76), g.midi_hz(83)], 0.28, 0.045), 0.02, int(0.36 * g.SR)))


def full() -> np.ndarray:
    """Last rank: the same plug with a rising chord."""
    total = int(0.75 * g.SR)
    tones = g.chime([g.midi_hz(m) for m in (71, 76, 80, 83, 88)], 0.6, 0.05)
    return g.reverb(g.mix(rank(), g.at(tones, 0.03, total)), 0.6)


def row() -> np.ndarray:
    """A row opens: bolts slide and the line gets power."""
    n = int(0.55 * g.SR)
    slide = g.bandpass(g.noise(n), 300, 1800) * g.env_adsr(n, 0.12, 0.1, 0.4, 0.25) * 0.5
    hum = g.lowpass(g.saw(g.exp_sweep(90, 360, n)), 1600) * g.env_adsr(n, 0.1, 0.1, 0.6, 0.25) * 0.5
    clunk = g.explosion(0.18, 1400, 200, 95, 0.1) * 0.7
    return g.mix(slide, hum, g.at(clunk, 0.0, n), g.at(clunk * 0.8, 0.16, n))


def capstone() -> np.ndarray:
    """The big one: charge, hit and a wide chord."""
    total = int(1.7 * g.SR)
    n = int(0.35 * g.SR)
    charge = g.lowpass(g.saw(g.exp_sweep(110, 880, n)), 3000) * np.linspace(0, 1, n) ** 2 * 0.6
    hit = g.explosion(0.5, 3000, 200, 62, 0.2)
    pad = g.synth_pad([g.midi_hz(m) for m in (52, 59, 64, 68, 71)], 1.2, 3200, 0.02)
    bells = g.chime([g.midi_hz(m) for m in (76, 80, 83, 88)], 0.9, 0.07)
    body = g.mix(charge, g.at(hit, 0.33, total), g.at(g.normalize(pad, 0.55), 0.34, total), g.at(bells * 0.7, 0.36, total))
    return g.reverb(body, 1.0)


def refund() -> np.ndarray:
    """The plug comes out: the rank sound, falling."""
    n = int(0.05 * g.SR)
    click = g.bandpass(g.noise(n), 600, 3000) * g.env_exp(n, 0.015) * 0.8
    return g.mix(g.chime([g.midi_hz(79), g.midi_hz(72)], 0.24, 0.05), g.at(click, 0.1, int(0.3 * g.SR)))


def reset() -> np.ndarray:
    """The whole tree powers down and the cores come back."""
    n = int(0.6 * g.SR)
    down = g.lowpass(g.saw(g.exp_sweep(520, 60, n)), 1800) * g.env_adsr(n, 0.01, 0.1, 0.7, 0.3) * 0.7
    coins = g.chime([g.midi_hz(m) for m in (88, 84, 81, 76, 72)], 0.3, 0.06) * 0.6
    return g.reverb(g.mix(down, g.at(coins, 0.15, int(0.9 * g.SR))), 0.5)


def denied() -> np.ndarray:
    """Locked: a short dull double buzz."""
    n = int(0.07 * g.SR)
    buzz = g.lowpass(g.square(120, n), 900) * g.env_adsr(n, 0.003, 0.02, 0.7, 0.03)
    return g.mix(buzz, g.at(buzz * 0.9, 0.09, int(0.18 * g.SR)))


def main() -> None:
    import wave
    for make in (rank, full, row, capstone, refund, reset, denied):
        samples = g.normalize(g.fade_out(make()), 0.85)
        path = os.path.join(g.SFX_DIR, "talent_%s.wav" % make.__name__)
        with wave.open(path, "wb") as out:
            out.setnchannels(1)
            out.setsampwidth(2)
            out.setframerate(g.SR)
            out.writeframes((samples * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    main()
