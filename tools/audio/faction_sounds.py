#!/usr/bin/env python3
"""Sounds of the faction enemies (miners, carnival, clockmakers, eclipse, signal),
made with the synths of generate_audio.py. Each faction shares one material:
rock and steel, fairground pipes, brass ticks, glass and low voices, broken radio.
Writes game/assets/audio/sfx/enemy_{death,skill,shot}_<id>.wav and appends the
missing entries to game/data/audio/sound_bank.tres without renumbering it.
Run from the repository root:  python3 tools/audio/faction_sounds.py [id ...]
A new wav needs compress/mode=2 (QOA) in its .import, like the rest of the folder."""

import os
import re
import sys
import zlib

import numpy as np

import generate_audio as g

VOWEL_O = (450.0, 850.0, 2700.0)
VOWEL_A = (750.0, 1200.0, 2850.0)


def count(seconds: float) -> int:
    return int(seconds * g.SR)


def lay(*parts) -> np.ndarray:
    """Layers of (start seconds, gain, sound); each sound is peak-normalized first."""
    total = max(count(start) + x.size for start, _, x in parts)
    out = np.zeros(total)
    for start, gain, x in parts:
        first = count(start)
        out[first:first + x.size] += gain * x / max(1e-9, np.max(np.abs(x)))
    return out


def glide(a: float, b: float, dur: float, decay: float) -> np.ndarray:
    n = count(dur)
    return g.sine(g.exp_sweep(a, b, n)) * g.env_exp(n, decay)


def air(low: float, high: float, dur: float, decay: float) -> np.ndarray:
    n = count(dur)
    return g.bandpass(g.noise(n), low, high) * g.env_exp(n, decay)


def swell(x: np.ndarray, power: float = 2.0) -> np.ndarray:
    return x * np.linspace(0, 1, x.size) ** power


# ------------------------------------------------------------ materials

def ring(freq: float, dur: float, table, detune: float = 0.0) -> np.ndarray:
    """Struck body: (ratio, gain, decay seconds) partials."""
    n = count(dur)
    out = np.zeros(n)
    for ratio, gain, decay in table:
        out += g.sine(freq * ratio * (1 + g.rng.uniform(-detune, detune)), n) * g.env_exp(n, decay) * gain
    return out


def steel(freq: float, dur: float = 0.5, decay: float = 0.3) -> np.ndarray:
    table = [(r, a, decay * d) for r, a, d in ((1, 1, 1), (1.58, .8, .8), (2.24, .7, .6), (2.92, .5, .5), (4.16, .4, .4))]
    return ring(freq, dur, table, 0.02) + air(1500, 7000, dur, 0.03) * 0.6


def bell(freq: float, dur: float) -> np.ndarray:
    return ring(freq, dur, [(.5, .7, dur), (1, 1, dur * .8), (1.19, .6, dur * .6), (2, .7, dur * .4), (2.52, .3, dur * .25), (4.1, .2, dur * .1)])


def glass(freq: float, dur: float) -> np.ndarray:
    return ring(freq, dur, [(1, 1, dur * .8), (1.004, .6, dur * .8), (2.76, .35, dur * .35), (4.07, .15, dur * .2)])


def rubble(dur: float, rocks: int) -> np.ndarray:
    out = np.zeros(count(dur))
    for _ in range(rocks):
        out += g.at(air(250, 1600, .06, .03) * g.rng.uniform(.3, 1), g.rng.uniform(0, dur - .08), out.size)
    return out


def blast(dur: float) -> np.ndarray:
    return lay((0, 1, g.explosion(dur, 4200, 120, 62, .5)), (.12, .35, rubble(dur, 14)))


def pipes(notes, dur: float, sag: float = 1.0) -> np.ndarray:
    """Sour fairground organ; sag < 1 lets the air run out."""
    n = count(dur)
    out = np.zeros(n)
    for note in notes:
        for detune in (-.009, .008):
            f = g.midi_hz(note) * (1 + detune) * g.sweep(1, sag, n)
            out += g.sine(f) + .3 * g.sine(f * 2) + .2 * g.sine(f * 3)
    return out * g.env_adsr(n, .012, .05, .85, min(.12, dur * .4))


def ball(freq: float) -> np.ndarray:
    """Rubber ball against a wall."""
    return lay((0, 1, glide(freq, freq * 2.3, .12, .08)), (0, .25, air(400, 2500, .03, .02)))


def tick(freq: float = 2300.0) -> np.ndarray:
    return lay((0, 1, glide(freq, freq, .06, .02)), (0, .6, glide(freq * .37, freq * .37, .06, .04)), (0, .5, air(3000, 9000, .02, .01)))


def needle(freq: float = 2600.0) -> np.ndarray:
    return lay((0, 1, glide(freq, freq * .6, .16, .1)), (0, .3, air(5000, 11000, .1, .06)))


def spring(dur: float, first: float, last: float) -> np.ndarray:
    """Clicks that speed up (or slow down) like a wound spring."""
    out = np.zeros(count(dur))
    at = 0.0
    while at < dur - .06:
        u = at / dur
        out += g.at(tick(900 + 1300 * (u if last > first else 1 - u)) * (.5 + .5 * u), at, out.size)
        at += 1 / (first + (last - first) * u)
    return out


def voice(note: float, dur: float, vowel=VOWEL_O) -> np.ndarray:
    """Low courtly voice, smooth (no growl)."""
    n = count(dur)
    x = sum(g.saw(np.full(n, g.midi_hz(note + d))) for d in (-.09, 0, .08, 7.02))
    out = sum(g.bandpass(x, f * .8, f * 1.22) * a for f, a in zip(vowel, (1, .6, .15)))
    return out * g.env_adsr(n, min(.06, dur * .2), .1, .9, dur * .4)


def static(dur: float) -> np.ndarray:
    n = count(dur)
    gate = np.repeat(g.rng.uniform(0, 1, n // 600 + 1), 600)[:n] > .45
    return g.bandpass(g.noise(n), 900, 6000) * (.25 + .75 * gate)


def tone(freq: float, dur: float) -> np.ndarray:
    """Test tone cut with a knife."""
    n = count(dur)
    return g.square(freq, n, .5) * .5 * g.env_adsr(n, .002, .01, 1, .004) + g.sine(freq, n) * .5 * g.env_adsr(n, .002, .01, 1, .004)


def stuck(x: np.ndarray, piece: float, times: int) -> np.ndarray:
    """The first slice repeats, a little weaker each time."""
    cut = g.fade_out(x[:count(piece)].copy(), .004)
    return np.concatenate([cut * (1 - .5 * i / times) for i in range(times)])


# --------------------------------------------------------------- miners

def death_rock_hauler():
    return lay((0, .8, g.explosion(.35, 3500, 250, 110, .4)), (.02, .6, steel(330, .5)), (.12, .5, rubble(.5, 9)))


def skill_rock_hauler():  # the bed tips and a rock lands
    return lay((0, .35, steel(520, .15, .1)), (.12, 1, g.explosion(.3, 900, 150, 70, .2)), (.16, .5, rubble(.35, 6)))


def death_blaster():
    return lay((0, 1, blast(.8)), (.14, .5, g.explosion(.3, 5000, 400, 140, .3)), (.26, .4, g.explosion(.25, 6000, 500, 180, .3)))


def skill_blaster():  # throws the stick; the fuse burns
    fuse = g.highpass(g.noise(count(.55)), 4500) * (.6 + .4 * np.sign(np.sin(np.arange(count(.55)) / g.SR * 190)))
    return lay((0, .8, glide(240, 520, .16, .12)), (.1, .3, fuse * g.env_adsr(count(.55), .03, .05, .8, .15)), (.2, .4, tick(1500)), (.42, .4, tick(1500)))


def shot_blaster():  # the rock blows into splinters
    return lay((0, 1, blast(1.0)), (0, .4, air(1500, 8000, .12, .06)), (.05, .3, steel(700, .4, .15)))


def death_excavator():
    return lay((0, 1, g.explosion(.8, 2600, 90, 60, .7)), (.04, .7, steel(150, 1.0, .8)), (.25, .5, steel(196, .8, .6)), (.2, .5, rubble(1.0, 18)))


def skill_excavator():  # diesel strain pushing rock
    n = count(.95)
    engine = g.lowpass(g.saw(g.sweep(48, 82, n)) * (1 + .6 * g.square(g.sweep(14, 26, n))), 700) * g.env_adsr(n, .08, .1, .9, .25)
    return lay((0, 1, engine), (.1, .55, rubble(.8, 20)), (0, .3, steel(240, .3, .2)))


def death_mine_cart():
    hops = [(.08 + .11 * i, .6 - .12 * i, steel(420 - 40 * i, .25, .15)) for i in range(4)]
    return lay((0, 1, g.explosion(.35, 4000, 250, 120, .4)), *hops)


def skill_mine_cart():  # a rail bell warns for a second, then the wheels go
    n = count(.7)
    wheels = np.sum([g.at(steel(620 + 25 * i, .08, .04), .05 * i, n) for i in range(12)], axis=0)
    roll = g.bandpass(g.noise(n), 200, 1400) * g.env_adsr(n, .05, .1, .8, .4)
    return lay((0, .6, bell(880, .4)), (.33, .6, bell(880, .4)), (.66, .6, bell(880, .4)), (1.0, .7, roll), (1.0, .7, wheels))


# ------------------------------------------------------------- carnival

def death_balloon():
    return lay((0, 1, air(500, 9000, .12, .05)), (0, .6, glide(520, 160, .1, .07)), (.05, .3, g.chime([g.midi_hz(m) for m in (81, 80, 76)], .2, .05, g.sine, .15)))


def skill_balloon():  # golden prize: a crooked music-box jingle
    return g.chime([g.midi_hz(m) for m in (76, 81, 80, 85, 88)], .35, .06, g.sine, .3)


def death_juggler():
    return lay((0, .8, g.explosion(.25, 6000, 600, 200, .2)), (.03, .7, pipes((72, 75), .4, .55)), *[(.14 + .1 * i, .5 - .1 * i, ball(330 - 40 * i)) for i in range(3)])


def skill_juggler():
    return lay((0, .9, ball(300)), (.09, .4, pipes((81,), .1)), (.16, .5, ball(390)))


def death_big_top():
    return lay((0, 1, g.explosion(.7, 3200, 150, 80, .5)), (.05, .8, pipes((57, 60, 66), 1.3, .35)), (.3, .35, air(200, 1500, .7, .5)))


def skill_big_top():  # the show starts: oom-pah-pah
    return lay((0, .9, g.explosion(.15, 500, 120, 85, 0)), (0, .5, pipes((45,), .16)), (.18, .7, pipes((69, 72, 76), .12)), (.36, .7, pipes((69, 72, 75), .2)))


def death_stunt_cannon():
    return lay((0, 1, g.explosion(.6, 3000, 140, 75, .5)), (.05, .5, steel(260, .6, .4)), (.12, .5, pipes((64, 70), .6, .4)))


def skill_stunt_cannon():  # slide whistle up, boom
    n = count(.38)
    rise = g.sine(g.exp_sweep(420, 1500, n) * (1 + .02 * np.sin(np.arange(n) / g.SR * 40))) * g.env_adsr(n, .02, .05, .9, .03)
    return lay((0, .45, rise), (.4, 1, g.explosion(.45, 3500, 200, 72, .2)), (.4, .3, air(300, 2500, .4, .3)))


# ---------------------------------------------------------- clockmakers

def death_second_hand():
    return lay((0, .9, g.explosion(.2, 7000, 700, 210, .1)), (0, .6, glass(1480, .4)), (.05, .5, spring(.35, 30, 12)))


def skill_second_hand():  # one needle hangs in the air
    return lay((0, .8, tick()), (.02, .6, swell(needle(1900)[::-1], .5)))


def shot_second_hand():  # the hour: every needle leaves together
    return lay((0, 1, bell(587, 1.0)), *[(.02 + .02 * i, .4, needle(2700 - 110 * i)) for i in range(6)])


def death_pendulum():
    return lay((0, .9, g.explosion(.35, 3500, 250, 110, .2)), (0, .8, bell(330, .8)), (.1, .4, spring(.5, 28, 9)))


def skill_pendulum():  # heavy tick at the end of each swing
    whoosh = g.bandpass(g.noise(count(.3)), 200, 900) * np.sin(np.linspace(0, np.pi, count(.3))) ** 2
    return lay((0, .5, whoosh), (.24, 1, tick(1100)), (.24, .6, glide(150, 90, .16, .12)), (.25, .4, needle(2100)))


def death_great_dial():
    chimes = [(.1 + .16 * i, .7 - .12 * i, bell(g.midi_hz(62 - 3 * i), .9)) for i in range(4)]
    return lay((0, 1, g.explosion(.7, 2800, 120, 70, .4)), *chimes, (.15, .4, spring(.9, 32, 7)))


def skill_great_dial():  # three ticks count down and the hour strikes
    return lay((0, .5, tick()), (.25, .6, tick()), (.5, .7, tick()), (.75, 1, bell(g.midi_hz(50), 1.5)), (.75, .7, bell(g.midi_hz(62), 1.2)))


def death_hourglass():
    sand = swell(g.highpass(g.noise(count(.7)), 3500)[::-1], .3)[::-1] * g.env_exp(count(.7), .5)
    return lay((0, .9, glass(1760, .5)), (.01, .7, air(2500, 11000, .2, .1)), (.03, .7, glass(1244, .5)), (.08, .4, sand))


def skill_hourglass():  # its own breakage backwards, then a tick
    back = death_hourglass()[::-1]
    return lay((0, .8, back), (0, .5, swell(glide(260, 1040, back.size / g.SR, 9), 1.5)), (back.size / g.SR, .8, tick()))


# -------------------------------------------------------------- eclipse

def death_page_disc():
    return lay((0, .8, glass(988, .5)), (0, .7, glide(1300, 180, .4, .3)), (.02, .5, g.explosion(.25, 2500, 300, 120, 0)))


def skill_page_disc():  # the ring lights up
    return lay((0, .5, swell(glass(740, .35)[::-1], .5)), (.33, .9, glass(1480, .45)))


def death_herald():
    return lay((0, 1, g.explosion(.5, 2500, 150, 70, .1)), (0, .8, voice(57, .8, VOWEL_A)), (.05, .5, glide(1800, 150, .7, .5)), (0, .4, glass(1175, .7)))


def skill_herald():  # three seconds of warning: rising voices, one stroke per second
    n = count(3.0)
    rise = g.sine(g.exp_sweep(147, 587, n)) * np.linspace(.05, 1, n) ** 2 * g.env_adsr(n, .01, .01, 1, .02)
    strokes = [(float(i), .5 + .2 * i, glass(587 * 2 ** (i / 4), .8)) for i in range(3)]
    return lay((0, .5, rise), (0, .5, swell(voice(50, 2.95), 1.0)), *strokes)


def shot_herald():  # the flash
    return lay((0, 1, air(1500, 12000, .9, .5)), (0, .9, g.explosion(.5, 6000, 300, 60, 0)), (0, .7, glass(1760, 1.0)), (.02, .6, voice(62, .9, VOWEL_A)))


def death_umbra():
    return lay((0, 1, g.explosion(.9, 1600, 70, 48, .1)), (0, .8, voice(38, 1.4)), (.1, .6, glide(420, 45, 1.0, .8)), (.7, .35, glass(784, .7)))


def skill_umbra():  # light is drained: everything sinks
    n = count(1.2)
    drain = g.lowpass_sweep(g.noise(n), g.exp_sweep(4500, 90, n)) * g.env_adsr(n, .15, .1, .9, .4)
    return lay((0, .6, drain), (0, 1, glide(150, 36, 1.2, 1.2)), (.2, .5, voice(38, 1.0)))


def death_duelist():
    return lay((0, .9, steel(1175, .5, .3)), (.02, .8, g.explosion(.4, 4500, 300, 100, .1)), (.06, .6, glide(1600, 200, .5, .35)), (.3, .4, steel(784, .4, .2)))


def skill_duelist():  # a drawn blade sings for 0.8 s, then the cut
    n = count(.8)
    sing = (g.sine(1568, n) + .6 * g.sine(1575, n) + .3 * g.sine(4210, n)) * np.linspace(.1, 1, n) ** 1.5 * g.env_adsr(n, .01, .01, 1, .02)
    return lay((0, .3, steel(1568, .3, .12)), (0, .4, sing), (.8, 1, air(1200, 9000, .28, .15)), (.8, .7, glide(1900, 220, .25, .15)), (.83, .5, steel(1175, .4, .2)))


# --------------------------------------------------------------- signal

def death_echo():
    return stuck(g.bitcrush(lay((0, 1, g.explosion(.3, 6000, 500, 170, .2)), (0, .5, static(.3))), 5, 4), .075, 5)


def skill_echo():  # the death comes back in reverse
    x = death_echo()[::-1]
    return lay((0, .9, swell(x, .8)), (x.size / g.SR, .8, tone(740, .06)), (x.size / g.SR + .09, .8, tone(1109, .1)))


def death_glitcher():
    x = g.bitcrush(lay((0, 1, g.explosion(.35, 5000, 400, 150, .2)), (0, .6, glide(1800, 200, .35, .3))), 4, 6)
    return lay((0, 1, stuck(x, .05, 4)), (.24, .7, x), (.24, .4, static(.3)))


def skill_glitcher():  # half a second of outline, then the jump
    marks = [(i * .1, .35 + .08 * i, tone(988 if i % 2 else 740, .035)) for i in range(5)]
    return lay(*marks, (.5, 1, g.bitcrush(glide(260, 1300, .12, .1), 5, 4)), (.5, .5, static(.1)))


def death_repeater():
    n = count(.9)
    fall = g.square(g.exp_sweep(988, 55, n), duty=.4) * g.env_adsr(n, .005, .05, .8, .3)
    return lay((0, 1, g.explosion(.6, 3500, 150, 80, .4)), (.05, .5, g.bitcrush(g.lowpass(fall, 3500), 5, 3)), (.1, .5, steel(220, .8, .5)), (.75, .5, static(.3)), (1.05, .4, tone(988, .12)))


def skill_repeater():  # the station calls a ship back
    call = [(i * .13, .7, tone(f, .08)) for i, f in enumerate((740, 740, 1109))]
    return lay((0, .3, static(.75)), *call, (.42, .7, swell(g.bitcrush(voice(47, .4, VOWEL_A), 6, 3)[::-1], .5)))


def death_mirror_feed():
    x = g.bitcrush(lay((0, 1, glass(1319, .3)), (0, .9, g.explosion(.3, 5500, 400, 160, .2))), 5, 3)
    return np.concatenate([swell(x[::-1], .7), x])


def skill_mirror_feed():  # a shot and its reflection
    n = count(.12)
    shot = g.bitcrush(g.square(g.exp_sweep(1500, 500, n), duty=.3) * g.env_exp(n, .09), 5, 3)
    return lay((0, .8, shot), (.13, .7, shot[::-1]))


# ---------------------------------------------------------------- output

# id: (death volume, skill volume, shot volume); None = no such sound.
ENEMIES = {
    "rock_hauler": (-12, -14, None), "blaster": (-9, -13, -9), "excavator": (-8, -13, None), "mine_cart": (-11, -12, None),
    "balloon": (-13, -13, None), "juggler": (-12, -15, None), "big_top": (-8, -14, None), "stunt_cannon": (-10, -12, None),
    "second_hand": (-13, -16, -11), "pendulum": (-11, -15, None), "great_dial": (-8, -10, None), "hourglass": (-12, -11, None),
    "page_disc": (-13, -15, None), "herald": (-10, -10, -9), "umbra": (-8, -11, None), "duelist": (-11, -12, None),
    "echo": (-13, -13, None), "glitcher": (-13, -15, None), "repeater": (-9, -12, None), "mirror_feed": (-12, -15, None),
}
KINDS = ("death", "skill", "shot")


def render(kind: str, enemy: str) -> np.ndarray:
    """Seeded per sound: adding or removing one never changes the others."""
    g.rng = np.random.default_rng(zlib.crc32(f"{kind}_{enemy}".encode()))
    x = g.highpass(globals()[f"{kind}_{enemy}"](), 35)
    x = g.fade_out(x, .02)
    # Same perceived level for thin beeps and full explosions: cap the RMS too.
    return x * min(.85 / np.max(np.abs(x)), .2 / np.sqrt(np.mean(x ** 2)))


def add_to_bank(names) -> int:
    """Appends (sound, enemy, kind, volume) entries that the bank lacks."""
    text = open(g.BANK_PATH, encoding="utf-8").read()
    ext, sub, refs = [], [], []
    for sound, enemy, kind, volume in names:
        if f'id = &"{sound}"' in text:
            continue
        key = f"{kind}_{enemy}"
        jitter, voices, interval = (.06, 3, .04) if kind == "death" else (.04, 2, .1)
        ext.append(f'[ext_resource type="AudioStreamWAV" path="res://assets/audio/sfx/{sound}.wav" id="s_{key}"]\n')
        sub.append(f'[sub_resource type="Resource" id="d_{key}"]\nscript = ExtResource("data_script")\nid = &"{sound}"\n'
                   f'streams = Array[AudioStream]([ExtResource("s_{key}")])\nbus = &"SFX"\nvolume_db = {float(volume)}\n'
                   f'pitch_jitter = {jitter}\nmax_voices = {voices}\nmin_interval = {interval}\npositional = true\n\n')
        refs.append(f', SubResource("d_{key}")')
    if not refs:
        return 0
    last = text.rindex("[ext_resource")
    cut = text.index("\n", last) + 1
    text = text[:cut] + "".join(ext) + text[cut:]
    text = text.replace("\n[resource]\n", "\n" + "".join(sub) + "[resource]\n")
    end = text.rindex("])")
    text = text[:end] + "".join(refs) + text[end:]
    text = re.sub(r"load_steps=(\d+)", lambda m: "load_steps=%d" % (int(m[1]) + 2 * len(refs)), text, count=1)
    with open(g.BANK_PATH, "w", encoding="utf-8") as out:
        out.write(text)
    return len(refs)


def main() -> None:
    names = []
    for enemy in sys.argv[1:] or ENEMIES:
        for kind, volume in zip(KINDS, ENEMIES[enemy]):
            if volume is not None:
                sound = f"enemy_{kind}_{enemy}"
                g.write_wav(os.path.join(g.SFX_DIR, sound + ".wav"), render(kind, enemy))
                names.append((sound, enemy, kind, volume))
    print(f"{len(names)} sounds, {add_to_bank(names)} new bank entries")


if __name__ == "__main__":
    main()
