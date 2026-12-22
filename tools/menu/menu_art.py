"""Pixel art of the main menu: the four stations, the jump gate, the logo and the command bridge.
Same helpers and shading as the arena backdrops (tools/backdrops/engine.py), so everything shares
one pixel size. Run: python3 tools/menu/menu_art.py [name...]  (needs numpy and Pillow)."""
import sys
from multiprocessing import Pool
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/backdrops"))
from engine import *  # noqa: E402,F403
from export_backdrops import cut_out  # noqa: E402

OUT = ROOT / "game/assets/textures/menu"
CX, CY = 480, 270
HULL = ["#07080e", "#151926", "#272d3e", "#3e465a", "#5c657a", "#838c9e", "#b9c2ce"]
WARM = ["#0c0908", "#231a16", "#40302a", "#644c3e", "#8c6e58", "#b49a7c", "#dcc8a4"]
DARK = "#05060b"
CYAN, GREEN, AMBER, LILAC, PINK = "#5ce8ff", "#66ffa0", "#ffc24c", "#b9bcff", "#ff5ae4"
ART = {}


def art(function):
    ART[function.__name__] = function
    return function


def angle(cx=CX, cy=CY): return np.degrees(np.arctan2(YY - cy, XX - cx)) % 360


def plate(im, x0, y0, x1, y1, cols=HULL, tone=.55, seam=9, seed=1, round_=False):
    """A hull block: dark outline, lit top edge, panels of slightly different tone and rivets."""
    m = (XX >= x0) & (XX < x1) & (YY >= y0) & (YY < y1)
    put(im, (XX >= x0 - 1) & (XX < x1 + 1) & (YY >= y0 - 1) & (YY < y1 + 1), hx(DARK))
    s = (XX - x0) / max(1, x1 - x0) if round_ else (YY - y0) / max(1, y1 - y0)
    v = tone + (.32 * np.cos((s - .3) * 2.9) - .12 if round_ else .16 - .34 * s)
    row = np.floor((YY - y0) / seam); col = np.floor((XX - x0 + (row % 2) * seam * .8) / (seam * 1.6))
    v = v + (cell(row, col + seed, seed) - .5) * .14
    put(im, m, ramp(v, cols, 8))
    seams = ((YY - y0) % seam < 1) | ((XX - x0 + (row % 2) * seam * .8) % (seam * 1.6) < 1)
    put(im, m & seams, hx(cols[1]), .6)
    put(im, m & (YY < y0 + 1), hx(cols[-1])); put(im, m & (XX < x0 + 1), hx(cols[-2]), .7)
    put(im, m & (YY >= y1 - 1), hx(cols[1]))
    return m


def poly(im, points, cols=HULL, blur=3, base=.46, seed=1):
    return solid(im, mask(lambda D: D.polygon(points, fill=255)), cols, blur, seed, .16, 9., base)


def strip(im, x0, y, x1, color, on=2, off=2):
    m = (XX >= x0) & (XX < x1) & (YY >= y) & (YY < y + 1) & ((XX - x0) % (on + off) < on)
    put(im, m, hx(color))


def windows(im, x0, y0, cols_, rows, color, dx=4, dy=5, seed=1, w=2, h=2, lit=.62):
    r = np.random.RandomState(seed)
    for j in range(rows):
        for i in range(cols_):
            x, y = x0 + i * dx, y0 + j * dy
            c = hx(color) * r.uniform(.6, 1) if r.rand() < lit else hx("#0a0e1a")
            put(im, (XX >= x) & (XX < x + w) & (YY >= y) & (YY < y + h), c)


def lamp(im, x, y, color, r=7, core=1.6):
    d = dist(x, y); add(im, np.clip(1 - d / r, 0, 1) ** 1.6 * .8, color, 6); put(im, d < core, hx(color) * .35 + 165)


def truss(im, ax, ay, bx, by, w=4, cols=HULL):
    a = math.atan2(by - ay, bx - ax); u, v = local(ax, ay, a); L = math.hypot(bx - ax, by - ay)
    m = (u >= 0) & (u <= L) & (np.abs(v) <= w); put(im, (u >= -1) & (u <= L + 1) & (np.abs(v) <= w + 1), hx(DARK))
    put(im, m, hx(cols[1])); put(im, m & (((u + v) % 9 < 1.5) | ((u - v) % 9 < 1.5)), hx(cols[3]))
    put(im, m & (v <= -w + 1), hx(cols[5])); put(im, m & (v >= w - 1), hx(cols[3]))


def solar(im, x0, y0, x1, y1, seed=1):
    m = (XX >= x0) & (XX < x1) & (YY >= y0) & (YY < y1)
    put(im, (XX >= x0 - 1) & (XX < x1 + 1) & (YY >= y0 - 1) & (YY < y1 + 1), hx(HULL[4]))
    q = cell((XX - x0) / 7, (YY - y0) / 6, seed)
    put(im, m, ramp(.25 + q * .3 + ((XX - x0) - (YY - y0) * .8 + 60) % 34 / 34 * .3, ["#0c1238", "#1e2c6c", "#3a58ac", "#7aa8e4"], 6))
    put(im, m & (((XX - x0) % 7 < 1) | ((YY - y0) % 6 < 1)), hx("#0a0e24"))


# --- stations -----------------------------------------------------------------------------------

@art
def station_options(im):
    """Relay and workshop: a cogwheel ring around the hub, a big dish and solar wings."""
    cx, cy = CX, CY + 4
    for s in (-1, 1):
        truss(im, cx + s * 38, cy, cx + s * 52, cy, 2)
        solar(im, cx + (50 if s > 0 else -72), cy - 17, cx + (72 if s > 0 else -50), cy - 1, 3)
        solar(im, cx + (50 if s > 0 else -72), cy + 2, cx + (72 if s > 0 else -50), cy + 18, 5)
    d, t = dist(cx, cy), angle(cx, cy)
    face = -.5 * np.cos(np.radians(t)) - .62 * np.sin(np.radians(t))
    tooth = (t + 9) % 30 < 17
    edge = np.where(tooth, 42, 35)
    put(im, (d < edge + 1.5) & (d > 21), hx(DARK))
    m = (d < edge) & (d > 23)
    put(im, m, ramp(.5 + face * .3 * np.where(d > 29, 1, -.8) + (cell(t / 30, t * 0, 4) - .5) * .12, HULL, 8))
    put(im, m & (np.abs(d - 34) < .7), hx(HULL[1])); put(im, m & (t % 30 < 1.6), hx(HULL[1]))
    put(im, (d < edge) & (d > edge - 1.6) & (face > .15), hx(HULL[-1]))
    put(im, (np.abs(d - 28) < 1.2) & (t % 10 < 4), hx(CYAN))
    for a in (15, 75, 135, 195, 255, 315):
        u, v = local(cx, cy, math.radians(a)); q = (u > 10) & (u < 25) & (np.abs(v) < 3)
        put(im, (u > 10) & (u < 25) & (np.abs(v) < 4), hx(DARK)); put(im, q, hx(HULL[3])); put(im, q & (v < -1), hx(HULL[5]))
    put(im, d < 16, hx(DARK)); put(im, d < 15, ramp(.55 + face * d / 15 * .32, HULL, 8))
    put(im, np.abs(d - 10) < .8, hx(HULL[1])); put(im, (d < 15) & (d > 10) & (t % 45 < 5), hx(HULL[1]))
    # dish on its mast, looking up right
    truss(im, cx + 3, cy - 14, cx + 9, cy - 34, 1)
    u, v = local(cx + 13, cy - 44, math.radians(-38)); q = np.hypot(u / 8, v / 21)
    put(im, q < 1.1, hx(DARK)); put(im, q < 1, ramp(.35 + .5 * np.clip(v / 21 * .7 + .4 - u / 30, 0, 1), HULL, 8))
    put(im, (np.abs(q - .92) < .09), hx(HULL[-1])); put(im, (np.abs(q - .55) < .05), hx(HULL[2]))
    put(im, (q < .95) & (np.abs(v) < .8), hx(HULL[2]), .7)
    truss(im, cx + 15, cy - 46, cx + 27, cy - 55, 0)
    lamp(im, cx + 28, cy - 56, CYAN, 8)
    lamp(im, cx, cy, CYAN, 12, 5)


@art
def station_codex(im):
    """Archive: an observatory dome over shelves of data, with a core of green light below."""
    cx, cy = CX, CY
    truss(im, cx, cy + 36, cx, cy + 58, 2)
    for s in (-1, 1):
        truss(im, cx + s * 30, cy + 20, cx + s * 52, cy + 6, 2)
        plate(im, cx + s * 58 - 9, cy - 14, cx + s * 58 + 9, cy + 22, HULL, .5, 7, 4, True)
        windows(im, cx + s * 58 - 6, cy - 9, 4, 5, GREEN, 4, 5, 5 + s)
        plate(im, cx + s * 58 - 5, cy - 20, cx + s * 58 + 5, cy - 14, HULL, .6, 6)
        lamp(im, cx + s * 58, cy - 23, GREEN, 6)
    # shelves: three stacked decks with rows of lit volumes
    plate(im, cx - 30, cy + 2, cx + 30, cy + 30, HULL, .48, 9, 2)
    r = np.random.RandomState(8)
    for j in range(2):
        y = cy + 6 + j * 12
        put(im, (np.abs(XX - cx) < 26) & (YY >= y) & (YY < y + 8), hx("#04100c")); x = cx - 25
        while x < cx + 24:
            w = r.randint(1, 4); h = r.randint(4, 8); c = [GREEN, "#2e9c68", "#9affd0", "#1c6a50", "#e8d28c"][r.randint(5)]
            put(im, (XX >= x) & (XX < x + w) & (YY >= y + 8 - h) & (YY < y + 8), hx(c)); x += w + r.randint(1, 3)
    plate(im, cx - 38, cy - 5, cx + 38, cy + 3, HULL, .62, 8, 5); strip(im, cx - 35, cy - 1, cx + 36, GREEN, 3, 5)
    plate(im, cx - 24, cy + 31, cx + 24, cy + 38, HULL, .42, 7, 6)
    # dome with an open slit and the telescope
    m, lit, lon, lat = sphere(im, cx, cy - 5, 31, HULL, None)
    below = YY >= cy - 5
    d = dist(cx, cy - 5)
    put(im, below & (d < 48) & (YY < cy - 4), hx(DARK))
    dome = m & ~below
    put(im, dome & ((np.abs((lon * 4) % 1) < .06) | (np.abs((lat * 5) % 1) < .07)), hx(HULL[1]), .7)
    put(im, (np.abs(d - 31.5) < .8) & ~below, hx(DARK))
    slit = dome & (XX > cx + 2) & (XX < cx + 12); put(im, slit, hx("#06281c")); put(im, slit & ((YY + XX) % 5 < 1.4), hx("#1c7a54"))
    put(im, dome & ((np.abs(XX - cx - 1.5) < 1) | (np.abs(XX - cx - 12.5) < 1)), hx(HULL[-1]))
    u, v = local(cx + 7, cy - 16, math.radians(-62)); q = (u > 0) & (u < 30) & (np.abs(v) < np.where(u > 20, 5, 3.4))
    put(im, (u > -1) & (u < 31) & (np.abs(v) < np.where(u > 19, 6, 4.4)), hx(DARK)); put(im, q, ramp(.6 - v / 12, HULL, 7)); put(im, q & (u % 10 < 1), hx(HULL[1]))
    put(im, (u > 28) & (u < 31) & (np.abs(v) < 4), hx(GREEN))
    # redraw the base over the lower half of the sphere
    plate(im, cx - 38, cy - 5, cx + 38, cy + 3, HULL, .62, 8, 5); strip(im, cx - 35, cy - 1, cx + 36, GREEN, 3, 5)
    base = im.copy()
    plate(base, cx - 30, cy + 4, cx + 30, cy + 30, HULL, .48, 9, 2); r = np.random.RandomState(8)
    for j in range(2):
        y = cy + 7 + j * 12
        put(base, (np.abs(XX - cx) < 26) & (YY >= y) & (YY < y + 8), hx("#04100c")); x = cx - 25
        while x < cx + 24:
            w = r.randint(1, 4); h = r.randint(4, 8); c = [GREEN, "#2e9c68", "#9affd0", "#1c6a50", "#e8d28c"][r.randint(5)]
            put(base, (XX >= x) & (XX < x + w) & (YY >= y + 8 - h) & (YY < y + 8), hx(c)); x += w + r.randint(1, 3)
    im[:] = base
    lamp(im, cx, cy + 61, GREEN, 11, 3)


@art
def station_test(im):
    """Test lab: a specimen of raw energy held in a glass tank between hazard-striped clamps."""
    cx, cy = CX, CY
    for s in (-1, 1):
        truss(im, cx + s * 24, cy - 30, cx + s * 44, cy - 14, 2); truss(im, cx + s * 24, cy + 32, cx + s * 44, cy + 16, 2)
        plate(im, cx + s * 47 - 9, cy - 20, cx + s * 47 + 9, cy + 22, WARM, .5, 8, 3, True)
        windows(im, cx + s * 47 - 5, cy - 14, 3, 3, AMBER, 4, 5, 11 + s)
        band = (np.abs(XX - cx - s * 47) < 9) & (YY >= cy + 6) & (YY < cy + 13)
        put(im, band, hx("#1a1408")); put(im, band & ((XX + YY) % 8 < 4), hx(AMBER))
        truss(im, cx + s * 47, cy - 21, cx + s * 47, cy - 38, 0); lamp(im, cx + s * 47, cy - 39, "#ff6a4a", 6)
    # glass tank
    q = np.maximum(np.abs(XX - cx) / 23, np.abs(YY - cy) / 33); tank = q < 1
    put(im, q < 1.05, hx(DARK)); put(im, tank, ramp(.15 + .3 * (1 - np.abs(XX - cx) / 23), ["#140a04", "#4a2408", "#9a5412"], 6))
    core = np.hypot((XX - cx) * 1.05, YY - cy) + 7 * (fbm(9, 5) - .5) * 2 + 3 * np.sin(angle() / 57.3 * 5)
    for r_, c in ((21, "#7a3a0c"), (17, "#c86a14"), (12.5, AMBER), (8, "#ffe8a0"), (4, "#ffffff")): put(im, tank & (core < r_), hx(c))
    bolt = tank & (np.abs(XX - cx - 7 * np.sin(YY / 4.1) - 4 * np.sin(YY / 1.7)) < 1) & (np.abs(YY - cy) > 12); put(im, bolt, hx("#fff0b8"))
    for x, w, a in ((-19, 3, .45), (-14, 1, .3), (17, 2, .25)): put(im, tank & (XX >= cx + x) & (XX < cx + x + w), hx("#ffe0b0"), a)
    for s in (-1, 1):   # caps
        y = cy + s * 39; plate(im, cx - 29, y - 7, cx + 29, y + 7, HULL, .56, 7, 7)
        stripe = (np.abs(XX - cx) < 27) & (np.abs(YY - y - s * -3) < 2.5); put(im, stripe, hx("#1a1408")); put(im, stripe & ((XX - YY * s) % 9 < 4.5), hx(AMBER))
        plate(im, cx - 17, y + s * 10 - 4, cx + 17, y + s * 10 + 4, HULL, .46, 6, 9); strip(im, cx - 13, y + s * 10, cx + 14, AMBER, 2, 3)
    for s in (-1, 1):   # clamps over the glass
        plate(im, cx + s * 24 - 3, cy - 32, cx + s * 24 + 3, cy + 32, HULL, .55, 8, 4, True)
        for y in (-18, 0, 18): put(im, (np.abs(XX - cx - s * 20) < 4) & (np.abs(YY - cy - y) < 2.5), hx(HULL[5])); put(im, (np.abs(XX - cx - s * 20) < 4) & (np.abs(YY - cy - y - 2) < 1), hx(HULL[1]))
    truss(im, cx, cy - 53, cx, cy - 64, 1); lamp(im, cx, cy - 66, AMBER, 8, 2)


@art
def station_quit(im):
    """Home dock: an open hangar with its landing lights and a shuttle going in."""
    cx, cy = CX, CY
    truss(im, cx - 44, cy - 6, cx - 62, cy - 20, 2); truss(im, cx + 44, cy - 6, cx + 62, cy - 20, 2)
    for s in (-1, 1): plate(im, cx + s * 65 - 6, cy - 36, cx + s * 65 + 6, cy - 6, HULL, .5, 6, 3, True); windows(im, cx + s * 65 - 3, cy - 31, 2, 4, LILAC, 4, 6, 4 + s); lamp(im, cx + s * 65, cy - 39, LILAC, 6)
    poly(im, [(cx - 34, cy - 37), (cx + 34, cy - 37), (cx + 50, cy - 20), (cx + 50, cy + 24), (cx + 38, cy + 34), (cx - 38, cy + 34), (cx - 50, cy + 24), (cx - 50, cy - 20)], HULL, 4, .5, 5)
    q = (np.abs(XX - cx) < 50) & (YY > cy - 36) & (YY < cy + 33)
    put(im, q & (np.abs(XX - cx) + np.clip(-(YY - cy) - 20, 0, 99) * .95 < 50) & (((YY - cy + 60) % 11 < 1) | ((XX - cx + 90 + np.floor((YY - cy + 60) / 11) % 2 * 8) % 17 < 1)), hx(HULL[1]), .55)
    # mouth of the hangar in perspective
    mouth = [(cx - 33, cy - 20), (cx + 33, cy - 20), (cx + 38, cy + 22), (cx - 38, cy + 22)]
    m = np.asarray(mask(lambda D: D.polygon([(x + (3 if x > cx else -3), y + (3 if y > cy else -3)) for x, y in mouth], fill=255))) > 0; put(im, m, hx(HULL[5]))
    m = np.asarray(mask(lambda D: D.polygon(mouth, fill=255))) > 0; put(im, m, hx("#080a18"))
    back = (np.abs(XX - cx) < 14) & (np.abs(YY - cy + 4) < 8)
    floor = m & (YY > cy + 4) & (np.abs(XX - cx) < 14 + (YY - cy - 4) * 1.35); put(im, floor, ramp(.2 + (YY - cy - 4) / 40, HULL, 7))
    roof = m & (YY < cy - 12) & (np.abs(XX - cx) < 14 + (cy - 12 - YY) * 2.4); put(im, roof, hx("#1c2036"))
    wall = m & ~floor & ~roof & ~back; put(im, wall, ramp(.16 + np.abs(XX - cx) / 130, ["#0a0c1a", "#2a2f52", "#5a62a0"], 6)); put(im, wall & (np.abs(np.abs(XX - cx) % 6) < 1), hx("#0a0c1a"))
    put(im, back, hx("#c9ccff")); put(im, back & (np.abs(YY - cy + 4) > 5), hx("#7a80d8")); put(im, back & (np.abs(XX - cx) < 1), hx("#4a50a0"))
    for k in range(4):
        y = cy + 6 + k * k * 1.6 + k
        for s in (-1, 1): lamp(im, cx + s * (6 + (y - cy) * .8), y, LILAC, 3 + k, .7 + k * .25)
    # shuttle flying in, seen from behind
    sx, sy = cx, cy + 4
    poly(im, [(sx - 11, sy + 4), (sx - 3, sy - 3), (sx + 3, sy - 3), (sx + 11, sy + 4), (sx + 4, sy + 6), (sx - 4, sy + 6)], WARM, 2, .62, 2)
    for s in (-1, 1): lamp(im, sx + s * 3, sy + 3, "#7ad0ff", 5, 1.2)
    put(im, (np.abs(YY - cy + 28) < 4) & (np.abs(XX - cx) < 25), hx("#0a0c1c"))
    for k in range(5):   # arrows of the sign
        x = cx - 20 + k * 9; put(im, (np.abs(YY - cy + 28) < 3) & (np.abs(XX - x - 2 + np.abs(YY - cy + 28)) < 1.1), hx(LILAC))
    windows(im, cx - 46, cy - 12, 2, 6, LILAC, 4, 5, 3); windows(im, cx + 41, cy - 12, 2, 6, LILAC, 4, 5, 6)
    plate(im, cx - 44, cy + 29, cx + 44, cy + 39, HULL, .5, 8, 8); strip(im, cx - 40, cy + 34, cx + 41, LILAC, 2, 4)
    for s in (-1, 1): poly(im, [(cx + s * 26, cy + 40), (cx + s * 36, cy + 40), (cx + s * 33, cy + 56), (cx + s * 29, cy + 56)], HULL, 2, .4); lamp(im, cx + s * 31, cy + 57, "#7ad0ff", 7, 1.6)


# --- jump gate ----------------------------------------------------------------------------------

def gate(im, rx, ry, thick, side, clamps):
    """Ring of the jump gate; the hole stays empty (menu_vortex.gdshader fills it)."""
    k = ry / rx
    def oval(dx, dy, r): return np.hypot(XX - CX - dx, (YY - CY - dy) / k) - r
    t = np.degrees(np.arctan2((YY - CY) / k, XX - CX)) % 360; a = np.radians(t)
    face = -.5 * np.cos(a) - .62 * np.sin(a); d = oval(0, 0, 0)
    out, inn = rx, rx - thick
    # inner wall (depth) and outer side
    dx, dy = side; body = np.zeros_like(d, bool)
    for s in range(1, 9): body |= (oval(dx * s / 8, dy * s / 8, 0) < out) & (oval(dx * s / 8, dy * s / 8, 0) > inn)
    put(im, body, ramp(.2 - face * .16 + (cell(t / 7.5, t * 0, 3) - .5) * .08, HULL, 8)); put(im, body & (t % 7.5 < 1), hx(HULL[0]))
    m = (d < out) & (d > inn); f = (d - inn) / thick
    put(im, (d < out + 1.4) & (d > inn - 1.4), hx(DARK))
    put(im, m, ramp(.5 + face * .3 * np.where(f > .5, 1, -.7) + (cell(t / 15, f * 0, 5) - .5) * .13, HULL, 9))
    put(im, m & (t % 15 < 190 / rx), hx(HULL[1])); put(im, m & ((np.abs(f - .24) < .03) | (np.abs(f - .78) < .03)), hx(HULL[1]))
    put(im, m & (f > .93) & (face > -.1), hx(HULL[-1])); put(im, m & (f < .08) & (face < .1), hx(HULL[5]))
    put(im, m & (f > .82) & (t % 5 < 1.4), hx(HULL[2]))
    glyph = m & (f > .36) & (f < .66); put(im, glyph, hx("#1a0a24"))
    on = cell(t * rx / 57.3 / 3 % 64, f * 9, 21) > .5; put(im, glyph & on & (t % 15 > 3) & (t % 15 < 12.5) & (f > .4) & (f < .62), hx(PINK))
    for c in clamps:   # clamps with coils that hold the field
        q = math.radians(c); x, y = CX + math.cos(q) * (rx - thick * .45), CY + math.sin(q) * (rx - thick * .45) * k
        u, v = local(x, y, math.atan2(math.sin(q) * k, math.cos(q))); L, w = thick * 1.05 * math.hypot(math.cos(q), math.sin(q) * min(1, k * 1.15)), thick * .5
        shape = (np.abs(v) < w * (1 - .3 * np.clip(u / L, 0, 1))) & (u > -L * .75) & (u < L)
        put(im, (np.abs(v) < w * (1 - .3 * np.clip(u / L, 0, 1)) + 1.5) & (u > -L * .75 - 1.5) & (u < L + 1.5), hx(DARK))
        l = -(math.cos(q) * .0 + 1); tone = .6 - .3 * (v / w) * (1 if math.cos(q) > 0 else -1) - .1 * (math.sin(q) > 0)
        put(im, shape, ramp(tone, WARM, 8)); put(im, shape & (u % 7 < 1), hx(WARM[1])); put(im, shape & (np.abs(v) < w * .3) & (u > -L * .5) & (u < L * .7), hx("#2a0c2c"))
        put(im, shape & (np.abs(v) < w * .3) & (u > -L * .5) & (u < L * .7) & (u % 4 < 2), hx(PINK))
        lamp(im, x + math.cos(q) * L * .95, y + math.sin(q) * L * .95, PINK, thick * .45, 1.8)


@art
def gate_flat(im): gate(im, 108, 54, 23, (0, 10), (28, 90, 152, 208, 270, 332))


@art
def gate_tall(im): gate(im, 128, 178, 25, (16, 4), (45, 135, 225, 315, 0, 180))


# --- logo ---------------------------------------------------------------------------------------

# Hand-made letters: big ones with strokes of two cells, small ones of one cell.
BIG = {
    "O": [".#####.", "#######", "##...##", "##...##", "##...##", "##...##", "##...##", "#######", ".#####."],
    "L": ["##...", "##...", "##...", "##...", "##...", "##...", "##...", "#####", "#####"],
    "E": ["######", "######", "##....", "#####.", "#####.", "##....", "##....", "######", "######"],
    "A": ["..###..", ".#####.", "##...##", "##...##", "##...##", "#######", "#######", "##...##", "##...##"],
    "D": ["#####..", "######.", "##..###", "##...##", "##...##", "##...##", "##..###", "######.", "#####.."],
}
SMALL = {
    "P": ["####.", "#...#", "#...#", "####.", "#....", "#...."], "R": ["####.", "#...#", "#...#", "####.", "#..#.", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", ".###."], "Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#.."],
    "E": ["#####", "#....", "####.", "#....", "#....", "#####"], "C": [".####", "#....", "#....", "#....", "#....", ".####"],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#.."],
}


def text_mask(text, letters, unit, gap):
    """Text at `unit` texels per cell, letters `gap` texels apart."""
    parts = []
    for ch in text:
        cells = np.array([[c == "#" for c in line] for line in letters[ch]])
        parts += [np.kron(cells, np.ones((unit, unit), bool)), np.zeros((cells.shape[0] * unit, gap), bool)]
    return np.concatenate(parts[:-1], 1)


def shift(m, dx, dy): return np.roll(m, (dy, dx), (0, 1))


def grow(m, n):
    return np.asarray(Image.fromarray(m.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(2 * n + 1))) > 127


def place(m, cx, top):
    f = np.zeros((H, W), bool); x = int(cx - m.shape[1] / 2) + PAD; y = int(top) + PAD; f[y:y + m.shape[0], x:x + m.shape[1]] = m; return f


@art
def logo(im):
    unit = 9; word = text_mask("OLEADA", BIG, unit, 14); wh, ww = word.shape; top = CY - wh // 2; m = place(word, CX, top)
    depth = m.copy()
    for k in range(1, 9): depth |= shift(m, 0, k)
    glow = np.asarray(Image.fromarray(depth.astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(9)), np.float32) / 255
    add(im, glow * .5, "#3a50ff", 7)
    put(im, grow(depth, 4), hx("#8cf0ff")); put(im, grow(depth, 3), hx("#0a0820"))
    s = (YY - top) / wh
    put(im, depth, ramp(.7 - (YY - top - wh) / 14 * .3 - .25 * s, ["#1a0a34", "#3c1464", "#6c2090"], 6)); put(im, depth & ~m & ((XX - CX) % unit < 1), hx("#1a0a34"), .6)
    # chrome sky above, sea below; the horizon is a wave crossing the whole word
    x = (XX - CX) / ww
    wave = .56 + .085 * np.sin(x * 15 + .6) + .03 * np.sin(x * 37)
    sky = ramp(1 - np.clip(s / .56, 0, 1), ["#58d4ff", "#8ee6ff", "#c8f6ff", "#ffffff"], 7)
    sea = ramp(np.clip((s - wave) / (1 - .5), 0, 1), ["#280c58", "#6a1e9c", "#c038c8", "#ff70d8", "#ffc0ec"], 8)
    put(im, m, sky); put(im, m & (s > wave), sea)
    put(im, m & (np.abs(s - wave) < .028), hx("#ffffff")); put(im, m & (s - wave > .07) & (s - wave < .1), hx("#ff8ce8"))
    drops = m & (s < wave - .03) & (s > wave - .13) & (cell(XX / 3, YY / 3, 14) > .86); put(im, drops, hx("#ffffff"))
    top_edge = m & ~shift(m, 0, 2); left = m & ~shift(m, 1, 0); bottom = m & ~shift(m, 0, -2); right = m & ~shift(m, -2, 0)
    put(im, bottom, hx("#5a1880"), .75); put(im, right, hx("#1c3c9c"), .4); put(im, top_edge, hx("#ffffff")); put(im, left, hx("#ffffff"), .7)
    for gx, gy in ((-.455, .06), (.31, .05), (.05, .1)):   # glints
        px, py = CX + gx * ww, top + gy * wh
        a, b = np.abs(XX - px), np.abs(YY - py); put(im, ((a < 1) & (b < 11)) | ((b < 1) & (a < 11)) | ((a < 2) & (b < 4)) | ((b < 2) & (a < 4)), hx("#ffffff"))
    small = text_mask("PROYECTO", SMALL, 3, 8); p = place(small, CX, top - 36); put(im, grow(p, 2), hx("#0a0820")); put(im, p, ramp(1 - (YY - top + 36) / small.shape[0] * .8, ["#ff5ae4", "#ffb4f2", "#ffffff"], 5))
    y = top - 36 + small.shape[0] // 2; half = small.shape[1] // 2 + 12
    for sgn in (-1, 1):
        e = (XX - CX) * sgn; line = (e > half) & (e < ww / 2) & (np.abs(YY - y) < 1.5); put(im, (e > half - 2) & (e < ww / 2 + 2) & (np.abs(YY - y) < 3), hx("#0a0820")); put(im, line, hx("#ff70e0"))
        put(im, (np.abs(e - half) + np.abs(YY - y)) < 5, hx("#ffffff"))


# --- command bridge (holo table) ----------------------------------------------------------------

@art
def bridge(im):
    """Dark command bridge: a panoramic window (left empty for the backdrop) and the holo table."""
    ax = np.abs(XX - CX); wide = ax < 660; screen = wide & (YY >= -20) & (YY < 562)
    sill = 296 + (ax / 480) ** 2 * 26; top = 40 + (ax / 480) ** 2 * 26
    hole = (YY > top) & (YY < sill) & (ax < 452 + (YY - 40) * .1)
    wall = screen & ~hole
    put(im, wall, ramp(.2 + .1 * np.clip((YY - 280) / 260, 0, 1) - ax / 4200 + (cell((XX + 900) / 46, (YY + 60) / 23, 6) - .5) * .06, HULL, 14))
    put(im, wall & (((XX + 900) % 46 < 1) | ((YY + 60) % 23 < 1)), hx(HULL[0]), .7)
    put(im, wall & ((XX + 900) % 46 > 43) & ((YY + 60) % 23 > 20), hx(HULL[3]), .6)
    # window frame: bevel, bolts, light strip, slanted mullions
    rim = screen & ~hole & (YY > top - 14) & (YY < sill + 15) & (ax < 468 + (YY - 40) * .1)
    put(im, rim, ramp(np.where(YY < top, .5 - (top - YY) / 40, np.where(YY > sill, .55 - (YY - sill) / 34, .36)), HULL, 8)); put(im, rim & ((XX + 900) % 38 < 1.2), hx(HULL[1]))
    put(im, rim & ((XX + 900) % 38 > 17) & ((XX + 900) % 38 < 20) & ((np.abs(YY - top + 8) < 1.2) | (np.abs(YY - sill - 9) < 1.2)), hx(HULL[-1]))
    put(im, hole & ((YY < top + 3) | (YY > sill - 2)), hx(HULL[1]))
    put(im, screen & (np.abs(YY - sill - 3) < 1), hx(CYAN))
    for s in (-1, 1):
        x = CX + s * (212 + (YY - 40) * .16); q = hole & (np.abs(XX - x) < 9); e = (XX - x) * s
        put(im, hole & (np.abs(XX - x) < 11), hx(DARK)); put(im, q, ramp(.46 - e / 26, HULL, 8)); put(im, q & (np.abs(e) < 1), hx(HULL[1])); put(im, q & (YY % 32 < 1), hx(HULL[1])); put(im, q & (np.abs(e - 5) < 1) & (YY % 32 > 13) & (YY % 32 < 17), hx(HULL[-1]))
    # ceiling: beams, cable trays and lamps
    ceiling = screen & (YY < top - 14); put(im, ceiling & ((XX + 900) % 92 < 16), hx(HULL[2])); put(im, ceiling & ((XX + 900) % 92 < 2), hx(HULL[4]))
    put(im, ceiling & (np.abs(YY - 9 - 3 * np.sin(XX / 30)) < 1.4), hx("#4a2038")); put(im, ceiling & (np.abs(YY - 13 - 2 * np.sin(XX / 21 + 2)) < 1.2), hx("#1e3c58"))
    # floor in perspective behind the table
    fy = 352; floor = screen & (YY > fy); depth = 90 / np.maximum(YY - fy + 14, 1)
    put(im, floor, ramp(.13 + .16 * np.exp(-((ax / 330) ** 2)) * np.clip((YY - fy) / 60, 0, 1) + .05 * ((np.floor((XX - CX) * depth / 34) + np.floor(depth * 9)) % 2), HULL, 12))
    put(im, floor & ((np.abs((XX - CX) * depth) % 34 < 1.2 * depth) | ((depth * 9) % 1 < .07)), hx(HULL[0]))
    put(im, screen & (np.abs(YY - fy) < 2), hx(HULL[4])); add(im, screen * np.exp(-np.abs(YY - fy - 3) / 9) * (YY > fy) * .25, CYAN, 6)
    # wall consoles with screens on both sides
    r = np.random.RandomState(4)
    for s in (-1, 1):
        for k in range(4):
            x = CX + s * (262 + k * 88); x0, x1 = x - 38, x + 38; y0 = 322 + k * 4
            plate(im, x0, y0 + 2, x1, y0 + 62, HULL, .36, 12, 5 + k)
            q = (XX >= x0 + 4) & (XX < x1 - 4) & (YY >= y0 + 6) & (YY < y0 + 32); c = [CYAN, PINK, GREEN, AMBER][(k + (s > 0)) % 4]
            put(im, q, hx(c) * .1); put(im, q & (YY % 2 < 1), hx(c) * .16); X, Y = XX - x0 - 4, YY - y0 - 6
            if k % 4 == 0: put(im, q & (np.abs(Y - 13 - 6 * np.sin(X / 5) * np.sin(X / 17)) < 1), hx(c)); put(im, q & (X % 11 < 1), hx(c) * .3)
            elif k % 4 == 1: h = cell(X / 5, X * 0, 5 + s) * 20 + 3; put(im, q & (Y > 25 - h) & (X % 5 < 3), hx(c) * .8)
            elif k % 4 == 2:
                g = np.hypot(X - 18, Y - 13); put(im, q & ((np.abs(g - 11) < .7) | (np.abs(g - 6) < .6) | ((np.abs(X - 18) < .6) & (g < 11)) | ((np.abs(Y - 13) < .6) & (g < 11))), hx(c) * .7); put(im, q & (X > 36) & (Y % 4 < 1.5) & (X < 40 + cell(Y / 4, Y * 0, 8) * 26), hx(c) * .8)
            else: put(im, q & (Y % 4 < 2) & (X > 3) & (X < 8 + cell(Y / 4, Y * 0, 3) * 54) & (X % 6 < 4), hx(c) * .8)
            put(im, (XX >= x0 + 3) & (XX < x1 - 3) & (YY >= y0 + 5) & (YY < y0 + 33) & ~q, hx(DARK))
            windows(im, x0 + 6, y0 + 38, 16, 4, c, 4, 5, 30 + k, 2, 2, .42)
    # holo table: base, thick rim, glass with a glowing map
    tx, ty, rx, ry = CX, 414, 318, 78
    def oval(dy, k=1.): return np.hypot((XX - tx) / (rx * k), (YY - ty - dy) / (ry * k))
    foot = (ax < 170 + (YY - 480) * .5) & (YY > 440) & screen; put(im, foot & (ax < 172 + (YY - 480) * .5), ramp(.3 - (XX - CX) / 900, HULL, 9)); put(im, foot & ((XX + 900) % 28 < 1.5), hx(HULL[0])); put(im, foot & ((XX + 900) % 28 > 11) & ((XX + 900) % 28 < 15) & (YY > 492), hx(CYAN), .5)
    add(im, screen * np.clip(1.5 - oval(16), 0, 1) ** 2 * (oval(26) > 1) * .5, "#2a7ac0", 8)
    side = np.zeros_like(screen)
    for k in range(29): side |= oval(k) < 1
    put(im, side, ramp(.52 - (XX - tx) / 1100 - np.clip((YY - ty - ry * np.sqrt(np.clip(1 - ((XX - tx) / rx) ** 2, 0, 1))) / 60, -.2, .5), HULL, 10))
    bev = side & (oval(0) >= 1); drop = YY - ty - ry * np.sqrt(np.clip(1 - ((XX - tx) / rx) ** 2, 0, 1)); ph = np.degrees(np.arcsin(np.clip((XX - tx) / rx, -1, 1))) + 90
    put(im, bev & (ph % 9 < .5), hx(HULL[0])); put(im, bev & (np.abs(drop - 18) < 1.5) & (ph % 9 > 1.5) & (ph % 9 < 7.5), hx(CYAN)); put(im, bev & (np.abs(drop - 9) < 2.6) & (ph % 9 > 5) & (ph % 9 < 7.5), hx(HULL[1])); put(im, bev & (np.abs(drop - 9) < 1.2) & (ph % 9 > 5.4) & (ph % 9 < 7), hx([PINK, AMBER][0]), .9); put(im, bev & (drop > 26), hx(DARK))
    put(im, (oval(0) < 1) & (oval(0) > .9), ramp(.62 - (YY - ty) / 300 - (XX - tx) / 1500, HULL, 9)); put(im, (np.abs(oval(0) - .995) < .006), hx(HULL[-1])); put(im, (np.abs(oval(0) - .9) < .008), hx(CYAN))
    tt = np.degrees(np.arctan2((YY - ty) / ry, (XX - tx) / rx)) % 360; put(im, (oval(0) < .985) & (oval(0) > .92) & (tt % 6 < 2.2) & (tt % 30 > 6), hx(HULL[2]))
    glass = oval(0) < .892; g = oval(0)
    put(im, glass, ramp(.12 + .5 * np.clip(1 - g, 0, 1) ** 1.2, ["#04101e", "#0a2a44", "#125a80", "#1c86a8"], 8))
    persp = np.maximum(YY - ty + 230, 40) / 230; gx = (XX - tx) / persp; gy = 100 * np.log(np.maximum(persp, .2)) * 2.4
    put(im, glass & ((np.abs((gx + 900) % 36) < 1.1) | (np.abs((gy + 900) % 22) < 1.4)), hx("#2a8cb4"), .55)
    for q in (.3, .52, .72): put(im, glass & (np.abs(g - q) < .006) & (tt % 5 < 3.4), hx("#7ae8ff"), .8)
    # foreground: seat backs in the lower corners, so the camera stands behind the crew
    for s in (-1, 1):
        x = CX + s * 408; d = np.maximum(np.abs(XX - x) / 56, (556 - YY) / 88); q = (np.abs((XX - x) / 58) ** 4 + np.abs((YY - 560) / 92) ** 4 < 1) & (YY < 562)
        put(im, np.abs((XX - x) / 60.5) ** 4 + np.abs((YY - 560) / 94.5) ** 4 < 1, hx(CYAN) * .45); put(im, q, ramp(.11 + .1 * (np.abs(XX - x) < 34) - (XX - x) * s / 900, HULL, 14)); put(im, q & (np.abs(np.abs(XX - x) - 34) < 1.2), hx(DARK)); put(im, q & (np.abs(YY - 508) < 1.2), hx(DARK)); put(im, q & (np.abs(XX - x) < 9) & (np.abs(YY - 490) < 3), hx(PINK), .6)


def save(name):
    canvases = []
    for background in (0, 255):
        im = np.full((H, W, 3), background, np.float32); ART[name](im); canvases.append(im)
    image = cut_out(*canvases); box = image.getchannel("A").getbbox()
    # symmetric crop: the middle of the PNG stays the anchor of the piece
    hw = max(CX + PAD - box[0], box[2] - CX - PAD); hh = max(CY + PAD - box[1], box[3] - CY - PAD)
    image = image.crop((CX + PAD - hw, CY + PAD - hh, CX + PAD + hw, CY + PAD + hh)); image.save(OUT / f"{name}.png"); print(name, image.size)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    with Pool() as pool: pool.map(save, sys.argv[1:] or list(ART), 1)
