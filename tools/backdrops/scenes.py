"""The backdrops Juan chose (issue #190), split in layers. Each function takes `new(name, factor)`,
which returns an empty canvas: far pieces have a small parallax factor and near ones a big one.
Run export_backdrops.py after a change."""
from engine import *

# Nebula colours, dark to light.
SKIES = {
    "hive_planet": ["#07040f", "#140a26", "#2a1440", "#4a2056"],
    "ocean_world": ["#04060f", "#0a1228", "#101e44", "#1c2e5c"],
    "split_moon": ["#0a0608", "#1e0e12", "#34181a", "#502a22"],
    "far_belt": ["#05060e", "#0c1022", "#161a34", "#242846"],
    "raided_planet": ["#06050a", "#120c18", "#221426", "#3a1e30"],
    "ship_graveyard": ["#05080a", "#0c161a", "#16262a", "#203236"],
    "broken_station": ["#070510", "#120e24", "#201a3a", "#322a50"],
    "dead_city": ["#060809", "#0e1215", "#181e20", "#262c2c"],
    "dyson_sphere": ["#080407", "#180a10", "#2a1018", "#421a20"],
    "volcanic_world": ["#080405", "#160a0a", "#26100f", "#381712"],
    "ring_world": ["#04060c", "#080d1a", "#0e162a", "#16223a"],
    "pulsar": ["#05040e", "#0e0a22", "#1a1236", "#2a1a4c"],
    "spiral_galaxy": ["#04050c", "#080a1a", "#0e1028", "#181838"],
}

MOON = ["#100c12", "#3e3438", "#80706a", "#c0ac98", "#ece0cc"]


def half_ship(im, cx, cy, ang, L, B, stern, cols, sg=1, ribs=.3, seed=1, step=26):
    """Half of a broken liner. u = 0 at the break, growing to the tip; B = half beam; sg flips it."""
    u, v = local(cx, cy, ang); u = u * sg; t = u / L; k = B / 60
    # stepped profile: straight belly, tapered bow or blocky stern
    if stern:
        top = np.where(t < .34, B * .72, np.where(t < .8, B * .95, B * .62)); bot = np.where(t < .86, B * .8, B * .5)
        for a, b, h in ((.42, .74, 1.3), (.48, .64, 1.75), (.53, .57, 2.3)): top = np.where((t > a) & (t < b), B * h, top)
    else:
        q = np.clip((t - .45) / .55, 0, 1); top = B * (.72 - .5 * q ** 1.5); bot = B * (.8 - .72 * q ** 1.3)
    inside = (u >= 0) & (t < 1) & (v > -top) & (v < bot)
    edge = L * ribs * (.55 + .75 * cell(np.floor(v / (11 * k)) + 32, v * 0, seed))   # torn plating edge, in steps
    skin = inside & (u > edge); bones = inside & ~skin
    # exposed skeleton: curved frames + stringers over a dark hold
    put(im, bones & (u > edge * .45), hx(cols[0]))
    bend = u + 9 * k * (v / B) ** 2; frame = (bend % step) < max(3, 5 * k); reach = u > L * ribs * .5 * cell(np.floor(bend / step), v * 0 + (v > 0), seed + 1)
    beam = (np.abs(v + top * .97) < 3 * k + 1) | (np.abs(v - bot * .95) < 3 * k + 1) | ((np.abs(v - B * .1) < 2 * k + 1) & (u > L * ribs * .25))
    put(im, bones & reach & (frame | beam), hx(cols[2])); put(im, bones & reach & ((bend % step) < 1.5), hx(cols[3]))
    # plating: flat bands from lit back to dark belly, panel seams
    s = (v + top) / (top + bot); tone = ramp(np.clip(.86 - s * .85 + (cell(u / step, v / (17 * k) + 32, seed + 2) - .5) * .16, 0, 1), cols[1:], 6)
    put(im, skin, tone); put(im, skin & ((u % step < 1) | ((v + 200) % max(8, int(17 * k)) < 1)), hx(cols[1]), .7)
    put(im, skin & (v < -top + 2), hx(cols[-1])); put(im, skin & (u < edge + 2), hx(cols[-1]), .6)
    # dead windows: black rows, no lights
    w = max(2, int(4 * k)); rows = np.zeros_like(skin)
    for y in ((-.42, -.12) + ((-1.12, -1.5) if stern else ())): rows |= np.abs(v - B * y) < w * .6
    put(im, skin & rows & (u % (w * 3) < w * 1.6) & (cell(u / (w * 12), v * 0 + 3, seed + 4) > .25) & (u > edge + 6) & (t < .84), hx("#04070a"))
    # hull breaches
    for hu, hv, hr in ((.5, .3, .22), (.72, -.05, .13)):
        g = np.hypot((u - hu * L) * .8, v - hv * B) + 5 * k * cell(u / (6 * k), v / (6 * k), seed + 5); put(im, skin & (g < hr * B + 3), hx(cols[2])); put(im, skin & (g < hr * B), hx("#04070a"))
    if stern:
        for y in (-.36, .08, .5):
            n = (t >= 1) & (t < 1.09) & (np.abs(v - B * y) < B * (.1 + (t - 1) * 1.1)); put(im, n, hx(cols[2])); put(im, n & (t > 1.07), hx(cols[1])); put(im, n & (v < B * y - B * .06), hx(cols[3]))


def hive_planet(new):
    im = new("main", .2)
    m, lit, lon, lat = sphere(im, 700, 200, 128, ["#160806", "#5a2410", "#b8641c", "#f0b040", "#ffe8a0"], texmap(4, 120), rim="#ffc860")
    q, p = lon * 7.5, lat * 7.5; row = np.floor(p / .87); s = q + .5 * (row % 2); col = np.floor(s)
    fx, fy = s - col - .5, p / .87 - row - .5
    e = np.maximum(np.abs(fx), np.abs(fx) * .5 + np.abs(fy) * .8)
    h = np.random.RandomState(12).rand(64, 64); i, j = row.astype(int) + 32, col.astype(int) + 32; v = h[i, j]
    # collapsed region: every cell whose centre falls inside it is an open pit
    hole = np.hypot(col - 1.5, (row - 1.5) * .87) + h[j, i] * 1.3 < 2.7
    off = (v < .2) & ~hole
    put(im, m & (v > .8) & ~hole, hx("#ffe8a0"), .22 * (lit > .45))
    put(im, m & off, hx("#2e120c"), .8)
    put(im, m & hole, hx("#1c0a0c"), .9)
    put(im, m & (e > .42) & ~hole, hx("#2a0e08"), .8)
    put(im, m & (e > .4) & hole & (v > .35), hx("#7a3414"), .8)
    sphere(new("moon", .27), 520, 330, 17, ["#1a0c10", "#7a4a3a", "#e0b080"], None)


def ocean_world(new):
    im = new("main", .2)
    n = texmap(14, 46, 2.4, 140); w = texmap(9, 130); z = texmap(5, 90, 1., 140)
    clouds = lambda a, b: n(a + b * .35, b + (z(a, b) - .5) * .5) > .6
    sphere(im, 210, 370, 150, ["#040a22", "#0c2e6a", "#1c6cae", "#4cb8d8", "#d0f4f4"], lambda a, b: .35 * w(a, b) + np.where(clouds(a, b), .75, .1), rim="#7cdcff")
    sphere(new("moon", .15), 420, 190, 26, ["#1a1020", "#6a4a6a", "#d8b4c0"], texmap(3, 40), rim="#e8c8d8")
    sphere(new("small_moon", .12), 492, 262, 11, ["#101420", "#4a6070", "#b0d0d0"], None)


def split_moon(new):
    im = new("main", .2); cx, cy, R = 705, 215, 138
    moon = im.copy(); m, *_ = sphere(moon, cx, cy, R, MOON, texmap(12, 50), rim="#ffe0b8")
    halo = moon.copy(); m = dist(cx, cy) <= R
    crack = (XX - cx) * .85 + (YY - cy) * .5 + 15 * np.sin(YY / 17) * np.sin(YY / 41 + 1) + 9 * np.sin(YY / 7.3 + 2) * np.sin(YY / 23) + 5 * np.sin(XX / 9)
    left = m & (crack < 26); out = ~m & (XX < cx + 40); put(im, left | out, halo)
    put(im, m & (crack >= 14) & (crack < 20), hx("#8a3018")); put(im, m & (crack >= 20) & (crack < 26), hx("#ff8a3a"))
    # the broken-off half, drifted away
    dx, dy = 44, 22; src = np.roll(moon, (dy, dx), (0, 1)); sm = np.roll(m, (dy, dx), (0, 1)); sc = np.roll(crack, (dy, dx), (0, 1))
    put(im, sm & (sc > 30), src * .86); put(im, sm & (sc > 30) & (sc < 35), hx("#c85a28"))
    r = np.random.RandomState(6); P = []
    for _ in range(26):
        t = r.uniform(-1, 1); P.append((cx + 48 - t * 72 + r.normal(0, 9), cy + 22 + t * 122 + r.normal(0, 9), r.uniform(2, 7)))
    for _ in range(16): P.append((r.uniform(870, 950), r.uniform(120, 420), r.uniform(2, 8)))
    rocks(new("debris", .27), 8, P, ["#0c080c", "#2c2226", "#5a4a48", "#8a766a"])


def far_belt(new):
    im = new("sun", .06)
    sx, sy = 850, 78; d = dist(sx, sy); add(im, np.exp(-d / 55) * .8, "#ffc880", 9); put(im, d < 20, hx("#fff2d8"))
    # belt = far ellipse around the sun, passing under the centre of the screen
    a, b = 800, 372; q = np.hypot((XX - sx) / a, (YY - sy) / b); near = np.clip((YY - 60) / 340, 0, 1)
    im = new("dust", .13); near = near * np.clip((1330 - XX) / 260, 0, 1) * np.clip((XX + 400) / 120, 0, 1)
    v = np.clip(1 - np.abs(q - 1) / .15, 0, 1) * (.55 + .7 * fbm(34, 3, 3.)) * near
    add(im, v * .9, "#2c3a62", 7)
    r = np.random.RandomState(7)
    layers = {420: im, 150: new("rocks", .17), 34: new("big_rocks", .23)}
    for n, lo, hi, w, cols in ((420, 1, 2.4, .06, ["#1a2440", "#2c3a5c", "#42547a"]), (150, 2.5, 5, .045, ["#0c1226", "#1a2542", "#2c3b60", "#40527a"]),
                               (34, 6, 11, .03, ["#0a0f20", "#16203a", "#263454", "#384a70"])):
        P = []
        for _ in range(n):
            t = r.uniform(.1, math.pi - .12); k = 1 + r.normal(0, w); P.append((sx + math.cos(t) * a * k, sy + math.sin(t) * b * k, r.uniform(lo, hi)))
        rocks(layers[n], n, P, cols, .85)


def raided_planet(new):
    im = new("main", .2); t = texmap(17, 80); cx, cy, R = 235, 205, 158
    m, lit, lon, lat = sphere(im, cx, cy, R, ["#0a080e", "#1c161e", "#54382e", "#b87848", "#f4cc90"], t, light=(-.9, -.3), rim="#ffb070")
    n = t(lon, lat); night = m & (lit < .2)
    put(im, night, np.maximum(im, ramp(n * 1.1, ["#17101c", "#2a1a28", "#402630"], 5)))
    put(im, m & (dist(cx, cy) > R - 2.5) & (lit < .25), hx("#6a3a40"))
    # burning cities: ragged embers inside a red glow, all on the night side
    f = texmap(31, 15)(lon, lat); r = np.random.RandomState(3)
    cities = ((286, 138, 19), (326, 190, 22), (276, 232, 17), (332, 268, 18), (262, 306, 16), (300, 312, 10), (352, 226, 10), (300, 186, 9))
    for x, y, s in cities:
        k = np.clip((cx + R - x) / R, .35, 1); d = np.hypot((XX - x) / k, YY - y) / s; e = (1 - d) * .55 + (f - .5) * 1.1
        put(im, m & (d < 1.5) & (e > -.2), hx("#5a1c18"), .8); put(im, m & (d < 1.4) & (e > .02), hx("#b83c18"))
        put(im, m & (d < 1.3) & (e > .26), hx("#f07828")); put(im, m & (d < 1.2) & (e > .5), hx("#ffe080"))
    # smoke columns blown off the planet
    for i, (x0, y0, dx, dy, s) in enumerate(((290, 128, 240, -84, 24), (330, 184, 250, -70, 28), (336, 262, 170, -34, 19))):
        c = [(x0 + dx * u + r.normal(0, 3), y0 + r.normal(0, 7) * u + dy * u ** .7 + 7 * math.sin(u * 7 + i), 3 + s * u ** .8 * r.uniform(.6, 1.25)) for u in np.linspace(0, 1, 17)]
        fade = np.clip(1.15 - (XX - x0) / dx, 0, 1); fade = np.ceil(fade * 6) / 6
        for col, o, g, al in (("#34222e", 0, 1., .8), ("#4e3440", -.18, .74, .8), ("#6c4a50", -.34, .42, .75)):
            mk = mask(lambda D: [D.ellipse((x + o * q - q * g, y + o * q - q * g, x + o * q + q * g, y + o * q + q * g), fill=255) for x, y, q in c])
            put(im, (np.asarray(mk) > 127) * fade, hx(col), al)


def ship_graveyard(new):
    im = new("far_ships", .1)
    far = ["#070c0f", "#0c1519", "#121e23", "#19282e", "#21343a"]; near = ["#04070a", "#0a1115", "#111b21", "#1a282f", "#263841", "#364c54"]
    half_ship(im, 235, 82, .13, 175, 21, True, far, -1, .3, 3, 11); half_ship(im, 262, 98, .3, 150, 21, False, far, 1, .34, 6, 11)
    half_ship(im, 800, 60, -.5, 90, 11, False, far, 1, .3, 4, 8); half_ship(im, 786, 74, -.3, 80, 11, True, far, -1, .3, 9, 8)
    im = new("stern", .2); half_ship(im, 640, 428, -.1, 420, 66, True, near, 1, .24, 5); im = new("bow", .24); half_ship(im, 520, 470, .1, 450, 66, False, near, -1, .3, 8)
    r = np.random.RandomState(4)     # torn plates drifting in the gap
    def d(D):
        for _ in range(22):
            x, y, s = r.normal(578, 26), r.uniform(385, 530), r.uniform(2, 7); D.polygon(rot([(-s, -s * .3), (s * .8, -s * .5), (s, s * .3), (-s * .6, s * .4)], x, y, r.uniform(0, 6)), fill=255)
    put(im, np.asarray(mask(d)) > 127, hx(near[3]))


def broken_station(new):
    sphere(new("planet", .08), 850, 90, 34, ["#0a0a1a", "#3a3a6a", "#9a9ad0"], texmap(3, 40), rim="#b0b0f0"); im = new("station", .2); cx, cy = 235, 275; c = ["#07080e", "#151926", "#272d3e", "#3e465a", "#5c657a", "#838c9e", "#aeb6c4"]
    d = dist(cx, cy); th = np.degrees(np.arctan2(YY - cy, XX - cx)) % 360; r = np.random.RandomState(1)
    def lum(rr, w):   # tube shading: light from the upper left
        o = np.clip((d - rr) / w, -1, 1); a = np.radians(th); return .42 + .36 * o * (-.6 * np.cos(a) - .7 * np.sin(a)) + .14 * (1 - np.abs(o))
    # spokes (one snapped), with truss marks
    for a, l in ((72, 150), (162, 150), (252, 150), (342, 88)):
        u, v = local(cx, cy, math.radians(a)); m = (u > 30) & (u < l) & (np.abs(v) < 8); put(im, m & (np.abs(v) >= 6), hx(c[0])); m &= np.abs(v) < 6
        put(im, m, hx(c[2])); put(im, m & ((np.abs(v) > 3) | ((u + v) % 12 < 2) | ((u - v) % 12 < 2)), hx(c[4]))
    # solar wings on the hub axis: two on the left, torn
    for a, L in ((117, 104), (207, 112), (297, 104)):
        u, v = local(cx, cy, math.radians(a)); m = (u > 48) & (u < L) & (np.abs(v) < 17); gone = cell(u / 14, v / 11 + 20, a) > .74
        put(im, (u > 30) & (u < L) & (np.abs(v) < 2), hx(c[4])); put(im, m & ~gone, hx("#232c5c")); put(im, m & ~gone & ((u - v) % 28 < 7), hx("#34407c")); put(im, m & ~gone & ((u % 14 < 1) | (v % 11 < 1)), hx("#5a68a0"))
    # broken rim: 10 degree modules, alternating widths
    k = np.floor(th / 10); on = (th > 22) & (th < 286); tear = (cell(d / 6, d * 0, 3) - .5) * 9; on = (th > 22 + tear) & (th < 287 + tear)
    w = np.where(k % 3 == 0, 24, 18); m = on & (np.abs(d - 160) < w); put(im, on & (np.abs(d - 160) < w + 3), hx(c[0]))
    put(im, m, ramp(lum(160, w) + (cell(k, k * 0, 7) - .5) * .12, c, 7)); f = (th % 10) * math.pi / 180 * d
    put(im, m & (f < 2), hx(c[0])); put(im, m & (np.abs(np.abs(d - 160) - 11) < .8), hx(c[1]), .8)          # seams + plate lines
    win = m & (np.abs(d - 160) < 3) & (k % 3 != 0) & (th % 2 < 1.1) & (f > 4) & (f < 25); put(im, win, hx("#090b14")); put(im, win & (cell(th / 2, k * 0, 9) > .93), hx("#8a6034"))
    hatch = m & (k % 3 == 0) & (np.hypot(d - 160, f - 14) < 8); put(im, hatch, hx(c[1])); put(im, hatch & (np.hypot(d - 160, f - 14) < 5), hx(c[3]))
    miss = m & ((k == 12) | (k == 21)); put(im, miss, hx(c[0])); put(im, miss & ((np.abs(np.abs(d - 160) - 14) < 2) | (f % 9 < 2)), hx(c[3]))   # stripped modules: bare frame
    for a in (45, 105, 195, 225, 265):   # docked pods outside the rim
        u, v = local(cx, cy, math.radians(a)); p = (u > 178) & (u < 206) & (np.abs(v) < 9); put(im, (u > 176) & (u < 209) & (np.abs(v) < 11), hx(c[0])); put(im, p, hx(c[3])); put(im, p & (u % 9 < 2), hx(c[1])); put(im, p & (v * math.cos(math.radians(a)) - 0 * u > 4), hx(c[4]))
    # hub
    put(im, d < 45, hx(c[0])); put(im, d < 42, ramp(lum(20, 22) + .02, c, 7)); put(im, (d < 42) & (th % 45 < 2) & (d > 20), hx(c[1])); put(im, np.abs(d - 20) < 1.5, hx(c[1])); put(im, d < 10, hx(c[1]))
    # the missing arc, adrift in pieces
    im = new("fragments", .26)
    for x, y, a0, a1, tl in ((95, -22, 306, 326, 0), (72, 18, 341, 356, 0)):
        dd, tt = dist(cx + x, cy + y), np.degrees(np.arctan2(YY - cy - y, XX - cx - x)) % 360; jag = (cell(dd / 6, dd * 0, 5 + a0) - .5) * 7; q = (tt > a0 + jag) & (tt < a1 + jag); o = np.abs(dd - 160)
        put(im, q & (o < 21), hx(c[0])); q &= o < 18; put(im, q, ramp(.5 - (dd - 160) / 18 * .1 - (YY - cy - y + 90) / 400, c, 7)); put(im, q & ((tt % 10 < .8) | (np.abs(o - 11) < .8)), hx(c[1])); put(im, q & (o < 3) & (tt % 2 < 1.1), hx("#090b14"))
    rocks(im, 2, [(395 + r.uniform(-30, 130), 200 + r.uniform(-90, 90), r.uniform(1.5, 4)) for _ in range(26)], STEEL)


def dead_city(new):
    im = new("main", .2); cx, cy, R = 730, 560, 270; r = np.random.RandomState(6)
    g = ["#06080a", "#14181b", "#272d2e", "#3f4544", "#5c6059", "#7c7d71"]; ang = math.radians(-104)   # elevator leans slightly left
    bx, by = cx + R * math.cos(ang), cy + R * math.sin(ang); u, v = local(bx, by, ang)
    # dead skyline along the limb, thickest at the elevator foot
    for i in range(-26, 27):
        a = ang + i * .024; h = max(3, (30 * math.exp(-abs(i) / 8) + 5) * r.uniform(.35, 1)); p, q = local(cx, cy, a); w = r.randint(2, 4)
        if r.rand() > .12: t = (p > R - 4) & (p < R + h) & (np.abs(q) <= w); put(im, t, hx(g[2])); put(im, t & (q < -w + 2), hx(g[3]))
    m, lit, lon, lat = sphere(im, cx, cy, R, g, texmap(22, 60), light=(-.5, -.6), rim="#8a8e7e", levels=9)
    # city: streets and blocks fading out from the foot, all dark
    nx, ny = (XX - cx) / R, (YY - cy) / R; nz = np.sqrt(np.clip(1 - nx ** 2 - ny ** 2, 0, 1)); fy = (-.72, -.69); 
    a, b = np.arctan2(nx + .2, nz) * 34, np.arctan2(ny + .72, nz) * 34; n = texmap(40, 60)(lon, lat); far = np.hypot(a * .8, b * 1.1) / 19 + (n - .5) * 1.3
    blk = cell(a + 32, b + 32, 12); city = m & (far < .8) & (blk > .16); fa, fb = a % 1, b % 1
    put(im, city, hx("#0b0e11")); put(im, city & (fa > .28) & (fb > .28), ramp(blk * lit * 1.1 + .1, g, 7))
    # crust cracks
    e = np.abs(texmap(33, 150)(lon, lat) - .5); e2 = np.abs(texmap(35, 90)(lon, lat) - .47); put(im, m & (e < .03) & (lit > .1), hx(g[4]), .45); put(im, m & (e < .02), hx("#040506")); put(im, m & (e2 < .007) & (far > .7), hx("#0a0c0e"))
    # orbital elevator: lattice tower snapped halfway, top half drifting with its station
    def tower(u, v, lo, hi, w0, seed):
        w = w0; tip = hi - 26 * cell(v / 4 + 32, v * 0, seed) if hi < 200 else hi; foot = lo + (24 * cell(v / 4 + 32, v * 0, seed + 1) if lo > 0 else 0); q = (u > foot) & (u < tip) & (np.abs(v) < w)
        put(im, q, hx("#0c1013")); put(im, q & ((np.abs(v) > w - 3) | (np.abs(v) < 1) | ((u + v) % 18 < 2) | ((u - v) % 18 < 2)), hx(g[3])); put(im, q & (v < -w + 3), hx(g[5])); put(im, q & (u % 36 < 5), hx(g[2]))
    fl = (u > -3) & (u < 30) & (np.abs(v) < 26 - u * .55); put(im, fl, hx(g[2])); put(im, fl & (v < -14 + u * .4), hx(g[4])); put(im, fl & (u % 10 < 2), hx(g[1]))
    tower(u, v, 20, 138, 9, 2); im = new("lift", .25); u2, v2 = local(bx - 62, by - 158, ang + .3); tower(u2, v2, 1, 400, 9, 5)
    st = (u2 > 52) & (u2 < 82) & (np.abs(v2) < 46); put(im, st, hx(g[2])); put(im, st & (u2 > 78), hx(g[4])); put(im, st & (np.abs(v2) % 15 < 2), hx(g[1])); put(im, st & (np.abs(u2 - 67) < 3) & (v2 % 6 < 3), hx("#050709")); put(im, st & (v2 < -43), hx(g[4]))
    P = [(bx - 45 + r.normal(0, 22), by - 152 + r.normal(0, 14), r.uniform(1.5, 4)) for _ in range(16)]; rocks(im, 6, P, GREY)


def dyson_sphere(new):
    im = new("main", .2); cx, cy, R = 240, 260, 172
    d = dist(cx, cy); nx, ny = (XX - cx) / R, (YY - cy) / R; nz = np.sqrt(np.clip(1 - nx ** 2 - ny ** 2, 0, 1)); m = d < R; tl, ro = .38, -.3
    x1, y1 = nx * math.cos(ro) + ny * math.sin(ro), -nx * math.sin(ro) + ny * math.cos(ro)
    def shell(z):
        yy, zz = y1 * math.cos(tl) + z * math.sin(tl), -y1 * math.sin(tl) + z * math.cos(tl)
        la = np.arcsin(np.clip(yy, -1, 1)); lo = np.arctan2(x1, zz); a, b = (lo + math.pi) / math.tau * 20, (la + math.pi / 2) / math.pi * 10
        ea = np.minimum(a % 1, 1 - a % 1) * math.tau / 20 * R * np.cos(la); eb = np.minimum(b % 1, 1 - b % 1) * math.pi / 10 * R   # px to nearest strut
        return a, b, ea, eb
    glow = np.exp(-np.maximum(d - 55, 0) / 48); add(im, glow * .75, "#c83018", 10)
    # far side: inner faces lit by the star
    a, b, ea, eb = shell(-nz); on = m & (cell(a, b, 5) > .5); warm = ramp(np.clip(1.15 - d / R * 1.05, 0, 1) * (.75 + .35 * cell(a, b, 6)), ["#2a0c0c", "#5a1a12", "#9a3418", "#d86428"], 7)
    put(im, on, warm); put(im, on & (np.minimum(ea, eb) > 4) & (np.minimum(ea, eb) < 5), hx("#3a100c")); put(im, m & (np.minimum(ea, eb) < 1.6), hx("#5a2016"))
    vv = 1 - d / 58; add(im, np.exp(-np.maximum(d - 58, 0) / 16) * .5, "#e06020", 6); put(im, d < 58, ramp(vv * .85 + fbm(30, 3) * .35, ["#a82c10", "#e8641c", "#ffb048", "#ffeab0"], 7))
    # near side: dark plates outside, struts with a warm inner edge
    a, b, ea, eb = shell(nz); e = np.minimum(ea, eb); h = cell(a, b, 21); lit = np.clip(.32 - nx * .4 - ny * .45, 0, 1); on = m & (h > .7) & ((d > 70) | (h > .97)); cols = ["#120c12", "#2a1e26", "#46343a", "#6a5050", "#94726a"]
    put(im, on, ramp(lit + (h - .85) * .5, cols, 7)); put(im, on & ((np.abs(ea - 9) < .7) | (np.abs(eb - 9) < .7)), hx(cols[0]), .6)
    s = m & (e < 2.6) & ((cell(a * 2, b * 2, 31) > .13) | on); put(im, s, ramp(lit * .8 + .1, cols, 6)); put(im, s & (e > 1.6) & (d < 120), hx("#8a3a1c")); put(im, m & (np.hypot(ea, eb) < 5), hx(cols[3]))
    put(im, m & (d > R - 3) & (cell(np.degrees(np.arctan2(ny, nx)) / 9 + 32, d * 0, 8) > .2), hx(cols[3]))
    q = np.random.RandomState(7)
    def dd(D):   # a few plates adrift
        for x, y, s in ((432, 118, 11), (462, 152, 6), (420, 400, 9), (56, 96, 8), (446, 88, 4), (452, 420, 5)): D.polygon(rot([(-s, -s * .7), (s, -s * .5), (s * .8, s * .7), (-s * .9, s * .5)], x, y, q.uniform(0, 6)), fill=255)
    solid(new("plates", .27), mask(dd), ["#0c080c", "#1c141a", "#2e2228", "#443438"], 2, 4, .1)


def volcanic_world(new):
    im = new("main", .2); w = texmap(14, 90); z = texmap(15, 60)
    m, lit, lon, lat = sphere(im, 230, 200, 155, ["#0a0808", "#1e181a", "#3a2f30", "#5e4c46", "#80695c"], z, rim="#a85030")
    e = np.abs(w(lon, lat) - .5) / np.clip(np.cos(lon) * np.cos(lat) * 1.35, .02, 1)   # veins thin out at the edge
    for lim, col in ((.075, "#4e140c"), (.042, "#a83c14"), (.014, "#d8903c")): put(im, m & (e < lim), hx(col))
    r = np.random.RandomState(3); rocks(new("rocks", .28), 4, [(330 + r.uniform(0, 130), 330 + r.uniform(-20, 130), r.uniform(2, 10)) for _ in range(14)], ["#0c0808", "#201413", "#3c2520", "#58382e"])


def ring_world(new):
    im = new("sun", .06); d = dist(300, 190); add(im, np.exp(-d / 34) * .7, "#d8b070", 7); put(im, d < 22, hx("#f4e4bc"))
    c, s = math.cos(-.28), math.sin(-.28); u, v = (XX - 480) * c + (YY - 250) * s, -(XX - 480) * s + (YY - 250) * c
    land = fbm(46, 8, 2.); R = 640
    for front in (False, True):
        im = new("near_side", .22) if front else new("far_side", .16)
        hw = 62 if front else 26; rr = np.sqrt(np.clip(1 - (u / R) ** 2, 0, 1)) * R * .30 * (1 if front else -1)
        q = (v - rr) / hw; m = (np.abs(q) < 1) & (np.abs(u) < R)
        if front:   # outer hull: plain lengthwise strips, darker towards the bottom
            put(im, m, ramp(.62 - q * .34, ["#080b13", "#101724", "#1a2536", "#28364a"], 6))
            for k in (-.5, .1, .6): put(im, m & (np.abs(q - k) < .025), hx("#0a0e17"))
            put(im, m & (np.abs(q) > .93), hx("#6a5a3c"))
        else:
            put(im, m, ramp(np.where(land > .5, .55 + land * .35, .1 + land * .5), ["#0a2038", "#15425f", "#336042", "#5e7a50", "#8c9474"], 7)); put(im, m & (np.abs(q) > .85), hx("#5c6678"))
    r = np.random.RandomState(8)
    for x in r.uniform(-600, 600, 34):
        y = math.sqrt(1 - (x / R) ** 2) * 192 - 12; lights(im, [(480 + x * c - y * s, 250 + x * s + y * c)], "#a08c58", 2)


def pulsar(new):
    im = new("main", .12); cx, cy = 715, 185; a = -1.0
    dx, dy = XX - cx, YY - cy; u, v = dx * math.cos(a) + dy * math.sin(a), -dx * math.sin(a) + dy * math.cos(a)
    # wide, faint cones instead of a thin bright line
    b = np.clip(1 - np.abs(v) / (5 + np.abs(u) * .17), 0, 1) * np.exp(-np.abs(u) / 190); add(im, b * .36, "#6a80d8", 18)
    for R, q in ((95, .42), (150, .30), (215, .18)):
        e = np.abs(np.hypot(u / .38, v) - R); add(im, np.clip(1 - e / 5, 0, 1) * q, "#a868e0", 8)
    d = dist(cx, cy); add(im, np.exp(-d / 32) * .9, "#90b0ff", 9); put(im, d < 13, hx("#dfe8ff")); put(im, d < 8, hx("#ffffff"))


def spiral_galaxy(new):
    im = new("main", .1); cx, cy = 270, 225; a = -.45
    dx, dy = XX - cx, YY - cy; s = 1.35
    u, v = (dx * math.cos(a) + dy * math.sin(a)) / s, (-dx * math.sin(a) + dy * math.cos(a)) / .52 / s
    d = np.hypot(u, v); th = np.arctan2(v, u); arm = (np.cos(2 * (th - np.log(d + 16) * 2.3)) * .5 + .5) ** 1.2
    f = np.exp(-d / 88) * np.clip((250 - d) / 110, 0, 1)
    g = (arm * .88 + .12) * f * 1.35 * (.8 + fbm(70, 5, octaves=2) * .4) + np.exp(-d / 24) * .8
    put(im, g > .06, np.maximum(im, ramp(g, ["#10122c", "#282870", "#6a409c", "#c878a0", "#f4c0a8", "#fff0d8"], 13)))
    r = np.random.RandomState(5)
    for _ in range(150):
        x, y = int(cx + r.normal(0, 140)) + PAD, int(cy + r.normal(0, 90)) + PAD
        if 0 < x < W and 0 < y < H and g[y, x] > .14: im[y, x] = np.maximum(im[y, x], hx("#b8b8e8"))


SCENES = [hive_planet, ocean_world, split_moon, far_belt, raided_planet, ship_graveyard, broken_station, dead_city, dyson_sphere, volcanic_world, ring_world, pulsar, spiral_galaxy]
