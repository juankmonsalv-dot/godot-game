"""Pixel art kit for the floor event sprites: shape helpers in pixels plus the detail
passes (seams, rivets, wear, lights, outline and ring) on top of the enemy sprite engine."""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_cdt

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "enemy_sprites"))
import engine  # noqa: E402

STEEL = ["#0e1218", "#1a222c", "#2a3542", "#3d4c5c", "#576a7c", "#7e93a4", "#b0c2cc"]
IRON = ["#120f10", "#221d1e", "#352f30", "#4c4544", "#68605c", "#8c8278", "#b8ae9e"]
ORANGE = ["#2a0e04", "#56200a", "#8a3a0e", "#c05c14", "#e88a28", "#ffb858", "#ffe0a0"]
GOLD = ["#241604", "#4a300a", "#7a5412", "#ac7e1e", "#dcac38", "#f8d870", "#fff4c0"]
BONE = ["#1e1a22", "#3a3440", "#5c5460", "#868088", "#b4aeae", "#dcd6cc", "#fbf6ea"]
VIOLET = ["#160a28", "#2c1450", "#4a2482", "#7040b8", "#9c6ae0", "#c8a0fa", "#f0e0ff"]
MAGENTA = ["#240618", "#4c0e30", "#80184a", "#b82e66", "#e4588a", "#ff92b4", "#ffd6e2"]
RED = ["#22060a", "#4a0e14", "#7c1a20", "#b02e2c", "#dc5444", "#f88a70", "#ffc8b0"]
GREEN = ["#06160e", "#0e2e1c", "#1a4c2e", "#2c7046", "#4c9a62", "#80c48a", "#c0ecba"]
FLESH = ["#1a0a14", "#381426", "#5e223a", "#8a3a50", "#b45c68", "#d88c88", "#f6c4b0"]
HOLE = ["#030305", "#060609", "#0a0a0e"]


def _fast_dist(im, maxit):
    """Same result as engine.dist (summed 3x3 erosions) in one pass: big sprites take ms, not minutes."""
    solid = np.asarray(im) > 0
    if not solid.any():
        return np.zeros(solid.shape, np.float32)
    k = maxit + 1
    d = distance_transform_cdt(np.pad(solid, k, mode="edge"), metric="chessboard")
    if d.min() < 0:  # No background at all.
        d = np.full(d.shape, maxit)
    return np.minimum(d[k:-k, k:-k], maxit).astype(np.float32)


engine.dist = _fast_dist


# ---- shapes: ("poly", points) | ("ell", (x0, y0, x1, y1)) | ("line", points, width), in pixels

def poly(*points):
    return ("poly", list(points))


def box(x, y, w, h, cut=0):
    """Rectangle with chamfered corners."""
    if not cut:
        return poly((x, y), (x + w, y), (x + w, y + h), (x, y + h))
    return poly((x + cut, y), (x + w - cut, y), (x + w, y + cut), (x + w, y + h - cut),
                (x + w - cut, y + h), (x + cut, y + h), (x, y + h - cut), (x, y + cut))


def circle(x, y, rx, ry=None):
    ry = rx if ry is None else ry
    return ("ell", (x - rx, y - ry, x + rx, y + ry))


def line(points, width):
    return ("line", points, width)


def ngon(x, y, r, sides, angle=0.0):
    return poly(*[(x + r * math.cos(angle + i * math.tau / sides), y + r * math.sin(angle + i * math.tau / sides))
                  for i in range(sides)])


def _map(shape, f):
    if shape[0] == "ell":
        (x0, y0), (x1, y1) = f(shape[1][:2]), f(shape[1][2:])
        return ("ell", (min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1)))
    return (shape[0], [f(p) for p in shape[1]]) + tuple(shape[2:])


def rotated(shape, cx, cy, angle):
    c, s = math.cos(angle), math.sin(angle)

    def turn(p):
        return (cx + (p[0] - cx) * c - (p[1] - cy) * s, cy + (p[0] - cx) * s + (p[1] - cy) * c)
    if shape[0] == "ell":  # Only its centre moves.
        x0, y0, x1, y1 = shape[1]
        x, y = turn(((x0 + x1) / 2, (y0 + y1) / 2))
        return circle(x, y, (x1 - x0) / 2, (y1 - y0) / 2)
    return _map(shape, turn)


def radial(shapes, cx, cy, count, start=0.0):
    return [rotated(s, cx, cy, start + i * math.tau / count) for i in range(count) for s in shapes]


def mirror_x(shapes, axis):
    return list(shapes) + [_map(s, lambda p: (2 * axis - p[0], p[1])) for s in shapes]


def mirror_y(shapes, axis):
    return list(shapes) + [_map(s, lambda p: (p[0], 2 * axis - p[1])) for s in shapes]


def part(ramp, shapes, h=1.0, round=.05):
    return dict(ramp=ramp, shapes=shapes, h=h, round=round)


def _scaled(shape, k):
    if shape[0] == "line":
        return ("line", [(x * k, y * k) for x, y in shape[1]], shape[2] * k)
    if shape[0] == "ell":
        return ("ell", tuple(v * k for v in shape[1]))
    return ("poly", [(x * k, y * k) for x, y in shape[1]])


def build(n, parts, seams=(), rivets=(), lights=(), stripes=(), wear=.05, ring="#cfd8e4",
          seed=1, soft=False, scale=1.0):
    """Sprite on an n x n canvas (times `scale`; seams and rivets stay one texel wide).
    seams: list of point lists · lights: (colour, shapes[, glow radius]) · stripes: (colour, shapes, step, slant)."""
    size = round(n * scale)
    specs = [dict(p, shapes=[_scaled(s, 1.0 / n) for s in p["shapes"]]) for p in parts]
    base = engine.render(dict(n=size, parts=specs, lights=[], outline=False, bevel=not soft, dither=.45))
    rgb = base[..., :3].astype(np.float32)
    cover = base[..., 3] > 0
    rnd = np.random.RandomState(seed)

    def lay(shapes):
        im = Image.new("L", (size, size), 0)
        d = ImageDraw.Draw(im)
        for s in shapes:
            s = _scaled(s, scale)
            if s[0] == "poly":
                d.polygon(s[1], fill=255)
            elif s[0] == "ell":
                d.ellipse(s[1], fill=255)
            else:
                d.line(s[1], fill=255, width=max(1, int(s[2])))
        return np.asarray(im) > 0

    # Wear: clustered dark patches and a few bright scratches.
    cells = (rnd.rand(size // 3 + 1, size // 3 + 1) * 255).astype(np.uint8)
    patches = np.asarray(Image.fromarray(cells).resize((size, size), Image.NEAREST), float) / 255
    rgb[patches < wear] *= .8
    rgb[rnd.rand(size, size) < wear * .5] *= 1.22
    yy, xx = np.mgrid[0:size, 0:size]
    for colour, shapes, step, slant in stripes:
        m = lay(shapes) & cover & (((xx + slant * yy) // step) % 2 == 0)
        rgb[m] = np.array(engine.hexc(colour)) * (rgb[m].mean(1, keepdims=True) / 255 * .9 + .35)
    if seams:
        m = lay([line(s, 0) for s in seams]) & cover
        light = np.zeros_like(m)
        light[1:, 1:] = m[:-1, :-1]
        rgb[m] *= .45
        rgb[light & cover & ~m] *= 1.25
    for x, y in rivets:
        x, y = int(x * scale), int(y * scale)
        if 0 <= x < size - 1 and 0 <= y < size - 1 and cover[y, x]:
            rgb[y, x] = rgb[y, x] * 1.5 + 18
            rgb[y + 1, x + 1] *= .5
    out = np.dstack([np.clip(rgb, 0, 255), cover * 255.0]).astype(np.uint8)
    for light in lights:
        colour = np.array(engine.hexc(light[0]), float)
        m = lay(light[1])
        out[m] = tuple(int(c) for c in colour) + (255,)
        if len(light) > 2:
            _glow(out, m, colour, light[2] * scale)
    _outline(out, engine.hexc(ring))
    return Image.fromarray(out, "RGBA")


def _glow(out, m, colour, radius):
    blur = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(radius))
    g = np.floor(np.minimum(np.asarray(blur, float) / 255 * 1.6, .75) * 6) / 6
    sel = (g > 0) & ~m
    px, a = out[sel].astype(float), g[sel][:, None]
    solid = px[:, 3:] > 0
    px[:, :3] = np.where(solid, np.minimum(255, px[:, :3] + colour * a * .6), colour)
    px[:, 3:] = np.where(solid, 255, a * 170)
    out[sel] = px


def _outline(out, ring):
    def grow(m):
        return np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))) > 0
    solid = out[..., 3] == 255
    dark = grow(solid)
    out[grow(dark) & ~dark] = tuple(ring) + (255,)
    out[dark & ~solid] = (8, 7, 12, 255)
