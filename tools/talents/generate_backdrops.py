#!/usr/bin/env python3
"""Paints the circuit board behind the talent tree (pixel art, original) into
game/assets/textures/talents/backdrops/circuit.png. It is grey on purpose: the
screen multiplies it by the ship's colour.
Run from the repository root:  python3 tools/talents/generate_backdrops.py"""

from __future__ import annotations

import os

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "textures", "talents", "backdrops")
WIDTH, HEIGHT = 800, 450
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47
rng = np.random.default_rng(195)


def board() -> Image.Image:
    noise = ndimage.gaussian_filter(rng.standard_normal((HEIGHT, WIDTH)), 40, mode="wrap")
    noise = noise / noise.std() * 0.8 + 1.4
    level = np.clip(np.round(noise + np.tile(BAYER, (HEIGHT // 4 + 1, WIDTH // 4))[:HEIGHT, :WIDTH]), 0, 3)
    return Image.fromarray(np.array([16, 21, 27, 34], np.uint8)[level.astype(int)], "L")


def traces(d: ImageDraw.ImageDraw) -> None:
    for _ in range(150):
        x, y = int(rng.integers(0, WIDTH // 8)) * 8, int(rng.integers(0, HEIGHT // 8)) * 8
        points = [(x, y)]
        for _ in range(int(rng.integers(2, 5))):
            step = int(rng.integers(2, 9)) * 8
            dx, dy = ((1, 0), (1, 1), (1, -1), (0, 1))[int(rng.integers(0, 4))]
            x, y = x + dx * step, y + dy * step
            points.append((x, y))
        d.line([(px, py + 1) for px, py in points], fill=8)
        d.line(points, fill=62)
        for px, py in (points[0], points[-1]):
            d.ellipse((px - 3, py - 3, px + 3, py + 3), fill=12, outline=84)


def chip(d: ImageDraw.ImageDraw, x: int, y: int, w: int, h: int) -> None:
    for k in range(x + 5, x + w - 3, 7):
        d.rectangle((k, y - 5, k + 2, y + h + 5), fill=92)
    d.rectangle((x + 1, y + 2, x + w + 1, y + h + 2), fill=6)
    d.rectangle((x, y, x + w, y + h), fill=30, outline=74)
    d.line((x + 1, y + 1, x + w - 1, y + 1), fill=104)
    d.ellipse((x + 4, y + 4, x + 7, y + 7), fill=100)
    for k in range(3):
        d.line((x + 13, y + 7 + k * 5, x + w - 6 - k * 6, y + 7 + k * 5), fill=58)


if __name__ == "__main__":
    image = board()
    draw = ImageDraw.Draw(image)
    traces(draw)
    # In the gaps that the lanes and panels leave free.
    for spot in ((20, 58, 44, 20), (90, 56, 34, 22), (18, 396, 60, 26), (96, 398, 32, 22), (612, 318, 70, 34),
                 (704, 322, 60, 28), (620, 382, 40, 40), (684, 384, 92, 36)):
        chip(draw, *spot)
    os.makedirs(OUT, exist_ok=True)
    image.convert("RGB").save(os.path.join(OUT, "circuit.png"))
