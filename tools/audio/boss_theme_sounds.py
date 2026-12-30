#!/usr/bin/env python3
"""Sounds of the bosses of the eight themes that had none (2026-12-29): two roars to choose
from, phase change, death, shot and one signature sound each. Materials of faction_sounds.py.
Run from the repository root:  python3 tools/audio/boss_theme_sounds.py <folder> [boss ...]
With --game instead of a folder it writes the chosen ones into the game."""

import os
import sys
import zlib
from multiprocessing import Pool

import numpy as np

import generate_audio as g
from faction_sounds import (air, ball, bell, blast, count, glass, glide, lay, needle, pipes, rubble, spring,
                            static, steel, stuck, swell, tick, tone, voice, VOWEL_A)


def rev(x: np.ndarray, size: float = 1.6, wet: float = .4, tone_hz: float = 3000) -> np.ndarray:
    x = np.pad(x, (0, count(.9)))
    return x + g.reverb(x, size, tone_hz) * wet


def rotor(dur: float, f0: float, f1: float, rate0: float, rate1: float, cut: float = 1400) -> np.ndarray:
    """Heavy machine turning: buzz chopped at a changing rate."""
    n = count(dur)
    chop = .35 + .65 * (np.sin(2 * np.pi * g.phase_of(g.sweep(rate0, rate1, n))) > 0)
    chop = g.lowpass(chop, 60)
    body = g.saw(g.exp_sweep(f0, f1, n)) + g.saw(g.exp_sweep(f0 * 1.51, f1 * 1.49, n)) * .6
    return g.lowpass(body, cut) * chop * g.env_adsr(n, .15, .2, .9, .35)


def grind(dur: float, low: float = 300, high: float = 2600, rate: float = 31) -> np.ndarray:
    """Drill against rock."""
    n = count(dur)
    t = np.arange(n) / g.SR
    x = g.bandpass(g.noise(n), low, high) * (.4 + .6 * np.abs(np.sin(np.pi * rate * t)))
    return g.drive(x + g.saw(np.full(n, rate * 2.0)) * .25, 2.2) * g.env_adsr(n, .1, .1, .9, .25)


def siren(dur: float, a: float, b: float, cycles: float) -> np.ndarray:
    n = count(dur)
    t = np.arange(n) / g.SR
    f = a + (b - a) * (.5 - .5 * np.cos(2 * np.pi * cycles * t / dur))
    return g.lowpass(g.saw(f) + g.saw(f * 1.006) * .8, 1900) * g.env_adsr(n, .08, .1, .9, .4)


def honk(freq: float, dur: float, sag: float = 1.0) -> np.ndarray:
    n = count(dur)
    f = freq * g.sweep(1, sag, n)
    return g.bandpass(g.square(f, duty=.3) + g.saw(f * 1.01), 250, 2400) * g.env_adsr(n, .01, .05, .9, .08)


def suction(dur: float) -> np.ndarray:
    n = count(dur)
    x = g.lowpass_sweep(g.noise(n), g.exp_sweep(250, 5200, n))
    return x * np.linspace(.1, 1, n) ** 1.6 + g.sine(g.exp_sweep(48, 190, n)) * np.linspace(.2, .8, n)


def zapping(dur: float, base: float = 900) -> np.ndarray:
    n = count(dur)
    steps = np.repeat(g.rng.uniform(.4, 2.2, n // 380 + 1), 380)[:n]
    return g.highpass(g.saw(base * steps) * .6 + g.noise(n) * .5, 500) * g.env_exp(n, dur)


def slowdown(x: np.ndarray, end: float = .35) -> np.ndarray:
    """Tape running out."""
    speed = np.linspace(1, end, int(x.size * 2 / (1 + end)))
    return np.interp(np.cumsum(speed), np.arange(x.size), x, right=0)


def tentacle(dur: float, f0: float, f1: float, vib: float = 5.5) -> np.ndarray:
    """Soft glowing voice: sine with slow vibrato and its fifth."""
    n = count(dur)
    t = np.arange(n) / g.SR
    f = g.exp_sweep(f0, f1, n) * (1 + .012 * np.sin(2 * np.pi * vib * t))
    return (g.sine(f) + g.sine(f * 1.498) * .5 + g.sine(f * 2.01) * .25) * g.env_adsr(n, dur * .3, .1, .9, dur * .45)


# ------------------------------------------------------------ Draga Carroñera
def roar1_dredger():
    return rev(lay((0, .7, steel(130, .8, .6)), (.25, 1, rotor(2.0, 34, 82, 4, 19)), (.7, .55, g.chain_rattle(1.3, 26, .7)), (1.5, .8, suction(.9))))


def roar2_dredger():
    return rev(lay((0, 1, honk(98, .55)), (.62, 1, honk(82, .95, .93)), (1.2, .7, grind(1.1, 200, 1500, 17)), (1.4, .6, rubble(1.0, 22))), 1.9)


def phase_dredger():
    return rev(lay((0, 1, g.hammer(.8)), (.25, .8, rotor(1.0, 50, 120, 9, 24)), (.3, .5, g.chain_rattle(.7, 30))), 1.4, .3)


def death_dredger():
    return rev(lay((0, .8, grind(.9, 200, 1800, 22)), (.5, .7, rotor(1.6, 90, 24, 18, 3)), (.9, .6, g.hammer(1.2)), (1.3, .6, g.hammer(.9)), (1.9, 1.2, blast(1.8)), (2.1, .5, g.chain_rattle(1.2, 18, .6))))


def shot_dredger():
    return lay((0, 1, g.explosion(.28, 3000, 300, 130, .6)), (0, .4, steel(420, .28, .12)))


def special_dredger():
    return lay((0, 1, suction(1.5)), (.1, .35, rubble(1.3, 26)), (1.45, .9, g.hammer(1.1)))


# ------------------------------------------------------------ La Tuneladora
def roar1_borer():
    return rev(lay((0, .75, siren(1.5, 210, 420, 2)), (.9, 1, grind(1.7)), (.9, .7, rotor(1.7, 40, 70, 12, 30)), (1.2, .4, rubble(1.3, 26))), 1.8)


def roar2_borer():
    hits = [(k * .13, .8, lay((0, 1, steel(180, .2, .08)), (0, .8, g.explosion(.2, 2500, 200, 85, .5)))) for k in range(8)]
    return rev(lay(*hits, (1.1, 1, blast(1.3)), (1.15, .6, grind(1.1, 200, 1800, 24))), 1.7)


def phase_borer():
    return rev(lay((0, .9, siren(.7, 260, 390, 1)), (.45, 1, grind(.9, 350, 3200, 38))), 1.4, .3)


def death_borer():
    return rev(lay((0, .8, slowdown(grind(1.3), .3)), (.6, .7, blast(.8)), (1.1, .7, blast(.8)), (1.7, 1.3, blast(2.0)), (1.9, .6, rubble(1.9, 46))))


def shot_borer():
    return lay((0, 1, g.explosion(.22, 2200, 260, 150, .3)), (0, .35, steel(620, .2, .07)))


def special_borer():
    return lay((0, .7, siren(.5, 300, 460, 1)), (.35, 1, grind(1.4, 300, 3000, 42)), (.4, .6, rubble(1.3, 34)))


# ------------------------------------------------------------ El Maestro de Pista
def roar1_ringmaster():
    drum = np.concatenate([air(180, 900, .06, .05) * (.3 + .7 * k / 16) for k in range(16)])
    tune = lay(*[(k * .17, 1, pipes([n], .2)) for k, n in enumerate((67, 64, 67, 71))], (.72, 1.1, pipes([60, 64, 67, 72], 1.1, .8)))
    return rev(lay((0, .6, drum), (.9, 1, tune), (.9, .5, g.explosion(.5, 2500, 200, 70, .2)), (1.62, .5, air(3000, 11000, .8, .6))), 1.3, .3)


def roar2_ringmaster():
    return rev(lay((0, .9, honk(220, .22)), (.28, .9, honk(277, .22)), (.56, 1, slowdown(honk(330, .9, .8), .3)), (1.2, .7, slowdown(pipes([55, 59, 62, 66], 1.0), .4))), 1.5)


def phase_ringmaster():
    return rev(lay((0, 1, glide(300, 1400, .4, .4)), (.38, 1, pipes([72, 76, 79], .35)), (.38, .6, air(3000, 11000, .7, .5))), 1.2, .3)


def death_ringmaster():
    tune = np.concatenate([pipes([n], .15) for n in (72, 71, 70, 69, 68, 67, 66, 65)])
    return rev(lay((0, .9, slowdown(tune, .3)), (1.7, 1.1, blast(1.4)), (1.8, .6, slowdown(honk(260, .9, .6), .3)), (2.3, .4, bell(1200, .6)), (2.6, .3, bell(900, .6))), 1.4, .3)


def shot_ringmaster():
    return ball(260)


def special_ringmaster():
    return lay(*[(k * .16, .9 - k * .08, ball(200 + 70 * k)) for k in range(6)], (0, .4, pipes([67, 71], .8, .9)))


# ------------------------------------------------------------ Medusa de Nebulosa
def roar1_medusa():
    return rev(lay((0, .9, tentacle(1.9, 110, 165)), (.5, .8, tentacle(1.9, 220, 330, 4.2)), (1.0, .45, tentacle(1.5, 660, 495, 6)), (1.5, .4, glass(1760, 1.0))), 2.2, .7, 5000)


def roar2_medusa():
    deep = tentacle(1.6, 72, 48, 3)
    return rev(lay((0, 1, deep), (.3, .5, swell(zapping(1.0, 500))), (1.25, 1, zapping(.6, 1100)), (1.25, .8, g.explosion(1.0, 2200, 60, 58, .4))), 2.1, .6)


def phase_medusa():
    return rev(lay((0, .9, zapping(.5, 800)), (.1, 1, tentacle(1.1, 165, 330)), (.5, .4, glass(1320, .8))), 1.9, .5, 5000)


def death_medusa():
    return rev(lay((0, .8, zapping(.7)), (.2, 1, tentacle(2.2, 440, 55, 7)), (.7, .5, tentacle(1.8, 660, 82, 5)), (1.9, 1, g.explosion(1.4, 2600, 50, 48, .3)), (2.0, .5, g.shatter(1.0))), 2.3, .6, 4500)


def shot_medusa():
    return lay((0, 1, glide(980, 420, .3, .2)), (0, .5, glide(1470, 640, .3, .15)))


def special_medusa():
    return rev(lay((0, .6, swell(tentacle(.6, 220, 440))), (.55, 1, zapping(.45, 1300)), (.55, .8, glide(260, 60, .6, .5))), 1.6, .4, 5000)


# ------------------------------------------------------------ Medianoche
def roar1_midnight():
    ticks = [(k * .25, .7, tick(2300 if k % 2 else 1900)) for k in range(4)]
    return rev(lay(*ticks, (1.0, 1, bell(165, 2.0)), (1.0, .5, g.explosion(.7, 900, 60, 55, 0)), (1.75, .9, bell(131, 1.8))), 2.0, .5)


def roar2_midnight():
    tune = [(.0 + k * .16, .6, glass(g.midi_hz(n), .6)) for k, n in enumerate((84, 79, 76, 79, 83, 78))]
    return rev(lay((0, .5, spring(1.0, 8, 34)), *[(a + .1, v, x) for a, v, x in tune], (1.15, 1, bell(110, 2.0)), (1.15, .5, voice(38, 1.5))), 1.9, .5)


def phase_midnight():
    return rev(lay((0, 1, bell(220, 1.0)), (.3, .9, bell(220, 1.2)), (.1, .5, spring(.9, 10, 40))), 1.6, .4)


def death_midnight():
    toll = [(k * .24, .8, bell(196 * (1 - .035 * k), 1.0)) for k in range(6)]
    return rev(lay((0, .6, spring(1.4, 40, 5)), *toll, (1.6, 1.1, blast(1.5)), *[(1.7 + .13 * k, .4, steel(700 - 60 * k, .3, .2)) for k in range(6)], (2.6, .8, bell(82, 1.6))))


def shot_midnight():
    return needle(2400)


def special_midnight():  # three clear ticks, then the hour and every needle leaves
    return rev(lay(*[(k * .3, .8, tick(2000 + 200 * k)) for k in range(3)], (.9, 1, bell(262, 1.2)), *[(.92 + .03 * k, .3, needle(2000 + 180 * k)) for k in range(6)]), 1.3, .3)


# ------------------------------------------------------------ Sierpe Orbital
def roar1_orbital():
    wheels = [(k * .15, .35 + .06 * k, lay((0, 1, steel(240 - 14 * k, .2, .1)), (0, .8, g.servo(.16, 90 + 8 * k, 150)))) for k in range(9)]
    return rev(lay(*wheels, (1.3, 1, g.robot_voice(1.3, 58, .55)), (1.3, .7, rotor(1.4, 60, 34, 26, 10))), 1.6)


def roar2_orbital():
    return rev(lay((0, 1, honk(147, .9, 1.03)), (0, .8, honk(185, .9, 1.03)), (.95, .7, rotor(1.6, 38, 88, 5, 22)), (1.2, .7, g.hammer(1.2)), (1.6, .7, g.hammer(1.0)), (2.0, .8, g.hammer(.8))), 1.7)


def phase_orbital():
    return rev(lay((0, 1, steel(150, .6, .5)), (.12, .7, g.servo(.8, 60, 260)), (.5, .8, g.robot_voice(.6, 90, 1.4))), 1.3, .3)


def death_orbital():
    pops = [(k * .19, .5 + .05 * k, g.explosion(.5, 4200, 200, 95 - 5 * k, .8)) for k in range(9)]
    return rev(lay(*pops, (.3, .6, g.robot_voice(1.8, 90, .25)), (1.8, 1.3, blast(1.9))), 1.8)


def shot_orbital():
    return lay((0, 1, g.zap(1300, 300, .18, g.saw)), (0, .5, g.explosion(.15, 4000, 600, 180, .2)))


def special_orbital():  # broadside: a wave of shots from head to tail
    return lay(*[(k * .07, .9 - .05 * k, lay((0, 1, g.zap(1500 - 90 * k, 260, .16, g.saw)), (0, .5, steel(300, .16, .07)))) for k in range(9)])


# ------------------------------------------------------------ El Rey Apagado
def roar1_king():  # the court sings, everything stops, the flash
    n = count(1.7)
    sing = g.choir(1.7, [33, 40, 45, 48]) * g.env_adsr(n, .7, .1, 1, .03)
    return rev(lay((0, 1, sing), (2.0, 1, g.explosion(1.2, 7000, 200, 60, .2)), (2.0, .7, glass(1175, 1.5)), (2.0, .7, voice(45, 1.3, VOWEL_A))), 2.3, .5)


def roar2_king():
    brass = lay(*[(0, 1, g.lowpass(g.saw(np.full(count(1.5), g.midi_hz(m))), 1300) * g.env_adsr(count(1.5), .15, .2, .8, .7)) for m in (38, 45, 50, 53)])
    return rev(lay((0, .9, g.explosion(.8, 700, 50, 52, 0)), (.45, .9, g.explosion(.8, 700, 50, 52, 0)), (.9, 1, brass), (.9, .8, bell(73, 2.0)), (1.2, .5, voice(33, 1.4))), 2.4, .5, 2400)


def phase_king():
    n = count(.9)
    return rev(lay((0, 1, swell(g.choir(.9, [45, 46, 52]))), (n / g.SR + .12, 1, g.explosion(.7, 6000, 200, 70, .1)), (n / g.SR + .12, .6, glass(1480, .9))), 2.0, .5)


def death_king():
    n = count(2.0)
    buzz = sum(g.saw(g.midi_hz(m) * g.exp_sweep(1, .5, n)) for m in (45, 52, 57)) / 3
    fall = (g.bandpass(buzz, 380, 560) + g.bandpass(buzz, 700, 1000) * .6) * g.env_adsr(n, .05, .3, .9, .7)
    return rev(lay((0, .7, g.shatter(1.0, .7)), (.1, 1, fall), (2.15, 1.2, g.explosion(2.0, 5200, 45, 42, .3)), (2.2, .6, bell(65, 2.0))), 2.4, .5)


def shot_king():
    return lay((0, 1, glide(740, 370, .3, .22)), (0, .4, glass(1480, .3)))


def special_king():  # the light leaves, a held breath, the flash
    return rev(lay((0, .8, glide(420, 60, .7, .7)), (0, .5, swell(air(300, 1800, .7, 9)[::-1])), (1.05, 1, g.explosion(.8, 9000, 400, 75, .1)), (1.05, .6, glass(1175, 1.0))), 2.0, .4, 5000)


# ------------------------------------------------------------ Fuente Desconocida
def roar1_source():
    said = g.bitcrush(voice(43, .9, VOWEL_A)[::-1], 5, 6)
    return rev(lay((0, .6, static(.5)), (.45, .6, tone(1000, .35)), (.85, 1, said), (1.7, .8, stuck(said, .11, 5)), (2.25, .9, static(.45)), (2.25, .7, g.explosion(.6, 3000, 90, 60, .5))), 1.1, .25)


def roar2_source():  # the roars of others, badly tuned
    n = count(.7)
    parts = [g.fit(f(), n) for f in (g.sfx_roar_corsair, g.sfx_roar_forge, g.sfx_roar_oracle)]
    cut = [g.bandpass(g.bitcrush(x / np.max(np.abs(x)), 5, 5), 300, 3400) for x in parts]
    return lay((0, .35, static(2.5)), (.1, 1, cut[0]), (.85, 1, cut[1]), (1.6, 1, cut[2]), (.78, .5, tone(880, .06)), (1.53, .5, tone(880, .06)), (2.3, .7, tone(440, .2)))


def phase_source():
    return lay((0, .8, tone(1000, .12)), (.14, 1, stuck(static(.4), .08, 5)), (.55, 1, g.bitcrush(g.zap(200, 1700, .5, g.square), 4, 6)))


def death_source():
    said = g.bitcrush(voice(48, .8, VOWEL_A), 4, 7)
    return rev(lay((0, 1, stuck(said, .16, 6)), (.95, .8, static(1.0)), (1.6, 1.1, blast(1.4)), (2.0, .7, slowdown(tone(1000, 1.2), .05)), (3.3, .5, tone(60, .1))), 1.2, .25)


def shot_source():
    return g.bitcrush(lay((0, 1, tone(620, .05)), (.06, .8, tone(930, .05)), (0, .4, static(.12))), 5, 4)


def special_source():  # a borrowed attack loads: tuning, lock, hammer through a bad speaker
    n = count(.6)
    tuning = g.sine(g.sweep(400, 3200, n)) * .5 + static(.6) * .6
    return lay((0, .7, tuning), (.6, .8, tone(1000, .1)), (.75, 1, g.bandpass(g.bitcrush(g.hammer(.7), 4, 6), 200, 3000)))


def special_king_lantern():
    return rev(lay((0, .5, tick(1500)), (.04, 1, glass(784, .7)), (.04, .4, swell(air(600, 3000, .3, 2)))), 1.2, .3, 5000)


def special_king_bell():
    return rev(lay((0, 1, bell(147, 1.6)), (0, .4, glass(588, .9))), 2.0, .4, 3500)


def special_midnight_rest():  # the spring runs out
    return rev(lay((0, .9, spring(1.3, 26, 3)), (1.25, .8, bell(131, 1.0))), 1.4, .3)


def special_borer_dynamite():
    return blast(1.1)


def special_ringmaster_balloon():
    return lay(*[(k * .13, .8, glide(300 + 50 * k, 620 + 70 * k, .16, .12)) for k in range(4)])


def special_ringmaster_cannon():
    return lay((0, .5, spring(.45, 8, 30)), (.45, 1, blast(.8)), (.45, .5, pipes([55, 62], .4, .95)))


BOSSES = ("dredger", "borer", "ringmaster", "medusa", "midnight", "orbital", "king", "source")
KINDS = ("roar1", "roar2", "phase", "death", "shot", "special")
# Roar chosen by Juan (2026-12-29) and name of each signature sound in the game.
ROAR = dict(dredger=2, borer=1, ringmaster=2, medusa=2, midnight=2, orbital=2, king=1, source=1)
SPECIAL = dict(dredger="dredger_suction", borer="borer_drill", ringmaster="ringmaster_juggle", medusa="medusa_lightning",
               midnight="midnight_hour", orbital="orbital_broadside", king="king_flash", source="source_replay")
EXTRA = ("king_lantern", "king_bell", "midnight_rest", "borer_dynamite", "ringmaster_balloon", "ringmaster_cannon")
SFX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "assets", "audio", "sfx")
IMPORT = """[remap]

importer="wav"
type="AudioStreamWAV"

[deps]

source_file="res://assets/audio/sfx/%s.wav"

[params]

force/8_bit=false
force/mono=false
force/max_rate=false
force/max_rate_hz=44100
edit/trim=false
edit/normalize=false
edit/loop_mode=0
edit/loop_begin=0
edit/loop_end=-1
compress/mode=2
"""


def render(kind: str, boss: str) -> np.ndarray:
    """Seeded per sound, so changing one never changes the others."""
    g.rng = np.random.default_rng(zlib.crc32(f"{kind}_{boss}".encode()))
    x = g.fade_out(g.highpass(globals()[f"{kind}_{boss}"](), 30), .05)
    loud = np.flatnonzero(np.abs(x) > np.max(np.abs(x)) * .004)[-1]
    x = g.fade_out(x[:loud + 1], .05)
    return x * min(.88 / np.max(np.abs(x)), .22 / np.sqrt(np.mean(x ** 2)))


def _save(job) -> str:
    folder, kind, boss = job
    x = render(kind, boss)
    g.write_wav(os.path.join(folder, f"{boss}_{kind}.wav"), x)
    return f"{boss}_{kind} {x.size / g.SR:.1f}s peak {np.max(np.abs(x)):.2f} rms {np.sqrt(np.mean(x ** 2)):.2f}"


def _save_game(job) -> dict:
    name, kind, boss, level, jitter, voices, interval, positional = job
    path = os.path.join(SFX, name + ".wav")
    g.write_wav(path, render(kind, boss))
    if not os.path.exists(path + ".import"):
        with open(path + ".import", "w", encoding="utf-8") as out:
            out.write(IMPORT % name)
    return {"id": name, "streams": [f"sfx/{name}.wav"], "volume_db": level, "pitch_jitter": jitter,
            "max_voices": voices, "min_interval": interval, "positional": positional}


def game_jobs() -> list:
    jobs = []
    for b in BOSSES:
        jobs += [(f"boss_roar_{b}", f"roar{ROAR[b]}", b, -3, 0, 1, .5, False), (f"boss_phase_{b}", "phase", b, -4, 0, 1, .5, False),
                 (f"boss_death_{b}", "death", b, -2, 0, 1, 1.0, False), (f"boss_shot_{b}", "shot", b, -17, .08, 3, .07, True),
                 (SPECIAL[b], "special", b, -6, 0, 2, .2, b not in ("king", "midnight"))]
    return jobs + [(e, "special", e, -8, .02, 2, .1, e not in ("king_bell", "midnight_rest")) for e in EXTRA]


if __name__ == "__main__":
    if sys.argv[1] == "--game":  # the chosen ones, into the game and its sound bank
        import bank
        with Pool(4) as pool:
            print(bank.append(pool.map(_save_game, game_jobs())), "sounds added to the bank")
        sys.exit()
    os.makedirs(sys.argv[1], exist_ok=True)
    with Pool(4) as pool:
        for line in pool.imap(_save, [(sys.argv[1], k, b) for b in sys.argv[2:] or BOSSES for k in KINDS]):
            print(line)
