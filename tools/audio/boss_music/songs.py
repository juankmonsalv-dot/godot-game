"""Boss prototypes. Every hook is written here from scratch."""
import rave as r
from rave import *

def tops(s, bars, oh=1., ch=1., cl=1., rd=0., sh=1., fill=8):
    vel = (.75, .35, .0, .5)
    for b in bars:
        for i in range(16):
            q = b * 16 + i
            if ch and vel[i % 4]: s.add("hats", hat(.02 + .018 * (i % 4 == 3)), q, ch * vel[i % 4] * rng.uniform(.85, 1.1) * .8, .25)
            if sh: s.add("hats", shaker(), q, sh * (.55, .25, .75, .35)[i % 4] * rng.uniform(.8, 1.1) * .5, -.4, .004)
            if oh and i % 4 == 2: s.add("hats", ohat(), q, oh * 1.1, .05)
            if rd and i % 2 == 0: s.add("hats", ride(), q, rd * (.45 if i % 4 else .7) * .7, -.15)
            if cl and i in (4, 12): s.add("clap", clap(), q, cl, 0, -.004)
        if cl and b % 4 == 3: s.add("clap", clap(.04), b * 16 + 15, .45 * cl)

def kicks(s, bars, gap=8, **k):
    for b in bars:
        last = b % gap == gap - 1
        for i in range(4):
            if last and i == 3:
                s.kick(b * 16 + 12, .9, **k); s.kick(b * 16 + 14, .7, **k); s.kick(b * 16 + 15, .8, **k)
            else: s.kick(b * 16 + i * 4, **k)

def congas(s, bars, pat, tune=1.):
    # H/h high, L/l low, S slap
    for b in bars:
        for i, c in enumerate(pat[b % len(pat)]):
            if c == "S": s.add("perc", conga(330 * tune, .05, .7), b * 16 + i, .8, .35)
            elif c in "Hh": s.add("perc", conga(265 * tune, .09, .15), b * 16 + i, .8 if c == "H" else .35, .3)
            elif c in "Ll": s.add("perc", conga(180 * tune, .14), b * 16 + i, 1. if c == "L" else .45, -.3)

def build(*a, **k): pass  # transitions belong to forms.py now
def hits(*a): pass
def _build(s, bar, bars=2, roll=True):
    """Riser + snare roll that ends at `bar + bars`."""
    s.add("fx", riser(bars * 16 * s.st), bar * 16, 1.)
    if roll:
        for i in range(bars * 16):
            u = i / (bars * 16); 
            if u < .5 and i % 4 or u < .75 and i % 2: continue
            s.add("clap", snare(), bar * 16 + i, .25 + .6 * u)

def _hits(s, *bars):
    for b in bars: s.add("fx", crash(), b * 16, .8); s.add("fx", impact(), b * 16, .5)

def rumble(s): s.defer.append((_rumble, (), {}))
def send(s, *a, **k): s.defer.append((_send, a, k))
def _rumble(s):
    x = s.verb(s.bus("kick"), .9, .03, 30, 400); s.bus("rumble")[:] += hp(np.tanh(9 * lp(x, 110, 4)), 34, 4)

def _send(s, frm, to="rev", g=.3, dur=1.8, dly=0., steps=3, fb=.5, lo=300):
    if frm not in s.b: return
    x = s.b[frm]; wet = 0
    if dly: wet = s.delay(x, steps, fb) * dly
    s.bus(to)[:] += s.verb(x + wet, dur, lo=lo) * g + wet

def line(txt, start=0):
    """'A4@0:3 ...' -> (note, step, length)"""
    out = []
    for tok in txt.split():
        n, rest = tok.split("@"); a, l = rest.split(":"); out.append((n, start + int(a), int(l)))
    return out

def phrase(bars_txt): return [e for i, b in enumerate(bars_txt) for e in line(b, i * 16)]

# ============ ORBITAL (Maquinas)
def orbital_acid():
    """Acid techno 134: one 303 riff that keeps opening; F phrygian."""
    s = Song(136, 40, .53, "F1"); rg = range
    full = [*rg(0, 16), *rg(24, 40)]
    kicks(s, full); tops(s, rg(0, 8), rd=0); tops(s, rg(8, 16), rd=.7); tops(s, rg(24, 40), rd=1.); tops(s, rg(16, 22), oh=0, cl=0, ch=.7)
    rumble(s)
    p = ["0! . 0 12~ 0 . 3! 0 . 0 12!~ 10 0 1!~ 0 .", "0! . 0 12~ 0 . 3! 0 . 0 15!~ 12 10~ 8 7! 1"]
    fc = s.curve([(0, 190), (8, 420), (15.9, 900), (16, 260), (23.5, 2300), (24, 520), (32, 950), (39.5, 1500), (40, 190)])
    acid(s, "acid", list(rg(40)), p, "F2", fc, 3.65, 7., env=2.7, dec=.13)
    for b in full:  # bass answers in the holes of the kick
        for st, n, l in ((2, "F1", 1.6), (6, "F1", 1), (7, "F1", .8), (10, "F1", 1.6), (14, "Ab1" if b % 2 else "F1", 1), (15, "Gb1" if b % 2 else "F1", .8)):
            s.add("bass", bass(n, l * s.st, 260, 900, .8), b * 16 + st, 1)
    ch = ["F3", "Ab3", "C4", "Eb4"]
    for b in rg(8, 16):
        for st, tr in ((3, 0), (6, 0), (11, 1)) if b % 2 == 0 else ((3, 0), (6, 0), (9, 3), (12, 1)):
            s.add("stab", stab([hz(c) and 12 * 0 + (NOTE[c[:-1]] + 12 * (int(c[-1]) + 1) + tr) for c in ch], .14), b * 16 + st, 1)
    for b in full[2::4]: s.add("perc", clank(300, .1), b * 16 + 12, .8, .3)  # one hit every four bars
    acid(s, "acid2", list(rg(32, 40)), ["12! . 24 12~ 15 . 12! 10 12 . 24!~ 22 19 12!~ 13 12", "12! . 24 12~ 15 . 19! 18~ 17 15 24! 12 13~ 12 10! 7"], "F2", s.curve([(0, 500), (32, 500), (40, 2600)]), 3.5, 7., 1., 2.4, .1)
    for b in rg(24, 40, 2):  # dry shouts that answer the riff
        for st, g in ((12, .7), (14, 1)): s.add("vox2", shout("F3", .11, "a"), b * 16 + 16 + st, g)
    for b in rg(24, 40):  # the drop riff: short chords that climb and open up
        for st, tr in ((0, 0), (3, 0), (6, 3), (8, 5), (11, 3), (14, 1)) if b % 2 == 0 else ((0, 0), (3, 0), (6, 3), (8, 8), (10, 7), (12, 5), (14, 3)):
            s.add("riff", stab([41 + tr + i for i in (0, 12, 19, 24)], .11, 700 + 260 * (b - 24), 5000, .05), b * 16 + st, 1)
    for b in (16, 18, 20, 22): s.add("vox", choir("F2", 24 * s.st, "o"), b * 16, .8)
    build(s, 20, 4); hits(s, 0, 8, 24, 32); send(s, "acid", g=.12, dly=.3); send(s, "stab", g=.4, dly=.6); send(s, "clap", g=.2, dur=.9); send(s, "vox", g=.6, dly=.5, dur=2.6); send(s, "vox2", g=.1, dur=.5); send(s, "riff", g=.12, dly=.12, dur=.7)
    return s, dict(acid2=-19, vox2=-20, riff=-13.5, kick=-12.5, bass=-17, rumble=-22, acid=-13.5, stab=-19, hats=-20.5, clap=-19.5, perc=-24, vox=-19, fx=-21, rev=-21), dict(bass=.95, rumble=1., acid=.5, acid2=.5, riff=.55, stab=.6, rev=.85, hats=.2, fx=.4, vox=.4)

def orbital_hoover():
    """Hardgroove 138: rolling bass, congas and a hoover riff to shout along; A minor."""
    s = Song(144, 40, .56, "A1"); rg = range; full = [*rg(0, 16), *rg(24, 40)]
    kicks(s, full, drive=4.); tops(s, [*rg(0, 16)], rd=.4); tops(s, rg(24, 40), rd=1.); tops(s, rg(16, 22), cl=0, oh=.6)
    congas(s, [*rg(0, 22), *rg(24, 40)], ["L..h.LS.l.H.LhS.", "L..h.LS.H.LH.lSH"]); rumble(s)
    bl = (("A1", 2, 1), ("A1", 3, .8), ("A2", 5, .7), ("A1", 6, 1), ("C2", 7, .8), ("A1", 10, 1), ("G1", 11, .8), ("A1", 13, .7), ("E2", 14, 1), ("D2", 15, .8))
    for b in [*full, 20, 21]:
        for n, st, l in bl:
            if b % 4 == 3 and st == 14: n = "Eb2"
            s.add("bass", bass(n, l * s.st, 380, 2300, 1.7, .06), b * 16 + st, 1)
    h = phrase(["A3@0:3 A3@3:3 C4@6:2 A3@8:3 G3@11:1 E3@12:2 G3@14:2", "A3@0:3 A3@3:3 Eb4@6:2 D4@8:3 C4@11:1 A3@12:4", "A3@0:3 A3@3:3 C4@6:2 A3@8:3 G3@11:1 E3@12:2 G3@14:2", "F4@0:3 E4@3:3 C4@6:2 D4@8:2 C4@10:2 G3@12:2 Ab3@14:2"])
    for st0 in (8, 12, 24, 28, 32, 36):
        pv = None
        for n, st, l in h: s.add("lead", hoover(n, l * s.st * .94, pv), st0 * 16 + st, 1); pv = n
    for st0 in (16, 20):
        pv = None
        for n, st, l in h[:12]: s.add("lead2", hoover(n, l * s.st * .9, pv), st0 * 16 + st, 1); pv = n
    s.b["lead2"] = svf_loop(s.b["lead2"], s.curve([(0, 300), (16, 300), (24, 5000), (24.01, 300), (40, 300)]), 1.4)
    for b in [*rg(4, 8), *rg(32, 40)]:
        for st in (3, 6, 11, 14): s.add("stab", stab(["A3", "C4", "E4", "G4"] if b % 4 != 3 else ["F3", "A3", "C4", "E4"], .12), b * 16 + st, 1 if st != 14 else .6)
    for b in rg(24, 40, 2): s.add("vox", shout("A3", .15), b * 16 + 30, 1); s.add("vox", shout("A3", .15), b * 16 + 28, .7)
    build(s, 20, 4); hits(s, 0, 8, 24, 32); send(s, "lead", g=.22, dly=.18); send(s, "lead2", g=.5, dly=.4); send(s, "stab", g=.35, dly=.5); send(s, "clap", g=.2, dur=.8); send(s, "vox", g=.5, dly=.5); send(s, "perc", g=.15, dur=.7)
    return s, dict(kick=-12.5, bass=-15.5, rumble=-24, lead=-13.5, lead2=-16.5, stab=-19, hats=-20.5, clap=-19.5, perc=-20.5, vox=-20, fx=-21, rev=-22), dict(bass=.9, rumble=1., lead=.55, lead2=.3, stab=.6, rev=.85, hats=.25, fx=.4)

# ============ MAESTRO DE PISTA (Circo)
CIRCUS = ["A4@0:3 E4@3:3 A4@6:2 B4@8:2 C5@10:2 B4@12:2 A4@14:2", "E5@0:3 E5@3:3 E5@6:2 D#5@8:2 E5@10:2 C5@12:2 A4@14:2", "F5@0:3 D5@3:3 A4@6:2 D5@8:2 E5@10:2 F5@12:2 D5@14:2", "E5@0:3 B4@3:3 G#4@6:2 B4@8:4 E4@12:2 G#4@14:2",
          "A4@0:3 E4@3:3 A4@6:2 B4@8:2 C5@10:2 B4@12:2 A4@14:2", "F5@0:3 C5@3:3 A4@6:2 C5@8:2 F5@10:2 E5@12:2 C5@14:2", "D5@0:3 B4@3:3 G#4@6:2 B4@8:2 D5@10:2 C5@12:2 B4@14:2", "A4@0:3 A4@3:3 A4@6:2"]
CROOT = ["A1", "A1", "D2", "E2", "A1", "F1", "E1", "A1"]
CCH = [["A3", "C4", "E4"], ["A3", "C4", "E4"], ["A3", "D4", "F4"], ["G#3", "B3", "E4"], ["A3", "C4", "E4"], ["A3", "C4", "F4"], ["G#3", "B3", "D4"], ["A3", "C4", "E4"]]

def circus_punchis():
    """Bouncy hard rave 150: offbeat donk, singalong circus lead, horn drops; A harmonic minor."""
    s = Song(152, 40, .5, "A1"); rg = range; full = [*rg(0, 16), *rg(24, 40)]
    kicks(s, full, drive=5., dur=.26); tops(s, rg(0, 8), sh=.6); tops(s, rg(8, 16), rd=.5); tops(s, rg(24, 40), rd=.9); tops(s, rg(16, 22), oh=0, cl=0, sh=.5, ch=.4)
    for b in full:
        n = CROOT[b % 8]; m = NOTE[n[:-1]] + 12 * (int(n[-1]) + 1)
        for st, o, g in ((2, 12, 1), (6, 12, 1), (10, 12, 1), (14, 12, 1), (7, 19, .5), (15, 24, .55)): s.add("bass", fmbass(m + o - 0, 1.7 * s.st if g == 1 else .9 * s.st), b * 16 + st, g)
        for st in (2, 6, 10, 14): s.add("sub", bass(m, 1.8 * s.st, 180, 200, .3), b * 16 + st, 1)
    mel = phrase(CIRCUS)
    for st0 in (0, 8, 24, 32):
        for n, st, l in mel:
            q = st0 * 16 + st; d = l * s.st * (.8 if l > 1 else .7); up = NOTE[n[:-1]] + 12 * (int(n[-1]) + 1)
            if st0 == 0: s.add("pipe", pipe(n, d), q, 1); continue
            s.add("lead", supersaw(n, d, 1800, 6500, .12, .7, .012), q, 1)
            s.add("lead", supersaw(up + 12, d, 1800, 5000, .1, .6, .009, 3), q, .35)
            if st0 == 32: s.add("pipe", pipe(up + 12, d), q, .8)
    for n, st, l in phrase(CIRCUS[:7]):  # break: lonely calliope waltzing over the crowd
        s.add("pipe", pipe(n, l * s.st * .9), 16 * 16 + st, 1)
    for i in rg(7): 
        for c in CCH[i]: s.add("pad", supersaw(c, 15.5 * s.st, 700 + 260 * i, 0, .1, .4, .01, 5, .1, .05), (16 + i) * 16, 1)
    for st0 in (8, 24, 32):
        for b in rg(8):
            for st in (3, 6, 11, 14): s.add("stab", stab(CCH[b], .1), (st0 + b) * 16 + st, .8)
    for b in (7, 15, 31, 39):  # the "bajonazo"
        s.add("honk", honk("A3", 3.4 * s.st), b * 16 + 8, .8); s.add("honk", honk("A2", 4 * s.st, 14, 7.), b * 16 + 12, 1)
    for b in rg(24, 40, 4): s.add("vox", shout("A3", .13), b * 16 + 28, .9); s.add("vox", shout("A3", .13), b * 16 + 30, 1)
    s.add("honk", honk("E3", 15 * s.st, 24, 8.), 23 * 16, 1); build(s, 20, 3); hits(s, 0, 8, 24, 32)
    send(s, "lead", g=.25, dly=.22); send(s, "pipe", g=.45, dly=.35); send(s, "stab", g=.3); send(s, "clap", g=.2, dur=.8); send(s, "vox", g=.5, dly=.4); send(s, "honk", g=.2); send(s, "pad", g=.4)
    return s, dict(kick=-12, bass=-15.5, sub=-21, lead=-13.5, pipe=-16, stab=-20.5, pad=-19, honk=-14.5, hats=-20.5, clap=-19.5, vox=-20, fx=-21, rev=-22), dict(bass=.8, sub=.95, lead=.6, pipe=.35, stab=.6, rev=.85, hats=.2, fx=.4, pad=.7)

def circus_groove():
    """Swung ghetto-house 128: the clown horn IS the bass hook; G blues."""
    s = Song(128, 40, .6, "G1"); rg = range; full = [*rg(0, 16), *rg(24, 40)]
    kicks(s, full, drive=3.4); tops(s, [*rg(0, 16)], sh=1.2); tops(s, rg(24, 40), rd=.5, sh=1.2); tops(s, rg(16, 22), cl=.8, oh=.5)
    congas(s, [*rg(0, 23), *rg(24, 40)], ["..hS..H.l.hS.LL.", "..hS..HLl.hS.HlS"], 1.1)
    riff = [["G1@0:2 G2@3:1 G1@6:1 Bb1@8:1 C2@10:1 Db2@11:1 C2@12:1 Bb1@14:1 G1@15:1", "G1@0:2 G2@3:1 F1@6:1 G1@7:2 D2@10:1 F2@11:1 D2@12:1 Bb1@14:1 F1@15:1"]]
    for b in [*full, *rg(18, 22)]:
        for n, st, l in line(riff[0][b % 2]): s.add("bass", bass(n, l * s.st * .85, 330, 2600, 2.1, .075, .5), b * 16 + st, 1)
    call = phrase(["D3@2:1 D3@3:2 F3@6:1 D3@7:3", "G3@2:1 F3@3:1 D3@4:1 C3@6:1 Db3@7:1 D3@8:4", "D3@2:1 D3@3:2 F3@6:1 D3@7:3", "Bb3@2:2 G3@4:2 F3@6:1 Db3@7:1 C3@8:2 G2@11:5"])
    for st0 in (8, 12, 24, 28, 32, 36):
        for n, st, l in call: s.add("honk", honk(n, l * s.st * .85, 9 if l == 5 else (1.5 if l > 2 else 0), 5.), st0 * 16 + st, 1)
    ans = phrase(["G4@11:1 Bb4@12:1 Db5@13:1 D5@14:2", "F5@11:1 D5@12:1 Db5@13:1 Bb4@14:2", "G4@11:1 Bb4@12:1 Db5@13:1 D5@14:2", ""])
    for st0 in (4, 12, 16, 20, 24, 28, 32, 36):
        for n, st, l in ans: s.add("pipe", pipe(n, l * s.st * .8), st0 * 16 + st, 1)
    for b in [*rg(0, 16), *rg(24, 40)]:
        for st in ((3, 10) if b % 2 == 0 else (3, 7, 10)): s.add("stab", stab(["G3", "Bb3", "D4", "F4"] if b % 4 != 3 else ["C4", "Eb4", "G4", "Bb3"], .11, 900, 5000), b * 16 + st, 1)
    for b in rg(32, 40):
        for i, n in enumerate(("G5", "D5", "Bb4", "D5") * 4): s.add("pipe", pipe(n, .7 * s.st), b * 16 + i, .28)
    for b in rg(24, 40, 2): s.add("vox", shout("G3", .13, "a"), b * 16 + 20, .9)
    s.add("honk", honk("G3", 14 * s.st, 26, 9.), 23 * 16, 1); build(s, 20, 3); hits(s, 0, 8, 24, 32)
    send(s, "honk", g=.15, dly=.15); send(s, "pipe", g=.4, dly=.5); send(s, "stab", g=.35, dly=.5); send(s, "clap", g=.2, dur=.7); send(s, "vox", g=.4, dly=.5); send(s, "perc", g=.15, dur=.7)
    return s, dict(kick=-12, bass=-13.5, honk=-14.5, pipe=-18, stab=-19.5, hats=-20, clap=-18.5, perc=-20.5, vox=-20, fx=-21, rev=-22.5), dict(bass=.75, honk=.35, pipe=.3, stab=.5, rev=.8, hats=.2, fx=.4)

# ============ REY DEL ECLIPSE (Corte del Eclipse)
CHANT = ["D3@0:5 D3@6:2 Eb3@8:3 D3@12:4", "D3@0:5 F3@6:2 Eb3@8:3 C3@12:4", "D3@0:5 D3@6:2 A3@8:3 G3@12:4", "F3@0:3 Eb3@4:3 D3@8:7"]
def eclipse_mass():
    """Monks over acid techno 136: chant asks, 303 answers; D phrygian."""
    s = Song(136, 40, .54, "D1"); s.kf = hz("G1"); rg = range; full = [*rg(0, 16), *rg(24, 40)]
    kicks(s, full, drive=3.6); tops(s, rg(0, 8), ch=.7); tops(s, rg(8, 16), rd=.5); tops(s, rg(24, 40), rd=1.); rumble(s)
    for st0 in (0, 4, 8, 12, 16, 20, 24, 28, 32, 36):
        big = st0 >= 24 or 16 <= st0 < 24
        for n, st, l in phrase(CHANT):
            if st0 in (0,) and st >= 32 and False: continue
            m = NOTE[n[:-1]] + 12 * (int(n[-1]) + 1); d = l * s.st
            s.add("vox", choir(m, d, "o"), st0 * 16 + st, 1); s.add("vox", choir(m - 12, d, "o", 5), st0 * 16 + st, .7)
            if big: s.add("vox", choir(m + 7 if n not in ("A3",) else m + 5, d, "a", 6), st0 * 16 + st, .6)
    for b in full:
        for st, n, l in ((2, "D2", 1.5), (3, "D1", .7), (6, "D2", 1.2), (10, "D2", 1.5), (11, "D1", .7), (14, "C2" if b % 4 == 1 else "Eb2" if b % 4 == 3 else "D2", 1.5)): s.add("bass", bass(n, l * s.st, 300, 1500, 1.2, .07), b * 16 + st, 1)
    p = ["0! . . 12~ 0 0! . 1~ 0 . 12! 0 3~ 1 0! .", "0! . . 12~ 0 0! . 3~ 5 . 6!~ 5 3~ 1 0! 12"]
    acid(s, "acid", [*rg(4, 16), *rg(20, 40)], p, "D2", s.curve([(0, 150), (4, 150), (16, 800), (20, 200), (24, 2600), (24.01, 450), (40, 1500)]), 3.7, 6., 1., 2.7, .12)
    for b in [*rg(8, 16), *rg(24, 40)]:
        for st in (0, 3, 6): s.add("stab", stab(["D3", "A3", "D4", "F4"] if b % 2 == 0 else ["Eb3", "Bb3", "Eb4", "G4"], .2, 900, 5000, .09), b * 16 + st + (8 if b % 2 else 0), .9)
    congas(s, [*rg(8, 16), *rg(24, 40)], ["l..h..S.l..h.Hl."], .8)
    build(s, 20, 4); hits(s, 0, 8, 16, 24, 32); send(s, "vox", g=.55, dur=3.2, dly=.15); send(s, "acid", g=.12, dly=.35); send(s, "stab", g=.5, dly=.4, dur=2.5); send(s, "clap", g=.25, dur=1.2); send(s, "perc", g=.2)
    return s, dict(kick=-12.5, bass=-17, rumble=-21.5, vox=-14.5, acid=-14, stab=-19, hats=-20.5, clap=-19.5, perc=-23, fx=-21, rev=-20.5), dict(bass=.95, rumble=1., vox=.45, acid=.6, stab=.6, rev=.85, hats=.2, fx=.4)

CORONA = ["C#5@0:3 C#5@3:3 C#5@6:2 B4@8:2 A4@10:2 G#4@12:2 A4@14:2", "F#4@0:3 F#4@3:3 A4@6:2 C#5@8:2 F#5@10:2 E5@12:2 C#5@14:2", "D5@0:3 D5@3:3 D5@6:2 C#5@8:2 B4@10:2 A4@12:2 B4@14:2", "C#5@0:3 C#5@3:3 G#4@6:2 F4@8:2 G#4@10:2 C#5@12:2 F5@14:2",
          "C#5@0:3 C#5@3:3 C#5@6:2 B4@8:2 A4@10:2 G#4@12:2 A4@14:2", "F#5@0:3 F#5@3:3 E5@6:2 C#5@8:2 E5@10:2 F#5@12:2 A5@14:2", "A5@0:3 F#5@3:3 D5@6:2 F#5@8:2 A5@10:2 B5@12:2 A5@14:2", "G#5@0:3 G#5@3:3 F5@6:2 C#5@8:7"]
def eclipse_corona_rave():
    """Dark trance 142: rolling bass and a hands-up lead; F# minor with a major V."""
    s = Song(144, 40, .5, "F#1"); rg = range; full = [*rg(0, 16), *rg(24, 40)]
    roots = ["F#1", "F#1", "D1", "C#1"] * 2; chs = [["F#3", "A3", "C#4"], ["F#3", "A3", "C#4"], ["F#3", "A3", "D4"], ["F3", "G#3", "C#4"]] * 2
    kicks(s, full, drive=4.2, dur=.27); tops(s, rg(0, 8), sh=.7); tops(s, rg(8, 16), rd=.4); tops(s, rg(24, 40), rd=.9)
    for b in full:
        m = NOTE[roots[b % 8][:-1]] + 24
        for st in rg(16):
            if st % 4: s.add("bass", bass(m + (12 if m < 30 or st % 4 == 3 else 0), .8 * s.st, 300, 1900, 1.3, .055), b * 16 + st, (0, .85, 1, .9)[st % 4])
    mel = phrase(CORONA)
    for st0 in (8, 24, 32):
        for n, st, l in mel:
            m = NOTE[n[:-1]] + 12 * (int(n[-1]) + 1); d = l * s.st * .9
            s.add("lead", supersaw(m, d, 2600, 6500, .15, .5, .013), st0 * 16 + st, 1); s.add("lead", supersaw(m - 12, d, 2000, 4000, .12, .5, .01, 5), st0 * 16 + st, .55)
    for b in [*rg(0, 8), *rg(16, 24), *rg(32, 40)]:  # arpeggio
        c = chs[b % 8]; m = [NOTE[x[:-1]] + 12 * (int(x[-1]) + 1) for x in c]
        for i in rg(16): s.add("arp", supersaw(m[(0, 1, 2, 1, 2, 0, 1, 2)[i % 8]] + (12 if i % 3 else 24), .8 * s.st, 900, 4200, .05, 1.3, .006, 3), b * 16 + i, .9 if i % 3 == 0 else .6, .4 if i % 2 else -.4)
    s.b["arp"] = svf_loop(s.b["arp"], s.curve([(0, 700), (8, 6000), (16, 500), (23.5, 9000), (24, 3000), (40, 9000)]), 1.1)
    low = [["F#2", "C#3", "A3"], ["F#2", "C#3", "A3"], ["D3", "F#3", "A3"], ["C#3", "F3", "G#3"]]
    for b in rg(16, 24):
        for c in low[b % 4]: s.add("vox", choir(c, 15 * s.st, "a" if b > 19 else "o", 6, .08, .25), b * 16, 1)
    for b in rg(24, 40):
        for c in low[b % 4][:2]: s.add("vox", choir(c, 6 * s.st, "o", 5), b * 16, .8)
    for b in [*rg(8, 16), *rg(24, 40)]:
        for st in (2, 6, 10, 14): s.add("stab", stab(chs[b % 8], .12, 1500, 6000), b * 16 + st, 1)
    build(s, 20, 4); hits(s, 0, 8, 16, 24, 32); send(s, "lead", g=.3, dly=.28, dur=2.2); send(s, "arp", g=.3, dly=.4); send(s, "vox", g=.6, dur=3.2); send(s, "stab", g=.3); send(s, "clap", g=.25, dur=1.)
    return s, dict(kick=-12, bass=-15, lead=-13, arp=-18, vox=-17, stab=-20.5, hats=-20.5, clap=-19.5, fx=-21, rev=-20.5), dict(bass=.85, lead=.6, arp=.5, vox=.5, stab=.6, rev=.85, hats=.2, fx=.4)

ALL = dict(orbital_a=orbital_acid, orbital_b=orbital_hoover, ringmaster_a=circus_punchis, ringmaster_b=circus_groove, king_a=eclipse_mass, king_b=eclipse_corona_rave)
