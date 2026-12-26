"""The backdrops Juan chose (issue #190), split in layers. Each function takes `new(name, factor)`,
which returns an empty canvas: far pieces have a small parallax factor and near ones a big one.
Run export_backdrops.py after a change."""
import faction_scenes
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
    "star_gate": ["#04080e", "#0a1826", "#12283a", "#1c3c50"],
    "eclipse": ["#060308", "#12081a", "#200e2c", "#321644"],
    "menhirs": ["#05060a", "#0e1018", "#1a1a2a", "#2a263e"],
    "signal_origin": ["#04020c", "#0c0620", "#1a0c38", "#2c1450"],
    "void_rift": ["#040308", "#0c0816", "#160e26", "#241638"],
    "crumbling_world": ["#080406", "#180a14", "#2a1022", "#401a34"],
    "circuit_world": ["#040807", "#0a1614", "#122622", "#1c3a34"],
    "assembly_cube": ["#05070a", "#0d141a", "#17222c", "#243442"],
    "solar_swarm": ["#080604", "#1a120a", "#2c1e10", "#44301a"],
    "order_fleet": ["#04070f", "#0a1326", "#13213e", "#1f3358"],
    "shielded_world": ["#06060f", "#101026", "#1a1a3e", "#28285a"],
    "imperial_route": ["#030a0c", "#08191e", "#0f2c32", "#1a464a"],
    "imperial_route_violet": ["#07060c", "#12101c", "#201c30", "#322c46"],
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


GOLD = ["#120e0a", "#33271a", "#5e482a", "#927040", "#c49c5c", "#ecd094"]
IVORY = ["#0e1018", "#262a36", "#474c58", "#74767c", "#a4a29c", "#d6d0c0"]
VOID = ["#07050c", "#14101e", "#241c34", "#382c4c", "#524268", "#78648e"]
IRON = ["#090b0d", "#171c20", "#293136", "#404b50", "#5e6b6e", "#8a9694"]


def ortho(lon, lat, k):
    return lon * k + 40, lat * k + 40


def star_gate(new):
    im = new("veil", .16); cx, cy = 245, 245; u, v = (XX - cx) / .62, YY - cy; d = np.hypot(u, v)
    add(im, (d < 150) * (.12 + .2 * np.clip(d / 150, 0, 1) ** 3 + .09 * (fbm(46, 5, 2.) - .5)), "#4a9ad0", 14)
    im = new("gate", .2); t = np.degrees(np.arctan2(v, u)) % 360; face = -.45 * np.cos(np.radians(t)) - .6 * np.sin(np.radians(t))
    side = np.hypot((XX - cx - 13) / .62, v); s = (side < 184) & (side > 148) & (d > 184); put(im, s, ramp(.22 + face * .15, IVORY, 6))
    m = (d > 150) & (d < 184); put(im, (d > 148) & (d < 186), hx(IVORY[0])); put(im, m, ramp(.52 + face * .4, IVORY, 7))
    put(im, m & (np.abs(d - 167) < 5), ramp(.5 + face * .4, GOLD, 6)); put(im, m & (t % 15 < .9), hx(IVORY[1])); put(im, m & (np.abs(d - 167) < 2.5) & (t % 15 > 6) & (t % 15 < 9), hx("#bfe8ff"))
    def pylons(D):
        for a in (45, 135, 225, 315):
            c, q = math.cos(math.radians(a)), math.sin(math.radians(a)); x, y = cx + c * 188 * .62, cy + q * 188
            D.polygon([(x - 13, y), (x + 13, y), (x + c * 34 + 5, y + q * 66), (x + c * 34 - 5, y + q * 66)], fill=255)
    solid(im, mask(pylons), GOLD, 4, 3, .1)
    sphere(new("planet", .08), 830, 420, 46, ["#0a0e1a", "#2c3c54", "#7890a4", "#d0d8d0"], texmap(5, 50), rim="#d8e4e4")


def eclipse(new):
    im = new("star", .1); cx, cy = 720, 200; d = dist(cx, cy); th = np.arctan2(YY - cy, XX - cx)
    ray = .62 + .38 * np.sin(th * 5 + 1.3) * np.sin(th * 3 + .4) + .16 * np.sin(th * 13)
    add(im, np.exp(-np.maximum(d - 112, 0) / (40 * np.clip(ray, .25, 1.2))) * .62, "#b04ad0", 10); add(im, np.exp(-np.maximum(d - 112, 0) / 9) * .7, "#ffd8f0", 6)
    e = dist(cx - 82, cy + 78); add(im, np.exp(-e / 13), "#fff0ff", 7)
    im = new("moon", .13); put(im, d < 113, hx("#08050c")); put(im, (d < 113) & (texmap(5, 40)((XX - cx) / 140, (YY - cy) / 140) > .6), hx("#0d0914"))
    rocks(new("rocks", .24), 5, [(110, 420, 26), (165, 462, 12), (70, 476, 9), (210, 408, 7), (140, 372, 6)], VOID)


def menhirs(new):
    def slab(im, x, y, w, h, a, cols, seed, glow):
        r = np.random.RandomState(seed); L = [(-w * .5, -h * .42), (-w * .2, -h * .5), (w * .34, -h * .46), (w * .5, -h * .3), (w * .46, h * .34), (w * .1, h * .5), (-w * .36, h * .4)]
        m = solid(im, mask(lambda D: D.polygon(rot(L, x, y, a), fill=255)), cols, 7, seed, .35, 9, .4)
        u, v = local(x, y, a); pts = [(w * r.uniform(-.12, .12), -h * .36)]
        for k in range(7): pts.append((np.clip(pts[-1][0] + w * r.uniform(-.24, .24), -w * .3, w * .3), pts[-1][1] + h * .1))
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            t = np.clip((v - y0) / (y1 - y0), 0, 1); q = np.abs(u - x0 - (x1 - x0) * t); on = m & (v >= y0) & (v < y1); put(im, on & (q < 4), hx("#0a0610")); put(im, on & (q < 1.8), hx(glow))
    far = ["#07070c", "#10101a", "#1a1928", "#262338"]
    im = new("far", .1)
    for i, (x, y, w, h, a) in enumerate(((360, 110, 40, 120, .3), (640, 80, 34, 96, -.4), (560, 455, 44, 110, .9), (430, 420, 26, 70, -.2))): slab(im, x, y, w, h, a, far, i, "#3a2456")
    im = new("near", .22)
    for i, (x, y, w, h, a) in enumerate(((110, 270, 116, 400, .16), (860, 330, 130, 440, -.22))): slab(im, x, y, w, h, a, VOID, i + 7, "#8a48c0")
    rocks(new("rocks", .28), 3, [(232, 440, 12), (252, 402, 6), (208, 118, 9), (736, 170, 10), (712, 206, 5), (754, 482, 8)], VOID)


def void_rift(new):
    im = new("glow", .16); y0, y1 = -40, 600; t = np.clip((YY - y0) / (y1 - y0), 0, 1)
    j = (fbm(90, 14) - .5)[:, :1] * 150 + (fbm(24, 15) - .5)[:, :1] * 46; c = 735 - 150 * (t - .5) + j; w = np.clip(np.sin(t * math.pi), 0, 1) ** .8 * (30 + (fbm(30, 16)[:, :1]) * 44)
    q = np.abs(XX - c) - w; add(im, np.exp(-np.maximum(q, 0) / 34) * .5 * np.sin(t * math.pi), "#7a30c0", 9)
    im = new("rift", .16); live = (YY > y0) & (YY < y1); put(im, live & (q < 7), hx("#5a2494")); put(im, live & (q < 3.5), hx("#c888f0")); put(im, live & (q < 0), hx("#020104"))
    r = np.random.RandomState(4)
    for _ in range(46):
        x, y = r.uniform(600, 860), r.uniform(20, 520); put(im, (dist(x, y) < r.uniform(.7, 1.6)) & (q < -3), hx("#6a5088"))
    P = []
    for _ in range(26): y = r.uniform(30, 510); P.append((735 - 150 * ((y + 40) / 640 - .5) + r.choice((-1, 1)) * r.uniform(80, 150), y, r.uniform(2, 9)))
    rocks(new("shards", .23), 9, P, VOID)


def crumbling_world(new):
    im = new("hole", .1); hx0, hy0 = 800, 130; dx, dy = XX - hx0, YY - hy0; d = np.hypot(dx, dy); th = np.arctan2(dy, dx)
    arm = np.clip(np.cos(th * 2 + np.log(d + 8) * 4.2), 0, 1) ** 1.3; g = arm * np.exp(-np.maximum(d - 27, 0) / 42); add(im, g * .75, "#c04a90", 9); put(im, dist(hx0, hy0) < 27, hx("#020103")); add(im, np.clip(1 - np.abs(dist(hx0, hy0) - 29) / 2.5, 0, 1) * .7, "#ffc8e8", 4)
    im = new("main", .2); cx, cy, R = 240, 320, 145; base = np.zeros_like(im) + im; m, lit, lon, lat = sphere(im, cx, cy, R, ["#0c0810", "#33202e", "#6a3e4c", "#a8707a", "#dcb0a8"], texmap(19, 60), rim="#f0c0c8")
    f = fbm(20, 7); edge = ((XX - cx) * .86 - (YY - cy) * .5) / R + (f - .5) * .95; gone = (edge > .42) & (dist(cx, cy) < R + 20); put(im, gone, base)
    put(im, m & (edge > .36) & (edge <= .42), hx("#e07aa8")); put(im, m & (edge > .28) & (edge <= .36), hx("#5a2440"))
    r = np.random.RandomState(2); P = []
    for i in range(110):
        t = r.rand() ** 1.25; x = 335 + 420 * t + r.normal(0, 30 * (1 - t) + 4); y = 262 - 118 * t - 70 * math.sin(t * math.pi) + r.normal(0, 42 * (1 - t) + 3); P.append((x, y, max(1.2, r.uniform(2, 13) * (1 - t) ** 1.3)))
    rocks(new("stream", .17), 6, P, ["#0c080e", "#2a1a26", "#583644", "#8a5a66"])


def circuit_world(new):
    im = new("main", .2); cx, cy, R = 710, 330, 155
    m, lit, lon, lat = sphere(im, cx, cy, R, ["#060a0a", "#14201e", "#2a3c38", "#4c645c", "#84988a"], None, rim="#a8c8a8"); a, b = ortho(lon, lat, 7); h = cell(a, b, 5)
    fa, fb = a % 1, b % 1; put(im, m & (h > .55) & (np.minimum(fa, 1 - fa) > .12) & (np.minimum(fb, 1 - fb) > .12), ramp(lit * .8 + .18 * h, ["#0a100f", "#1e2e2a", "#3e564e", "#6e887a"], 6))
    A, B = a * 3, b * 3; ka, kb = np.floor(A), np.floor(B); hor = cell(A / 5, B, 11) > .72; ver = cell(A, B / 5, 12) > .72; line = (hor & (np.abs(B % 1 - .5) < .13)) | (ver & (np.abs(A % 1 - .5) < .13))
    put(im, m & line, hx("#0a1412")); put(im, m & line & (lit < .5), hx("#7aa83c")); put(im, m & hor & ver & (np.hypot(A % 1 - .5, B % 1 - .5) < .36), hx("#c8e070")); put(im, m & (h > .93) & (np.abs(fa - .5) < .3) & (np.abs(fb - .5) < .3), hx("#080c0c"))
    im = new("satellites", .27)
    for x, y, a0 in ((505, 170, .4), (560, 118, .4)): put(im, (np.abs(local(x, y, a0)[0]) < 15) & (np.abs(local(x, y, a0)[1]) < 4), hx("#33443e")); put(im, (np.abs(local(x, y, a0)[0]) < 4) & (np.abs(local(x, y, a0)[1]) < 7), hx("#6e887a"))


def assembly_cube(new):
    im = new("main", .2); cx, cy, S = 240, 260, 118; r = np.random.RandomState(5); C, Q = S * .866, S * .5
    faces = (((0, 0), (-C, -Q), (0, S), .62), ((0, 0), (C, -Q), (0, S), .26), ((0, -S), (-C, Q), (C, Q), .86))
    N = 5
    def quad(o, e, f, i, j, g=.05): return [(cx + o[0] + e[0] * a + f[0] * b, cy + o[1] + e[1] * a + f[1] * b) for a, b in (((i + g) / N, (j + g) / N), ((i + 1 - g) / N, (j + g) / N), ((i + 1 - g) / N, (j + 1 - g) / N), ((i + g) / N, (j + 1 - g) / N))]
    hexa = [(cx + x, cy + y) for x, y in ((0, -S), (C, -Q), (C, Q), (0, S), (-C, Q), (-C, -Q))]; put(im, np.asarray(mask(lambda D: D.polygon(hexa, fill=255))) > 127, hx("#0a0e12"))
    for k, (o, e, f, tone) in enumerate(faces):
        for i in range(N):
            for j in range(N):
                z = r.rand(); gone = (k == 1 and i > 2 and j < 2) or (k == 2 and i + j > 6) or z < .08; M = np.asarray(mask(lambda D: D.polygon(quad(o, e, f, i, j), fill=255))) > 127
                if gone: put(im, M, hx("#14100c")); put(im, M & ((np.floor(XX + YY * 2) % 14 < 3)), hx("#8a4a1c")); continue
                put(im, M, ramp(np.full_like(XX, tone + (z - .5) * .2), IRON, 9)); I = np.asarray(mask(lambda D: D.polygon(quad(o, e, f, i, j, .27), fill=255))) > 127
                if z > .5: put(im, I, ramp(np.full_like(XX, tone - .16), IRON, 9))
                if z > .88: put(im, I, hx("#a8c850"))
    im = new("pieces", .26)
    for x, y, s in ((392, 150, 20), (430, 196, 13), (404, 246, 9), (458, 128, 9), (372, 92, 12)):
        c, q = s * .866, s * .5
        for p, t in (([(0, 0), (-c, -q), (-c, q), (0, s)], .6), ([(0, 0), (c, -q), (c, q), (0, s)], .26), ([(0, 0), (-c, -q), (0, -s), (c, -q)], .85)): put(im, np.asarray(mask(lambda D: D.polygon([(x + a, y + b) for a, b in p], fill=255))) > 127, ramp(np.full_like(XX, t), IRON, 9))


def solar_swarm(new):
    im = new("star", .08); cx, cy = 735, 215; d = dist(cx, cy); add(im, np.exp(-d / 62) * .85, "#e08a30", 10); put(im, d < 40, ramp(1 - d / 60 + fbm(20, 3) * .2, ["#e87820", "#ffc060", "#fff0c0"], 5))
    r = np.random.RandomState(3)
    def mirrors(name, factor, s, lo, hi, cols, chance):
        im = new(name, factor); w = s * 1.75
        for row in range(-12, 13):
            for col in range(-12, 13):
                x, y = cx + (col + .5 * (row % 2)) * w, cy + row * s * 1.52; q = math.hypot(x - cx, y - cy)
                if not lo < q < hi or r.rand() > chance * (1.25 - q / hi): continue
                M = np.asarray(mask(lambda D: D.polygon([(x + s * .9 * math.cos(math.radians(60 * k + 30)), y + s * .9 * math.sin(math.radians(60 * k + 30))) for k in range(6)], fill=255))) > 127
                g = .8 - q / hi * .62 + ((XX - x) * (cx - x) + (YY - y) * (cy - y)) / (q * s) * .16; put(im, M, ramp(g, cols, 7)); put(im, M & (np.abs((XX - x) * .5 + (YY - y) * .87) < .8), hx(cols[0]), .6)
    mirrors("far_mirrors", .13, 13, 62, 190, ["#0e0b0a", "#2a1c14", "#54341c", "#8a5828"], .8); mirrors("mirrors", .21, 27, 105, 310, ["#0c0c10", "#22222a", "#453c3a", "#7a5c3c", "#c08c48"], .62)


HULL = [(0, -.045), (.1, -.07), (.3, -.075), (.6, -.05), (.86, -.022), (1, 0), (.72, .03), (.3, .055), (.1, .048), (0, .03)]
TOWER = [(.12, -.06), (.155, -.15), (.21, -.15), (.225, -.112), (.31, -.105), (.37, -.06)]
FIN = [(.2, .04), (.27, .105), (.36, .105), (.47, .035)]


def fleet(im, ships, cols, trim=None, window=None, engine=None, seed=1, a=0.):
    """Cruisers seen from the side. ships = (x of the stern, y, length, facing right)."""
    P = lambda pts, s: rot([(px * s[2] * (1 if s[3] else -1), py * s[2]) for px, py in pts], s[0], s[1], a)
    big = max(s[2] for s in ships)
    solid(im, mask(lambda D: [D.polygon(P(q, s), fill=255) for s in ships for q in (FIN, TOWER, HULL)]), cols, max(1.2, big / 75), seed, .1, 8, .42)
    r = np.random.RandomState(seed)
    if trim: put(im, np.asarray(mask(lambda D: [D.polygon(P([(.02, -.012), (.8, -.012), (.93, -.002), (.8, .002), (.02, .004)], s), fill=255) for s in ships])) > 127, hx(trim))
    if window:
        for s in ships:
            n = int(s[2] / 9)
            for row, x0, x1 in ((-.045, .12, .55), (.026, .12, .6), (-.13, .165, .21)): lights(im, [q for q in P([(x, row) for x in np.linspace(x0, x1, max(2, int(n * (x1 - x0) * 2)))], s) if r.rand() > .35], window, 2 if s[2] > 160 else 1)
    if engine:
        for s in ships:
            for dy in (-.025, .008): x, y = P([(-.006, dy)], s)[0]; add(im, np.exp(-np.hypot((XX - x) * .55, YY - y) / (s[2] * .022)) * .8, engine, 6)


def order_fleet(new):
    sphere(new("moon", .06), 170, 110, 40, ["#0a0e1c", "#2c3a58", "#7084a4", "#c4ccd8"], texmap(5, 50), rim="#d0dcf0")
    r = np.random.RandomState(4)
    fleet(new("far", .1), [(330 + i * 74 + r.uniform(-12, 12), 90 + (i * 37) % 95 + r.uniform(-8, 8), r.uniform(44, 60), True) for i in range(8)], ["#0b1220", "#162136", "#22304a", "#30415e"], None, "#6a7890", "#3a6aa0", 2)
    fleet(new("middle", .16), [(560, 235, 120, True), (640, 185, 120, True), (640, 290, 120, True), (490, 190, 104, True), (480, 285, 104, True)][:3], ["#0c1322", "#1b2840", "#2c3d5a", "#425676", "#5e7492"], "#6a5a38", "#c8a868", "#4a88c8", 3)
    fleet(new("near", .22), [(-40, 430, 330, True), (560, 455, 350, True)], ["#0a0f1a", "#1a2436", "#2e3b50", "#48566c", "#6c7a8c", "#98a2ac"], "#8a7040", "#e0b868", "#5aa0e0", 5)


def shielded_world(new):
    im = new("main", .2); cx, cy, R = 715, 300, 112; sphere(im, cx, cy, R, ["#080a20", "#1e2a5c", "#3c5c94", "#7aa0b8", "#d8dcc8"], texmap(23, 70, 1.8), rim="#d8e0f0")
    S = 168; nx, ny = (XX - cx) / S, (YY - cy) / S; d = np.hypot(nx, ny); m = d < 1; lat = np.arcsin(np.clip(ny, -1, 1)); lon = np.arcsin(np.clip(nx / np.sqrt(np.clip(1 - ny * ny, 1e-4, 1)), -1, 1))
    q, p = lon * 5, lat * 5; row = np.floor(p / .87); s = q + .5 * (row % 2); col = np.floor(s); fx, fy = s - col - .5, p / .87 - row - .5; e = np.maximum(np.abs(fx), np.abs(fx) * .5 + np.abs(fy) * .8); h = cell(row + 32, col + 32, 8)
    k = np.clip(d, 0, 1) ** 3; add(im, m * (.03 + k * .2), "#a08cff", 14); add(im, m * (e > .455) * (.2 + k * .35), "#c8b8ff", 8); add(im, m * (h > .84) * (e < .42) * .2, "#d8c8ff", 6); add(im, np.clip(1 - np.abs(d - 1) * S / 2.5, 0, 1) * .6, "#d8ccff", 4)
    im = new("emitters", .24)
    for a in (150, 200, 250): 
        x, y = cx + math.cos(math.radians(a)) * 214, cy + math.sin(math.radians(a)) * 214
        solid(im, mask(lambda D: [D.polygon(rot([(-16, -5), (10, -9), (16, 0), (10, 9), (-16, 5)], x, y, math.radians(a + 180)), fill=255), D.polygon(rot([(-9, -20), (-3, -20), (-3, 20), (-9, 20)], x, y, math.radians(a + 180)), fill=255)]), GOLD, 2, 3, .05)


LENS = 900


def paint(im, polys):
    """Flat coloured polygons, in order."""
    pic = Image.new("RGB", (W, H)); cover = Image.new("L", (W, H)); a, b = Pen(ImageDraw.Draw(pic)), Pen(ImageDraw.Draw(cover))
    for pts, col in polys: a.polygon(pts, fill=tuple(int(v) for v in col)); b.polygon(pts, fill=255)
    put(im, np.asarray(cover) > 127, np.asarray(pic, np.float32))


def tone(v, cols): return ramp(np.array([[v]], np.float32), cols, 8)[0, 0]


def route_at(t):
    """Centre of the imperial route in camera space (x right, y down, z away). All of it is far: the
    gates only lose a third of their size from the left of the screen (t = 0) to the capital (t = 1)."""
    z = 2.55 + 1.25 * t; sx = -10 + 745 * t; sy = 214 - 64 * math.sin((t + .1) * 2.3)
    return np.array([(sx - 480) * z / LENS, (sy - 270) * z / LENS, z])


def beside(t, along=0., x=0., y=0., path=route_at):
    """Screen point next to a route: `along` it, to its side and below, in pixels at z = 1."""
    p = path(t); d = path(t + .01) - path(t - .01); d /= np.linalg.norm(d); d[2] += .42; d /= np.linalg.norm(d); side = np.array([d[2], 0, -d[0]]); side /= np.linalg.norm(side); down = np.cross(d, side)
    q = p + (d * along + side * x + down * y) / LENS
    return 480 + LENS * q[0] / q[2], 270 + LENS * q[1] / q[2]


def hoop(t, pal, R=48, depth=16, n=28, path=route_at, great=False):
    """Gate: walls with lit windows, plated front face, gold rims, top spire, keel and side fins."""
    z = path(t)[2]; dim = 1.0 - .1 * z; polys = []; steps = [i / n * math.tau for i in range(n + 1)]
    P = lambda r, a, k: beside(t, k, r * math.cos(a), r * math.sin(a), path)
    F = lambda k, *pts: [beside(t, k, x * R, y * R, path) for x, y in pts]
    def slabs(k, v):
        for q, w in (([(-.1, -.95), (.1, -.95), (.05, -1.42), (0, -1.72), (-.05, -1.42)], .62), ([(-.16, -.97), (.16, -.97), (.12, -1.16), (-.12, -1.16)], .5), ([(-.09, .96), (.09, .96), (0, 1.38)], .3),
                     ([(-.96, -.13), (-.96, .13), (-1.3, .05), (-1.3, -.05)], .55), ([(.96, -.13), (.96, .13), (1.3, .05), (1.3, -.05)], .36)): polys.append((F(k, *q), tone(w * v, pal["trim"]) * dim))
    def ring(k0, k1):
        for i, (a, b) in enumerate(zip(steps, steps[1:])):
            m = (a + b) / 2
            for r, cols, side, sign in ((R, pal["hull"], 1, 1), (R * .8, pal["hull"], -1, -1)):
                q = [P(r, a, k0), P(r, b, k0), P(r, b, k1), P(r, a, k1)]; area = sum(q[j - 1][0] * q[j][1] - q[j][0] * q[j - 1][1] for j in range(4))
                if area * sign >= 0: continue
                polys.append((q, tone(.32 - side * (.24 * math.sin(m) + .1 * math.cos(m)) - (.07 if i % 4 == 0 else 0), cols) * dim))
                if i % 2 and R / z > 19: h = k0 + (k1 - k0) * .42; polys.append(([P(r, a + .03, h), P(r, b - .03, h), P(r, b - .03, h + 3.4), P(r, a + .03, h + 3.4)], hx(pal["window"]) * dim))
        for i, (a, b) in enumerate(zip(steps, steps[1:])):
            m = (a + b) / 2; lit = .6 - .22 * math.sin(m) - .12 * math.cos(m)
            for r0, r1, cols, e in ((.79, .85, pal["trim"], .1), (.85, .95, pal["hull"], -.12 if i % 4 == 0 else 0), (.95, 1.02, pal["trim"], 0)): polys.append(([P(R * r0, a, k0), P(R * r0, b, k0), P(R * r1, b, k0), P(R * r1, a, k0)], tone(lit + e, cols) * dim))
            if i % 4 == 2 and R / z > 19: polys.append(([P(R * .885, a, k0), P(R * .885, b, k0), P(R * .92, b, k0), P(R * .92, a, k0)], hx(pal["beacon"]) * dim))
    if great:
        ring(depth * 1.9, depth * 2.6)
        for x in (-.62, .62): polys.append((F(-1, (x - .1, .82), (x + .1, .82), (x + .1, 1.42), (x, 1.3), (x - .1, 1.42)), hx(pal["banner"]) * dim)); polys.append((F(-1.5, (x - .03, .86), (x + .03, .86), (x + .03, 1.22), (x - .03, 1.22)), tone(.8, pal["trim"]) * dim))
    slabs(depth * .5, .8); ring(0, depth); return polys


def cruiser(t, pal, x, s, back=False, path=route_at):
    """Convoy ship in profile along the route: hull, lit deck, bridge and keel. Returns polygons, windows and engine."""
    k = -1 if back else 1; z = path(t)[2]; dim = 1 - .06 * z; E = lambda *pts: [beside(t, a * s * k, x, b * s, path) for a, b in pts]
    polys = [(E((-12, 2), (6, 2), (-1, 7), (-8, 7)), tone(.22, pal["hull"]) * dim), (E((-15, -2), (4, -3), (19, 1), (4, 3), (-15, 3)), tone(.5, pal["hull"]) * dim),
             (E((-15, -2), (4, -3), (19, 1), (-15, 0)), tone(.74, pal["hull"]) * dim), (E((-11, -2), (-9, -8), (-5, -8), (-3, -5), (1, -3)), tone(.62, pal["hull"]) * dim), (E((-13, .3), (12, .6), (12, 1.3), (-13, 1.2)), tone(.7, pal["trim"]) * dim)]
    return polys, E(*[(a, 1.9) for a in range(-11, 6, 4)], (-7, -6)), E((-16, .5))[0]


def draw_route(im, pal, gates, ships, path=route_at, t0=-.42, t1=.965, buoys=()):
    ts = np.linspace(t0, t1, 90); line = lambda x, y: [beside(t, 0, x, y, path) for t in ts]
    add(im, (np.asarray(mask(lambda D: D.polygon(line(-14, 18) + line(14, 18)[::-1], fill=255))) > 127) * .15, pal["lane"], 20)
    for x in (-14, 14): add(im, (np.asarray(mask(lambda D: D.line(line(x, 18), fill=255, width=1))) > 127) * .42, pal["lane_edge"], 10)
    for x, y in [beside(t, 0, x, 18, path) for t in buoys for x in (-14, 14)]: lights(im, [(x, y)], pal["beacon"], 1)
    items = [(path(t)[2], 0, (t, R, g)) for t, R, g in gates] + [(path(s[0])[2], 1, s) for s in ships]
    for _, kind, it in sorted(items, key=lambda p: -p[0]):
        if kind == 0:
            t, R, g = it
            if g: film = mask(lambda D: D.polygon([beside(t, 4, R * .8 * math.cos(a), R * .8 * math.sin(a), path) for a in np.linspace(0, math.tau, 40)], fill=255)); add(im, (np.asarray(film) > 127) * (.1 + .12 * fbm(16, 5)), pal["lane"], 16)
            paint(im, hoop(t, pal, R, path=path, great=g)); continue
        polys, windows, (ex, ey) = cruiser(it[0], pal, it[1], it[2], it[3], path); paint(im, polys); size = it[2] / path(it[0])[2]
        if size > .4: lights(im, windows, pal["window"], 1)
        add(im, np.exp(-np.hypot((XX - ex) * .6, YY - ey) / (2.6 * size)) * .95, pal["back"] if it[3] else pal["engine"], 6)


def capital(im, pal, cx, cy, R):
    """The capital: day side to the right, city lights at night."""
    m, lit, lon, lat = sphere(im, cx, cy, R, pal["planet"], texmap(12, 50, 1.8), light=(.6, -.55), rim=pal["planet"][-1], levels=13); a, b = ortho(lon, lat, 15); night = m & (lit < .3) & (np.hypot(lon, lat) < 1.12)
    n = texmap(44, 70)(lon, lat); town = night & (n > .5) & (cell(a * 2, b * 2, 3) > .72); put(im, town, hx(pal["window"]), .75); put(im, night & (n > .44) & ((a % 3 < .12) | (b % 3 < .12)), hx(pal["window"]), .3)


def grand_route(new, pal):
    s = new("star", .05); sx, sy = 912, 78; d = dist(sx, sy); add(s, np.exp(-d / 34) * .6, pal["star"], 18); add(s, np.clip(1 - np.abs(YY - sy) / 1.6, 0, 1) * np.exp(-np.abs(XX - sx) / 60) * .6, pal["star"], 8); put(s, d < 7, hx("#fff6e0"))
    far = new("far_world", .045); sphere(far, 96, 505, 118, pal["far"], texmap(27, 60, 2.6), light=(.62, -.62), rim=pal["far"][-1], levels=8)
    capital(new("capital", .07), pal, 800, 178, 104)
    gates = [(-.44 + .088 * i, 72 if i % 4 == 1 else 54, i % 4 == 1) for i in range(17)]
    draw_route(new("route", .075), pal, gates, [(-.396 + .088 * i, 0, 1.55, False) for i in (0, 2, 5, 7, 8, 10, 12, 14)], t1=.985, buoys=np.arange(-.44, .98, .022))


VIOLET = dict(hull=IVORY, trim=GOLD, window="#ffdf98", beacon="#bfe4ff", lane="#5a90e0", lane_edge="#90c0ff", engine="#70b8ff", back="#ffb060", star="#c89a70", banner="#7c2c3c", far=["#08070e", "#151320", "#242034", "#383048"], planet=["#0b0b16", "#2c2838", "#6e6064", "#b89c80", "#f0e0bc"])
TEAL = dict(hull=["#0a1214", "#1a2a2e", "#344a4c", "#5e7470", "#94a294", "#d0d2b8"], trim=["#140c08", "#3e2214", "#74431f", "#b0702e", "#dca24c", "#f8dc94"], window="#ffd488", beacon="#fff0c0", lane="#c08a4a", lane_edge="#e8c080", engine="#ffd090", back="#80e0d0", star="#e0a060", banner="#8a3420", far=["#040b0d", "#0b1a1e", "#142c30", "#204246"],
            planet=["#04100f", "#0e2c30", "#22605e", "#62a08a", "#d8e4b8"])


def imperial_route(new): grand_route(new, TEAL)


def imperial_route_violet(new): grand_route(new, VIOLET)


def signal_origin(new):
    """Secret stage: a huge singularity calling from the middle of nowhere; its signal opens in broken arcs."""
    cx, cy = 690, 215; d = dist(cx, cy); th = np.arctan2(YY - cy, XX - cx)
    im = new("signal", .05)
    for i, r in enumerate(range(170, 760, 58)):  # the call, fainter with distance
        gap = np.cos(th * (3 + i % 3) + i * 1.7) > -.35
        add(im, np.clip(1 - np.abs(d - r) / 1.7, 0, 1) * gap * .62 * math.exp(-i / 5), "#b45cff" if i % 2 else "#ff6ad0", 8)
    im = new("glow", .08); add(im, np.exp(-np.maximum(d - 70, 0) / 60) * .5, "#7a2cc8", 16)
    im = new("hole", .09); tilt = -.32; c, s = math.cos(tilt), math.sin(tilt); u, v = (XX - cx) * c + (YY - cy) * s, -(XX - cx) * s + (YY - cy) * c
    grain = fbm(26, 31, 3.); halo = np.clip(1 - np.abs(d - 84) / 15, 0, 1) * (.65 + .6 * grain); add(im, halo, "#ff8a5c", 9); put(im, d < 71, hx("#010003")); add(im, np.clip(1 - np.abs(d - 73) / 2.6, 0, 1), "#fff0d8", 5)
    e = np.hypot(u, v * 7.5); disc = np.clip((e - 80) / 26, 0, 1) * np.clip((232 - e) / 120, 0, 1) * (.45 + 1.1 * fbm(18, 32, 5.)); front = (d > 71) | (v > 0)
    hot = np.clip((190 - e) / 100, 0, 1)[..., None]; col = hx("#c03ca0") * (1 - hot) + hx("#ffd0a0") * hot; a = np.round(np.clip(disc * front, 0, 1) * 9)[..., None] / 9; im[:] = im * (1 - a) + col * a
    im = new("beacons", .14)  # dead relays that once answered
    for x, y, k, lean in ((215, 395, .75, -.2), (395, 120, .45, .35), (120, 165, .32, -.5), (840, 440, .55, .3)):
        q = lambda *pts: [(x + (px * math.cos(lean) - py * math.sin(lean)) * k, y + (px * math.sin(lean) + py * math.cos(lean)) * k) for px, py in pts]
        put(im, np.asarray(mask(lambda D: D.polygon(q((-3, -14), (3, -14), (5, 44), (-5, 44)), fill=255))) > 127, hx("#241a3c"))
        put(im, np.asarray(mask(lambda D: D.polygon(q((-26, -30), (-15, -15), (0, -9), (15, -15), (26, -30), (13, -21), (0, -18), (-13, -21)), fill=255))) > 127, hx("#4c3a70"))
        put(im, np.asarray(mask(lambda D: D.polygon(q((-20, 14), (-5, 12), (-5, 20), (-20, 22)), fill=255))) > 127, hx("#33264e")); put(im, np.asarray(mask(lambda D: D.polygon(q((5, 12), (20, 14), (20, 22), (5, 20)), fill=255))) > 127, hx("#33264e"))
        lights(im, q((0, -34)), "#ff7ad8", 1)


SCENES = [signal_origin, hive_planet, ocean_world, split_moon, far_belt, raided_planet, ship_graveyard, broken_station, dead_city, dyson_sphere, volcanic_world, ring_world, pulsar, spiral_galaxy,
          star_gate, eclipse, menhirs, void_rift, crumbling_world, circuit_world, assembly_cube, solar_swarm,
          order_fleet, shielded_world, imperial_route, imperial_route_violet,
          *faction_scenes.SCENES]
SKIES.update(faction_scenes.SKIES)
