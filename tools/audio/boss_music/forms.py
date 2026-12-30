"""Song forms. Each one rebuilds the minute from the 40-bar template: groove 0-8, hook 8-16, break 16-24, full 24-40."""
import numpy as np
import rave
from rave import *
from rave import _svf
DR = {"kick", "clap", "hats", "perc"}; LEAD = {"lead", "layer", "tease", "riff", "honk", "pipe", "vox", "vox2", "acid2", "lead2"}; LOW = {"bass", "sub"}
KEEP = {"sig", "anvil", "quench", "vox2"}  # these still sound inside a silence
class S:
    def __init__(self, src, n, **o): self.src, self.n, self.o = src, n, o
def pre(k): return [S(0, k)] if 0 < k <= 8 else [S(0, 8), S(24, k - 8, mute=LEAD)] if k > 8 else []
def tail(H): return [S(24, 4)] if H == 4 else []
def xtra(H): return 0 if H == 4 else 4

def roll(x, H): return pre(4 + x + xtra(H)) + [S(8, 8), S(24, 8, mute=LEAD), S(32, 8, hit=1)] + tail(H)
def fake(x, H): return pre(4 + x) + [S(8, 8), S(20, 4, rise=1, snares=1), S(24, 4, only=LEAD | {"arp"}, lpf=(450, 1500), gap=1, gain=.6), S(28, 4, hit=1), S(32, 8)]
def stop(x, H): return pre(4 + x + xtra(H)) + [S(8, 8, hole=[(3, 12, 16), (7, 8, 16)]), S(24, 8, hole=[(1, 14, 16), (3, 8, 16), (7, 12, 16)]), S(32, 8, hole=[(3, 8, 16), (5, 14, 16)])] + tail(H)
def half(x, H): return pre(8 + x) + [S(8, 8), S(24, 8, drums="half", hit=1), S(32, 8)]
def under(x, H): return pre(4 + x + xtra(H)) + [S(8, 8), S(24, 8, lpf=(9000, 230)), S(32, 8, lpf=(230, 17000))] + tail(H)
def solo_drums(x, H): return pre(x) + [S(8, 8), S(24, 8), S(24, 8, drums="solo", only={"perc", "sig", "anvil"}), S(32, 8, hit=1)]
def stutter(x, H): return [S(0, 4), S(8, 8), S(24, 8), S(32, 2, stutter=1), S(32, 8, hit=1)] + pre(2 + x)
def naked(x, H): return [S(24, 4, only=LEAD | {"arp", "acid"}, soft=1), S(28, 4, hit=1)] + pre(4 + x + xtra(H)) + [S(8, 8), S(32, 8)] + tail(H)
def double(x, H): return [S(0, 4), S(22, 2, rise=1), S(24, 8, hit=1)] + pre(4 + x + xtra(H)) + [S(22, 2, snares=1), S(32, 8, hit=1)] + tail(H)
def tape(x, H): return [S(0, 4), S(8, 8), S(24, 8, tape=1), S(None, 1, sink=1), S(0, 1, only={"kick"}), S(32, 8, hit=1)] + pre(2 + x)
def ramp(x, H): return [S(0, 4), S(8, 8), S(16, 4, drums="ramp", rise=1), S(24, 8, hit=1), S(32, 8)] + pre(x)
def deep(x, H): return pre(4 + x + xtra(H)) + [S(8, 8), S(16, 8, drums="heart"), S(24, 8)] + tail(H)
def fall(x, H): return [S(32, 8, hit=1), S(24, 8), S(8, 8), S(4, 4)] + pre(4 + x)
def answer(x, H): return pre(4 + x + xtra(H)) + [S(8, 8), S(24, 8, alt=1), S(32, 8, hit=1)] + tail(H)

FORM = dict(orbital=(roll, under, stop), ringmaster=(answer, tape, fake), king=(naked, deep, double), corsair=(stop, half, ramp), mother_leech=(solo_drums, fall, roll), borer=(fake, tape, solo_drums),
            midnight=(answer, deep, stutter), oracle=(naked, half, fake), dredger=(double, fall, stutter), fortress=(roll, under, ramp), medusa=(under, naked, roll), forge=(half, deep, solo_drums),
            singular=(tape, fall, answer), source=(stutter, half, stop), mirror=(double, under, fake), ship_echo=(naked, tape, ramp))
LONG = {"corsair_1", "corsair_2", "corsair_3", "ringmaster_2", "ringmaster_3", "king_3"}  # eight-bar melodies

def drum_part(s, kind, bar, n):
    k = lambda st, g=1.: s.kick(st, g, **s.kd); u = 4 / 3 if s.trip else 1
    for i in range(n):
        q = (bar + i) * 16
        if kind == "half":
            k(q); s.add("clap", clap(.16), q + 8, 1.2)
            if i % 2: k(q + 10, .85)
            if i % 4 == 3: k(q + 13.333 if s.trip else q + 14, .7)
            for j in range(12 if s.trip else 16):
                if j % 2 == 0: s.add("hats", hat(.03), q + j * u, .7 if j % 4 else .4, .25)
            s.add("hats", ohat(.13), q + 14 if not s.trip else q + 13.333, .8)
        elif kind == "heart":
            k(q, .8); k(q + 2.667 if s.trip else q + 3, .55)
        elif kind == "ramp":  # quarter, eighth, sixteenth: only the kick accelerates
            step = 4 if i < n / 2 else 2 if i < n * 3 / 4 else 1
            for j in range(0, 16, step):
                if i == n - 1 and j >= 12: break
                k(q + j, 1 if step > 1 else .55 + .03 * j)
        elif kind == "solo":
            for j in ((0, 3, 6, 10, 12), (0, 4, 7, 10), (0, 3, 6, 8, 11, 14), (0, 2, 4, 6, 8, 10, 12, 13, 14, 15))[i % 4]: k(q + (round(j * .75) * u if s.trip else j), 1 if j % 4 == 0 else .85)
            for j in (4, 12): s.add("clap", clap(), q + j, 1.1)
            for j, f in (((2, 240), (5, 180), (7, 180), (9, 240), (13, 140), (15, 180)), ((1, 180), (3, 240), (6, 300), (9, 300), (11, 180), (14, 140)))[i % 2]: s.add("perc", conga(f, .16, .25), q + (round(j * .75) * u if s.trip else j), 1.1, .5 if j % 2 else -.5)
            if i % 4 == 3 and not s.trip:
                for j in range(8, 16): s.add("clap", snare(), q + j, .35 + .08 * (j - 8))
            for j in range(12 if s.trip else 16): s.add("hats", hat(.025), q + j * u, (.8, .3, .55, .45)[j % 4], -.2)

def arrange(s, form, shout_note="A3"):
    T_, K_, L, N = s.b, sorted(s.kicks), s.L, 60 * SR; assert sum(g.n for g in form) == s.bars, (form, sum(g.n for g in form), s.bars)
    s.b = {k: np.zeros((2, N)) for k in T_ if k != "fx"}; s.kicks, s.n = [], N; pos = 0; sb = 16 * s.st; todo = []
    for gi, g in enumerate(form):
        o, p, m = g.o, int(round(pos * L)), int(round((pos + g.n) * L)) - int(round(pos * L)); prev = form[gi - 1]; nxt = form[(gi + 1) % len(form)]
        if g.src is not None:
            a = int(round(g.src * L)); mute = set(o.get("mute", ())) | ({"kick", "clap", "hats"} if "drums" in o else set())
            on = lambda b: b not in mute and ("only" not in o or b in o["only"])
            env = np.ones(m); steps = lambda bar, st: int((bar * 16 + st) * s.st * SR)
            for b, i, j in o.get("hole", []): env[steps(b, i):steps(b, j)] = 0
            if o.get("gap"): env[-steps(0, 4):] = 0
            env = np.convolve(env, np.ones(221) / 221, "same"); env[:110] = env[-110:] = 1
            alt = np.ones(m)
            if o.get("alt"):
                for b in range(1, g.n, 2): alt[steps(b, 0):steps(b, 12)] = 0  # odd bars: no floor under the melody
                alt = np.convolve(alt, np.ones(221) / 221, "same")
            for b, x in T_.items():
                if b == "fx" or not on(b): continue
                y = x[:, a:a + m].copy()
                if y.shape[1] < m: y = np.pad(y, ((0, 0), (0, m - y.shape[1])))
                if prev.src is None or prev.src + prev.n != g.src or prev.o or o: y[:, :60] *= np.linspace(0, 1, 60)
                if nxt.src is None or g.src + g.n != nxt.src or nxt.o or o: y[:, -300:] *= np.linspace(1, 0, 300)
                if b not in KEEP: y *= env
                y *= o.get("gain", 1)
                if o.get("alt") and b in {"kick", "clap", "bass", "sub"}: y *= alt
                if "lpf" in o and b != "kick":
                    f0, f1 = o["lpf"]; u = np.minimum(np.arange(m) / m / (.75 if f1 > f0 else 1), 1); fc = f0 * (f1 / f0) ** u
                    if b not in LOW: y = np.stack([_svf(c, fc, 1.1, 0) for c in y])
                if o.get("stutter"):
                    z = np.zeros_like(y); q = 0.
                    for ln in [4, 4, 2, 2, 2, 2] + [1] * 8 + [.5] * 16:
                        i, k = int(q * s.st * SR), int(ln * s.st * SR); c = y[:, :k].copy(); c[:, -80:] *= np.linspace(1, 0, 80); k = min(k, m - i); z[:, i:i + k] = c[:, :k] * (1 if ln > .5 else .8); q += ln
                    y = z
                if o.get("tape"):
                    k = int(L); sp = np.linspace(1, 0, k) ** .8; idx = m - k + np.cumsum(sp); y[:, -k:] = np.stack([np.interp(idx, np.arange(m), c) for c in y]) * np.minimum(sp * 6, 1)
                s.b[b][:, p:p + m] += y
            if on("kick") and not o.get("stutter"):
                for t, v in K_:
                    d = t - g.src * sb
                    if -.001 <= d < g.n * sb - .001:
                        i = min(int(max(d, 0) * SR) + 200, m - 1)
                        if env[i] > .5 and alt[i] > .5 and not (o.get("tape") and d > (g.n - .8) * sb): s.kicks.append((pos * sb + d, v))
        todo.append((pos, g)); pos += g.n
    s.cut = (99, 99)
    for pos, g in todo:
        o, q = g.o, pos * 16
        if "drums" in o: drum_part(s, o["drums"], pos, g.n)
        if o.get("hit"): s.add("fx", crash(), q, .7); s.add("fx", impact(), q, .4)
        if o.get("rise"): s.add("fx", riser(g.n * sb), q, .9)
        if o.get("sink"): s.add("fx", impact(), q, .8); s.add("fx", sink(s.kf * 4 and int(round(69 + 12 * np.log2(s.kf * 4 / 440))), sb * .9, 24), q, .5)
        if o.get("snares"):
            for i in range(g.n * 16 - (2 if g.n > 2 else 0)):
                u = i / (g.n * 16)
                if (u < .5 and i % 4) or (u < .75 and i % 2): continue
                s.add("clap", snare(), q + i, .25 + .5 * u)
        if o.get("stutter"):
            for i in (0, 4, 8, 10, 12, 14): s.kicks.append((s.raw(q + i), .9))
        for b, i, j in o.get("hole", []):
            if j - i >= 4: s.add("vox2", shout(shout_note, .11, "e" if b % 2 else "a"), q + b * 16 + j - 2, .9)
    for f, a, k in s.defer: f(s, *a, **k)

INFO = {"roll": "Sin caída: nunca para, solo entran y salen capas.", "fake": "Falso drop: sube, promete y se queda en nada; el golpe llega después.", "stop": "Sin caída larga: parones secos de medio compás.",
        "half": "El drop cae a medio tiempo, pesado, y luego recupera la velocidad.", "under": "Se hunde bajo el agua sin parar el bombo y vuelve a salir.", "solo_drums": "En vez de caída, un solo de batería.",
        "stutter": "Se traba como un disco rayado y suelta el golpe.", "naked": "Empieza con la melodía sola y no tiene caída.", "double": "Dos subidas cortas y dos golpes distintos.",
        "tape": "Se frena como una cinta que se apaga, silencio y arranca de golpe.", "ramp": "El bombo se acelera hasta volverse redoble.", "deep": "Caída larga y profunda, solo con latidos.",
        "fall": "Al revés: empieza arriba y se va desarmando.", "answer": "Pregunta y respuesta: el piso desaparece un compás sí y uno no."}
def build_song(k):
    import bosses
    s, lv, dp = bosses.ALL[k](); b, p = k.rsplit("_", 1); arrange(s, FORM[b][int(p) - 1](s.bars - 32, 8 if k in LONG else 4), bosses.tri(bosses.H[b][1][0])[0] if k != "orbital_3" else "A3")
    if k in ("midnight_1", "midnight_3"): lv["sig"] = -26
    lv = {**dict(vox2=-19, fx=-21, clap=-19, perc=-21, hats=-20.5), **lv}
    if FORM[b][int(p) - 1] is solo_drums: lv["perc"] = max(lv["perc"], -18)
    return s, {x: lv.get(x, -20) for x in s.b}, dp
