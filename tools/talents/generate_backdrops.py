#!/usr/bin/env python3
"""Paints the backdrops of the talent tree screen (pixel art, original) into
game/assets/textures/talents/backdrops/.
Run from the repository root:  python3 tools/talents/generate_backdrops.py"""

from __future__ import annotations

import os

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from pixel_icon import BAYER, ramp

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "textures", "talents", "backdrops")
rng = np.random.default_rng(195)


def clouds(w: int, h: int) -> np.ndarray:
    total = np.zeros((h, w))
    for scale, weight in ((38, 1.0), (17, 0.5), (7, 0.22)):
        layer = ndimage.gaussian_filter(rng.standard_normal((h, w)), scale, mode="wrap")
        total += weight * layer / layer.std()
    return (total - total.min()) / (total.max() - total.min())


def dither(w: int, h: int) -> np.ndarray:
    return np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]


def stars(out: np.ndarray, count: int) -> None:
    h, w, _ = out.shape
    for _ in range(count):
        x, y = rng.integers(1, w - 1), rng.integers(1, h - 1)
        glow = rng.uniform(0.25, 0.8)
        out[y, x] = np.maximum(out[y, x], glow)
        if glow > 0.7:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                out[y + dy, x + dx] = np.maximum(out[y + dy, x + dx], 0.28)


def paint(level: np.ndarray, colours: np.ndarray) -> np.ndarray:
    h, w = level.shape
    index = np.clip(np.round(level + dither(w, h) * 0.95), 0, len(colours) - 1).astype(int)
    return colours[index]


def dark_ramp(material: str, top: float) -> np.ndarray:
    return ramp(material) * np.linspace(0.12, top, 6)[:, None]


def mask(w: int, h: int, draw) -> np.ndarray:
    image = Image.new("L", (w, h), 0)
    draw(ImageDraw.Draw(image))
    return np.asarray(image) > 0


def engrave(level: np.ndarray, shape: np.ndarray, light: float) -> None:
    """A shape sunk in the backdrop: lit top-left edge, dark bottom-right."""
    level[shape] += light
    level[shape & ~np.roll(shape, (1, 1), (0, 1))] += 0.9
    level[shape & ~np.roll(shape, (-1, -1), (0, 1))] -= 0.7


def branch(name: str, material: str, draw) -> None:
    w, h = 248, 284
    yy, xx = np.mgrid[0:h, 0:w]
    level = clouds(w, h) * 2.6 - 0.5 + (yy / h) * 0.9
    engrave(level, mask(w, h, draw), 0.55)
    edge = np.minimum.reduce([xx, yy, w - 1 - xx, h - 1 - yy])
    level -= np.clip(1.0 - edge / 40.0, 0, 1) * 1.6
    out = paint(level, dark_ramp(material, 0.62))
    stars(out, 40)
    save(out, name)


def save(out: np.ndarray, name: str) -> None:
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray((np.clip(out, 0, 1) * 255).round().astype(np.uint8), "RGB").save(os.path.join(OUT, name + ".png"))


def hull(d: ImageDraw.ImageDraw) -> None:
    # A big fighter seen from above, in its dock.
    d.polygon([(124, 18), (142, 80), (150, 210), (98, 210), (106, 80)], fill=1)
    d.polygon([(100, 110), (22, 196), (22, 222), (100, 196)], fill=1)
    d.polygon([(148, 110), (226, 196), (226, 222), (148, 196)], fill=1)
    d.ellipse((113, 60, 135, 118), fill=0)
    for x in (104, 128):
        d.rectangle((x, 214, x + 16, 232), fill=1)
    for y in range(20, 270, 26):
        d.rectangle((4, y, 14, y + 12), fill=1)
        d.rectangle((234, y, 244, y + 12), fill=1)


def arsenal(d: ImageDraw.ImageDraw) -> None:
    # Three heavy barrels and a target ring.
    d.ellipse((44, 26, 204, 186), fill=1)
    d.ellipse((58, 40, 190, 172), fill=0)
    d.ellipse((88, 70, 160, 142), fill=1)
    d.ellipse((98, 80, 150, 132), fill=0)
    for x in (54, 110, 166):
        d.rectangle((x, 96, x + 28, 270), fill=1)
        d.rectangle((x + 8, 96, x + 20, 120), fill=0)
        for y in (150, 190, 230):
            d.rectangle((x - 4, y, x + 32, y + 8), fill=1)


def logistics(d: ImageDraw.ImageDraw) -> None:
    # Reactor core between cell racks.
    d.ellipse((64, 82, 184, 202), fill=1)
    d.ellipse((80, 98, 168, 186), fill=0)
    d.ellipse((98, 116, 150, 168), fill=1)
    d.rectangle((114, 0, 134, 82), fill=1)
    d.rectangle((114, 202, 134, 284), fill=1)
    for y in range(18, 270, 34):
        d.rectangle((10, y, 48, y + 22), fill=1)
        d.rectangle((200, y, 238, y + 22), fill=1)
        d.rectangle((16, y + 6, 34, y + 16), fill=0)
        d.rectangle((206, y + 6, 224, y + 16), fill=0)


def star_map() -> None:
    w, h = 960, 540
    yy, xx = np.mgrid[0:h, 0:w]
    angle = np.degrees(np.arctan2(yy - h * 0.53, xx - w / 2)) % 360
    distance = np.hypot((xx - w / 2) / 1.35, yy - h * 0.53)
    level = clouds(w, h) * 3.4 - 0.6 - np.clip(distance / 260.0 - 0.9, 0, 2) * 1.6
    out = np.zeros((h, w, 3))
    weights = 0.0
    # Each branch tints its third of the sky (up-left, up-right, down).
    for material, middle in (("green", 210.0), ("red", 330.0), ("blue", 90.0)):
        gap = np.abs((angle - middle + 180) % 360 - 180)
        weight = np.clip(1.25 - gap / 75.0, 0.0, 1.0)[..., None] ** 1.3
        out += paint(level, dark_ramp(material, 0.36)) * weight
        weights = weights + weight
    out = out / np.maximum(weights, 1.0) + 0.008
    out[distance > 250] *= 0.75
    stars(out, 420)
    save(out, "star_map")


def circuit() -> None:
    w, h = 800, 450
    level = clouds(w, h) * 1.1 + 0.2
    out = paint(level, dark_ramp("dark", 0.55))
    image = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(image)
    for _ in range(150):
        x, y = int(rng.integers(0, w // 8)) * 8, int(rng.integers(0, h // 8)) * 8
        points = [(x, y)]
        for _ in range(int(rng.integers(2, 5))):
            step = int(rng.integers(2, 9)) * 8
            dx, dy = ((1, 0), (1, 1), (1, -1), (0, 1))[int(rng.integers(0, 4))]
            x, y = x + dx * step, y + dy * step
            points.append((x, y))
        d.line(points, fill=1)
        for px, py in (points[0], points[-1]):
            d.ellipse((px - 2, py - 2, px + 2, py + 2), outline=1)
    traces = np.asarray(image) > 0
    out[traces] = np.array([0.075, 0.135, 0.17])
    out[np.roll(traces, 1, 0) & ~traces] *= 0.55
    save(out, "circuit")


if __name__ == "__main__":
    branch("hull", "green", hull)
    branch("arsenal", "red", arsenal)
    branch("logistics", "blue", logistics)
    star_map()
    circuit()
