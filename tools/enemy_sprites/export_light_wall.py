"""Atlas of the custodian's light wall (game/entities/enemies/light_wall/light_wall.png).

Run from the repo root: python3 tools/enemy_sprites/export_light_wall.py
Cells are grey (LightWall tints them with the colour of the enemy); the pylon has its own colours.
Regions, in texels (keep in step with light_wall.gd):
    panel 0,0 40x48 · rim 40,0 40x48 · pylon 80,0 48x64 · halo 128,0 8x96
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "game/entities/enemies/light_wall/light_wall.png"
W, H = 40, 48


def hex_depth(x: float, y: float) -> float:
    """Texels from (x, y) to the closest edge of a pointy-top cell (negative = outside)."""
    dx, dy = abs(x - (W - 1) / 2), abs(y - (H - 1) / 2)
    side = W / 2 - dx
    # Slanted edge from (0, H/2) to (W/2, H/4).
    nx, ny = H / 4, W / 2
    slope = (H / 2 * ny - dx * nx - dy * ny) / math.hypot(nx, ny)
    return min(side, slope)


def cell(rim_only: bool) -> np.ndarray:
    out = np.zeros((H, W, 4))
    for y in range(H):
        for x in range(W):
            d = hex_depth(x, y)
            if d <= 0:
                continue
            level, alpha = 0.0, 0.0
            lit = (x - W / 2) + (y - H / 2) < 0  # light comes from the top left, like the ships
            if rim_only:
                if d < 2:
                    level, alpha = 1.0, 1.0
                elif d < 4:
                    level, alpha = 1.0, 0.35
            elif d < 1:
                level, alpha = 0.25, 0.9  # dark seam between panels
            elif d < 3:
                level, alpha = (1.0 if lit else 0.72), 1.0
            elif d < 5:
                level, alpha = (0.62 if lit else 0.42), 0.8
            elif d < 9:
                level, alpha = 0.42, 0.55
            elif 11 <= d < 12:
                level, alpha = 0.95, 0.75  # inner hexagon
            elif d < 11:
                level, alpha = 0.34, 0.42
            else:
                level, alpha = 0.6, 0.5
                if d >= 16:
                    level, alpha = 1.0, 0.95  # core
            # Diagonal glint, as on glass.
            if not rim_only and 3 <= d < 11 and 0 <= (x + y * 0.6) - 17 < 5:
                level, alpha = 0.95, 0.6
            out[y, x] = (level, level, level, alpha)
    return out


STEEL = [(0.10, 0.12, 0.26), (0.24, 0.32, 0.58), (0.48, 0.60, 0.88), (0.80, 0.88, 1.0)]
GOLD = [(0.34, 0.20, 0.06), (0.72, 0.48, 0.12), (1.0, 0.80, 0.30), (1.0, 0.95, 0.70)]
OUTLINE = (0.03, 0.03, 0.09)


def pylon() -> np.ndarray:
    """Emitter seen from above, facing +x: a steel hull, a gold claw around the beam and a core."""
    w, h = 48, 64
    out = np.zeros((h, w, 4))

    def put(x: int, y: int, c) -> None:
        for yy in (y, h - 1 - y):
            if 0 <= x < w:
                out[yy, x] = (*c, 1.0)

    cy = (h - 1) / 2
    for y in range(h // 2):
        up = cy - y  # distance to the axis
        for x in range(w):
            # Gold claw: a ring open towards the wall.
            r = math.hypot(x - 24, up)
            ang = math.degrees(math.atan2(up, x - 24))
            if 20 <= r < 27 and 34 < ang < 158:
                k = 3 if r > 25 else 2 if r > 23 else 1 if r > 21 else 0
                if int(ang) % 31 < 4:
                    k = 0  # plate joints
                put(x, y, GOLD[k])
            # Claw tips.
            if 33 <= x < 45 and 11 <= up < 17 - (x - 33) * 0.35:
                put(x, y, GOLD[3 if up > 15 - (x - 33) * 0.35 else 2 if up > 13 else 1])
            # Hull.
            limit = 13 if 8 <= x < 26 else 13 - (8 - x) * 1.1 if x < 8 else 13 - (x - 26) * 0.8
            if 2 <= x < 36 and up < limit:
                edge = limit - up
                put(x, y, STEEL[3 if edge < 2 else 2 if edge < 5 else 1])
                if x in (11, 12) or (16 <= x < 32 and 7 <= up < 8):
                    put(x, y, STEEL[0])
            # Struts from the hull to the claw.
            if 20 <= x < 25 and 12 <= up < 21:
                put(x, y, STEEL[2 if x < 22 else 1])
            # Core.
            c = math.hypot(x - 23, up)
            if c < 8:
                put(x, y, GOLD[0] if c >= 7 else GOLD[2] if c >= 5 else (0.62, 0.86, 1.0) if c >= 3 else (1, 1, 1))
            # Thruster and emitter slit.
            if x < 4 and up < 5:
                put(x, y, (0.45, 0.75, 1.0))
            if 30 <= x < 36 and up < 3:
                put(x, y, (0.85, 0.95, 1.0))
    solid = out[..., 3] > 0
    grown = solid.copy()
    grown[1:] |= solid[:-1]
    grown[:-1] |= solid[1:]
    grown[:, 1:] |= solid[:, :-1]
    grown[:, :-1] |= solid[:, 1:]
    out[grown & ~solid] = (*OUTLINE, 1.0)
    return out


def halo() -> np.ndarray:
    out = np.zeros((96, 8, 4))
    for y in range(96):
        t = 1 - abs(y - 47.5) / 48
        out[y, :] = (1, 1, 1, round(t * t * 12) / 12)
    return out


def main() -> None:
    atlas = np.zeros((96, 136, 4))
    atlas[0:48, 0:40] = cell(False)
    atlas[0:48, 40:80] = cell(True)
    atlas[0:64, 80:128] = pylon()
    atlas[0:96, 128:136] = halo()
    Image.fromarray((atlas * 255).round().astype("uint8"), "RGBA").save(OUT, optimize=True)


if __name__ == "__main__":
    main()
