"""Backdrops of the new factions (Juan chose them on 2026-12-24), split in layers like those of scenes.py:
miners, carnival, clockmakers, eclipse and signal. Run export_backdrops.py after a change.
"""
from engine import *

# Nebula colours, dark to light.
SKIES = {
    "quarry_moon": ["#070605", "#15110c", "#251e14", "#3a2f1e"],
    "cut_asteroid": ["#05070b", "#0d131c", "#18212e", "#283444"],
    "ferris_wheel": ["#08040a", "#180a18", "#2a1226", "#421c34"],
    "tent_moon": ["#060512", "#100c26", "#1e163c", "#302254"],
    "armillary": ["#05070f", "#0c1222", "#161f36", "#25304a"],
    "dial_world": ["#080706", "#16130f", "#26211a", "#3a3228"],
    "black_crown": ["#040405", "#0c0c10", "#17171e", "#26262f"],
    "obsidian_palace": ["#060504", "#12100c", "#201b14", "#322a1e"],
    "antenna_moon": ["#06040b", "#110a1c", "#1e1230", "#301c48"],
    "broken_image": ["#050608", "#0f1116", "#1b1e26", "#2b303a"],
}
STONE = ["#0e0b0a", "#2c2620", "#5a4e3e", "#92805f", "#c8b48a", "#f0e2ba"]
YELLOW = ["#2a1c02", "#5a4004", "#92700a", "#c89c10", "#f0c81c", "#fff08a"]
IRON = ["#0e0f12", "#1c1e24", "#2e3138", "#464a54", "#646a76", "#8c94a2"]
RED = ["#2e0410", "#5e0a20", "#981432", "#cc2244", "#f0446a", "#ff94a8"]
CREAM = ["#2c2018", "#5c4630", "#947850", "#c8b080", "#ecd8b0", "#fffbea"]
PLUM = ["#180a2a", "#301450", "#4e2278", "#6e36a0", "#9254c4", "#c08ae8"]
BRASS = ["#1c1006", "#4a2c0c", "#8a5a16", "#ba8428", "#e0b04a", "#ffe49a"]
IVORY = ["#221c16", "#5c4e3a", "#988462", "#ccb88e", "#eadcb8", "#fffaea"]
OBS = ["#050507", "#101016", "#1c1c27", "#30303f", "#50505f", "#8a8a9c"]
GOLD = ["#1c1206", "#4a3412", "#8a6a2c", "#c8a458", "#ead090", "#fff6d8"]
SCREEN = ["#101216", "#2f333a", "#50565f", "#7a828c", "#a8b0b8", "#dce2e6"]
LIGHT = np.array([-.56, -.52, .64])
ROMAN = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"]

def tone(v, cols): return ramp(np.array([[v]], np.float32), cols, 8)[0, 0]


def polys(im, items, clip=None):
    """Paints [(points, colour, [line width])] in order, in one go."""
    rgb = Image.new("RGB", (W, H)); al = Image.new("L", (W, H)); a, b = Pen(ImageDraw.Draw(rgb)), Pen(ImageDraw.Draw(al))
    for it in items:
        p, c = it[0], it[1]; c = hx(c) if isinstance(c, str) else c; c = tuple(int(x) for x in np.clip(c, 0, 255))
        if len(it) > 2: a.line(p, fill=c, width=it[2]); b.line(p, fill=255, width=it[2])
        else: a.polygon(p, fill=c); b.polygon(p, fill=255)
    m = np.asarray(al) > 127
    put(im, m if clip is None else m & clip, np.asarray(rgb, np.float32))


def bulbs(im, pts, col, glow=None, r=7, s=2):
    if glow:
        for x, y in pts: 
            x0, y0 = int(x) + PAD, int(y) + PAD; k = int(r * 2)
            if not (k < x0 < W - k and k < y0 < H - k): continue
            box = np.s_[y0 - k:y0 + k + 1, x0 - k:x0 + k + 1]; d = np.hypot(XX[box] - x, YY[box] - y)
            im[box] += (np.floor(np.clip(1 - d / r, 0, 1) * 4) / 4 * .45)[..., None] * hx(glow)
    lights(im, pts, col, s)


def barge(im, x, y, s, cols, trim, light):
    """Small cargo ship seen from the side."""
    r = lambda a, b, c, d: [(x + a * s, y + b * s), (x + c * s, y + b * s), (x + c * s, y + d * s), (x + a * s, y + d * s)]
    it = [(r(-30, -3, 26, 4), tone(.42, cols)), (r(-30, -3, 26, -1), tone(.7, cols)), ([(x + 26 * s, y - 3 * s), (x + 34 * s, y + s), (x + 26 * s, y + 4 * s)], tone(.55, cols)), (r(-34, -5, -26, 5), tone(.3, cols)), (r(-26, -12, -18, -3), tone(.6, cols)), (r(-26, -12, -18, -10), tone(.85, cols))]
    for i in range(5): it += [(r(-15 + 8 * i, -9, -9 + 8 * i, -3), tone(.5, trim)), (r(-15 + 8 * i, -9, -9 + 8 * i, -7), tone(.85, trim))]
    polys(im, it); lights(im, [(x - 24 * s, y - 8 * s), (x - 21 * s, y - 8 * s), (x + 28 * s, y)], light, 1)
    g = np.clip(1 - np.abs(YY - y) / (4 * s), 0, 1) * (XX < x - 34 * s) * np.exp(-np.maximum(x - 34 * s - XX, 0) / (9 * s)); add(im, g * .8, light, 5)


def tent(it, bl, x, y, w, h, A, B, flag, n=7, dim=1.):
    """Round striped tent; bl collects the bulbs of its eaves."""
    X = [x + w * math.sin((i / n - .5) * math.pi) for i in range(n + 1)]
    for i in range(n):
        k = (A if i % 2 else B); lit = (.74 - .5 * abs((i + .5) / n - .3) * 1.3) * dim; a, b = X[i], X[i + 1]
        it.append(([(a, y), (b, y), (b, y + h * .42), (a, y + h * .42)], tone(lit * .72, k)))
        it.append(([(x + (a - x) * .04, y - h), (x + (b - x) * .04, y - h), (x + (b - x) * .5, y - h * .42), (x + (b - x) * 1.12, y + 1), ((a + b) / 2 + ((a + b) / 2 - x) * .12, y + h * .09), (x + (a - x) * 1.12, y + 1), (x + (a - x) * .5, y - h * .42)], tone(lit, k)))
        bl.append((x + (a - x) * 1.12, y + 1))
    it += [([(x - w * .14, y + h * .42), (x, y + h * .1), (x + w * .14, y + h * .42)], "#12060c"), ([(x, y - h), (x, y - h * 1.32)], CREAM[3], 1), ([(x, y - h * 1.32), (x + h * .26, y - h * 1.24), (x, y - h * 1.16)], flag)]


def body(im, cx, cy, rx, ry, cols, seed, relief=5., scale=60, craters=(), wob=0., amb=.05, rim=None, levels=12, albedo=.25, extra=None, spin=0.):
    """Moon or asteroid with real relief: a height field lit from the upper left. Returns (mask, light, height)."""
    dx, dy = XX - cx, YY - cy; th = np.arctan2(dy, dx); k = np.ones_like(XX)
    if wob:
        r = np.random.RandomState(seed)
        for n in range(2, 9): k += wob / n ** .8 * r.uniform(.4, 1) * np.cos(n * th + r.uniform(0, 6.3))
    c, s = math.cos(spin), math.sin(spin); u, v = (dx * c + dy * s) / (rx * k), (-dx * s + dy * c) / (ry * k); d = np.hypot(u, v); m = d < 1
    z = np.sqrt(np.clip(1 - d * d, 0, 1)); R = min(rx, ry); h = z * R; f = fbm(scale, seed, 1., 5); g = (f - .5) * relief * 2.4 + (fbm(scale * .3, seed + 9, 1., 3) - .5) * relief * .8
    for x, y, q in craters:
        w = math.sqrt(max(.05, 1 - x * x - y * y)); a = math.atan2(y, x); px, py = dx - x * rx, dy - y * ry
        e = np.hypot((px * math.cos(a) + py * math.sin(a)) / w, -px * math.sin(a) + py * math.cos(a)) / (q * R); dep = q * R * .38
        g = g + np.where(e < 1, (e * e - 1) * dep, 0) + np.exp(-((e - 1) / .2) ** 2) * dep * .32
    if extra is not None: g = g + extra
    H = h + g; gy, gx = np.gradient(H); n = np.sqrt(gx * gx + gy * gy + 1); lit = (-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) / n
    bx, by = np.gradient(h)[::-1]; base = (-bx * LIGHT[0] - by * LIGHT[1] + LIGHT[2]) / np.sqrt(bx * bx + by * by + 1)
    lit = np.clip(lit, 0, 1) * np.clip(base * 2.4 + .25, 0, 1); lit = np.where(d > .985, lit * .9, lit)
    put(im, m, ramp(amb + lit * (1 - albedo + albedo * 1.6 * f), cols, levels))
    if rim:
        o = (d - 1) * R; add(im, np.clip(1 - o / 14, 0, 1) * (o > 0) * np.clip(.3 - (dx * .6 + dy * .55) / np.maximum(np.hypot(dx, dy), 1), 0, 1) * .32, rim, 10)
    return m, lit, g


def crater_field(seed, n, lo, hi, avoid=lambda x, y: False):
    r = np.random.RandomState(seed); P = []
    for _ in range(n * 12):
        x, y, q = r.uniform(-.9, .9), r.uniform(-.9, .9), lo + (hi - lo) * r.rand() ** 3
        if math.hypot(x, y) + q < .97 and not avoid(x, y) and all(math.hypot(x - a, y - b) > (q + c) * .95 for a, b, c in P): P.append((x, y, q))
        if len(P) == n: break
    return P


def bolt(a, b, n):
    return [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for t in np.linspace(0, 1, n)]


def swag(a, b, sag, n=14):
    """Points of a hanging string."""
    return [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t + sag * math.sin(t * math.pi)) for t in np.linspace(0, 1, n)]


def disc(x, y, a, b=None, n=18):
    return [(x + a * math.cos(t), y + (b or a) * math.sin(t)) for t in np.linspace(0, math.tau, n)]


def quarry_moon(new):
    im = new("main", .2); cx, cy, R = 706, 262, 164
    n = np.array([-.36, -.44, .82]); n /= np.linalg.norm(n); a = np.cross([0, 1., 0], n); a /= np.linalg.norm(a); b = np.cross(n, a); q = .5; a, b = a * math.cos(q) + b * math.sin(q), b * math.cos(q) - a * math.sin(q)
    x0, y0 = PAD + cx - R - 4, PAD + cy - R - 4; box = np.s_[y0:y0 + 2 * R + 8, x0:x0 + 2 * R + 8]; X, Y = (XX[box] - cx) / R, (YY[box] - cy) / R
    TOP, DH, W0, DW, N = .87, .13, .6, .084, 6
    def solid_at(z):
        h = X * n[0] + Y * n[1] + z * n[2]; u = X * a[0] + Y * a[1] + z * a[2]; v = X * b[0] + Y * b[1] + z * b[2]
        lv = np.clip(np.floor((TOP - h) / DH), -1, 99); w = np.where(lv < 0, W0 + .03, W0 - lv * DW); s = (np.maximum(np.abs(u), np.abs(v)) < w) & (np.hypot(u, v) < w * 1.27) & (lv < N)
        return (X * X + Y * Y + z * z < 1) & ~s, h, u, v
    Z = np.full_like(X, -9); step = .004
    for z in np.arange(1, -1, -step):   # march from the viewer into the moon
        s, *_ = solid_at(z); Z = np.where((Z < -5) & s, z, Z)
    hit = Z > -5; _, h, u, v = solid_at(Z); skin = hit & (np.sqrt(np.clip(1 - X * X - Y * Y, 0, 1)) - Z < step * 1.6)
    M = np.zeros((H, W), bool); M[box] = hit; S = np.zeros((H, W), bool); S[box] = skin; full = lambda q, d=0.: (lambda o: (o.__setitem__(box, q), o)[1])(np.full((H, W), d, np.float32))
    tmp = im.copy(); away = lambda x, y: math.hypot(x + .32, y + .4) < .72; body(tmp, cx, cy, R, R, STONE, 12, 4, 60, crater_field(3, 34, .02, .12, away), rim="#ffe6b0"); put(im, ~(dist(cx, cy) < R) | S, tmp)
    # faces of the cut: floors look along n, walls along a or b
    k = np.floor((TOP - h) / DH + .06); fl = (TOP - h) / DH - np.floor((TOP - h) / DH); floor_ = (fl > .93) | (fl < .06) | (k >= N); wu = np.abs(u) > np.abs(v); L = np.array([-.35, -.75, .56])
    wall = np.where(wu, -np.sign(u) * (a @ L), -np.sign(v) * (b @ L)); corner = np.hypot(u, v) > (np.maximum(np.abs(u), np.abs(v)) * 1.2); wall = np.where(corner & (np.abs(np.abs(u) - np.abs(v)) < .16), (-np.sign(u) * (a @ L) - np.sign(v) * (b @ L)) * .7, wall)
    deep = np.clip(k / N, 0, 1); f = fbm(24, 5)[box]; shade = np.where(floor_, .8, .36 + .34 * wall) - deep * .46 + (f - .5) * .12 + np.where(floor_, 0, .05 * np.sin(h * 150))
    ore = ["#140b06", "#3a2110", "#6e441c", "#a87430", "#dcac58", "#ffe6a8"]; cut = np.zeros((H, W), bool); cut[box] = hit & ~skin; put(im, cut, ramp(full(np.clip(shade, .03, 1)), ore, 12))
    vein = full((np.abs(fbm(40, 8)[box] - .5 + h * .12) < .018) & ~floor_ & hit & ~skin) > .5; put(im, vein, hx("#ffd860"), .85)
    P2 = lambda U, V, HH: (cx + (a[0] * U + b[0] * V + n[0] * HH) * R, cy + (a[1] * U + b[1] * V + n[1] * HH) * R, a[2] * U + b[2] * V + n[2] * HH)
    def seen(p): i, j = int(p[1] - cy + R + 4), int(p[0] - cx + R + 4); return 0 <= i < X.shape[0] and 0 <= j < X.shape[1] and hit[i, j] and p[2] > Z[i, j] - .05
    edge, lamp = [], []
    for lv in range(N):
        w = W0 - lv * DW - (DW if lv < N - 1 else 0); g = TOP - (lv + 1) * DH + .004
        for i in range(240):   # rounded square: the lit rim of each bench
            t = math.tau * i / 240; c, s = math.cos(t), math.sin(t); r = min(w / max(abs(c), abs(s)), w * 1.27); p = P2(r * c, r * s, g)
            if r * r + g * g < .985 and seen(p): edge.append(p[:2]); (lamp.append((p[0], p[1] - 1)) if i % 24 == lv % 3 * 8 else None)
    lights(im, edge, "#ffdc98", 1); bulbs(im, lamp, "#fff6c8", "#ffb030", 7, 2)
    # bottom: lit pit with a drilling rig; ramps and trucks between benches
    w = W0 - N * DW + DW; bx, by, _ = P2(0, 0, TOP - N * DH); add(im, np.exp(-dist(bx, by) / 20) * .5 * M, "#ffae40", 7)
    polys(im, [([(bx - 9, by + 4), (bx - 2, by - 22)], IRON[5], 2), ([(bx + 9, by + 4), (bx + 2, by - 22)], IRON[3], 2)] + [([(bx - 8 + j, by - j * 4), (bx + 8 - j, by - j * 4 - 3)], IRON[4], 1) for j in range(6)] + [([(bx - 4, by - 26), (bx + 4, by - 26), (bx + 4, by - 20), (bx - 4, by - 20)], YELLOW[4]), ([(bx - 13, by + 2), (bx + 13, by + 2), (bx + 13, by + 7), (bx - 13, by + 7)], YELLOW[3])]); bulbs(im, [(bx, by - 28)], "#fff6c8", "#ffb030", 10, 2)
    for lv, U, V in ((0, .1, .55), (1, .46, -.1), (2, -.1, .38), (1, -.3, .46), (3, .29, .1)):
        x, y, z = P2(U, V, TOP - (lv + 1) * DH + .02); polys(im, [([(x - 5, y - 4), (x + 3, y - 4), (x + 3, y + 1), (x - 5, y + 1)], YELLOW[4]), ([(x + 3, y - 2), (x + 6, y - 2), (x + 6, y + 1), (x + 3, y + 1)], IRON[4]), ([(x - 5, y + 2), (x + 6, y + 2)], "#140b06", 1)])
    town = [(790 + x * 8 + y * 2, 318 + y * 7 - x * 3) for x in range(5) for y in range(5) if (x * 3 + y * 5) % 4]
    polys(im, [z for x, y in town for z in ((([(x - 2, y - 2), (x + 3, y - 2), (x + 3, y + 2), (x - 2, y + 2)]), "#2c2620"), ([(x - 2, y - 2), (x + 3, y - 2)], "#7a6644", 1))]); bulbs(im, town[::2], "#ffe9a0", "#ffae30", 5, 1)
    ship = (462, 104); barge(new("barge", .25), *ship, 1.15, IRON, YELLOW, "#fff0a0"); s = new("tubs", .23); e = P2(-W0 * .75, -W0 * .5, TOP - .12); Q = swag((ship[0] + 40, ship[1] + 8), (e[0], e[1]), 22, 13)
    polys(s, [(Q, IRON[3], 1)] + [z for x, y in Q[1:-1] for z in (([(x - 4, y), (x + 4, y), (x + 2, y + 5), (x - 2, y + 5)], YELLOW[3]), ([(x - 4, y), (x + 4, y)], YELLOW[5], 1))])
    r = np.random.RandomState(5); s = new("rocks", .27)
    for i in range(15): x, y, g = r.uniform(430, 560), 392 + r.normal(0, 36), 2 + 9 * r.rand() ** 2; body(s, x, y, g * 1.2, g, ["#0c0a09", "#2a231c", "#54483a", "#8a785c", "#c0aa80"], i, 1, 8, wob=.12, levels=6)


def cut_asteroid(new):
    im = new("main", .2); cx, cy = 236, 268; rock = ["#080b10", "#18202a", "#323e4a", "#5a6872", "#8e9a9c", "#ccd0c4"]; r = np.random.RandomState(4)
    ex, ey = cx + 34, cy - 22; hole = lambda x, y: math.hypot((x * 186 - 34) / 128, (y * 136 + 22) / 88) < 1
    m, lit, _ = body(im, cx, cy, 186, 136, rock, 21, 9, 70, crater_field(6, 30, .03, .17, hole), wob=.07, rim="#a8c0d0", spin=.12)
    s, c, q = 13, 13 * .866, 6.5; ore = ["#1a0f04", "#4a300c", "#8a6014", "#c8981c", "#f0cc50", "#fff2a8"]; it, lamp = [], []
    for w in range(-16, 17):   # painter's order: rows from the back to the front
        for v in range(-16, 17):
            if (w + v) % 2: continue
            x, y = ex + v * c, ey + w * q; e = math.hypot((x - ex) / 112, (y - ey) / 74) + r.uniform(-.05, .05)
            if e > 1: continue
            lv = min(5, int((1 - e) * 7.2)); y += lv * 9; gold = r.rand() < (.05 + .05 * lv); k = ore if gold else rock; j = r.uniform(-.04, .04); sh = .06 * lv if v < 0 else 0
            it += [([(x - c, y), (x, y + q), (x, y + q + 11), (x - c, y + 11)], tone(.5 - sh + j, k)), ([(x + c, y), (x, y + q), (x, y + q + 11), (x + c, y + 11)], tone(.2 + j, k)), ([(x, y - q), (x + c, y), (x, y + q), (x - c, y)], tone(.74 - sh * 1.4 + j, k)), ([(x - c, y), (x, y + q), (x + c, y)], tone(.92 - sh + j, k), 1)]
            if gold: it += [(disc(x, y - 1, 3, 2, 8), ore[5])]
            if r.rand() > .84: lamp.append((x, y - 3))
    e = np.hypot((XX - ex) / 128, (YY - ey - 4) / 90); put(im, m & (e < 1), hx("#10161e"), .55); polys(im, it, m)
    bulbs(im, lamp, "#fff6c0", "#ffb830", 11, 2)
    bw = [(ex, ey + 38), (ex - 5, ey + 30)]; polys(im, [([(ex - 14, ey + 44), (ex + 8, ey + 38), (ex + 8, ey + 28), (ex - 14, ey + 33)], YELLOW[3]), ([(ex - 14, ey + 33), (ex + 8, ey + 28), (ex + 4, ey + 25), (ex - 17, ey + 30)], YELLOW[5]), ([(ex + 4, ey + 27), (ex + 26, ey + 8), (ex + 40, ey + 20)], IRON[5], 3), (disc(ex + 41, ey + 24, 7), IRON[3]), (disc(ex + 41, ey + 24, 4), YELLOW[4])])   # excavator down in the pit
    g = []
    def tower(x, y0, y1):
        g.extend([([(x - 4, y1), (x - 2, y0)], IRON[4], 2), ([(x + 6, y1), (x + 4, y0)], IRON[2], 2)] + [([(x - 3, y), (x + 5, y + 8)], IRON[3], 1) for y in range(y0, y1 - 6, 8)] + [([(x + 5, y), (x - 3, y + 8)], IRON[4], 1) for y in range(y0, y1 - 6, 8)] + [([(x - 9, y1), (x + 11, y1), (x + 11, y1 + 5), (x - 9, y1 + 5)], IRON[2])])
    tower(150, 116, 214); tower(386, 160, 262); a, b = (132, 108), (408, 160)
    for k, v in ((0, .85), (10, .55)): g.append(([(a[0], a[1] + k), (b[0], b[1] + k)], tone(v, YELLOW), 2))
    P, Q = bolt(a, b, 25), bolt((a[0], a[1] + 10), (b[0], b[1] + 10), 25); g += [([P[i], Q[i + 1]], YELLOW[3], 1) for i in range(24)] + [([Q[i], P[i + 1]], YELLOW[2], 1) for i in range(0, 24)]
    g += [([(262, 144), (278, 147), (278, 156), (262, 153)], IRON[4]), ([(270, 154), (270, 196)], IRON[5], 1), ([(260, 196), (280, 196), (276, 210), (264, 210)], YELLOW[3]), ([(260, 196), (270, 189), (280, 196)], rock[4])]
    polys(im, g); bulbs(im, [(148, 104), (270, 160), (392, 150)], "#fffbe0", "#ffd040", 13, 2)
    s2 = new("barge", .13); barge(s2, 706, 150, 1.35, IRON, YELLOW, "#fff0a0"); P = swag((424, 172), (656, 156), -26, 17); s2 = new("tubs", .17)
    polys(s2, [(P, IRON[3], 1)] + [z for i, (x, y) in enumerate(P[1:-1]) for k in [5.5 - i * .17] for z in (([(x - k, y), (x + k, y), (x + k * .6, y + k), (x - k * .6, y + k)], YELLOW[3]), ([(x + k * .2, y), (x + k, y), (x + k * .6, y + k)], YELLOW[2]), ([(x - k * .8, y), (x - k * .1, y - k * .7), (x + k * .8, y)], rock[4 if i % 3 else 1] if i % 3 else ore[4]))])
    s2 = new("rocks", .27)
    for i in range(16): x, y, z = r.uniform(300, 480), 436 + r.normal(0, 26), 2 + 11 * r.rand() ** 2.5; body(s2, x, y, z * 1.2, z, rock[:5], i, 1.2, 9, wob=.13, levels=6)


def ferris_wheel(new):
    im = new("main", .2); cx, cy, R, sq = 716, 196, 130, .84; r = np.random.RandomState(3); top = 366
    d = np.hypot((XX - cx) / sq, YY - cy); add(im, np.exp(-np.abs(d - R) / 24) * .34 * (YY < 330), "#d03868", 8); add(im, np.exp(-d / 60) * .16, "#ff9050", 5)
    on = lambda a, rr, k=0: (cx + math.cos(a) * rr * sq + k * 15, cy + math.sin(a) * rr + k * 4)
    # floating island: strata, hanging rock, roots of cable
    r2 = np.random.RandomState(8); X = np.linspace(530, 902, 40); dep = [5 + 104 * max(0, 1 - ((x - 716) / 188) ** 2) ** 1.25 * r2.uniform(.9, 1.03) for x in X]; isl = [(x, top + 7) for x in X] + [(x, top + 7 + e) for x, e in list(zip(X, dep))[::-1]]
    M = mask(lambda D: D.polygon(isl, fill=255)); rk = ["#0c0610", "#241226", "#44263c", "#704a54", "#a87c74", "#dcb498"]; mk = np.asarray(M) > 127; f = fbm(46, 5, 1., 4); col = fbm(30, 9, .8, 3)
    gy, gx = np.gradient(f * 26 + col * 14); lit = .5 - gx * .34 - gy * .3 - (YY - top) / 210 - (XX - 716) / 900; put(im, mk, ramp(lit, rk, 9)); put(im, mk & (np.abs((YY - top + f * 12) % 27 - 3) < 1.2), hx(rk[1]), .5)
    ell = np.hypot((XX - 716) / 190, (YY - top - 5) / 15); gr = ell < 1; put(im, gr, ramp(.5 + .3 * np.exp(-np.hypot((XX - 716) / 90, (YY - top) / 9)) - .15 * (YY > top + 12), ["#2c1626", "#5a3040", "#965a50", "#d89868"], 7)); put(im, gr & (ell > .93) & (YY > top + 5), hx("#e8b088"))
    # wooden roller coaster behind everything, switched off
    T = [(560 + 312 * t, top - 34 - 52 * math.exp(-((t - .13) / .085) ** 2) - 30 * math.exp(-((t - .42) / .06) ** 2) - 64 * math.exp(-((t - .86) / .08) ** 2) + 12 * math.sin(t * 9)) for t in np.linspace(0, 1, 80)]
    wd = ["#2a1424", "#4c2a38", "#7a4a4a"]; it = [([p, (p[0], top - 1)], wd[0], 1) for p in T[::2]] + [([(T[i][0], top - 1), T[i + 4]], wd[0], 1) for i in range(0, 76, 4)] + [([(560, top - h), (872, top - h)], wd[0], 1) for h in (12, 24)] + [([(x, y + 3) for x, y in T], wd[1], 1), (T, wd[2], 2)]
    it += [z for i in (58, 61, 64) for x, y in [T[i]] for z in (([(x - 5, y - 7), (x + 5, y - 7), (x + 5, y - 1), (x - 5, y - 1)], RED[2]), ([(x - 5, y - 7), (x + 5, y - 7)], RED[4], 1))]
    N = 18
    for k, c in ((1, 1), (0, 3)):
        it += [([on(math.tau * i / N, 9, k), on(math.tau * i / N, R, k)], tone(.2 + c * .13, RED), 1) for i in range(N)]
        it += [([on(math.tau * i / N, R * .93, k), on(math.tau * (i + .5) / N, R * .72, k), on(math.tau * (i + 1) / N, R * .93, k)], tone(.14 + c * .12, CREAM), 1) for i in range(N)]
        for rr, w in ((R, 3), (R * .93, 1), (R * .72, 1), (R * .36, 1)): it.append(([on(math.tau * i / 72, rr, k) for i in range(73)], tone(.22 + c * .17, CREAM if k == 0 else RED), w))
        if k: it += [([on(math.tau * i / (N * 2), R, 1), on(math.tau * i / (N * 2), R, 0)], CREAM[1], 1) for i in range(N * 2)]
    for sg in (-1, 1):
        a, b = (cx + 15, cy + 4), (cx + 15 + sg * 64, top + 2); it += [([a, b], CREAM[1], 4)]
        a, b = (cx, cy), (cx + sg * 62, top + 8); it += [([a, b], CREAM[1], 6), ([(a[0] - 1, a[1]), (b[0] - 1, b[1])], CREAM[3], 3)]
    it += [([(cx - 24, cy + 68), (cx + 24, cy + 68)], CREAM[3], 2), ([(cx - 43, cy + 122), (cx + 43, cy + 122)], CREAM[3], 2), ([(cx - 24, cy + 68), (cx + 43, cy + 122)], CREAM[2], 1), ([(cx + 24, cy + 68), (cx - 43, cy + 122)], CREAM[2], 1)]
    for i in range(N):
        x, y = on(math.tau * (i + .5) / N, R, .5); A = (RED, CREAM, PLUM, BRASS)[i % 4]; B = (CREAM, RED, CREAM, RED)[i % 4]; w = 8
        it += [([(x, y), (x, y + 4)], CREAM[3], 1), ([(x - w, y + 13), (x + w, y + 13), (x + w - 3, y + 20), (x - w + 3, y + 20)], tone(.5, A)), ([(x - w, y + 13), (x + w, y + 13)], tone(.95, A), 1), ([(x - w + 1, y + 8), (x + w - 1, y + 8), (x + w - 1, y + 12), (x - w + 1, y + 12)], "#1a0a10" if i % 5 == 2 else "#ffe39a")] + [([(x - w - 1 + j * 4.5, y + 8), (x - w - 1 + (j + 1) * 4.5, y + 8), (x, y + 1)], tone(.72 - j * .1, A if j % 2 else B)) for j in range(4)]
    star = [(cx + (15 if j % 2 == 0 else 7) * math.cos(j * math.pi / 8), cy + (15 if j % 2 == 0 else 7) * math.sin(j * math.pi / 8)) for j in range(16)]
    it += [(star, BRASS[3]), (disc(cx, cy, 7), BRASS[5]), (disc(cx, cy, 4), RED[3])]; polys(im, it)
    P = [on(math.tau * i / 72, R) for i in range(72)]; dead = r.rand(72) < .2
    bulbs(im, [p for i, p in enumerate(P) if not dead[i] and i % 2], "#fff4c8", "#ffb050", 8); bulbs(im, [p for i, p in enumerate(P) if not dead[i] and not i % 2], "#ff7a9c", "#ff2f6a", 8)
    bulbs(im, [on(math.tau * i / N, R * f) for i in range(N) for f in (.2, .3, .44, .52, .6) if r.rand() > .15], "#ffe0b0", "#ff7050", 5, 1)
    it, bl = [], []
    for a in ((574, top - 2, 21, 27, PLUM, CREAM, RED[4]), (624, top - 1, 43, 48, RED, CREAM, RED[4]), (858, top - 2, 22, 27, RED, CREAM, BRASS[4]), (812, top - 1, 37, 44, PLUM, CREAM, BRASS[4])): tent(it, bl, *a, n=9, dim=.92)
    # carousel and ticket booth
    x, y = 752, top + 4; it += [(disc(x, y + 2, 21, 5), CREAM[1]), (disc(x, y, 21, 5), CREAM[3])] + [([(x + q, y), (x + q, y - 20)], BRASS[4], 1) for q in (-17, -9, 0, 9, 17)] + [([(x + q - 3, y - 9), (x + q + 3, y - 11), (x + q + 3, y - 7), (x + q - 2, y - 6)], c) for q, c in ((-13, CREAM[4]), (-4, RED[3]), (5, CREAM[4]), (13, PLUM[4]))] + [([(x - 22 + j * 5.5, y - 19), (x - 16.5 + j * 5.5, y - 19), (x, y - 34)], tone(.8 - j * .07, RED if j % 2 else CREAM)) for j in range(8)] + [([(x - 22, y - 19), (x + 22, y - 19), (x + 22, y - 16), (x - 22, y - 16)], BRASS[3])]; bl += [(x + q, y - 17) for q in range(-20, 22, 5)]
    x, y = 682, top + 9; it += [([(x - 6, y), (x + 6, y), (x + 6, y - 14), (x - 6, y - 14)], RED[2]), ([(x - 4, y - 11), (x + 4, y - 11), (x + 4, y - 6), (x - 4, y - 6)], "#ffe39a"), ([(x - 9, y - 14), (x + 9, y - 14), (x + 5, y - 20), (x - 5, y - 20)], CREAM[4])]
    polys(im, it); bulbs(im, bl, "#ffe8b0", "#ff9040", 5, 1)
    st = [(574, top - 38), (624, top - 64), (cx - 40, top - 66), (cx + 40, top - 66), (812, top - 58), (858, top - 37)]; S = [swag(a, b, 15, 13) for a, b in zip(st, st[1:])]; polys(im, [(s, CREAM[1], 1) for s in S]); bulbs(im, [p for s in S for p in s[1:-1:2]], "#ffd890", "#ff8040", 5, 1)
    polys(im, [([(x, top + 24 + h * .3), (x + 2, top + 24 + h), (x - 1, top + 32 + h)], "#5a3040", 1) for x, h in ((600, 22), (640, 48), (690, 92), (741, 88), (790, 60), (836, 30))])
    s = new("rocks", .26)
    for i, (x, y, q) in enumerate(((540, 424, 9), (560, 452, 4), (888, 430, 11), (906, 402, 4), (640, 474, 6), (846, 470, 6), (872, 456, 3))): body(s, x, y, q * 1.2, q, rk[:5], i, 1, 8, wob=.12, levels=6)


def tent_moon(new):
    im = new("main", .2); cx, cy, R = 244, 268, 142; tl = -.32; c, s = math.cos(tl), math.sin(tl); k = .42
    body(im, cx, cy, R, R, ["#0a0614", "#201230", "#3e2a54", "#6c5078", "#a884a0", "#dcc0c4"], 6, 5, 50, crater_field(9, 26, .03, .13, lambda x, y: y < .25), rim="#ff94a8")
    nx, ny = (XX - cx) / R, (YY - cy) / R; d = np.hypot(nx, ny); m = d <= 1; nz = np.sqrt(np.clip(1 - d * d, 0, 1)); u, v = nx * c + ny * s, -nx * s + ny * c; y, z = v * math.cos(k) - nz * math.sin(k), v * math.sin(k) + nz * math.cos(k)
    lon = np.arctan2(u, z); lat = np.arcsin(np.clip(-y, -1, 1)); lit = np.clip(-.6 * nx - .55 * ny + .58 * nz + .08, 0, 1)
    q = lon / math.tau * 28; i = np.floor(q); f = q - i; sc = np.sin(f * math.pi); edge = -.06 - .15 * sc; can = m & (lat > edge); sag = np.sin(np.clip((lat + .1) / .92, 0, 1) * math.pi)
    L = lit * (.94 + .16 * sc) - .09 * (np.abs(f - .5) > .4) + .05 * np.sin(f * math.tau * 2) * (1 - np.clip(lat, 0, 1)) - .07 * sag * (f > .5) + .02
    put(im, m & (lat > edge - .1) & ~can, hx("#07030c"), .7)
    for par, A in ((0, RED), (1, CREAM)): put(im, can & (i % 2 == par), ramp(L, A, 11))
    val = can & (lat < .05); put(im, val & (i % 2 == 0), ramp(L, PLUM, 10)); put(im, val & (lat < edge + .035), ramp(L + .15, BRASS, 8))
    for a, w in ((.05, .017), (.72, .014), (.8, .014)): put(im, can & (np.abs(lat - a) < w), ramp(L + .15, BRASS, 8))
    seam = can & (f < .045) & (lat < 1.3); put(im, seam, hx("#4a1420"), .55); put(im, can & (np.abs(lat - .4) < .006), hx("#4a1420"), .35)
    # mended patches and a tear that shows the frame below
    for a, b, w, h, A in ((-.52, .32, .1, .085, PLUM), (.36, .5, .085, .07, BRASS), (-.12, .2, .07, .055, RED)):
        p = np.maximum(np.abs((lon - a) * np.cos(lat)) / w, np.abs(lat - b) / h); put(im, m & (p < 1), ramp(L * .95, A, 9)); put(im, m & (p > .84) & (p < 1.12) & ((np.floor(lon * 60) + np.floor(lat * 60)) % 2 == 0), hx("#fff0d0"), .8)
    a = (lon - .72) * np.cos(lat); hole = m & (np.hypot(a / .17, (lat - .34) / .19) * (1 + .22 * np.sin(np.arctan2(lat - .34, a) * 7)) < 1); put(im, hole, hx("#10060e")); rib = hole & ((np.abs((lon * 9) % 1 - .5) < .09) | (np.abs((lat * 9) % 1 - .5) < .09)); put(im, rib, hx("#8a5a36")); e = np.asarray(Image.fromarray((hole * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))) > 127; put(im, e & ~hole & m, ramp(L + .22, CREAM, 8))
    def at(lo, la, rr=1.):
        Y, Z = -math.sin(la), math.cos(la) * math.cos(lo); U = math.cos(la) * math.sin(lo); V, zz = Y * math.cos(k) + Z * math.sin(k), -Y * math.sin(k) + Z * math.cos(k); return (cx + (U * c - V * s) * R * rr, cy + (U * s + V * c) * R * rr), zz
    P = [p for p, zz in (at(math.tau * j / 84, .05) for j in range(84)) if zz > .05]; bulbs(im, P[::2], "#fff4c8", "#ffb050", 8); bulbs(im, P[1::2], "#ff8aa8", "#ff2f6a", 6, 1); bulbs(im, [p for p, zz in (at(math.tau * j / 36, .76) for j in range(36)) if zz > .05], "#fff4c8", "#ffb050", 6, 1)
    a, b = at(0, 1.57, .99)[0], at(0, 1.57, 1.36)[0]; F = [b] + [(b[0] + x, b[1] + 4 * math.sin(x / 7) + x * .06) for x in range(2, 50, 4)]; G = [(x - (0 if j < 11 else 12), y + 21 - j * .5) for j, (x, y) in enumerate(F)]
    polys(im, [(disc(*a, 10, 5), BRASS[3]), ([a, b], CREAM[3], 3), (F + G[::-1], RED[3])] + [([F[j], F[j + 1], G[j + 1], G[j]], RED[4 if j % 4 < 2 else 2]) for j in range(12)] + [(disc(*b, 4), BRASS[5])])
    s2 = new("tents", .25); it, bl = [], []; T = [(456, 146, 27, 33, PLUM, CREAM, BRASS[4]), (492, 316, 35, 41, RED, CREAM, BRASS[4]), (412, 442, 21, 26, PLUM, CREAM, RED[4])]; rk = ["#0a0614", "#201230", "#3e2a54", "#6c5078", "#a884a0"]
    for j, (x, y, w, h, *_) in enumerate(T): body(s2, x, y + h * .62, w * 1.2, w * .72, rk, j + 2, 3, 16, wob=.06, levels=8); put(s2, (np.hypot((XX - x) / (w * 1.1), (YY - y - h * .4) / (w * .2)) < 1), hx("#8a5c60")); tent(it, bl, x, y, w, h, *T[j][4:], n=9)
    stops = [at(1.12, .05)[0], (456, 103), (492, 263), (412, 408), at(.85, -.1)[0]]; S = [swag(a, b, g, 18) for (a, b), g in zip(zip(stops, stops[1:]), (20, 14, 22, 16))]
    polys(s2, [(x, CREAM[1], 1) for x in S] + [([p, (p[0] + 5, p[1] + 1), (p[0] + 2, p[1] + 7)], (RED[3], CREAM[4], PLUM[4], BRASS[4])[j % 4]) for x in S for j, p in enumerate(x[2:-2:2])] + it); bulbs(s2, bl + [p for x in S for p in x[1:-1:2]], "#ffe8b0", "#ff9040", 6, 1)


def armillary(new):
    st = new("star", .12); cx, cy = 252, 268; d = dist(cx, cy); add(st, np.exp(-d / 78) * .5, "#a8bce4", 11)
    im = new("main", .2); NIGHT = ["#0c1226", "#1c2848", "#34467c", "#5870a4", "#94a8d8", "#d4e0ff"]; tilt, turn = .42, -.44
    def frame(n):   # axes of a plane from its normal
        n = np.array(n, float); n /= np.linalg.norm(n); a = np.cross(n, [0, 0, 1.]) if abs(n[2]) < .95 else np.array([1., 0, 0]); a /= np.linalg.norm(a); return n, a, np.cross(n, a)
    pole = np.array([math.sin(.42) * .93, -math.cos(.42) * .93, .36]); pole /= np.linalg.norm(pole); S = lambda p: (cx + p[0], cy + p[1])
    Bk, Fr, queue = [], [], []
    def loop(normal, R, wide, high, cols, off=0., n=120, marks=0, pattern=None):
        """Ring of square section: `wide` along the radius, `high` along the axis."""
        ax, a, b = frame(normal); C = ax * off; P = lambda r, t, h: C + (a * math.cos(t) + b * math.sin(t)) * r + ax * h; quads = []
        for i in range(n):
            t0, t1 = math.tau * i / n, math.tau * (i + 1.03) / n; tm = (t0 + t1) / 2; out = a * math.cos(tm) + b * math.sin(tm); h = high / 2
            for nn, q in ((out, (P(R, t0, -h), P(R, t1, -h), P(R, t1, h), P(R, t0, h))), (-out, (P(R - wide, t0, -h), P(R - wide, t1, -h), P(R - wide, t1, h), P(R - wide, t0, h))), (ax, (P(R, t0, h), P(R, t1, h), P(R - wide, t1, h), P(R - wide, t0, h))), (-ax, (P(R, t0, -h), P(R, t1, -h), P(R - wide, t1, -h), P(R - wide, t0, -h)))):
                if nn[2] <= 0.02: continue   # z grows towards the viewer
                m = sum(q) / 4; toward = -m / (np.linalg.norm(m) + 1e-6); lum = .3 + .42 * max(0, float(nn @ np.array([-.55, -.6, .58]))) + .36 * max(0, float(nn @ toward)); lum *= 1 if m[2] > 0 else .72
                e = [([S(p) for p in q], tone(min(.99, lum), cols)), ([S(q[3]), S(q[2])], tone(min(.99, lum + .2), cols), 1)]
                if marks and i % marks == 0 and (nn is ax or nn is out or abs(float(nn @ ax)) > .9): e.append(([S(q[0] * .8 + q[3] * .2), S(q[3] * (.75 if i % (marks * 5) else 1) + q[0] * (.25 if i % (marks * 5) else 0))], tone(max(0, lum - .42), cols), 1))
                quads.append((float(m[2]), e))
        for z, e in sorted(quads, key=lambda x: x[0]): (Fr if z > 0 else Bk).append((z, e))
        return P
    mer = loop((.5, .2, .85), 184, 15, 6, BRASS, n=160, marks=2); hor = loop((-.12, -.93, .36), 200, 24, 6, BRASS, n=160, marks=2)
    loop(pole, 158, 4, 15, IVORY, 0, 140, 2); loop(pole, 143, 3, 7, BRASS, 66); loop(pole, 143, 3, 7, BRASS, -66); loop(pole, 74, 3, 6, BRASS, 139, 70); loop(pole, 74, 3, 6, BRASS, -139, 70)
    ec = loop(pole + np.array([.42, .12, .2]), 151, 3, 20, NIGHT, 0, 140, 5); loop((.86, .3, .42), 158, 7, 4, BRASS); loop((-.5, .1, .5), 158, 6, 4, BRASS); inn = loop((.1, -.8, .62), 84, 3, 4, IVORY, 0, 90)
    ax = lambda h: S(pole * h)
    for _, e in sorted(Bk, key=lambda x: x[0]): queue.extend(e)
    queue.append(([ax(-205), ax(0)], BRASS[2], 3)); polys(im, queue); queue.clear()
    n = fbm(14, 4); core = d < 38; put(im, core, ramp(1.1 - d / 56 + (n - .5) * .5, ["#6c88bc", "#b4c8ec", "#e8f0fc", "#fffdf0"], 7)); add(im, np.exp(-np.maximum(d - 38, 0) / 10) * (d >= 38) * .6, "#dce8ff", 6)
    for _, e in sorted(Fr, key=lambda x: x[0]): queue.extend(e)
    queue.append(([ax(38), ax(205)], BRASS[4], 3)); polys(im, queue); queue.clear()
    for h in (-208, 208): sphere(im, *ax(h), 9, BRASS, None); sphere(im, *ax(h * 1.06), 4, BRASS, None)
    for P, r0, t, r, cols, sd in ((inn, 82, 1.2, 9, ["#2a1008", "#7a3a20", "#c87c4c", "#f8d0a0"], 3), (ec, 150, 2.2, 13, ["#0c1a30", "#1f4674", "#5a90c0", "#d8ecf8"], 5), (hor, 188, 5.6, 7, ["#20202c", "#606078", "#b0b0c4", "#f0f0fa"], 7)):
        x, y = S(P(r0, t, 0)); put(im, dist(x, y) < r + 3, hx(BRASS[1])); put(im, np.abs(dist(x, y) - r - 2) < 1, hx(BRASS[4])); body(im, x, y, r, r, cols, sd, 1, 9, levels=7)
    f = new("observatory", .11); x, y = 760, 146
    polys(f, [([(x - 30, y), (x + 30, y), (x + 23, y + 12), (x - 23, y + 12)], tone(.45, BRASS)), ([(x - 32, y - 2), (x + 32, y - 2), (x + 32, y + 1), (x - 32, y + 1)], BRASS[4]), ([(x - 21, y - 2)] + [(x - 21 * math.cos(a), y - 2 - 23 * math.sin(a)) for a in np.linspace(0, math.pi, 18)], tone(.4, IVORY)), ([(x - 21, y - 2)] + [(x - 5 - 16 * math.cos(a), y - 2 - 22 * math.sin(a)) for a in np.linspace(0, math.pi, 18)], tone(.72, IVORY))] + [([(x + q, y - 2), (x + q * .7, y - 17), (x, y - 25)], tone(.3, IVORY), 1) for q in (-14, -5, 5, 14)] +
          [([(x - 5, y - 14), (x - 40, y - 37), (x - 36, y - 43), (x, y - 20)], tone(.62, BRASS)), ([(x - 5, y - 17), (x - 38, y - 40)], BRASS[5], 1), ([(x - 41, y - 35), (x - 35, y - 45), (x - 40, y - 48), (x - 46, y - 39)], BRASS[4]), ([(x, y + 20), (x + 11, y + 62)], BRASS[3], 1), ([(x - 11, y + 12), (x - 7, y + 24), (x + 7, y + 24), (x + 11, y + 12)], BRASS[1])]); sphere(f, x + 12, y + 68, 8, BRASS, None); lights(f, [(x + q, y + 5) for q in (-16, -8, 0, 8, 16)], "#fff0b0", 2)


def dial_world(new):
    im = new("main", .2); cx, cy = 700, 250; tilt, ang = .52, -.3; c, s = math.cos(ang), math.sin(ang); add(im, np.exp(-dist(cx, cy) / 95) * .2, "#e0b870", 8)
    pt = lambda r, a, h=0: (cx + r * math.cos(a) * c - (r * math.sin(a) * tilt - h) * s, cy + r * math.cos(a) * s + (r * math.sin(a) * tilt - h) * c)
    u, v = (XX - cx) * c + (YY - cy) * s, (-(XX - cx) * s + (YY - cy) * c) / tilt; d = np.hypot(u, v); th = np.arctan2(v, u); d2 = np.hypot(u, v - 11 / tilt); R0, R1 = 86, 208; ENAM = ["#2a2018", "#6a5840", "#a89068", "#d8c49a", "#f2e6c8", "#fffdf2"]
    def plate(front):
        h = v > 0 if front else v <= 0; sun = -.5 * np.cos(th - .75); lit = .66 + sun * .28
        if front: lip = (d2 < R1) & (d >= R1); put(im, lip, ramp(.34 + sun * .3 + .3 * (np.abs(d2 - R1 + 5) < 1) - .25 * ((th * 40) % 1 < .25), BRASS, 8))
        else: lip = (d < R0) & (d2 > R0) & (v < 0); put(im, lip, ramp(.4 - sun * .3, BRASS, 7))
        face = h & (d > R0) & (d < R1); put(im, face, ramp(lit, ENAM, 9))
        put(im, face & (d > 98) & (d < 138), ramp(lit * .8 + .1 * np.sin(d * 1.1 + 5 * np.sin(th * 24)) - .12, ["#0c1226", "#1c2848", "#34467c", "#5870a4"], 7))   # engraved night-blue band
        for a, b, w in ((R1 - 9, R1, 0), (R0, R0 + 6, 0), (96, 99, .1), (137, 141, .1), (178, 180, -.2)): put(im, face & (d >= a) & (d < b), ramp(lit + w + (.18 if a > 190 else 0) * np.sin((d - a) / (b - a) * math.pi), BRASS, 9))
        mi = np.abs(((th / math.tau * 60 + .5) % 1) - .5) / 60 * math.tau * d; five = np.abs(((th / math.tau * 12 + .5) % 1) - .5) / 12 * math.tau * d
        put(im, face & (d > 183) & (d < 195) & (mi < .9), hx("#4a3018")); put(im, face & (d > 181) & (d < 197) & (five < 2.6), hx("#2c4078"))
        stars = face & (d > 100) & (d < 136) & (cell(u / 5, v / 5, 6) > .965) & (cell(u, v, 7) > .82); put(im, stars, hx("#fff0c0"))
        put(im, face & (u * .74 + v * .67 > 0) & (np.abs(-u * .67 + v * .74) < 50), hx("#120d14"), .5)
        N = []   # roman numerals engraved on the enamel, feet towards the centre
        for i, w in enumerate(ROMAN):
            a0 = math.tau * i / 12 - math.pi / 2
            if (math.sin(a0) > 0) != front and abs(math.sin(a0)) > .01: continue
            if abs(math.sin(a0)) < .01 and not front: continue
            wd = {"I": 5, "V": 10, "X": 10}; tot = sum(wd[k] for k in w); x = -tot / 2; q = lambda xx, yy: pt(yy, a0 + xx / 160)
            for k in w:
                e = x + wd[k]; m = (x + e) / 2
                N += [([q(m, 146), q(m, 173)], "#3a2412", 3)] if k == "I" else [([q(x + 1, 173), q(m, 146)], "#3a2412", 4), ([q(m, 146), q(e - 1, 173)], "#3a2412", 1)] if k == "V" else [([q(x + 1, 173), q(e - 1, 146)], "#3a2412", 4), ([q(x + 1, 146), q(e - 1, 173)], "#3a2412", 1)]
                x = e
            N += [([q(-tot / 2, y), q(tot / 2, y)], "#3a2412", 1) for y in (146, 173)]
        polys(im, N, face)
    plate(False)
    body(im, cx, cy, 58, 58, ["#120e1a", "#46363a", "#947a62", "#dcc49a", "#fffbea"], 4, 2.5, 34, crater_field(2, 9, .04, .13), rim="#fff2c8", albedo=.5)
    k = (np.hypot(u, v) < 300) & (dist(cx, cy) < 57) & (np.abs((-(XX - cx) * s + (YY - cy) * c) + 16 - 9 * np.sqrt(np.clip(1 - (u / 58) ** 2, 0, 1))) < 3); put(im, k, hx("#120e1a"), .45)
    plate(True); it = []
    def hand(a, L, w):
        def n(r, k, h): p, q = pt(r, a, h), pt(k, a + math.pi / 2); return p[0] + q[0] - cx, p[1] + q[1] - cy
        for h, A in ((1, None), (9, 1)):
            X = lambda x, y: "#0c0810" if A is None else x if y else x; ring = [n(L * .72 + 11 * math.cos(t), w * 1.15 * math.sin(t), h) for t in np.linspace(0, math.tau, 22)]
            it.extend([([n(64, -w * .5, h), n(L * .72 - 9, -w * .32, h), n(L * .72 - 9, w * .32, h), n(64, w * .5, h)], X("#4660a4", 0)), (ring, X("#4660a4", 0), 3), ([n(L * .72 + 9, -w * .7, h), n(L, 0, h), n(L * .72 + 9, w * .7, h)], X("#4660a4", 0))])
            if A: it.extend([([n(64, -w * .5, h), n(L * .72 - 9, -w * .32, h)], "#a8c0f4", 1), ([n(L * .72 + 9, -w * .7, h), n(L, 0, h)], "#d4e0ff", 1)])
    hand(.32, 186, 10); hand(2.36, 138, 13); polys(im, it)
    s1 = new("moon", .27); body(s1, 470, 392, 17, 17, ["#1a1420", "#5a4c50", "#b0a08c", "#f0e6c8"], 8, 2, 14, crater_field(4, 6, .1, .25), levels=8); body(new("far_moon", .12), 440, 128, 9, 9, ["#141828", "#40507c", "#a0b0d8"], 3, 1, 9, levels=6)


def black_crown(new):
    im = new("star", .12); cx, cy, R = 250, 272, 106; d, th = dist(cx, cy), np.arctan2(YY - cy, XX - cx); w = np.angle(np.exp(1j * (th + math.pi / 2)))
    # corona: fine curved filaments over soft streamers
    r = np.random.RandomState(4); curl = th + .16 * np.log(np.maximum(d, R) / R) * np.sin(th * 3 + 1)
    def noise(n, seed):
        a = np.random.RandomState(seed).rand(n); p = (curl / math.tau + .5) % 1 * n; i = np.floor(p).astype(int) % n; f = p - np.floor(p); f = f * f * (3 - 2 * f); return a[i] * (1 - f) + a[(i + 1) % n] * f
    reach = 15 + 34 * noise(17, 3) ** 2 + 16 * noise(41, 5) + 46 * np.exp(-(w / 1.0) ** 2); o = np.maximum(d - R, 0)
    add(im, np.exp(-o / reach) * (.38 + .42 * noise(150, 7)) * (d >= R - 1), "#f0dcae", 14); add(im, np.exp(-o / (reach * .42)) * (.35 + .55 * noise(330, 8)) * (d >= R - 1), "#d8dcf0", 10)
    im = new("main", .2); put(im, d < R, hx("#030304")); nx, ny = (XX - cx) / R, (YY - cy) / R; tex = fbm(34, 12); put(im, (d < R - 1) & (np.hypot(nx, ny - .1) > .9 + .1 * (tex - .4)), hx("#0e0d12")); put(im, (d < R - 1) & (np.hypot(nx, ny - .05) > .955 + .05 * (tex - .4)), hx("#201d22"))
    add(im, np.clip(1 - np.abs(d - R) / 3, 0, 1) * (.7 + .3 * np.cos(w)), "#fffaf0", 5)
    for a, q in ((1.12, 9), (.62, 5), (2.2, 6)): add(im, np.exp(-np.hypot(XX - cx - R * math.cos(a), YY - cy - R * math.sin(a)) / q) * .9, "#ffe8b0", 5)   # beads of light
    f = lambda a, u, v: (cx + (R + u) * math.sin(a) + v * math.cos(a), cy - (R + u) * math.cos(a) + v * math.sin(a)); it = []; gem = []; B0, B1 = 7, 25
    arc = lambda u, a0, a1, n=50: [f(a, u, 0) for a in np.linspace(a0, a1, n)]; E = 1.4
    SP = [(o, h, w) for o, h, w in ((-1.26, 30, 8), (1.26, 30, 8), (-.94, 42, 10), (.94, 42, 10), (-.63, 54, 11), (.63, 54, 11), (-.32, 68, 12), (.32, 68, 12), (0, 98, 16))]
    for a, b in zip(np.linspace(-1.26, 1.26, 9), np.linspace(-1.26, 1.26, 9)[1:]):   # gold arches between the needles
        m = (a + b) / 2; it += [([f(m + t * (b - a) / 2, B1 + 13 * math.sqrt(1 - t * t), 0) for t in np.linspace(-1, 1, 14)], GOLD[2], 3), ([f(m + t * (b - a) / 2, B1 + 14 * math.sqrt(1 - t * t), 0) for t in np.linspace(-1, .2, 10)], GOLD[4], 1), (disc(*f(m, B1 + 17, 0), 3), "#fffaf0")]
    for a, h, w in SP:
        p = lambda u, v: f(a, B1 - 2 + u, v)
        it += [([p(0, -w), p(h * .34, -w * .5), p(h, 0), p(0, 0)], tone(.62, OBS)), ([p(0, w), p(h * .34, w * .5), p(h, 0), p(0, 0)], tone(.2, OBS)), ([p(0, -w), p(h * .34, -w * .5), p(h, 0)], "#fff6d8", 1), ([p(0, w), p(h * .34, w * .5), p(h, 0)], GOLD[2], 1), ([p(3, 0), p(h * .22, -w * .36), p(h * .52, 0), p(h * .22, w * .36)], GOLD[2]), ([p(3, 0), p(h * .22, -w * .36), p(h * .52, 0)], GOLD[4]), (disc(*p(h, 0), 2.4, n=8), "#fffaf0")]
    for i in range(48):   # band, lit piece by piece
        a0, a1 = -E + 2 * E * i / 48, -E + 2 * E * (i + 1.05) / 48; l = .56 - .3 * (a0 + .5); it.append(([f(a0, B0, 0), f(a1, B0, 0), f(a1, B1, 0), f(a0, B1, 0)], tone(np.clip(l, .16, .8), GOLD)))
    it += [(arc(B1, -E, E), GOLD[5], 2), (arc(B0, -E, E), GOLD[4], 1), (arc(B0 + 3, -E, E), GOLD[1], 1), (arc(B1 - 4, -E, E), GOLD[1], 1)]
    for a, h, w in SP: x = lambda u, v: f(a, 16 + u, v); it += [([x(-8, 0), x(0, -6), x(8, 0), x(0, 6)], GOLD[5]), ([x(-6, 0), x(0, -4), x(6, 0), x(0, 4)], "#0a0a0e"), ([x(1, -3), x(5, 0)], "#ffffff", 1)]
    polys(im, it); lights(im, [f(a, 16, 0) for a in np.linspace(-1.1, 1.1, 8) for _ in (0,)], "#fffaf0", 2)


def obsidian_palace(new):
    im = new("halo", .14); cx, cy = 716, 250; d = dist(cx, cy); th = np.arctan2(YY - cy, XX - cx); R = 150
    add(im, np.exp(-np.abs(d - R) / 22) * .5, "#e8cc94", 12); put(im, d < R - 2, hx("#040404"), .75); add(im, np.exp(-np.maximum(R - d, 0) / 34) * (d < R) * .26, "#c89c58", 7); add(im, np.clip(1 - np.abs(d - R) / 2.8, 0, 1), "#fffaf0", 4)
    ray = np.abs(((th / math.tau * 48 + .5) % 1) - .5) / 48 * math.tau * d; k = np.round(th / math.tau * 48).astype(int) % 48; ln = np.where(k % 4 == 0, 34, np.where(k % 2 == 0, 17, 8)); put(im, (d > R + 8) & (d < R + 8 + ln) & (ray < np.where(k % 4 == 0, 2.4 * (1 - (d - R - 8) / 36), 1)), hx(GOLD[3]))
    im = new("main", .2); K = ["#0a090d", "#1c1a20", "#35313a", "#59505a", "#857660", "#ccb684"]; it, win, big = [], [], []; r = np.random.RandomState(2)
    def spire(x, y, w, h, roof, v=1., cap=True, rows=True):
        """Octagonal tower: three faces, cornices, slim windows and a steep roof."""
        F = ((-w, -w * .42, .5), (-w * .42, w * .42, .34), (w * .42, w, .14)); Y = lambda q: w * .24 * (1 - (q / w) ** 2)
        for a, b, l in F: it.append(([(x + a, y + Y(a)), (x + b, y + Y(b)), (x + b, y - h + Y(b)), (x + a, y - h + Y(a))], tone(l * v, K)))
        it.extend([([(x - w, y), (x - w, y - h)], "#e8cc94", 1), ([(x + w, y), (x + w, y - h)], K[4], 1)]); hs = [y - h] + [y - h * q for q in (.34, .67) if h > 50]
        for yy in hs: e = w * 1.16; it.append(([(x - e, yy), (x - w * .42, yy + w * .24), (x + w * .42, yy + w * .24), (x + e, yy), (x + e, yy - 3), (x + w * .42, yy + w * .24 - 3), (x - w * .42, yy + w * .24 - 3), (x - e, yy - 3)], tone(.55 * v, GOLD))); it.append(([(x - e, yy - 3), (x - w * .42, yy + w * .24 - 3), (x + w * .42, yy + w * .24 - 3)], GOLD[4], 1))
        if cap:
            e, yy = w * 1.12, y - h - 3
            for a, b, l in ((-e, -e * .4, .56), (-e * .4, e * .4, .36), (e * .4, e, .12)): it.append(([(x + a, yy + (w * .24 if abs(a) < e else 0)), (x + b, yy + (w * .24 if abs(b) < e else 0)), (x + b * .3, yy - roof * .55), (x, yy - roof), (x + a * .3, yy - roof * .55)], tone(l * v, K)))
            it.extend([([(x - e, yy), (x - e * .3, yy - roof * .55), (x, yy - roof), (x, yy - roof - 10)], "#e8cc94", 1), (disc(x, yy - roof - 4, 2, n=8), GOLD[5])])
        if rows:
            for yy in range(int(y - h + 11), int(y - 6), 13):
                if any(abs(yy - q) < 7 for q in hs[1:]): continue
                for q, p in ((-.7, .8), (-.12, .8), (.14, .8), (.7, .45)):
                    if r.rand() < p: win.append((x + q * w, yy + Y(q * w)))
    def rock(x, y, w, h, v=1.):
        P = [(x - w, y), (x - w * .8, y + h * .25), (x - w * .42, y + h * .42), (x - w * .3, y + h * .72), (x, y + h)]; Q = [(x, y + h), (x + w * .2, y + h * .6), (x + w * .5, y + h * .38), (x + w, y)]
        it.extend([(P + [(x + w * .12, y + h * .4), (x, y)], tone(.36 * v, K)), ([(x, y), (x + w * .12, y + h * .4)] + Q, tone(.12, K)), (P, K[4], 1), ([(x - w * .5, y), (x - w * .3, y + h * .3), (x - w * .1, y + h * .7)], tone(.18, K), 1)])
    for x, w, h in ((-104, 18, 34), (104, 18, 34), (-72, 26, 66), (72, 26, 66), (-36, 26, 100), (36, 26, 100), (0, 30, 142)): rock(cx + x, cy + 74, w, h)
    for t in ((-44, 50, 11, 104, 44, .7), (44, 50, 11, 104, 44, .7), (-104, 68, 11, 46, 32, .95), (104, 68, 11, 46, 32, .95), (-76, 68, 13, 82, 42, .9), (76, 68, 13, 82, 42, .9), (0, 40, 21, 132, 62, .95)): spire(cx + t[0], cy + t[1], *t[2:])
    for sg in (-1, 1):   # flying buttresses
        for x0, y0, x1, y1 in ((22, -34, 64, -2), (22, 0, 64, 30), (88, 6, 104, 34)): A = [(cx + sg * (x0 + (x1 - x0) * t), cy + y0 + (y1 - y0) * (1 - math.sqrt(max(0, 1 - t * t)))) for t in np.linspace(0, 1, 12)]; it += [(A, K[1], 5), ([(x, y - 2) for x, y in A], K[4], 1)]
    # nave with rose window and lit gate
    fx, fy, fw, fh = cx, cy + 74, 34, 58; it += [([(fx - fw, fy), (fx, fy + 6), (fx, fy - fh - 26), (fx - fw, fy - fh + 10)], tone(.5, K)), ([(fx + fw, fy), (fx, fy + 6), (fx, fy - fh - 26), (fx + fw, fy - fh + 10)], tone(.3, K)), ([(fx - fw - 3, fy - fh + 12), (fx, fy - fh - 28), (fx + fw + 3, fy - fh + 12)], GOLD[4], 2)]
    it += [([(fx + q, fy + 4), (fx + q, fy - fh + abs(q) * 1.1 - 12)], K[1], 1) for q in (-24, 24)] + [(disc(fx, fy - fh + 12, 14), GOLD[2]), (disc(fx, fy - fh + 12, 12), "#fff2c4")] + [([(fx, fy - fh + 12), (fx + 12 * math.cos(a), fy - fh + 12 + 12 * math.sin(a))], GOLD[1], 1) for a in np.linspace(0, math.tau, 13)] + [(disc(fx, fy - fh + 12, 6), "#050507"), (disc(fx, fy - fh + 12, 7), "#fffaf0", 1)]
    arch = lambda x, w, h, y=fy + 5: [(x - w, y), (x - w, y - h * .55), (x - w * .6, y - h * .82), (x, y - h), (x + w * .6, y - h * .82), (x + w, y - h * .55), (x + w, y)]
    it += [(arch(fx, 10, 30), GOLD[3]), (arch(fx, 8, 27), "#ffe6a8"), (arch(fx, 5, 21), "#fffaf0"), ([(fx, fy + 5), (fx, fy - 20)], GOLD[2], 1)] + [z for q in (-22, 22) for z in ((arch(fx + q, 5, 20, fy + 2), GOLD[2]), (arch(fx + q, 3, 17, fy + 2), "#ffdc90"))]
    for t in ((-39, 78, 9, 74, 38, 1.1), (39, 78, 9, 74, 38, 1.1)): spire(cx + t[0], cy + t[1], *t[2:])
    tx = cx; ty = cy + 74; it += [([(tx - 126, ty - 6), (tx - 60, ty + 5), (tx, ty + 9), (tx + 60, ty + 5), (tx + 126, ty - 6), (tx + 118, ty + 6), (tx + 56, ty + 17), (tx, ty + 21), (tx - 56, ty + 17), (tx - 118, ty + 6)], tone(.42, K)), ([(tx - 126, ty - 6), (tx - 60, ty + 5), (tx, ty + 9), (tx + 60, ty + 5), (tx + 126, ty - 6)], GOLD[5], 2), ([(tx - 118, ty + 6), (tx - 56, ty + 17), (tx, ty + 21), (tx + 56, ty + 17), (tx + 118, ty + 6)], GOLD[2], 1), ([(tx - 8, ty + 9), (tx + 8, ty + 9), (tx + 14, ty + 20), (tx - 14, ty + 20)], "#ead090")]
    it += [([(tx - 9 - j, ty + 11 + 2 * j), (tx + 9 + j, ty + 11 + 2 * j)], GOLD[1], 1) for j in range(5)]
    for x, y, L in ((-98, 5, 44), (98, 5, 44), (-66, 12, 62), (66, 12, 62), (-34, 17, 78), (34, 17, 78)):
        X, Y = cx + x, ty + y; it += [([(X - 9, Y), (X + 9, Y), (X + 9, Y + L), (X, Y + L - 11), (X - 9, Y + L)], "#17131a"), ([(X - 9, Y), (X - 3, Y), (X - 3, Y + L - 7), (X - 9, Y + L)], "#2c2630"), ([(X - 9, Y), (X - 9, Y + L), (X, Y + L - 11), (X + 9, Y + L), (X + 9, Y)], GOLD[3], 1), ([(X - 11, Y), (X + 11, Y)], GOLD[5], 2), (disc(X, Y + 17, 5, n=14), "#fffaf0", 2)] + [([(X, Y + 17 + k), (X, Y + 17 + k + 6)], GOLD[3], 1) for k in (9, 17) if L > 50]
    polys(im, it); lights(im, [(x, y + q) for x, y in win for q in (0, 1, 2)], "#ffdc90", 1); lights(im, win, "#fffaf0", 1); g = np.hypot(XX - fx, YY - fy + 6); add(im, np.exp(-g / 20) * .24, "#ffc060", 5)
    s = new("outposts", .25); it.clear(); win.clear()
    for x, y, k in ((500, 170, .75), (470, 380, .95)): rock(x, y + 3, 24 * k, 50 * k); spire(x - 13 * k, y, 6 * k, 30 * k, 20 * k); spire(x + 13 * k, y, 6 * k, 24 * k, 18 * k); spire(x, y + 3, 9 * k, 52 * k, 32 * k); it += [([(x - 26 * k, y), (x, y + 6 * k), (x + 26 * k, y)], GOLD[4], 2)]
    for x, y, k in ((500, 150, 34), (470, 356, 43)): g = np.abs(dist(x, y) - k); add(s, np.exp(-g / 4) * .25, "#e8cc94", 4); put(s, g < 1, hx("#fff2d0"))
    polys(s, it); lights(s, [(x, y + q) for x, y in win for q in (0, 1)], "#ffe8b0", 1)


def antenna(im, x, y, R, base, cols, aim=(-.6, -.62), hero=False, dim=1.):
    """Dish on a lattice tower standing at (x, y) with its foot in direction `base`; the bowl opens towards aim."""
    ux, uy = math.cos(base), math.sin(base); g = lambda h, w: (x + ux * h - uy * w, y + uy * h + ux * w); H = R * 1.05; T = lambda v: tone(np.clip(v * dim, 0, .99), cols); it = []
    n = 5 if hero else 3; W0, W1 = R * .42, R * .13; wd = lambda t: W0 + (W1 - W0) * t
    it += [([g(0, -W0), g(H, -W1)], T(.85), 2 if R > 18 else 1), ([g(0, W0), g(H, W1)], T(.4), 2 if R > 18 else 1), ([g(0, 0), g(H, 0)], T(.55), 1)]
    for i in range(n): a, b = i / n, (i + 1) / n; it += [([g(H * a, -wd(a)), g(H * b, wd(b))], T(.6), 1), ([g(H * a, wd(a)), g(H * b, -wd(b))], T(.45), 1), ([g(H * b, -wd(b)), g(H * b, wd(b))], T(.7), 1)]
    it += [([g(-3, -W0 * 1.3), g(-3, W0 * 1.3), g(1, W0 * 1.15), g(1, -W0 * 1.15)], T(.35))]
    cx, cy = g(H + R * .28, 0); ax, ay = aim; q = math.hypot(ax, ay); az = math.sqrt(max(0, 1 - q * q)); ax, ay = ax, ay; e1 = np.array([-ay / q, ax / q]); e2 = np.array([ax, ay]) / q * az; P = lambda r, t, k=0.: (cx + (e1[0] * math.cos(t) + e2[0] * math.sin(t)) * r + ax * k, cy + (e1[1] * math.cos(t) + e2[1] * math.sin(t)) * r + ay * k)
    deep = R * .36; it += [([g(H, -W1), g(H, W1), (cx - ax * deep, cy - ay * deep)], T(.3))]
    for f in (.0, .25, .5, .75): it.append(([P(R * math.sqrt(1 - f * .8), t, -deep * f) for t in np.linspace(0, math.tau, 40)], T(.24 + .05 * f)))
    N = 24 if hero else 12; K = 6 if hero else 4
    for j in range(K):   # inside of the bowl, panel by panel
        r0, r1 = R * (K - j) / K, R * (K - j - 1) / K; dz = lambda r: -deep * (1 - (r / R) ** 2)
        for i in range(N):
            t0, t1 = math.tau * i / N, math.tau * (i + 1) / N; tm = (t0 + t1) / 2; nx, ny = -(e1[0] * math.cos(tm) + e2[0] * math.sin(tm)), -(e1[1] * math.cos(tm) + e2[1] * math.sin(tm)); v = .5 + .72 * (nx * -.55 + ny * -.6) * (r0 / R) + (.03 if (i + j) % 2 else 0); it.append(([P(r0, t0, dz(r0)), P(r0, t1, dz(r0)), P(r1, t1, dz(r1)), P(r1, t0, dz(r1))], T(v)))
    it += [([P(R, t) for t in np.linspace(0, math.tau, 44)], T(.99), 2 if R > 16 else 1)]; F = P(0, 0, R * .8); it += [([P(R * .9, t, -deep * .2), F], T(.75), 1) for t in (.5, 2.6, 4.7)] + [(disc(*F, max(2, R * .09), n=10), T(.95))]
    polys(im, it); bulbs(im, [F], "#ffd8f8", "#d022b8", max(6, R * .32), 2 if R > 14 else 1); return F


def tear(im, y, h, k, x0, x1, edge="#9c1488"):
    """Clean horizontal slip of the picture with a coloured edge."""
    a, b, y, h = int(x0) + PAD, int(x1) + PAD, int(y) + PAD, int(h); old = im[y:y + h, a:b].copy(); im[y:y + h, a:b] = np.roll(old, int(k), 1)
    has = np.abs(im[y, a:b] - im[0, 0]).max(1) > 3; im[y, a:b][has] = hx(edge)


def antenna_moon(new):
    cx, cy, R = 706, 420, 196; aim = (-.6, -.62); im = new("waves", .1); ox, oy = 636, 186; th = np.arctan2(YY - oy, XX - ox); d = dist(ox, oy); w = np.angle(np.exp(1j * (th - math.atan2(-.62, -.6))))
    for i in range(6): q = 78 + i * 36; gap = (cell(w * 16 + 32, d * 0 + i, 6) < .1 + .07 * i); on = (np.abs(w) < .5 + .02 * i) & ~gap; put(im, on & (np.abs(d - q) < 2.6 - i * .25), hx(("#c028ac", "#a81c96", "#8a1878", "#6c1260", "#50104a", "#3a0c36")[i])); put(im, on & (np.abs(d - q - 6) < 1), hx("#4a1046"))
    for y, h, k in ((40, 5, 14), (92, 8, -18), (118, 3, 24)): tear(im, y, h, k, 300, 640, "#ff58ec")
    im = new("main", .2); G = [(a, r) for a, r in ((-2.5, 12), (-2.28, 19), (-1.98, 30), (-1.22, 34), (-.93, 21), (-.7, 13), (-1.55, 58))]
    for a, r in G: antenna(im, cx + math.cos(a) * (R - 3), cy + math.sin(a) * (R - 3), r, a, SCREEN, aim, r > 40, .9 if r > 40 else .8)
    S = [(-2.08, .72, 19), (-1.17, .66, 21), (-2.55, .66, 12), (-.72, .68, 13), (-1.75, .36, 22), (-.75, .3, 14), (-2.8, .3, 11)]; feet = [(cx + math.cos(a) * R * q, cy + math.sin(a) * R * q, r) for a, q, r in S]
    m, lit, _ = body(im, cx, cy, R, R, ["#07040d", "#180f28", "#33224a", "#584070", "#8a6c9c", "#c4a4c8"], 17, 5, 66, crater_field(12, 40, .02, .13, lambda x, y: any(math.hypot(cx + x * R - a, cy + y * R - b) < c * 1.3 for a, b, c in feet)), rim="#e0a0e0")
    link = sorted(feet, key=lambda f: f[0]); polys(im, [([(a, b), (c, e)], "#2a1838", 1) for (a, b, _), (c, e, _) in zip(link, link[1:])]); lights(im, [p for (a, b, _), (c, e, _) in zip(link, link[1:]) for p in bolt((a, b), (c, e), 7)[1:-1]], "#d060c8", 1)
    for x, y, r in sorted(feet, key=lambda f: f[1]): put(im, m & (np.hypot((XX - x - r * .45) / (r * .95), (YY - y - 1) / (r * .2)) < 1), hx("#07040d"), .5); antenna(im, x, y, r, -math.pi / 2, SCREEN, aim, False, .95)
    for y, h, k in ((262, 6, 12), (318, 10, -16), (331, 3, 26), (404, 7, 14), (470, 9, -12)): tear(im, y, h, k, 480, 930)
    s = new("wreck", .26); antenna(s, 440, 430, 17, -1.1, SCREEN, (.5, -.5), False, .7); polys(s, [([(408, 440), (424, 433), (429, 443), (413, 450)], SCREEN[2]), ([(466, 446), (478, 441), (480, 449)], SCREEN[1]), ([(420, 462), (426, 458), (428, 465)], SCREEN[3])])


def broken_image(new):
    cx, cy, R = 226, 262, 142; cont = lambda a, b: texmap(31, 74, 1.2)(a, b); cl = lambda a, b: texmap(9, 40, 3.2)(a, b); r = np.random.RandomState(12)
    def ball(im, x, q, cols, a, lines):
        t = im.copy(); m, lit, lon, lat = sphere(t, x, cy, q, cols, lambda a, b: np.where(cont(a, b) > .52, .85, .28) + .5 * (cl(a, b) > .63), levels=11); put(im, m & lines, t, a); return m, lon, lat, lit
    im = new("ghost", .13)   # the same planet arriving again and again, each time worse
    for i, (dx, q, a, c) in enumerate(((330, .74, .75, ["#0c0812", "#22162c", "#42264e", "#64386e"]), (232, .84, .85, ["#0e0816", "#2c1436", "#5a2264", "#8c348a"]), (124, .93, .95, ["#100818", "#381448", "#742478", "#b040a4"]))):
        lines = (YY % 4 < 3 - .8 * i if i == 2 else YY % 4 < 2) & (cell(YY / (9 - i), YY * 0 + i, 3 + i) > .5 - .2 * i); ball(im, cx + dx, R * q, c, a, lines)
    im = new("main", .2); m, lon, lat, lit = ball(im, cx, R, ["#080a0e", "#1a2028", "#363f4a", "#5c6872", "#88949a", "#b8c2c4"], 1., YY > -999); put(im, m & (YY % 4 < 1), hx("#080a0e"), .3)
    o = dist(cx, cy) - R; add(im, np.clip(1 - o / 14, 0, 1) * (o > 0) * np.clip(-(XX - cx) - (YY - cy), 0, 200) / 200 * .4, "#c8d4dc", 8)
    u = (XX - cx) / R; bl = cell(XX / 20, YY / 10, 8); lost = m & (bl < np.clip(u * .55 - .04, 0, .5)); put(im, lost, hx("#050608")); put(im, m & ~lost & (bl > 1 - np.clip(u * .22, 0, .2)), hx("#7c1c70"))
    y0 = 306; bars = m & (YY >= y0) & (YY < y0 + 24) & (u > -.42); C = np.stack([hx(c) for c in ("#a8b0b8", "#a89438", "#3a8890", "#2e8a58", "#982488", "#96243a", "#2c3c90")]); i = np.clip(np.floor((XX - cx + R * .42) / 27).astype(int), 0, 6); put(im, bars, C[i] * np.where(YY < y0 + 17, 1, .45)[..., None])
    for y, h, k in ((150, 9, 16), (176, 4, -12), (205, 18, 34), (223, 5, 58), (258, 7, -20), (290, 13, 22), (338, 16, -26), (354, 4, 44), (382, 8, 18)): tear(im, y, h, k, -60, 620, "#c038ac")
    s = new("pieces", .25); P = []
    for i in range(46):
        x = cx + R * .9 + abs(r.normal(0, 70)); y = cy + r.normal(0, 70); y = y - y % 5; w, h = r.choice((5, 10, 20)), r.choice((4, 9)); P.append(([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], ("#86929a", "#48525c", "#982488", "#5a1c5e", "#20262e", "#c4ccce")[i % 6]))
    polys(s, P)


SCENES = [quarry_moon, cut_asteroid, ferris_wheel, tent_moon, armillary, dial_world, black_crown, obsidian_palace, antenna_moon, broken_image]
