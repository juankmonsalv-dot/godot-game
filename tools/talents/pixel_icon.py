"""Small pixel art painter for the talent icons: shapes are drawn as masks,
lit from the top-left with a bevel, quantised to a hue-shifted ramp and
wrapped in a dark outline. Units are texels of a 64x64 icon, y down."""

from __future__ import annotations

import colorsys
import math

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

SIZE = 64
SUPER = 6
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47
DITHER = np.tile(BAYER, (SIZE // 4, SIZE // 4))

# hue (0-1), saturation, and how far the hue travels from shadow to light.
MATERIALS = {
    "steel": (0.60, 0.22, 0.03),
    "dark": (0.64, 0.38, 0.03),
    "green": (0.40, 0.72, -0.10),
    "red": (0.99, 0.80, 0.07),
    "orange": (0.06, 0.88, 0.07),
    "gold": (0.11, 0.80, 0.05),
    "blue": (0.57, 0.78, -0.07),
    "violet": (0.74, 0.62, 0.09),
    "pink": (0.93, 0.74, 0.08),
    "white": (0.55, 0.10, 0.00),
}
LEVELS = [0.17, 0.32, 0.50, 0.70, 0.88, 1.0]


def ramp(material: str) -> np.ndarray:
    hue, sat, shift = MATERIALS[material]
    dim = 0.55 if material == "dark" else 1.0
    out = []
    for i, value in enumerate(LEVELS):
        k = i / (len(LEVELS) - 1)
        s = sat * (1.1 - 0.75 * k ** 2.2)
        out.append(colorsys.hsv_to_rgb((hue + shift * (k - 0.4)) % 1.0, min(1.0, s), value * dim))
    return np.array(out)


class Icon:
    def __init__(self, back: str, rays: tuple[float, float] | None = None) -> None:
        self.back = back
        self.center = rays if rays else (32.0, 32.0)
        self.rays = rays is not None
        self.layers: list[tuple[str, np.ndarray, float, bool]] = []
        self.glow = np.zeros((SIZE, SIZE))
        self._turn = (0.0, 32.0, 32.0)

    # --- shapes ---------------------------------------------------------------

    def turn(self, degrees: float = 0.0, cx: float = 32.0, cy: float = 32.0) -> "Icon":
        """Following shapes are turned around (cx, cy)."""
        self._turn = (math.radians(degrees), cx, cy)
        return self

    def _xy(self, points):
        a, cx, cy = self._turn
        c, s = math.cos(a), math.sin(a)
        return [(((x - cx) * c - (y - cy) * s + cx) * SUPER, ((x - cx) * s + (y - cy) * c + cy) * SUPER)
                for x, y in points]

    def _add(self, material: str, polygons, bevel: float, lit: bool, holes=()) -> "Icon":
        image = Image.new("L", (SIZE * SUPER, SIZE * SUPER), 0)
        draw = ImageDraw.Draw(image)
        for polygon in polygons:
            draw.polygon(self._xy(polygon), fill=255)
        for polygon in holes:
            draw.polygon(self._xy(polygon), fill=0)
        cover = np.asarray(image, dtype=np.float32).reshape(SIZE, SUPER, SIZE, SUPER).mean(axis=(1, 3))
        mask = cover > 120
        self.layers.append((material, mask, bevel, lit))
        if lit:
            self.glow += ndimage.gaussian_filter(mask.astype(float), 4.0) * 1.3
        return self

    def poly(self, material, *points, bevel=3.0, lit=False):
        flat = points[0] if len(points) == 1 else points
        pairs = [(flat[i], flat[i + 1]) for i in range(0, len(flat), 2)]
        return self._add(material, [pairs], bevel, lit)

    def rect(self, material, x, y, w, h, bevel=2.5, lit=False):
        return self.poly(material, [x, y, x + w, y, x + w, y + h, x, y + h], bevel=bevel, lit=lit)

    @staticmethod
    def _circle(cx, cy, r, a0=0.0, a1=360.0, ry=None):
        n = max(8, int(abs(a1 - a0) / 6))
        ry = r if ry is None else ry
        return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
                 cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]

    def disc(self, material, cx, cy, r, bevel=None, lit=False, ry=None):
        return self._add(material, [self._circle(cx, cy, r, ry=ry)], r if bevel is None else bevel, lit)

    def ring(self, material, cx, cy, r, width, a0=0.0, a1=360.0, bevel=2.0, lit=False):
        outer = self._circle(cx, cy, r, a0, a1)
        inner = self._circle(cx, cy, r - width, a0, a1)
        if a1 - a0 >= 360.0:
            return self._add(material, [outer], bevel, lit, [inner])
        return self._add(material, [outer + inner[::-1]], bevel, lit)

    def line(self, material, width, *points, bevel=2.0, lit=False):
        flat = points[0] if len(points) == 1 else points
        pairs = [(flat[i], flat[i + 1]) for i in range(0, len(flat), 2)]
        shapes = []
        for (x0, y0), (x1, y1) in zip(pairs, pairs[1:]):
            d = math.hypot(x1 - x0, y1 - y0) or 1.0
            nx, ny = -(y1 - y0) / d * width / 2, (x1 - x0) / d * width / 2
            shapes.append([(x0 + nx, y0 + ny), (x1 + nx, y1 + ny), (x1 - nx, y1 - ny), (x0 - nx, y0 - ny)])
        for x, y in pairs[1:-1]:
            shapes.append(self._circle(x, y, width / 2))
        return self._add(material, shapes, bevel, lit)

    def star(self, material, cx, cy, outer, inner, tips=5, start=-90.0, bevel=3.0, lit=False):
        pts = []
        for i in range(tips * 2):
            r = outer if i % 2 == 0 else inner
            a = math.radians(start + 180.0 * i / tips)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
        return self._add(material, [pts], bevel, lit)

    # --- pieces shared by several icons ---------------------------------------

    def gear(self, material, cx, cy, r, teeth=8, hole=0.4):
        pts = []
        for i in range(teeth * 4):
            a = math.radians(360.0 / (teeth * 4) * (i - 0.5))
            rr = r if i % 4 in (0, 1) else r * 0.76
            pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
        return self._add(material, [pts], 2.5, False, [self._circle(cx, cy, r * hole)])

    def bullet(self, cx, cy, length, width, degrees=0.0, tip="orange", case="gold"):
        """Points up at 0 degrees."""
        old = self._turn
        self.turn(degrees, cx, cy)
        h, w = length / 2, width / 2
        self.poly(tip, [cx - w, cy - h * 0.2, cx - w, cy - h * 0.45, cx - w * 0.5, cy - h * 0.85, cx, cy - h,
                        cx + w * 0.5, cy - h * 0.85, cx + w, cy - h * 0.45, cx + w, cy - h * 0.2], bevel=w)
        self.rect(case, cx - w, cy - h * 0.2, width, h * 1.0, bevel=w)
        self.rect("dark", cx - w, cy + h * 0.62, width, max(1.5, h * 0.1), bevel=1)
        self.rect(case, cx - w * 1.15, cy + h * 0.8, width * 1.15, h * 0.2, bevel=1.5)
        self._turn = old
        return self

    def bolt(self, material, cx, cy, s, lit=True):
        return self.poly(material, [cx + 5 * s, cy - 16 * s, cx - 9 * s, cy + 2 * s, cx - 1 * s, cy + 2 * s,
                                    cx - 5 * s, cy + 16 * s, cx + 9 * s, cy - 4 * s, cx + 1 * s, cy - 4 * s],
                         bevel=2.5, lit=lit)

    def shield(self, material, cx, cy, s, bevel=4.0, lit=False):
        return self.poly(material, [cx, cy - 20 * s, cx + 8 * s, cy - 16 * s, cx + 17 * s, cy - 15 * s,
                                    cx + 16 * s, cy + 2 * s, cx + 10 * s, cy + 13 * s, cx, cy + 21 * s,
                                    cx - 10 * s, cy + 13 * s, cx - 16 * s, cy + 2 * s, cx - 17 * s, cy - 15 * s,
                                    cx - 8 * s, cy - 16 * s], bevel=bevel, lit=lit)

    def ship(self, material, cx, cy, s, degrees=0.0, glass="blue"):
        """A small fighter pointing up at 0 degrees."""
        old = self._turn
        self.turn(degrees, cx, cy)
        self.poly(material, [cx - 3 * s, cy - 2 * s, cx - 15 * s, cy + 9 * s, cx - 15 * s, cy + 13 * s, cx, cy + 9 * s,
                             cx + 15 * s, cy + 13 * s, cx + 15 * s, cy + 9 * s, cx + 3 * s, cy - 2 * s], bevel=2)
        self.poly(material, [cx, cy - 17 * s, cx + 4 * s, cy - 6 * s, cx + 5 * s, cy + 12 * s, cx - 5 * s, cy + 12 * s,
                             cx - 4 * s, cy - 6 * s], bevel=3)
        self.disc(glass, cx, cy - 3 * s, 2.4 * s, ry=4.5 * s, lit=True)
        self._turn = old
        return self

    def flame(self, cx, cy, s, degrees=0.0, outer="orange", inner="gold"):
        """Points down at 0 degrees, from (cx, cy)."""
        old = self._turn
        self.turn(degrees, cx, cy)
        self.poly(outer, [cx - 5 * s, cy, cx + 5 * s, cy, cx + 6 * s, cy + 6 * s, cx + 2.5 * s, cy + 12 * s,
                          cx, cy + 20 * s, cx - 2.5 * s, cy + 12 * s, cx - 6 * s, cy + 6 * s], bevel=3, lit=True)
        self.poly(inner, [cx - 2.5 * s, cy, cx + 2.5 * s, cy, cx + 2.5 * s, cy + 5 * s, cx, cy + 12 * s,
                          cx - 2.5 * s, cy + 5 * s], bevel=5, lit=True)
        self._turn = old
        return self

    def coin(self, cx, cy, r):
        self.disc("gold", cx, cy, r, bevel=2.5)
        self.ring("orange", cx, cy, r * 0.74, 1.2, bevel=1)
        return self.rect("white", cx - r * 0.12, cy - r * 0.42, max(1.5, r * 0.26), r * 0.86, bevel=1)

    def cell(self, cx, cy, w, h, fill=1.0, material="blue"):
        """Energy cell, standing up."""
        self.rect("steel", cx - w * 0.22, cy - h / 2 - 3, w * 0.44, 4, bevel=1.5)
        self.rect("dark", cx - w / 2, cy - h / 2, w, h, bevel=2)
        inner = (h - 5) * fill
        self.rect(material, cx - w / 2 + 2.5, cy + h / 2 - 2.5 - inner, w - 5, inner, bevel=3, lit=True)
        self.rect("steel", cx - w / 2 - 1, cy - h / 2, w + 2, 3, bevel=1.5)
        return self.rect("steel", cx - w / 2 - 1, cy + h / 2 - 3, w + 2, 3, bevel=1.5)

    def crystal(self, material, cx, cy, s, degrees=0.0):
        old = self._turn
        self.turn(degrees, cx, cy)
        self.poly(material, [cx, cy - 20 * s, cx + 9 * s, cy - 8 * s, cx + 7 * s, cy + 14 * s, cx, cy + 20 * s,
                             cx - 7 * s, cy + 14 * s, cx - 9 * s, cy - 8 * s], bevel=7 * s, lit=True)
        self.poly("white", [cx - 1 * s, cy - 15 * s, cx - 5 * s, cy - 7 * s, cx - 4 * s, cy + 9 * s, cx - 1 * s, cy + 2 * s],
                  bevel=2)
        self._turn = old
        return self

    def arrows(self, material, cx, cy, r, width=4.0):
        """Two arrows chasing each other (recharge)."""
        for a in (0.0, 180.0):
            self.ring(material, cx, cy, r, width, a + 25.0, a + 150.0, lit=True)
            old = self._turn
            self.turn(a + 150.0, cx, cy)
            m = cx + r - width / 2
            self.poly(material, [m - width * 1.3, cy - 1, m + width * 1.3, cy - 1, m, cy + width * 1.7], bevel=2, lit=True)
            self._turn = old
        return self

    # --- render ---------------------------------------------------------------

    def render(self) -> Image.Image:
        yy, xx = np.mgrid[0:SIZE, 0:SIZE] + 0.5
        dx, dy = xx - self.center[0], yy - self.center[1]
        distance = np.hypot(dx, dy)
        light = 1.75 - distance / 24.0
        if self.rays:
            light += 0.45 * np.sign(np.sin(np.arctan2(dy, dx) * 9.0)) * np.clip(distance / 20.0, 0, 1)
        light += np.clip(self.glow, 0.0, 1.0) * 1.6
        back = ramp(self.back) * np.array([0.50, 0.50, 0.58])
        index = np.clip(np.round(light + DITHER * 0.9), 0, 3).astype(int)
        out = back[index]
        covered = np.zeros((SIZE, SIZE), bool)
        for material, mask, bevel, lit in self.layers:
            if not mask.any():
                continue
            shadow = np.roll(mask, (2, 1), (0, 1)) & ~mask
            shadow[:2] = False
            out[shadow] = out[shadow] * 0.45
            edge = ndimage.binary_dilation(mask, np.ones((3, 3))) & ~mask
            colours = ramp(material)
            out[edge] = colours[0] * 0.38
            height = np.minimum(ndimage.distance_transform_edt(np.pad(mask, 1))[1:-1, 1:-1], max(1.0, bevel))
            height = np.sqrt(height / max(1.0, bevel)) * max(1.0, bevel)
            height = ndimage.gaussian_filter(height, 0.6)
            gy, gx = np.gradient(height)
            shade = 2.6 + (gx * 0.62 + gy * 0.85) * 1.9
            shade += (0.5 - (yy / SIZE)) * 0.7
            if lit:
                shade = np.maximum(shade * 0.7 + 1.35, 2.4)
            index = np.clip(np.round(shade + DITHER * 0.55), 1, 5).astype(int)
            out[mask] = colours[index][mask]
            covered |= mask
        # Bloom of the lit parts over everything.
        warm = np.clip(self.glow, 0, 1)[..., None]
        out = np.clip(out + warm * 0.10, 0, 1)
        return Image.fromarray((out * 255).round().astype(np.uint8), "RGB")
