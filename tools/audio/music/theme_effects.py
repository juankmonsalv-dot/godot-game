#!/usr/bin/env python3
"""Shot and arrival sounds of the five factions (approved by Juan), and the bank
entries that use them and the theme songs. Every enemy of a faction shares its shot.
Run from the repository root:  python3 tools/audio/music/theme_effects.py"""
import os
import sys
import wave
import zlib

import numpy as np

sys.path.append(os.path.join(os.path.dirname(__file__), ".."))
import bank
import base_synth as c
import faction_voices as f
import instruments as k
from base_synth import ahr, count, decay, filt, sine
from faction_songs import SONGS

SFX_DIR = os.path.join(os.path.dirname(__file__), "..", "..", "..", "game", "assets", "audio", "sfx")
ENEMIES = {
    "miners": ("rock_hauler", "blaster", "quarry_digger", "mine_cart"),
    "carnival": ("balloon", "juggler", "big_top", "stunt_cannon", "acrobat"),
    "clockmakers": ("second_hand", "pendulum", "great_dial", "hourglass"),
    "eclipse": ("page_disc", "herald", "umbra", "duelist"),
    "signal": ("echo", "glitcher", "repeater", "mirror_feed"),
}


def lay(*parts):
    """(seconds, gain, sound) layers into one buffer."""
    n = max(count(at) + x.size for at, _, x in parts)
    y = np.zeros(n)
    for at, g, x in parts:
        s = count(at)
        y[s:s + x.size] += g * x / (np.max(np.abs(x)) or 1)
    return y


def glide(a, b, dur, tau=None):
    n = count(dur)
    return sine(k.ramp(n, a, b)) * decay(n, tau or dur / 3)


def air(dur, lo, hi, tau=None):
    n = count(dur)
    return filt(k.noise(n), "band", [lo, hi]) * decay(n, tau or dur / 3)


def rubble(dur=1.0, n_rocks=16):
    return lay((0, .01, np.ones(count(dur))), *[(c.rng.uniform(0, dur * .8) ** 1.3, c.rng.uniform(.2, .7), air(.06, 250, 1600, .015)) for _ in range(n_rocks)])


def back(x):
    return x[::-1] * ahr(x.size, .02, .01)


SOUNDS = {
    "theme_shot_miners": lambda: lay((0, 1, glide(210, 70, .16, .04)), (0, .6, k.clank(58, .2)), (.03, .35, air(.12, 3000, 9000))),
    "theme_arrive_miners": lambda: lay((0, 1, f.quarry_horn(57, 1.1)), (1.2, 1, f.quarry_horn(57, 1.1)), (2.3, .7, f.jackhammer(.7, 18))),
    "theme_shot_carnival": lambda: lay((0, 1, glide(260, 620, .13, .05)), (.13, .35, glide(320, 760, .11, .035))),
    "theme_arrive_carnival": lambda: lay(*[(at, 1, f.calliope(ch, d, .22)) for at, ch, d in ((0, [64, 69], .14), (.17, [64, 69], .14), (.34, [65, 70], .14), (.51, [64, 69, 73], 1.0))], (.51, .5, k.dum()), (.51, .25, k.crash())),
    "theme_shot_clockmakers": lambda: lay((0, .7, f.tick()), (.01, 1, glide(2600, 1700, .16, .04)), (.01, .3, air(.1, 5000, 11000))),
    "theme_arrive_clockmakers": lambda: lay((0, .55, f.ratchet(.9)), (1.0, 1, k.church_bell(50, 2.6)), (1.9, .8, k.church_bell(50, 2.2))),
    "theme_shot_eclipse": lambda: lay((0, 1, k.glass(69, .4)), (0, .6, glide(330, 160, .22, .07))),
    "theme_arrive_eclipse": lambda: lay((0, 1, k.boom()), (.1, .9, k.monks([38, 50, 57], 2.4, "o")), (1.2, .45, k.glass(74, 1.6)), (1.5, .4, k.glass(81, 1.6))),
    "theme_shot_signal": lambda: lay((0, 1, k.bleep(76, .035, .5)), (.055, .8, k.bleep(76, .03, .5)), (.1, .6, k.bleep(69, .05, .3))),
    "theme_arrive_signal": lambda: lay((0, .6, k.static(.7)), (.6, .35, sine(np.full(count(.5), 987.77)) * ahr(count(.5), .002, .002)), (1.1, 1, k.crush(k.monks([47, 59], 1.2, "a")[::-1], 7, 4)), (2.25, .4, k.static(.35))),
}


def main() -> None:
    for name, make in SOUNDS.items():
        c.rng = np.random.default_rng(zlib.crc32(name.encode()))
        x = filt(make(), "high", 35)
        x = x * min(.85 / np.max(np.abs(x)), .17 / np.sqrt(np.mean(x ** 2))) * ahr(x.size, .0005, .03)
        with wave.open(os.path.join(SFX_DIR, name + ".wav"), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(c.SR)
            w.writeframes((x * 32767).astype("<i2").tobytes())
    entries = []
    for theme, enemies in ENEMIES.items():
        entries.append(dict(id="theme_arrive_" + theme, streams=[f"sfx/theme_arrive_{theme}.wav"], volume_db=-9, pitch_jitter=0, max_voices=1, min_interval=1, positional=False))
        for enemy in enemies:  # same mix as the generic enemy_shot
            entries.append(dict(id="enemy_shot_" + enemy, streams=[f"sfx/theme_shot_{theme}.wav"], volume_db=-16, pitch_jitter=.08, max_voices=4, min_interval=.05))
    for bank_id, songs in SONGS.items():
        files = ["music/" + bank_id + ("__" + "bcd"[i - 1] if i else "") + ".ogg" for i in range(len(songs))]
        entries.append(dict(id=bank_id, streams=files, volume_db=-6, pitch_jitter=0, max_voices=1, min_interval=0, bus="Music", positional=False, loop=True))
    print("%d sounds, %d new bank entries" % (len(SOUNDS), bank.append(entries)))


if __name__ == "__main__":
    main()
