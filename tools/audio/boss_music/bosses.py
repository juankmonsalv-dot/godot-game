"""Three one-minute phases for each boss. Songs are written on 40 bars: groove 0-8, hook 8-16, break 16-24, drop 24-40."""
from rave import *
import rave
from songs import tops, kicks, congas, build, hits, rumble, send, line, phrase, orbital_acid, orbital_hoover, circus_punchis, circus_groove, eclipse_mass, eclipse_corona_rave, CIRCUS, CHANT
R = range
mid = lambda n: NOTE[n[:-1]] + 12 * (int(n[-1]) + 1)
def low(c, base=28):  # root of a chord name in the bass octave (E1..D#2)
    r = NOTE[c.rstrip("m7o+")]; return base + (r - base) % 12
def tri(c, base=55):  # close voicing around G3..F#4
    r = NOTE[c.rstrip("m7o+")]; t = 3 if c.endswith(("m", "o")) else 4; f = 6 if c.endswith("o") else 7
    return sorted(base + (r + i - base) % 12 for i in (0, t, f))
def trans(ph, k): return [(mid(n) + k if isinstance(n, str) else n + k, a, l) for n, a, l in ph]
def trip(bars):  # 12 notes per bar
    return [(n, i * 16 + a * 4 / 3, l * 4 / 3) for i, b in enumerate(bars) for n, a, l in line(b)]
def gate(ph, g=2):  # hammer long notes
    return [(n, a + k, min(g, l - k)) for n, a, l in ph for k in range(0, int(l), g)]

LEADS = dict(
    hoover=(hoover, .94, 1), reese=(reese, .95, 0), accordion=(accordion, .85, 0), glass=(glass, .9, 0), pluck=(pluck, .8, 0), brass=(brass, .92, 0),
    squelch=(squelch, .85, 1), bleep=(bleep, .8, 0), pipe=(pipe, .85, 0), honk=(honk, .85, 0),
    titan=(titan, .97, 0),
    saw=(lambda n, d: supersaw(n, d, 2400, 6500, .14, .6, .012), .88, 0),
    choir=(lambda n, d: choir(n, d, "o"), 1, 0), choira=(lambda n, d: choir(n, d, "a"), 1, 0))
def play(s, bus, inst, ph, bar, g=1., k=0, pan=0., span=None):
    f, hold, glide = LEADS[inst]; pv = None
    for n, a, l in ph:
        if span is not None and a >= span: continue
        m = (mid(n) if isinstance(n, str) else n) + k; d = max(l * s.st * hold, .05)
        s.add(bus, f(m, d, pv) if glide else f(m, d), bar * 16 + a, g, pan); pv = m

GROOVE = dict(four=((0, 4, 8, 12), (4, 12)), half=((0, 6, 10), (8,)), broken=((0, 3, 6, 10), (4, 12)), breaks=((0, 2, 8, 10, 11), (4, 12)), gallop=((0, 4, 8, 12, 14, 15), (4, 12)))
def drums(s, bars, style, drive, hard, rd=0., oh=1., sh=1., trip12=False):
    ks, cs = GROOVE[style]; bars = list(bars)
    for b in bars:
        fill = b % 8 == 7 or (hard and b % 4 == 3)
        for st in ks:
            if fill and st == 12 and style == "four": continue
            s.kick(b * 16 + st, 1, drive=drive, dur=.25 if hard else .3)
        if fill:
            for st, g in ((12, .9), (13.333, .7), (14.667, .85)) if trip12 else ((12, .9), (14, .7), (15, .85)): s.kick(b * 16 + st, g, drive=drive, dur=.2)
        for st in cs: s.add("clap", clap(), b * 16 + st, 1, 0, -.004)
        if style == "breaks":
            for st, g in ((4, 1), (7, .35), (9, .4), (12, 1), (15, .5)): s.add("clap", snare(), b * 16 + st, g)
        if trip12:
            for i in R(12):
                q = b * 16 + i * 4 / 3; m = i % 3
                s.add("hats", hat(.03) if m < 2 else ohat(.09), q, (.35, .0, 1.)[m] or .2, .2 if m else -.2)
                if rd and m != 1: s.add("hats", ride(), q, rd * .5)
    if not trip12: tops(s, bars, oh=oh, cl=0, rd=rd, sh=sh)

def bassline(s, style, bars, ch, drive=1.):
    for b in bars:
        c = ch[b % len(ch)]; m = low(c); q = b * 16; nx = low(ch[(b + 1) % len(ch)])
        B = lambda st, n, l, g=1., **k: s.add("bass", bass(n, l * s.st, **k), q + st, g)
        if style == "off":
            for st in (2, 6, 10, 14): B(st, m + 12, 1.6, 1, cut=330, env=1500 * drive); B(st + 1, m, .8, .6, cut=300, env=900)
        elif style == "roll":
            for i in R(16):
                if i % 4: B(i, m + (12 if i in (3, 11) else 0) + (7 if i == 14 and b % 2 else 0), .8, (0, .85, 1, .9)[i % 4], cut=300, env=2000 * drive, k=1.3, dec=.055)
        elif style == "groove":
            for st, o, l in ((2, 0, 1), (3, 12, .7), (6, 0, 1), (7, 3, .7), (10, 0, 1.6), (13, 12, .7), (14, 10, 1), (15, 7, .7)): B(st, m + o, l, 1, cut=360, env=2400 * drive, k=1.8, dec=.07)
        elif style == "gallop":
            for i in R(4):
                for j, g in ((1, .8), (2, 1), (3, .9)): B(i * 4 + j, m if (i, j) != (3, 3) else nx, .72, g, cut=260, env=2600 * drive, k=1.9, dec=.04)
        elif style == "ebm":
            for i in R(16): B(i, m + (12 if i % 4 == 2 or i in (7, 15) else 0), .7, 1 if i % 4 else .6, cut=380, env=1900 * drive, k=1.5, dec=.06, sq=.7)
        elif style == "sub":
            for st, l in ((3, 3), (10, 2), (14, 2)): B(st, m, l, 1, cut=170, env=500, k=.6); 
            s.add("bass", reese(m + 12, 5 * s.st, 260), q + 6, .5)
        elif style == "donk":
            for st, o, g in ((2, 12, 1), (6, 12, 1), (10, 12, 1), (14, 12, 1), (7, 19, .5), (15, 24, .55)): s.add("bass", fmbass(m + o, 1.6 * s.st if g == 1 else .8 * s.st), q + st, g)
        elif style == "trip":
            for i in R(12):
                if i % 3: s.add("bass", bass(m + (12 if i in (5, 11) else 0), 1.1 * s.st, 320, 1800 * drive, 1.4, .06), q + i * 4 / 3, .7 if i % 3 == 1 else 1)

STABS = dict(rave=(3, 6, 11, 14), off=(2, 6, 10, 14), three=(0, 3, 6), late=(6, 10, 15), few=(3, 10))
PERC = dict(tribal=["L..h.LS.l.H.LhS.", "L..h.LS.H.LH.lSH"], latin=["..hS..H.l.hS.LL.", "..hS..HLl.hS.HlS"], dark=["l..h..S.l..h.Hl.", "l..h..S.l.LL.Hl."])
def acid_pat(kind):
    return dict(a=["0! . 0 12~ 0 . 3! 0 . 0 12!~ 10 0 1!~ 0 .", "0! . 0 12~ 0 . 3! 0 . 0 15!~ 12 10~ 8 7! 1"],
                b=["0! 0 . 12~ 0 3! . 0 7~ 3 . 0! 12 . 10~ 7", "0! 0 . 12~ 0 3! . 0 8~ 7 . 0! 3 . 1~ 0"],
                c=["0! . 12~ 0 0 . 12! . 0 13~ 12 0! . 0 7~ 8", "0! . 12~ 0 0 . 12! . 0 15~ 13 12! . 1 0~ 1"],
                d=["0! 12 0 0~ 1 0! 12 0 0 12! 0 3~ 1 0! 12 0", "0! 12 0 0~ 1 0! 12 0 6!~ 5 3~ 1 0! 12 13~ 12"])[kind]

def make(hook, ch, bpm, lead, drum="four", drumA=None, bass_="off", drive=3.4, hard=False, k=0, layer=None, layer_k=12, arp=None, acid_=None, acid_k=0, stabs=None, perc=None, rum=False, pad_="choir", shape_=None, sig=None,
         swing=.54, ride_=.6, teaser=None, shouts=False, trip12=False, tone=None, echo=.2, wet=.25, lv={}, shift=0):
    """One phase. k = semitones for the lead, shift = whole song."""
    if shift:
        N = "C C# D D# E F F# G G# A A# B".split(); up = lambda c: N[(NOTE[c.rstrip("m7o+")] + shift) % 12] + c[len(c.rstrip("m7o+")):]; ch = [up(c) for c in ch]
    s = Song(bpm, 40, .5 if trip12 else swing); r0 = low(ch[0]); kf = r0 if hz(r0) >= 41 else r0 + 12
    while hz(kf) > 56: kf -= 5  # keep the kick in its register: root, or a fourth/fifth below
    s.trip = trip12; s.kf = hz(kf); full = [*R(0, 16), *R(24, 40)]; L = int(np.ceil(max(a + l for _, a, l in hook) / 16)); L = 4 if L <= 4 else 8; k = k + shift
    drums(s, R(0, 8), drumA or drum, drive, hard, 0, trip12=trip12); drums(s, R(8, 16), drum, drive, hard, ride_ * .6, trip12=trip12); drums(s, R(24, 40), drum, drive, hard, ride_, trip12=trip12)
    if not trip12: tops(s, R(16, 22), oh=0, cl=0, ch=.6, sh=.6)
    if rum: rumble(s)
    bassline(s, bass_, full, ch, 1.3 if hard else 1.)
    if teaser: 
        for b in R(4, 8, L if L == 4 else 4): play(s, "tease", teaser, hook, b, k=k, span=64)
    for b in (*R(8, 16, L), *R(24, 40, L)): play(s, "lead", lead, hook, b, k=k)
    if layer:
        for b in R(32 if L == 8 else 32, 40, L): play(s, "layer", layer, hook, b, k=k + layer_k)
        if hard:
            for b in R(24, 32, L): play(s, "layer", layer, hook, b, .6, k=k + layer_k)
    for b in R(16, 24, L): play(s, "tease", teaser or "pipe", hook, b, k=k)
    if arp:
        inst, ptn, up_ = arp
        for b in [*R(0, 8), *R(16, 24), *R(32, 40)] if not hard else R(40):
            c = tri(ch[b % len(ch)]); f = LEADS[inst][0]; stp = 4 / 3 if trip12 else 1
            for i in R(12 if trip12 else 16):
                j = ptn[(i + b * (0 if len(ptn) % 4 == 0 else 16)) % len(ptn)]
                if j >= 0: s.add("arp", f(c[j % 3] + 12 * (j // 3) + up_, .8 * s.st), b * 16 + i * stp, 1 if i % 3 == 0 else .65, .5 if i % 2 else -.5)
        s.b["arp"] = svf_loop(s.b["arp"], s.curve([(0, 900), (8, 5000), (16, 600), (23.5, 9000), (24, 3500), (40, 9000)]), 1.1)
    if acid_:
        top = 1900 if hard else 1100
        acid(s, "acid", list(R(4, 40)), acid_pat(acid_), 24 + low(ch[0]) % 12 + 12 + (0 if low(ch[0]) % 12 > 3 else 12) + acid_k, s.curve([(0, 160), (4, 180), (16, top * .8), (20, 220), (23.7, 2600), (24, 420), (40, top)]), 3.65, 6., 1. if hard else 0., 2.7, .12)
    if stabs:
        for b in [*R(8, 16), *R(24, 40)]:
            c = tri(ch[b % len(ch)])
            for st in STABS[stabs]: s.add("stab", stab([*c, c[0] + 12], .13), b * 16 + st, .9)
    if perc:
        if perc in PERC: congas(s, [*R(0, 22), *R(24, 40)], PERC[perc], .95)
        else:
            for b in full:
                for st, f in {"anvil": ((4, 300), (12, 300), (15, 450)), "metal": ((3, 410), (7, 340), (13, 520))}[perc]: s.add("perc", clank(f, .22 if perc == "anvil" else .12), b * 16 + st, .8, .4 if st % 2 else -.3)
    if pad_:
        for b in R(16, 24):
            for n in tri(ch[b % len(ch)], 48): s.add("pad", choir(n, 15 * s.st, "o" if b < 20 else "a", 5, .08, .25) if pad_ == "choir" else supersaw(n, 15.5 * s.st, 500 + 220 * (b - 16), 0, .1, .4, .01, 5, .1, .05), b * 16)
    if shouts:
        for b in R(24, 40, 2): s.add("vox", shout(tri(ch[0])[0], .13, "e" if b % 4 else "a"), b * 16 + 28, .8); s.add("vox", shout(tri(ch[0])[0], .13), b * 16 + 30, 1)
    if sig: sig(s, full, ch)
    build(s, 20, 4); hits(s, 0, 8, 24, 32)
    if shape_: 
        for bu in ("lead",): s.b[bu] = svf_loop(s.b[bu], s.curve(shape_), 1.)
    for bu, g, d in (("lead", wet, echo), ("tease", .45, .4), ("layer", wet, echo), ("arp", .3, .35), ("acid", .12, .25), ("stab", .35, .45), ("vox", .5, .4), ("clap", .2, 0), ("perc", .18, 0), ("pad", .5, 0), ("sig", .3, .25)):
        if bu in s.b: send(s, bu, g=g, dur=2.4 if tone == "deep" else 1.6, dly=d)
    levels = dict(kick=-12, bass=-14.5, rumble=-22, lead=-11.5, tease=-14, layer=-15.5, arp=-17, acid=-15, stab=-17.5, perc=-21, pad=-16.5, vox=-18, sig=-16.5, anvil=-15, quench=-22, clap=-19, hats=-20.5, fx=-21, rev=-21)
    if tone == "deep": levels.update(hats=-23, clap=-20.5, rumble=-19.5, bass=-13.5, lead=-12.5, rev=-19)
    if hard: levels.update(hats=-19.5, clap=-18, kick=-11.5)
    if sig is sg_bugs: levels.update(sig=-21)
    levels.update(lv)
    return s, levels, dict(bass=.85, rumble=1., lead=.5, layer=.55, tease=.2, arp=.5, acid=.55, stab=.6, rev=.85, hats=.2, fx=.4, pad=.5, vox=.3, sig=.3)

# ---------- signatures: the sound that only this boss makes
def sg_crane(s, full, ch):  # dredger: hull groaning and scrap
    for b in full[::4]: s.add("sig", honk(low(ch[b % len(ch)]) + 12, 7 * s.st, 5, 6.), b * 16 + 9, .8, -.3); s.add("sig", clank(170, .5), b * 16 + 6, .8, .4)
def sg_drill(s, full, ch):
    for b in full[1::2]: s.add("sig", drill(5 * s.st), b * 16 + 10, 1, .25)
    s.add("sig", drill(14 * s.st, .3), 22 * 16, .45)
def sg_sea(s, full, ch):
    for b in full[3::4]: s.add("sig", shout("A3", .2, "o"), b * 16 + 8, .9, -.4); s.add("sig", shout("D4", .2, "e"), b * 16 + 10, 1, .4)
def sg_bugs(s, full, ch):
    for b in R(40):
        for st in (1, 5, 9, 13, 14) if b % 2 else (3, 7, 10): s.add("sig", chitter(rng.uniform(.06, .16)), b * 16 + st, rng.uniform(.4, 1), rng.uniform(-.8, .8))
def sg_clock(s, full, ch):
    for b in R(40):
        for i in R(4): s.add("sig", tick(i % 2 == 0), b * 16 + i * 4, .7, -.5 if i % 2 else .5)
    for i in R(12): s.add("sig", glass(55, .2, 1.4), 20 * 16 + i * 4, 1.)  # the twelve strokes
def sg_anvil(s, full, ch):
    for b in full[::2]: s.add("sig", clank(196, .6), b * 16, 1.); s.add("sig", clank(196, .5), b * 16 + 28, .7)
def sg_blow(every, heavy=1.):
    F, Ab = 1396.9, 1661.2
    def g(s, full, ch):  # the smith's pattern: one full blow, then the hammer bounces twice on the bare anvil
        for i, b in enumerate(full[every - 1::every]):
            f = (F if i % 2 == 0 else Ab) * (1 if heavy == 1 else .749)
            s.add("anvil", anvil(f, 1.3), b * 16 + 8, 1.); s.add("anvil", anvil(f * 1.335, .6, .55), b * 16 + 11, .34, .35); s.add("anvil", anvil(f * 1.335, .6, .45), b * 16 + 14, .2, .35)
        for b in (16, 18, 20, 22): s.add("anvil", anvil(F * (1 if heavy == 1 else .749), 1.3), b * 16, 1.)
        s.add("quench", quench(), 23 * 16, .8)
    return g
def sg_ping(s, full, ch):
    for b in full[::2]: s.add("sig", glass(tri(ch[b % len(ch)])[0] + 24, .1, .4), b * 16 + 4, .8, .4); s.add("sig", glass(tri(ch[b % len(ch)])[2] + 24, .1, .4), b * 16 + 12, .6, -.4)
def sg_gravity(s, full, ch):
    for b in full[3::4]: s.add("sig", sink(low(ch[0]) + 24, 8 * s.st, 24), b * 16 + 8, 1.)
    for b in R(16, 24, 2): s.add("sig", sink(low(ch[0]) + 24, 26 * s.st, 12), b * 16, .7)
def sg_static(s, full, ch):
    for b in R(40):
        for st in (5, 15) if b % 2 else (9, 10, 14): s.add("sig", static(rng.uniform(.04, .14)), b * 16 + st, rng.uniform(.5, 1), rng.uniform(-.9, .9))
def sg_echo(s, full, ch):
    for b in full[1::2]: 
        for i in R(5): s.add("sig", glass(tri(ch[b % len(ch)])[2] + 12, .08, .1), b * 16 + 4 + i * 3 % 16, .8 ** i, (-1) ** i * .7)
def sg_honk(s, full, ch):
    for b in full[3::4]: s.add("sig", honk(low(ch[0]) + 24, 7.5 * s.st, 16, 8.), b * 16 + 8, 1.)
def sg_monk(s, full, ch):
    for b in full[::2]: s.add("sig", choir(low(ch[b % len(ch)]) + 12, 11 * s.st, "o", 7), b * 16, 1.)
def sg_beam(s, full, ch):
    for b in full[3::4]: s.add("sig", supersaw(tri(ch[0])[2] + 12, 7 * s.st, 7000, 0, .1, 2.5, .02, 7), b * 16 + 8, .7)

# ---------- hooks
H = {
 "dredger": (phrase(["C3@0:3 C3@3:3 Eb3@6:4 D3@12:2 C3@14:2", "G2@0:6 Bb2@6:4 B2@12:4", "C3@0:3 C3@3:3 Eb3@6:4 F3@12:2 Gb3@14:2", "F3@0:3 Eb3@3:3 D3@6:4 C3@10:5"]), ["Cm", "G", "Cm", "Fm"]),
 "borer": (phrase(["E3@0:2 E3@3:2 G3@6:2 E3@8:2 F3@10:2 E3@12:3", "E3@0:2 E3@3:2 Bb3@6:2 A3@8:2 G3@10:2 F3@12:2 G3@14:2", "E3@0:2 E3@3:2 G3@6:2 E3@8:2 F3@10:2 E3@12:3", "B3@0:3 Bb3@3:3 G3@6:2 F3@8:3 E3@12:3"]), ["Em", "Em", "Em", "F"]),
 "corsair": (phrase(["D4@0:3 D4@3:1 F4@4:2 G4@6:2 A4@8:4 A4@12:2 G4@14:2", "F4@0:3 G4@3:1 F4@4:2 E4@6:2 D4@8:4 A3@12:4", "D4@0:3 D4@3:1 F4@4:2 G4@6:2 A4@8:2 C5@10:2 D5@12:4", "C5@0:3 A4@3:1 G4@4:2 E4@6:2 D4@8:6",
                     "D5@0:3 D5@3:1 C5@4:2 A4@6:2 C5@8:4 A4@12:2 G4@14:2", "A4@0:3 G4@3:1 F4@4:2 G4@6:2 A4@8:4 D4@12:4", "Bb4@0:3 A4@3:1 G4@4:2 F4@6:2 G4@8:2 A4@10:2 Bb4@12:2 G4@14:2", "A4@0:3 E4@3:1 F4@4:2 E4@6:2 D4@8:6"]), ["Dm", "Dm", "Dm", "C", "F", "Dm", "Gm", "Am"]),
 "mother_leech": (phrase(["E4@2:1 E4@3:1 F4@5:1 E4@6:2 B3@10:1 C4@11:1 B3@12:2", "E4@2:1 E4@3:1 F4@5:1 G4@6:2 F4@10:1 E4@11:1 F4@12:1 E4@14:2", "E4@2:1 E4@3:1 F4@5:1 E4@6:2 B3@10:1 C4@11:1 B3@12:2", "Bb4@0:3 A4@3:2 G4@6:2 F4@8:2 E4@10:4"]), ["Em", "Em", "Em", "F"]),
 "fortress": (phrase(["A4@0:2 E5@3:2 D5@6:2 C5@8:2 D5@11:1 E5@12:3", "G4@0:2 D5@3:2 C5@6:2 B4@8:2 C5@11:1 D5@12:3", "F4@0:2 C5@3:2 B4@6:2 A4@8:2 B4@11:1 C5@12:3", "E4@0:2 B4@3:2 C5@6:2 D5@8:2 E5@11:1 G5@12:3"]), ["Am", "G", "F", "Em"]),
 "medusa": (phrase(["C#5@0:5 G#4@6:5 E5@12:4", "D#5@0:5 B4@6:5 F#4@12:4", "E5@0:5 C#5@6:5 G#5@12:4", "F#5@0:5 E5@6:5 D#5@11:5"]), ["C#m", "B", "A", "B"]),
 "oracle": (phrase(["B2@0:6 C3@6:2 B2@8:6", "B2@0:4 D3@4:2 C3@6:2 B2@8:3 A2@12:4", "B2@0:6 C3@6:2 D3@8:6", "F3@0:4 E3@4:2 D3@6:2 C3@8:3 B2@12:4"]), ["Bm", "Bm", "Bm", "C"]),
 "midnight": (trip(["G4@0:2 Bb4@2:1 D5@3:2 Bb4@5:1 G4@6:2 F#4@8:1 G4@9:3", "A4@0:2 C5@2:1 Eb5@3:2 C5@5:1 A4@6:2 F#4@8:1 D4@9:3", "Bb4@0:2 D5@2:1 G5@3:2 F5@5:1 Eb5@6:2 D5@8:1 C5@9:3", "D5@0:2 C5@2:1 Bb4@3:2 A4@5:1 G4@6:5"]), ["Gm", "D", "Gm", "Gm"]),
 "forge": (phrase(["F3@0:4 Ab3@4:2 C4@6:6 Bb3@12:2 Ab3@14:2", "Db4@0:6 C4@6:6 Ab3@12:4", "F3@0:4 Ab3@4:2 C4@6:4 Eb4@10:2 F4@12:4", "E4@0:6 C4@6:4 G3@10:6"]), ["Fm", "Db", "Fm", "C"]),
 "singular": (phrase(["D#4@0:3 D#4@3:3 C#4@6:2 B3@8:3 A3@11:5", "D#4@0:3 D#4@3:3 E4@6:2 D#4@8:3 B3@11:5", "G#4@0:3 F#4@3:3 E4@6:2 D#4@8:3 C#4@11:5", "B3@0:3 A3@3:3 B3@6:2 G#3@8:7"]), ["G#m", "G#m", "E", "G#m"]),
 "source": (phrase(["B4@0:1 B4@1:1 B4@3:1 F#5@4:1 B4@6:1 D5@7:1 C#5@10:1 C#5@11:1 A4@13:1 F#4@14:1", "B4@0:1 B4@1:1 B4@3:1 F#5@4:1 B4@6:1 G5@7:2 F#5@10:1 E5@11:1 D5@13:1 C#5@14:1", "B4@0:1 B4@1:1 B4@3:1 F#5@4:1 B4@6:1 D5@7:1 C#5@10:1 C#5@11:1 A4@13:1 F#4@14:1", "G4@0:1 G4@1:1 B4@3:1 D5@4:1 G5@6:1 F#5@7:2 D5@10:1 B4@11:1 A#4@13:2"]), ["Bm", "Bm", "Bm", "G"]),
 "mirror": (phrase(["E4@0:2 G4@2:2 B4@4:3 A4@7:1 E5@8:2 C5@10:2 G4@12:3 A4@15:1", "D4@0:2 F#4@2:2 A4@4:3 G4@7:1 D5@8:2 B4@10:2 F#4@12:3 G4@15:1", "C4@0:2 E4@2:2 G4@4:3 F#4@7:1 C5@8:2 A4@10:2 E4@12:3 F#4@15:1", "B3@0:2 D#4@2:2 F#4@4:3 E4@7:1 B4@8:2 A4@10:2 F#4@12:2 D#4@14:2"]), ["Em", "D", "C", "B"]),
 "ship_echo": (phrase(["F5@0:3 Db5@3:3 Bb4@6:4 C5@12:2 Db5@14:2", "Eb5@0:3 C5@3:3 Ab4@6:6", "Db5@0:3 Bb4@3:3 Gb4@6:4 Ab4@12:2 Bb4@14:2", "C5@0:3 A4@3:3 F4@6:4 A4@12:2 C5@14:2"]), ["Bbm", "Ab", "Gb", "F"]),
 "orbital": (phrase(["F3@0:3 F3@3:3 Ab3@6:2 F3@8:3 Eb3@11:1 C3@12:2 Eb3@14:2", "F3@0:3 F3@3:3 B3@6:2 Bb3@8:3 Ab3@11:1 F3@12:4", "F3@0:3 F3@3:3 Ab3@6:2 F3@8:3 Eb3@11:1 C3@12:2 Eb3@14:2", "Db4@0:3 C4@3:3 Ab3@6:2 Bb3@8:2 Ab3@10:2 Eb3@12:2 E3@14:2"]), ["Fm", "Fm", "Fm", "Db"]),
 "ringmaster": (trans(phrase(CIRCUS), -14), ["Gm", "Gm", "Cm", "D", "Gm", "Eb", "D", "Gm"]),
 "king": (phrase(CHANT), ["Dm", "Dm", "Dm", "Eb"]),
}
swap = lambda ch, *c: [*c]
arp3 = ("pluck", (0, 1, 2), 12); arpup = ("pluck", (0, 1, 2, 3, 2, 1, 4, 2), 12); arpg = ("glass", (0, 2, 4, 1, 3), 12)
def P(id, bpm, lead, **k): h, c = H[id]; return lambda: make(k.pop("hook", h), k.pop("ch", c), bpm, lead, **k)

ALL = {
 "dredger_1": P("dredger", 128, "reese", drumA="broken", bass_="off", perc="metal", sig=sg_crane, k=12, teaser="glass", swing=.57),
 "dredger_2": P("dredger", 128, "brass", drum="four", drumA="half", bass_="sub", rum=True, tone="deep", perc="dark", sig=sg_crane, ch=["Cm", "Db", "Cm", "Fm"], teaser="choir", swing=.57, k=0, ride_=.2),
 "dredger_3": P("dredger", 144, "hoover", bass_="groove", hard=True, drive=5., rum=True, perc="metal", sig=sg_crane, k=12, acid_="b", layer="saw", ride_=1., shouts=True, teaser="reese"),
 "borer_1": P("borer", 136, "hoover", bass_="groove", perc="tribal", sig=sg_drill, swing=.56, teaser="reese", stabs="few"),
 "borer_2": P("borer", 144, "reese", bass_="sub", rum=True, tone="deep", perc="dark", sig=sg_drill, acid_="d", swing=.55, teaser="choir", k=12),
 "borer_3": P("borer", 152, "hoover", drum="gallop", bass_="ebm", hard=True, drive=6., rum=True, perc="tribal", sig=sg_drill, layer="saw", ride_=1., shouts=True, k=12, teaser="hoover"),
 "corsair_1": P("corsair", 136, "accordion", bass_="donk", sig=sg_sea, stabs="off", swing=.55, teaser="pipe", perc="latin"),
 "corsair_2": P("corsair", 136, "choir", bass_="sub", rum=True, tone="deep", sig=sg_sea, k=-12, layer="accordion", layer_k=12, perc="dark", acid_="a", ch=["Dm", "Dm", "Dm", "Eb", "F", "Dm", "Gm", "Am"], teaser="accordion"),
 "corsair_3": P("corsair", 160, "saw", bass_="donk", hard=True, drive=5., sig=sg_sea, layer="accordion", stabs="off", shouts=True, ride_=.8, swing=.5, teaser="accordion"),
 "mother_leech_1": P("mother_leech", 144, "squelch", bass_="gallop", sig=sg_bugs, swing=.5, teaser="bleep", stabs="few", pad_="choir"),
 "mother_leech_2": P("mother_leech", 144, "reese", drumA="half", bass_="gallop", rum=True, tone="deep", sig=sg_bugs, k=-12, acid_="d", swing=.5, layer="squelch", layer_k=12, perc="dark", ch=["Em", "F", "Em", "Bbo"], teaser="choir"),
 "mother_leech_3": P("mother_leech", 160, "squelch", bass_="gallop", hard=True, drive=5., sig=sg_bugs, layer="hoover", layer_k=0, acid_="c", ride_=1., swing=.5, teaser="squelch", arp=("squelch", (0, 1, 0, 2, 0, 3, 1, 2), 12)),
 "fortress_1": P("fortress", 128, "pluck", bass_="off", arp=arp3, stabs="off", swing=.52, teaser="glass"),
 "fortress_2": P("fortress", 136, "choira", bass_="ebm", rum=True, tone="deep", k=-12, layer="pluck", layer_k=12, sig=sg_beam, perc="metal", ch=["Am", "Bb", "F", "E"], hook=phrase(["A4@0:3 E5@3:5 D5@8:3 C5@11:5", "Bb4@0:3 D5@3:5 C5@8:3 Bb4@11:5", "F4@0:3 C5@3:5 B4@8:3 A4@11:5", "E4@0:3 B4@3:5 D5@8:3 G#4@11:5"]), teaser="choira", swing=.52),
 "fortress_3": P("fortress", 152, "saw", bass_="roll", hard=True, drive=4.5, arp=arpup, layer="pluck", sig=sg_beam, stabs="rave", ride_=.9, swing=.5, teaser="choira"),
 "medusa_1": P("medusa", 128, "glass", bass_="groove", arp=("pluck", (0, 1, 2), 0), perc="latin", swing=.58, teaser="pipe", echo=.45, wet=.45),
 "medusa_2": P("medusa", 128, "choira", drumA="half", bass_="sub", rum=True, tone="deep", arp=arpg, k=-12, layer="glass", layer_k=24, ch=["C#m", "D", "A", "G#m"], hook=phrase(["C#5@0:5 G#4@6:5 E5@12:4", "D5@0:5 A4@6:5 F#4@12:4", "E5@0:5 C#5@6:5 G#5@12:4", "D#5@0:5 B4@6:5 G#4@11:5"]), swing=.58, echo=.5, wet=.5, teaser="glass"),
 "medusa_3": P("medusa", 144, "saw", bass_="roll", hard=True, arp=arpg, layer="glass", acid_="b", ride_=.8, echo=.35, wet=.35, swing=.52, teaser="glass", perc="tribal"),
 "oracle_1": P("oracle", 128, "choir", bass_="ebm", perc="dark", layer="reese", stabs="late", swing=.55, teaser="choir", k=0, wet=.4),
 "oracle_2": P("oracle", 128, "choir", drumA="half", bass_="sub", rum=True, tone="deep", k=-5, ch=["F#m", "F#m", "F#m", "G"], shift=0, acid_="c", perc="dark", sig=sg_gravity, wet=.55, teaser="choira", swing=.55, layer="choira", layer_k=12),
 "oracle_3": P("oracle", 144, "hoover", bass_="ebm", hard=True, drive=5., rum=True, k=12, layer="choir", layer_k=-12, acid_="d", ride_=1., shouts=True, stabs="rave", teaser="choir", lv=dict(layer=-12.5)),
 "midnight_1": P("midnight", 128, "glass", bass_="trip", trip12=True, sig=sg_clock, teaser="glass", stabs="few", echo=.15),
 "midnight_2": P("midnight", 128, "reese", bass_="trip", trip12=True, rum=True, tone="deep", sig=sg_clock, k=-12, layer="glass", layer_k=12, ch=["Gm", "Ab", "Gm", "D"], teaser="choir", hook=trip(["G4@0:2 Bb4@2:1 D5@3:2 Bb4@5:1 G4@6:2 F#4@8:1 G4@9:3", "Ab4@0:2 C5@2:1 Eb5@3:2 C5@5:1 Ab4@6:2 G4@8:1 Eb4@9:3", "Bb4@0:2 D5@2:1 G5@3:2 F5@5:1 Eb5@6:2 D5@8:1 C5@9:3", "D5@0:2 C5@2:1 A4@3:2 F#4@5:1 D4@6:5"])),
 "midnight_3": P("midnight", 152, "saw", bass_="trip", trip12=True, hard=True, drive=5., sig=sg_clock, layer="glass", arp=("bleep", (0, 1, 2, 3, 2, 1), 12), ride_=.9, shouts=True, teaser="glass"),
 "forge_1": P("forge", 128, "brass", bass_="off", perc="anvil", sig=sg_anvil, swing=.54, teaser="choir", stabs="late"),
 "forge_2": P("forge", 128, "choira", drumA="broken", bass_="sub", rum=True, tone="deep", perc="anvil", sig=sg_anvil, k=0, layer="brass", layer_k=-12, ch=["Fm", "Gb", "Fm", "C"], teaser="choir", hook=phrase(["F3@0:4 Ab3@4:2 C4@6:6 Bb3@12:2 Ab3@14:2", "Db4@0:6 Bb3@6:6 Gb3@12:4", "F3@0:4 Ab3@4:2 C4@6:4 Eb4@10:2 F4@12:4", "E4@0:6 C4@6:4 G3@10:6"])),
 "forge_3": P("forge", 144, "brass", drum="gallop", bass_="ebm", hard=True, drive=6., rum=True, perc="anvil", sig=sg_anvil, layer="saw", ride_=1., arp=("pluck", (0, 1, 2, 1), 0), k=0, shouts=True, teaser="brass"),
 "singular_1": P("singular", 136, "hoover", bass_="roll", sig=sg_gravity, teaser="reese", stabs="few", swing=.52),
 "singular_2": P("singular", 128, "reese", drumA="half", bass_="sub", rum=True, tone="deep", sig=sg_gravity, k=0, acid_="a", ch=["G#m", "A", "E", "D#"], teaser="choir", layer="choira", layer_k=0, hook=phrase(["D#4@0:3 D#4@3:3 C#4@6:2 B3@8:3 G#3@11:5", "C#4@0:3 C#4@3:3 E4@6:2 C#4@8:3 A3@11:5", "G#4@0:3 F#4@3:3 E4@6:2 D#4@8:3 B3@11:5", "A#3@0:3 G3@3:3 A#3@6:2 D#3@8:7"])),
 "singular_3": P("singular", 160, "saw", bass_="gallop", hard=True, drive=5.5, sig=sg_gravity, layer="hoover", layer_k=0, acid_="d", ride_=1., swing=.5, teaser="hoover", arp=arpup),
 "source_1": P("source", 136, "bleep", drumA="broken", bass_="groove", sig=sg_static, swing=.55, teaser="bleep", stabs="late", echo=.35),
 "source_2": P("source", 136, "squelch", drum="broken", drumA="half", bass_="sub", rum=True, tone="deep", sig=sg_static, k=-12, layer="bleep", layer_k=12, ch=["Bm", "C", "Bm", "G"], hook=phrase(["B4@0:1 B4@1:1 B4@3:1 F#5@4:1 B4@6:1 D5@7:1 C#5@10:1 C#5@11:1 A4@13:1 F#4@14:1", "C5@0:1 C5@1:1 C5@3:1 G5@4:1 C5@6:1 E5@7:2 G5@10:1 E5@11:1 C5@13:1 B4@14:1", "B4@0:1 B4@3:1 F#5@4:1 B4@6:1 D5@7:1 A4@13:1", "G4@0:1 B4@3:1 D5@4:1 F#5@7:2 A#4@13:2"]), teaser="bleep", echo=.5),
 "source_3": P("source", 160, "bleep", drum="breaks", bass_="groove", hard=True, drive=4.5, sig=sg_static, layer="saw", layer_k=0, acid_="b", ride_=.7, teaser="squelch", swing=.5, stabs="rave", echo=.3),
 "mirror_1": P("mirror", 136, "pluck", bass_="off", swing=.54, teaser="glass", stabs="few", perc="tribal"),
 "mirror_2": P("mirror", 136, "reese", bass_="ebm", rum=True, tone="deep", k=-12, layer="choira", layer_k=12, ch=["Em", "F", "C", "B"], perc="dark", teaser="glass", hook=phrase(["E5@0:2 C5@2:2 G4@4:3 A4@7:1 E4@8:2 G4@10:2 B4@12:3 A4@15:1", "F5@0:2 C5@2:2 A4@4:3 G4@7:1 F4@8:2 A4@10:2 C5@12:3 E5@15:1", "C5@0:2 A4@2:2 E4@4:3 F#4@7:1 C4@8:2 E4@10:2 G4@12:3 F#4@15:1", "B4@0:2 A4@2:2 F#4@4:2 D#4@6:2 B3@8:2 D#4@10:2 F#4@12:3 A4@15:1"])),
 "mirror_3": P("mirror", 152, "saw", bass_="roll", hard=True, drive=4.5, layer="pluck", arp=arpup, ride_=.9, stabs="rave", swing=.5, teaser="pluck", acid_="b"),
 "ship_echo_1": P("ship_echo", 144, "saw", bass_="roll", sig=sg_echo, swing=.5, teaser="pipe", echo=.45, wet=.35),
 "ship_echo_2": P("ship_echo", 136, "choira", drumA="half", bass_="sub", rum=True, tone="deep", sig=sg_echo, k=-12, layer="saw", layer_k=0, acid_="a", ch=["Bbm", "Ab", "Gb", "F"], teaser="glass", echo=.5, wet=.5),
 "ship_echo_3": P("ship_echo", 160, "saw", bass_="gallop", hard=True, drive=5., sig=sg_echo, layer="hoover", layer_k=-12, arp=arpup, ride_=.9, stabs="off", swing=.5, teaser="saw", echo=.3, shouts=True),
 "orbital_1": orbital_acid,
 "orbital_2": P("orbital", 136, "reese", drumA="half", bass_="sub", rum=True, tone="deep", perc="metal", acid_="a", k=12, layer="hoover", layer_k=0, ch=["Fm", "Gb", "Fm", "Db"], teaser="choir"),
 "orbital_3": orbital_hoover,
 "ringmaster_1": circus_groove,
 "ringmaster_2": P("ringmaster", 136, "accordion", drumA="broken", bass_="donk", rum=True, tone="deep", perc="latin", sig=sg_honk, teaser="glass", layer="honk", layer_k=0, swing=.58, k=0),
 "ringmaster_3": circus_punchis,
 "king_1": eclipse_mass,
 "king_2": P("king", 128, "choir", drumA="half", bass_="sub", rum=True, tone="deep", k=-12, layer="brass", layer_k=12, sig=sg_gravity, perc="dark", wet=.6, teaser="choira", acid_="c", ride_=.2),
 "king_3": eclipse_corona_rave,
}

# ---------- round 3: Juan's notes. The clank belongs to the derelicts only.
_o = phrase(["F3@0:1 F3@2:1 F4@3:1 F3@5:1 Ab3@6:2 F3@8:1 F4@10:1 Eb4@11:1 C4@12:2 Eb4@14:1", "F3@0:1 F3@2:1 F4@3:1 F3@5:1 Gb3@6:2 F3@8:1 Gb4@10:1 F4@11:1 Eb4@12:2 C4@14:1",
             "F3@0:1 F3@2:1 F4@3:1 F3@5:1 Ab3@6:2 F3@8:1 F4@10:1 Eb4@11:1 C4@12:2 Eb4@14:1", "Ab4@0:2 F4@3:1 Eb4@4:1 F4@6:2 C4@8:1 Eb4@10:1 C4@11:1 Ab3@12:1 Gb3@14:2"])
_d = phrase(["C4@0:3 C4@3:3 Eb4@6:4 D4@10:2 C4@12:4", "G3@0:3 G3@3:3 Bb3@6:4 C4@10:2 Bb3@12:4", "C4@0:3 C4@3:3 Eb4@6:4 F4@10:2 G4@12:4", "F4@0:3 Eb4@3:3 D4@6:2 Bb3@8:4 C4@12:4"])
_f = phrase(["F3@0:6 C4@6:6 Db4@12:4", "C4@0:6 Ab3@6:6 Eb3@12:4", "F3@0:6 C4@6:6 F4@12:4", "Eb4@0:4 Db4@4:4 Ab3@8:8"]); _fc = ["Fm", "Ab", "Fm", "Db"]
_f2 = phrase(["F3@0:10 Gb3@10:6", "Ab3@0:10 F3@10:6", "Db4@0:10 C4@10:6", "Ab3@0:6 Gb3@6:4 F3@10:6"]); _f2c = ["Fm", "Fm", "Db", "Gb"]
_c = trans(phrase([*CIRCUS[:7], "A4@0:3 A4@3:3 A4@6:2 C5@8:2 B4@10:2 G#4@12:2 E4@14:2"]), -14)
def sg_lasthonk(s, full, ch):
    for b in (7, 15): s.add("sig", honk(low(ch[0]) + 24, 7.5 * s.st, 16, 8.), b * 16 + 8, 1.)
ALL.update({
 "orbital_2": P("orbital", 136, "hoover", hook=_o, ch=["Fm", "Gb", "Fm", "Db"], bass_="ebm", rum=True, acid_="a", layer="pluck", stabs="late", ride_=.4, teaser="reese", shape_=[(0, 2500), (8, 700), (15.9, 4000), (24, 900), (31.8, 7000), (32, 1600), (40, 11000)], lv=dict(rumble=-20, hats=-22, acid=-14)),
 "dredger_1": P("dredger", 128, "brass", hook=_d, ch=["Cm", "Eb", "Cm", "Bb"], bass_="off", teaser="glass", swing=.52, stabs="off", layer="saw", layer_k=0, sig=lambda s, full, ch: [s.add("sig", clank(261.6, .12), b * 16 + 12, 1., .25) for b in full], lv=dict(sig=-20)),
 "fortress_2": P("fortress", 136, "choira", bass_="ebm", rum=True, tone="deep", k=-12, layer="pluck", layer_k=12, sig=sg_ping, ch=["Am", "Bb", "F", "E"], hook=phrase(["A4@0:3 E5@3:5 D5@8:3 C5@11:5", "Bb4@0:3 D5@3:5 C5@8:3 Bb4@11:5", "F4@0:3 C5@3:5 B4@8:3 A4@11:5", "E4@0:3 B4@3:5 D5@8:3 G#4@11:5"]), teaser="choira", swing=.52, lv=dict(sig=-21)),
 "ringmaster_2": P("ringmaster", 136, "accordion", hook=_c, bass_="donk", rum=True, tone="deep", perc="latin", sig=sg_lasthonk, teaser="glass", layer="honk", layer_k=0, swing=.58, lv=dict(sig=-18.5, lead=-11.5)),
 "forge_1": P("forge", 128, "titan", hook=_f, ch=_fc, bass_="off", sig=sg_blow(2), swing=.52, teaser="choir", pad_="choir", ride_=.4),
 "forge_2": P("forge", 128, "choir", hook=_f2, ch=_f2c, drumA="half", bass_="sub", rum=True, tone="deep", sig=sg_blow(2, .7), layer="titan", layer_k=0, teaser="choira", ride_=.2, swing=.52, lv=dict()),
 "forge_3": P("forge", 144, "titan", hook=_f, ch=_fc, bass_="gallop", hard=True, drive=6., rum=True, sig=sg_blow(1), layer="saw", ride_=1., arp=("pluck", (0, 1, 2, 1), 12), shouts=True, teaser="titan", swing=.5),
})
ALL["forge_1"] = P("forge", 128, "choir", hook=_f, ch=_fc, bass_="groove", sig=sg_blow(2), swing=.54, layer="titan", layer_k=-12, arp=("pluck", (0, 1, 2, 1), 12), teaser="titan", ride_=.4, lv=dict(layer=-13.5, arp=-19))
