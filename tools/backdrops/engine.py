"""Drawing helpers of the backdrops (scenes.py). Coordinates are those of a 960x540 screen (the
resolution of PixelBackdrop); the canvas is PAD pixels bigger on every side, so pieces that leave
the screen are drawn whole and never show a cut edge when the camera moves."""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

PAD = 420
W, H = 960 + 2 * PAD, 540 + 2 * PAD
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32) - PAD


class Pen:
    """ImageDraw in screen coordinates (adds PAD)."""

    def __init__(self, draw): self.draw = draw

    def __getattr__(self, name):
        method = getattr(self.draw, name)

        def call(points, *args, **options):
            flat = [v for p in points for v in p] if isinstance(points[0], (tuple, list)) else points
            return method([v + PAD for v in flat], *args, **options)
        return call


def hx(c): return np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], np.float32)


def ramp(v, cols, levels=9):
    """0..1 -> colour, in flat steps (no dithering)."""
    q = np.floor(np.clip(v, 0, .9999) * levels) / (levels - 1)
    c = np.stack([hx(x) for x in cols]); p = q * (len(cols) - 1)
    i = np.minimum(p.astype(int), len(cols) - 2); f = (p - i)[..., None]
    return c[i] * (1 - f) + c[i + 1] * f


def fbm(scale, seed, sx=1., octaves=4, size=(W, H)):
    r = np.random.RandomState(seed); out = np.zeros((size[1], size[0]), np.float32); a = 1; t = 0
    for _ in range(octaves):
        g = (max(4, int(size[0] / scale / sx) + 3), max(4, int(size[1] / scale) + 3))
        n = Image.fromarray(r.rand(g[1], g[0]).astype(np.float32)).resize(size, Image.BICUBIC)
        out += a * np.asarray(n); t += a; a *= .5; scale = max(2, scale / 2)
    return np.clip((out / t - .5) * 1.7 + .5, 0, 1)


def put(im, m, col, a=1.):
    m = (m.astype(np.float32) * a)[..., None]; im[:] = im * (1 - m) + col * m


def add(im, v, col, levels=10):
    q = np.floor(np.clip(v, 0, 1) * levels) / levels
    im += q[..., None] * hx(col)


def dist(cx, cy): return np.hypot(XX - cx, YY - cy)


def sphere(im, cx, cy, r, cols, tex, light=(-.6, -.55), rim=None, levels=11, amb=.0):
    nx, ny = (XX - cx) / r, (YY - cy) / r; d = np.hypot(nx, ny); m = d <= 1
    nz = np.sqrt(np.clip(1 - d * d, 0, 1)); lz = math.sqrt(max(0, 1 - light[0] ** 2 - light[1] ** 2))
    lit = np.clip(nx * light[0] + ny * light[1] + nz * lz + .12, 0, 1)
    lat = np.arcsin(np.clip(ny, -1, 1)); lon = np.arcsin(np.clip(nx / np.sqrt(np.clip(1 - ny * ny, 1e-4, 1)), -1, 1))
    t = tex(lon, lat) if tex else .5
    put(im, m, ramp(amb + lit * (.45 + .75 * t), cols, levels))
    if rim: 
        put(im, m & (d > 1 - 2.2 / r) & (lit > .25), hx(rim))
        g = np.clip(1 - (d - 1) * r / 16, 0, 1) * (d > 1) * np.clip(.4 + (nx * light[0] + ny * light[1]), 0, 1)
        add(im, g * .3, rim, 12)
    return m, lit, lon, lat


def texmap(seed, scale=90, sx=1., k=170):
    n = fbm(scale, seed, sx, 5, (700, 700))
    return lambda lon, lat: n[np.clip(350 + lat * k, 0, 699).astype(int), np.clip(350 + lon * k, 0, 699).astype(int)]


def mask(draw):
    i = Image.new("L", (W, H)); draw(Pen(ImageDraw.Draw(i))); return i


def solid(im, mk, cols, blur=5, seed=1, grain=.25, k=9., base=.42, a=1.):
    """Shade a flat mask as a lump lit from the upper left, dark outline included."""
    b = np.asarray(mk.filter(ImageFilter.GaussianBlur(blur)), np.float32) / 255
    gy, gx = np.gradient(b); m = np.asarray(mk) > 127
    v = base + (gx + gy) * k * blur / 6 + (fbm(26, seed) - .5) * grain
    put(im, np.asarray(mk.filter(ImageFilter.MaxFilter(3))) > 127, hx(cols[0]) * .5, a)
    put(im, m, ramp(v, cols, 7), a); return m


def rockpoly(r, cx, cy, s, sq=1.):
    n = r.randint(8, 13); return [(cx + math.cos(t) * s * q, cy + math.sin(t) * s * q * sq) for t, q in
                                  ((math.tau * i / n + r.uniform(-.2, .2), r.uniform(.72, 1.05)) for i in range(n))]


def rocks(im, seed, pts, cols, a=1.):
    r = np.random.RandomState(seed)
    def d(D):
        for x, y, s in pts: D.polygon(rockpoly(r, x, y, s), fill=255)
    solid(im, mask(d), cols, 4, seed, .35, 9, .42, a)


def rot(pts, cx, cy, ang, s=1.):
    c, q = math.cos(ang) * s, math.sin(ang) * s; return [(cx + x * c - y * q, cy + x * q + y * c) for x, y in pts]


def lights(im, pts, col, s=1):
    for x, y in pts:
        x, y = int(x) + PAD, int(y) + PAD
        if 1 < x < W - 3 and 1 < y < H - 3: im[y:y + s, x:x + s] = hx(col)


def ring(im, cx, cy, r0, r1, tilt, ang, cols, front, seed=3, body_r=0, dens=1.):
    c, s = math.cos(ang), math.sin(ang); u = (XX - cx) * c + (YY - cy) * s; v = (-(XX - cx) * s + (YY - cy) * c)
    d = np.hypot(u, v / tilt); t = (d - r0) / (r1 - r0); m = (t > 0) & (t < 1) & ((v > 0) == front)
    n = np.random.RandomState(seed).rand(40); b = n[np.clip(t * 40, 0, 39).astype(int)]
    put(im, m & (b > .18), ramp(b, cols, 6), dens)


GREY = ["#0c0e16", "#1c2030", "#343a4e", "#565e74", "#828a9c", "#b4bac6"]
RUST = ["#120a0a", "#2a1614", "#4a2820", "#74442e", "#a06c44", "#cc9c6c"]
STEEL = ["#0a0c14", "#181e2c", "#2a3448", "#425068", "#64748c", "#94a4b4"]


def cell(a, b, seed=1):
    """Stable 0..1 value per integer cell."""
    return np.random.RandomState(seed).rand(64, 64)[np.floor(a).astype(int) % 64, np.floor(b).astype(int) % 64]


def local(cx, cy, ang):
    c, s = math.cos(ang), math.sin(ang)
    return np.floor((XX - cx) * c + (YY - cy) * s), np.floor(-(XX - cx) * s + (YY - cy) * c)
