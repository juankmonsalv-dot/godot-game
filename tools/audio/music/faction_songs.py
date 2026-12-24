"""Full looping songs of the five factions. Rules (Juan): few instruments at once and one tempo per song."""
import numpy as np

import base_synth as c
import instruments as k
from base_synth import count
from faction_voices import (blast, calliope, chant, clean, drill_on_stone, echo_line, flash, honk, jackhammer, pick, quarry_horn, ratchet,
                            snare_tight, stutter, tick)
from instruments import Song

TAIL = 3.5  # seconds of ringing folded back onto the start


class Loop(Song):
    """A song whose tail rings over its own beginning, so it repeats without a seam."""

    def __init__(self, bpm, beats_per_bar, bars):
        super().__init__(bpm, beats_per_bar, bars, TAIL)
        self.length = count(bars * beats_per_bar * self.beat)

    def mute(self, stem, bar, beat, beats):
        """Hard silence in one stem (a drop needs the floor to disappear)."""
        x = self.mx.stems[stem]
        a, b = count(self.time(bar, beat)), count(self.time(bar, beat + beats))
        gate = np.ones(x.shape[1])
        gate[a:b] = 0
        x *= np.convolve(gate, np.ones(300) / 300, "same")

    def render(self, levels, **room):
        out = super().render(levels, **room)
        extra = out.shape[1] - self.length
        out[:, :extra] += out[:, self.length:]
        return out[:, :self.length]


def bars(*spans):
    return [b for a, z in spans for b in range(a, z)]


# --------------------------------------------------------------- miners

SHIFT_CALL = [(None, 1), (57, 1), (60, 1), (57, 1), (55, 2), (57, 2), (None, 1), (55, 1), (57, 1), (55, 1), (52, 3), (None, 1)]
SHIFT_ANSWER = [(None, 1), (60, 1), (62, 1), (60, 1), (57, 2), (60, 2), (None, 1), (57, 1), (55, 1), (52, 1), (57, 3), (None, 1)]


def miners_shift():
    # The night shift: call, answer, the drill bites the rock alone, and everyone back to work.
    s = Loop(80, 4, 16)
    s.drum("boots", k.dum, "X...x...X...x...", bars((0, 8), (12, 16)), duck=True)
    s.drum("boots", k.dum, "X.......X.......", bars((8, 12)), duck=True)
    s.drum("pick", pick, "....X.......X...", bars((0, 8), (12, 16)), pan=.35)
    for b in range(16):
        r = (33, 33, 31, 28)[b % 4]
        if b // 4 != 2:
            s.notes("bass", lambda m, d: k.bass(m, d * .9, 700), [(r, 1.5), (r, .5), (r + 3, 1), (r, 1)], b)
        else:
            s.notes("bass", lambda m, d: k.bass(m, d * .95, 400), [(r, 4)], b)
    chant(s, SHIFT_CALL, bar=0, vowels="ouo")
    chant(s, SHIFT_ANSWER, bar=4, vowels="oau")
    chant(s, SHIFT_CALL, bar=12, fifth=True, vowels="oao")
    for b, beat, beats, pan in ((3, 2, 2, -.4), (7, 2, 2, .4), (8, 0, 3, -.3), (9, 0, 3, .3), (10, 0, 3, -.3), (11, 0, 4, 0), (15, 2, 2, .4)):
        s.put("drill", drill_on_stone(s.dur(beats), 78 if b != 11 else 92), b, beat, pan)
    return s.render(dict(boots=(-10, .08), pick=(-16, .35), bass=(-12, .02), monks=(-12.5, .35), drill=(-15.5, .25)), time=2.2, tone=4500, duck=.4, duck_len=.16)


def miners_blast():
    # Three blasts: each round drills harder, the horn warns, everything stops and it blows.
    s = Loop(116, 4, 24)
    groove = [b for b in range(24) if b % 8 not in (6, 7)]
    s.drum("kick", k.kick_hard, "X.....x.X.......", groove, duck=True)
    s.drum("clap", pick, "....X.......X...", [b for b in groove if b % 8], pan=.2)
    for b in groove:
        r = (33, 33, 36, 33, 33, 32)[b % 8]
        for at, d in ((.5, .5), (1.5, .5), (2.5, .25), (3, .5)):
            s.put("bass", k.reese(r, s.dur(d), 2.0), b, at)
        if b < 8 and b % 2:
            s.put("hammer", jackhammer(s.dur(1.5), 116 / 60 * 8), b, 2.5, -.35)
        elif 8 <= b < 16 and b % 2:
            s.put("drill", drill_on_stone(s.dur(2.5), 82, .15), b, 1.5, .35)
        elif b >= 16:
            s.put("drill", drill_on_stone(s.dur(1.5), 82 + 6 * (b % 3), .1), b, 2.5, .4 * (-1) ** b)
    for start in (0, 8, 16):
        for b in (2, 4):
            s.put("horn", quarry_horn(57 if b == 2 else 58, s.dur(3)), start + b, 0, .2)
        s.put("drill", drill_on_stone(s.dur(3), 96, .5), start + 6, 0)  # the last bite, nothing else sounds
        s.put("blast", blast(), start + 7, 0)
    return s.render(dict(kick=(-9, .03), clap=(-17, .3), bass=(-12, .02), hammer=(-17, .15), drill=(-14.5, .18), horn=(-16, .5), blast=(-9, .5)),
                    time=2.4, tone=4600, duck=.6, duck_len=.16)


# -------------------------------------------------------------- carnival

CHORDS = {"am": (45, 40, [57, 60, 64]), "e": (40, 47, [56, 59, 62]), "dm": (38, 45, [57, 62, 65]), "bb": (46, 41, [58, 62, 65]), "f": (41, 48, [57, 60, 65])}
WALTZ_A = [(76, 2), (75, 1), (76, 2), (72, 1), (71, 1), (74, 1), (68, 1), (69, 3), (77, 2), (76, 1), (72, 2), (69, 1), (70, 1), (74, 1), (77, 1), (76, 2), (68, 1), (69, 3), (69, 3)]
WALTZ_B = [(81, 1), (80, 1), (81, 1), (77, 2), (74, 1), (76, 1), (75, 1), (76, 1), (72, 3), (74, 1), (73, 1), (74, 1), (70, 2), (74, 1), (72, 1), (71, 1), (68, 1), (69, 3), (71, 1), (72, 1), (74, 1), (76, 3)]


def carnival_midnight():
    # The waltz of the dead fair; every round the horn drags everything down.
    s = Loop(152, 3, 36)
    chords_a = ("am", "am", "e", "am", "dm", "am", "bb", "e", "am", "am")
    chords_b = ("dm", "bb", "e", "am", "dm", "bb", "e", "am", "e", "e")
    for start, chords, tune in ((0, chords_a, WALTZ_A), (12, chords_b, WALTZ_B), (24, chords_a, WALTZ_A)):
        for b, name in enumerate(chords):
            lo, alt, ch = CHORDS[name]
            s.put("bass", k.bass(lo if b % 2 == 0 else alt, s.dur(.9), 600), start + b)
            for beat in (1, 2):
                s.put("chords", calliope(ch, s.dur(.45)), start + b, beat, -.3)
        s.notes("tune", lambda m, d: calliope([m], d * .92, .22), tune, start, pan=.2)
        s.drum("drum", k.dum, "X.....", range(start, start + 10), step=.5)
        # Two bars with the floor gone: honk, and it sinks.
        s.put("honk", honk(69 if start != 12 else 71, s.dur(5.6), 24), start + 10, 0)
        s.put("boom", k.boom(), start + 10, 1.2)
    for b in (26, 29):  # last round: small honks answer the tune
        s.put("honk", .55 * honk(64, s.dur(1.8), 9, .12), b, 1, .4)
    return s.render(dict(bass=(-13, .05), chords=(-19, .25), tune=(-13, .35), drum=(-15, .15), honk=(-10, .2), boom=(-12, .2)), time=2.0, tone=4200)


ORGAN_RIFF = [(69, .5), (None, .25), (69, .25), (72, .5), (71, .5), (70, .5), (71, .25), (70, .25), (69, .5), (64, .5)]


def carnival_electric():
    # The fair as a dark club, with two real drops led by the horn.
    s = Loop(120, 4, 24)
    club, drop = bars((0, 7), (12, 15)), bars((8, 12), (16, 23))
    s.drum("kick", k.kick_hard, "X...X...X...X...", club, duck=True)
    s.drum("hat", k.hat_open, "..x...x...x...x.", bars((2, 7), (12, 15)), pan=.2)
    s.drum("kick", k.kick_hard, "X.........X.....", drop, duck=True)
    s.drum("snare", k.snare_big, "........X.......", drop)
    for b in club:
        up = 5 if b == 4 else 0
        for i in range(16):
            if i % 4 in (2, 3):
                s.put("bass", k.reese(33 + up, s.dur(.24), 2.0), b, i * .25)
        if b >= 1:
            s.notes("organ", lambda m, d: calliope([m + up], d * .85, .2), ORGAN_RIFF, b, pan=-.15)
    for b in (7, 15):  # the floor goes: the organ asks alone, the horn answers falling
        s.notes("organ", lambda m, d: calliope([m], d * .85, .25), ORGAN_RIFF[:5], b)
        s.put("honk", honk(69, s.dur(2), 26, .12), b, 2)
    line = [(45, 1.5, 2), (45, .5, 0), (48, 1, 4), (44, 1, 3)], [(45, 1.5, 2), (40, .5, 0), (41, 1, 4), (44, 1, 6)]
    for n, b in enumerate(drop):
        at = 0
        for m, d, wob in line[n % 2]:
            s.put("honk", honk(m + 12, s.dur(d) * .95, 7 if wob else 3, s.dur(d) * .35, wob * 2 if wob else 0), b, at)
            at += d
        if b >= 16 and n % 2:
            s.notes("organ", lambda m, d: calliope([m + 12], d * .8, .2), ORGAN_RIFF[5:], b, 2, pan=-.2)
    s.put("honk", honk(74, s.dur(3.6), 29, .3), 23, 0)
    return s.render(dict(kick=(-9, .02), snare=(-14, .25), hat=(-28, .1), bass=(-12, .02), organ=(-14, .3), honk=(-10.5, .12)), time=1.8, tone=4800, duck=.7, duck_len=.18)


# ----------------------------------------------------------- clockmakers

# Twelve beats counted like a clock face: 12 1 2 3 4 5 6 7 8 9 10 11, with the
# uneven accents of the flamenco compas on 12, 3, 6, 8 and 10.
ACCENTS = (0, 3, 6, 8, 10)


def clock_compas():
    # One clock face per bar; the uneven accents never let it settle into four.
    s = Loop(184, 12, 12)
    for b in range(12):
        full = b not in (5, 11)
        for i in range(12):
            if i in ACCENTS:
                s.put("tock", tick(False) + .6 * np.pad(k.clank(74, .08), (0, 9000))[:tick(False).size], b, i, 0)
            elif full:
                s.put("tick", tick(True), b, i, .4 * (-1) ** i)
        root = (50, 50, 51, 50, 48, 50, 55, 53, 51, 50, 51, 50)[b]
        top = {50: (62, 66, 69), 51: (63, 67, 70), 48: (60, 64, 67), 55: (62, 67, 70), 53: (60, 65, 69)}[root]
        if full:
            for i, at in enumerate(ACCENTS):
                for w in (-.4, .4):
                    s.put("strings", k.spiccato(top[(0, 1, 2, 1, 0)[i]] + (12 if b >= 6 else 0), .22), b, at, w)
                    s.put("strings", k.spiccato(root, .22), b, at, w, .8)
            if b >= 2:  # quick figure that fills the gaps between accents
                for at in (1, 1.5, 2, 4, 4.5, 5, 7, 9, 11, 11.5) if b % 2 else (1, 2, 4, 5, 7, 9, 11):
                    s.put("pizz", c.pluck(top[int(at * 2) % 3] + 12, .35), b, at, .3 * np.sin(at))
        s.put("bass", clean([root - 12], s.dur(2.8), .005, .15, 700), b, 0)
        if full:
            s.put("bass", clean([root - 12], s.dur(1.8), .005, .1, 700), b, 6)
            s.put("bass", clean([root - 5], s.dur(1.6), .005, .1, 700), b, 10)
    for b in (5, 11):  # the hour is being wound: only accents, growing, under the spring
        for i, at in enumerate(ACCENTS):
            s.put("strings", k.spiccato(50, .22), b, at, 0, .35 + .15 * i)
        s.put("wind", ratchet(s.dur(11), 6, 22), b, 0, .3)
    for b in (0, 6):
        s.put("bell", k.church_bell(50, 3.6), b, 0)
    return s.render(dict(tick=(-21, .1), tock=(-13.5, .15), strings=(-13, .25), pizz=(-18, .3), bass=(-14, .03), wind=(-17, .25), bell=(-15, .5)), time=2.6, tone=5200)


def clock_hours():
    # Twelve bars of 12/8: at one o'clock the bell strikes once, at twelve it strikes twelve times.
    s = Loop(186, 12, 12)
    scale = (62, 63, 66, 67, 69, 70, 73, 74, 75, 78, 79, 81)
    roots = (38, 38, 39, 38, 43, 43, 39, 38, 36, 39, 33, 38)
    for hour in range(1, 13):
        b = hour - 1
        for i in range(12):
            s.put("tick", tick(i % 3 != 0), b, i, .35 * (-1) ** i, 1 if i % 3 == 0 else .55)
        for i in range(0, 12, 3):
            s.put("pulse", k.bass(roots[b], s.dur(2.2), 350 + 60 * hour), b, i)
        for i in range(hour):
            s.put("hours", k.glass(scale[(i * 5 + b) % 12] - 12, 1.3) + .5 * k.musicbox(scale[(i * 5 + b) % 12], 1.6)[:count(1.3)], b, 12 - hour + i, .5 * np.sin(i * 1.9))
        if hour >= 4:
            s.wide("strings", lambda: k.strings([roots[b] + 12, roots[b] + (19 if roots[b] != 39 else 18)], s.dur(12.5), .8), b)
    s.put("bell", k.church_bell(38, 3.8), 0, 0)
    return s.render(dict(tick=(-19, .12), pulse=(-13, .04), hours=(-13, .5), strings=(-18, .4), bell=(-11, .5)), time=3.0, tone=4800)


# --------------------------------------------------------------- eclipse

def eclipse_corona():
    # Voices under one tense string, total silence, the flash; then the crown burns and darkens again.
    s = Loop(56, 4, 12)
    for start, phrase in ((0, [(50, 3), (51, 2), (48, 1.5), (50, 1.5)]), (6, [(50, 2), (53, 2), (51, 2), (50, 2)])):
        chant(s, phrase, fifth=True, bar=start, vowels="oaou")
        s.wide("string", lambda: k.strings([74], s.dur(4.2), 1.6), start)
        s.wide("string", lambda: k.strings([74, 75], s.dur(3.9), .5), start + 1)
        for b in (0, 1):
            s.put("sub", k.boom(), start + b)
        # A beat of nothing, and the light.
        s.put("flash", flash(), start + 2, 2 - 1.3 / s.beat)
        for b, ch in ((2, [38, 50, 57, 62]), (3, [34, 50, 58, 62]), (4, [36, 48, 55, 63] if start == 0 else [31, 50, 55, 62])):
            beat = 2 if b == 2 else 0
            s.wide("after", lambda: k.choir(ch, s.dur(2.2 if b == 2 else 4.2), "a", .03 if b == 2 else .3), start + b, beat)
            s.put("sub", k.boom(), start + b, beat)
        s.arp("crown", lambda m: k.glass(m, 1.8), (86, 81, 77, 81), start + 3, 1, 8, .7)
        chant(s, [(50, 3), (None, 1)], fifth=True, bar=start + 5, vowels="u")
    return s.render(dict(monks=(-12, .5), string=(-21, .5), sub=(-13, .2), flash=(-17, .4), after=(-12, .6), crown=(-22, .7)), time=4.0, tone=4200)


def eclipse_procession():
    # The court advances, stops to be looked at, and advances again larger.
    s = Loop(72, 4, 16)
    march = bars((0, 8), (10, 16))
    s.drum("step", k.boom, "X...............", range(16), duck=True)
    s.drum("step", k.taiko, "........x.....o.", march, gain=.7)
    roots = (38, 34, 31, 33, 38, 34, 36, 33, 38, 38, 38, 34, 31, 33, 39, 38)
    crowns = {38: (74, 77, 81, 77), 34: (74, 77, 82, 77), 31: (74, 79, 82, 79), 33: (73, 76, 81, 76), 36: (72, 76, 79, 76), 39: (75, 79, 82, 79)}
    for b, r in enumerate(roots):
        if b in march:
            for i in range(1, 8):
                s.put("pulse", k.bass(r, s.dur(.42), 350 + 60 * (b % 8)), b, i * .5)
        if b not in (0, 1):
            s.arp("crown", lambda m: k.glass(m, 1.4), crowns[r], b, 1, 4, .7)
    theme = [(62, 3), (61, 1), (62, 2), (65, 2), (62, 2), (58, 2), (57, 4)]
    chant(s, theme, bar=0, vowels="oaoa")
    chant(s, [(65, 3), (64, 1), (62, 2), (65, 2), (67, 2), (64, 2), (61, 4)], bar=4, vowels="aoao")
    s.wide("choir", lambda: k.choir([50, 57, 62], s.dur(8.3), "u", 1.6), 8)
    chant(s, [(None, 2), (62, 2), (61, 2), (62, 2)], bar=8, vowels="uo")
    chant(s, theme + [], bar=10, fifth=True, vowels="aoaa")
    chant(s, [(63, 3), (62, 1), (62, 3.5)], bar=14, fifth=True, vowels="ao")
    return s.render(dict(step=(-10, .25), pulse=(-13, .05), crown=(-20, .7), monks=(-12, .5), choir=(-16, .6)), time=3.6, tone=4200, duck=.5, duck_len=.25, ducked=("pulse",))


# ---------------------------------------------------------------- signal

ECHO_RIFF = [47, None, 47, 59, None, 47, 54, None, 48, None, 47, 59, 47, None, 53, 54]


def signal_echo():
    # The riff dies three times and returns each time with more pieces missing.
    s = Loop(126, 4, 24)
    for b in range(24):
        life, age = divmod(b, 8)
        gone = [] if age < 2 or age == 7 else list(c.rng.permutation(16)[:min(12, (age - 1) * 2 + life)])
        if age != 6:
            for i, m in enumerate(ECHO_RIFF):
                if m and i not in gone:
                    s.put("riff", k.crush(k.acid(m - 12, s.dur(.23), .3 + .05 * age + .1 * life), 7, 3), b, i * .25)
            s.drum("kick", k.kick_hard, "X..X..X.X...X...", [b], duck=True)
            s.drum("snare", snare_tight, "....X.......X..o", [b], pan=.1)
        s.put("tone", k.bleep(83 if age != 7 else 90, s.dur(.24), .5), b, 3.5, .4)
        if age == 6:  # dead: only the station's three calls
            for i in range(3):
                s.put("tone", k.bleep(83, s.dur(.3), .5), b, i, .4)
            s.put("ghost", k.choir([59, 66], s.dur(3.8), "u", .2)[::-1], b, 0)
    x = s.mx.stems["riff"]
    for start in (0, 8, 16):
        for bar, beat, times in ((3, 3, 4), (5, 2, 8), (7, 3, 8)):
            stutter(x, s.time(start + bar, beat), s.dur(1 / times if times > 4 else .25), times)
    s.wide("ghost", lambda: k.choir([59, 66], s.dur(15), "u", 2.5)[::-1], 10)
    return s.render(dict(riff=(-12, .12), kick=(-9, .02), snare=(-17, .15), tone=(-24, .3), ghost=(-18, .6)), time=2.0, tone=4600, duck=.6, duck_len=.15, ducked=("riff",))


def signal_feedback():
    # Same transmission, slower: a short phrase and its own echoes, each more ruined than the last.
    s = Loop(100, 4, 20)
    phrase = [(35, .5), (None, .25), (47, .25), (42, .5), (None, .5), (41, .25), (42, .25), (38, .5)]
    for b in range(20):
        block = b // 4
        if block != 3:
            s.drum("kick", k.kick_hard, "X.....x...X.....", [b], duck=True)
            s.drum("snare", k.snare_big, "........X.......", [b])
        if b % 2 == 0 or block == 4:
            up = (0, 0, 1, 0, 0)[block]
            s.notes("riff", lambda m, d: k.acid(m + up, d, .55 + .1 * (block % 3)), phrase, b)
        s.put("sub", clean([(35, 35, 36, 35, 35)[block] - 12 + 12], s.dur(3.8), .01, .2, 260), b)
        if b % 4 == 3:
            for i, m in enumerate((83, 83, 90)):
                s.put("tone", k.bleep(m, s.dur(.16), .5), b, 3 + i * .25, .4)
    s.mx.stems["riff"] = echo_line(s.mx.stems["riff"], s.dur(1.5), 3)
    for b in (8, 12, 14):
        s.wide("ghost", lambda: k.crush(k.choir([59, 66, 71], s.dur(6), "o", .3)[::-1], 7, 3), b)
    x = s.mx.stems["riff"]
    for b in (7, 11, 15, 19):
        stutter(x, s.time(b, 2), s.dur(.125), 16, .03)
    return s.render(dict(kick=(-9, .02), snare=(-14, .2), riff=(-12, .15), sub=(-15, .01), tone=(-24, .3), ghost=(-18, .5)), time=2.2, tone=4600, duck=.6, duck_len=.18, ducked=("riff", "sub"))


# bank id -> versions; the game picks one each time the floor starts.
SONGS = {
    "music_theme_miners": (miners_shift, miners_blast),
    "music_theme_carnival": (carnival_midnight, carnival_electric),
    "music_theme_clockmakers": (clock_compas, clock_hours),
    "music_theme_eclipse": (eclipse_corona, eclipse_procession),
    "music_theme_signal": (signal_echo, signal_feedback),
}
