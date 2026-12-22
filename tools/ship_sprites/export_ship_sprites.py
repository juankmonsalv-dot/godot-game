"""Sprites de las naves jugables hechas a mano (elegidos por Juan, 2026-12-22).

Uso: python3 tools/ship_sprites/export_ship_sprites.py   (necesita numpy y Pillow)
Escribe game/assets/textures/ships/<diseño>.png: morro hacia +x, contorno oscuro y SIN anillo
(lo pone PixelShipArt). 1 texel = PixelArt.TEXEL con el radio base del diseño (ShipDesigns).
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools", "enemy_sprites"))
from engine import hexc, render, sym  # noqa: E402

OUT = os.path.join(ROOT, "game", "assets", "textures", "ships")
OUTLINE = "#0a0710"
MARGIN = 2

STEEL = ["#141826", "#2a3148", "#46506e", "#6c7a9c", "#a2b0cc", "#eaf2ff"]
DARK = ["#0c0e18", "#1a1e2e", "#2a3046", "#424a66", "#646e8e", "#98a4c0"]
LIME = ["#12220c", "#254a18", "#418028", "#6cb83c", "#a8e868", "#ecffc8"]
HAZARD = ["#241c04", "#584408", "#94760e", "#d4ae1c", "#ffe04c", "#fffbd0"]
VIOLET = ["#120a2c", "#28185c", "#463098", "#6e54d4", "#a490ff", "#eee8ff"]

ORANGE = ["#241006", "#56280a", "#94480e", "#d0761a", "#ffae44", "#ffe9b4"]
RED = ["#24060a", "#560e14", "#981c1e", "#dc3c2a", "#ff7a4a", "#ffe0b0"]
BLOOD = ["#1c040e", "#460a20", "#7c1434", "#b82a4c", "#ee5c78", "#ffd0d8"]
NIGHT = ["#0a0612", "#1c1028", "#321c44", "#4e2e66", "#7a4e96", "#c8a0e0"]
GOLD = ["#241404", "#5a3608", "#966212", "#d09a26", "#f6cf5c", "#fff4c0"]
GLOWING = dict(h=.9, lift=.2, bright=.25, nobevel=True)


def poly(*points): return ("poly", list(points))
def ell(*box): return ("ell", box)
def rect(*box): return ("rect", box)
def line(points, width): return ("line", points, width)


def part(ramp, shapes, mirror=False, **extra):
    return dict(ramp=ramp, shapes=shapes, mirror=mirror, **extra)


def spec(parts, lights, n=64):
    return dict(n=n, parts=parts, lights=lights, bevel=True, dither=.35, outline=False)


SHIPS = {
    # Enjambre: portadrones ancho con bahías abiertas.
    "hive": spec([
        part(DARK, [rect(.40, .82, .46, .93)], True),
        part(LIME, [poly((.42, .34), (.10, .46), (.05, .66), (.14, .84), (.30, .78), (.42, .80))], True, h=.8),
        part(DARK, [ell(.11, .51, .27, .67), ell(.25, .60, .39, .74)], True, h=.3),
        part(STEEL, [poly(*sym([(.5, .06), (.42, .16), (.36, .40), (.36, .76), (.42, .88)]))], h=1),
        part(LIME, [poly(*sym([(.5, .40), (.44, .48), (.44, .72), (.5, .80)]))], h=.6),
        part(STEEL, [rect(.075, .36, .105, .56)], True)],
        [("#d8ff9a", [ell(.165, .565, .215, .615), ell(.30, .65, .34, .69)], True), ("#5ff6ff", [poly((.5, .17), (.46, .24), (.46, .32), (.54, .32), (.54, .24))]),
         ("#a8ffff", [rect(.41, .93, .45, .97)], True)]),
    # Los drones del Enjambre.
    "hive_drone": spec([
        part(LIME, [poly(*sym([(.5, .10), (.30, .42), (.10, .70), (.34, .78), (.5, .66)]))]),
    ], [("#f4ffd8", [ell(.42, .40, .58, .56)])], n=18),
    # Taladro: dos brocas laterales y cabina al centro.
    "excavator": spec([
        part(DARK, [rect(.42, .84, .58, .93)]),
        part(DARK, [rect(.30, .54, .40, .70)], True, h=.5),
        part(STEEL, [poly((.19, .03), (.13, .20), (.25, .20)), poly((.135, .17), (.09, .31), (.29, .31), (.245, .17)), poly((.095, .28), (.05, .42), (.33, .42), (.285, .28))], True, h=1),
        part(HAZARD, [poly((.07, .42), (.31, .42), (.32, .78), (.25, .88), (.12, .88), (.05, .78))], True, h=.8),
        part(HAZARD, [poly(*sym([(.5, .22), (.41, .32), (.37, .55), (.39, .80), (.45, .88)]))], h=1),
        part(DARK, [rect(.44, .60, .56, .78)], h=.4)],
        [("#2a3148", [line([(.15, .13), (.23, .17)], .02), line([(.12, .24), (.26, .29)], .02), line([(.08, .36), (.29, .40)], .02)], True),
         ("#241c04", [poly((.07, .60), (.31, .50), (.31, .56), (.07, .66)), poly((.07, .72), (.31, .62), (.31, .68), (.08, .78))], True),
         ("#5ff6ff", [poly((.5, .30), (.45, .37), (.45, .47), (.55, .47), (.55, .37))]), ("#ffe04c", [rect(.46, .63, .54, .65), rect(.46, .68, .54, .70), rect(.46, .73, .54, .75)]), ("#a8ffff", [rect(.13, .89, .24, .94)], True)]),
    # Fantasma: horquilla de dos hojas con cola de manta.
    "revenant": spec([
        part(VIOLET, [poly((.46, .42), (.30, .50), (.06, .80), (.10, .96), (.24, .80), (.40, .76))], True, h=.8),
        part(DARK, [poly((.44, .50), (.32, .57), (.16, .78), (.30, .72), (.42, .70))], True, h=.6),
        part(VIOLET, [poly((.47, .10), (.40, .02), (.35, .26), (.36, .60), (.44, .86), (.485, .80), (.485, .24))], True, h=1),
        part(DARK, [poly(*sym([(.5, .30), (.45, .40), (.44, .62), (.5, .74)]))], h=.7)],
        [("#eee8ff", [line([(.395, .08), (.375, .27)], .018), line([(.10, .80), (.28, .56)], .016)], True),
         ("#5ff6ff", [poly((.5, .38), (.475, .46), (.5, .56), (.525, .46))]), ("#c8b8ff", [poly((.42, .86), (.46, .84), (.45, .95))], True)]),
    # Reactor: bimotor con un reactor visible en cada góndola.
    "twin_core": spec([
        part(DARK, [poly((.44, .44), (.20, .52), (.20, .66), (.44, .64))], True, h=.5),
        part(STEEL, [poly((.23, .14), (.12, .26), (.08, .50), (.10, .82), (.36, .82), (.38, .50), (.34, .26))], True, h=1),
        part(DARK, [rect(.15, .40, .31, .72)], True, h=.3),
        part(RED, [rect(.18, .43, .28, .69)], True, **GLOWING),
        part(DARK, [poly((.11, .82), (.35, .82), (.31, .93), (.15, .93))], True, h=.6),
        part(ORANGE, [poly(*sym([(.5, .22), (.43, .36), (.42, .66), (.46, .80)]))], h=1)],
        [("#fff2c0", [rect(.21, .46, .25, .66)], True), ("#2a3148", [rect(.15, .50, .31, .52), rect(.15, .60, .31, .62)], True),
         ("#5ff6ff", [poly((.5, .32), (.465, .42), (.475, .50), (.525, .50), (.535, .42))]), ("#ffd080", [rect(.17, .93, .29, .98)], True), ("#ff9a4a", [rect(.21, .18, .25, .30)], True)]),
    # Cultista: catedral negra con vitrales.
    "cathedral": spec([
        part(NIGHT, [poly((.24, .18), (.17, .40), (.17, .84), (.31, .84), (.31, .40)), poly((.09, .42), (.04, .56), (.04, .78), (.14, .78), (.14, .56))], True, h=.8),
        part(GOLD, [poly((.30, .46), (.14, .56), (.14, .62), (.30, .54)), rect(.16, .80, .32, .85)], True, h=.6),
        part(NIGHT, [poly(*sym([(.5, .02), (.44, .20), (.36, .34), (.34, .86), (.42, .93)]))], h=1),
        part(BLOOD, [poly(*sym([(.5, .34), (.41, .46), (.41, .78), (.5, .80)]))], h=.6, lift=.1)],
        [("#ff4468", [poly((.485, .42), (.435, .49), (.435, .58), (.485, .58)), rect(.435, .61, .485, .75)], True), ("#ffc0cc", [poly((.485, .47), (.46, .50), (.485, .53))], True),
         ("#ff4468", [rect(.225, .46, .255, .72), rect(.08, .60, .10, .72)], True), ("#5ff6ff", [poly((.5, .14), (.47, .22), (.5, .29), (.53, .22))]), ("#f6cf5c", [rect(.485, .34, .515, .80)]), ("#ff8aa0", [rect(.45, .93, .55, .98), rect(.21, .85, .27, .89)], True)]),
}


def export(name, ship_spec):
    n = ship_spec["n"]
    art = np.zeros((n + MARGIN * 2, n + MARGIN * 2, 4), np.uint8)
    art[MARGIN:-MARGIN, MARGIN:-MARGIN] = render(ship_spec)
    solid = art[..., 3] > 0
    grown = np.asarray(Image.fromarray((solid * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))) > 0
    border = grown & ~solid
    art[border, :3] = hexc(OUTLINE)
    art[border, 3] = 255
    image = Image.fromarray(art, "RGBA").transpose(Image.ROTATE_270)
    image.save(os.path.join(OUT, name + ".png"))
    print(name, image.size)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for ship_name, ship_spec in SHIPS.items():
        export(ship_name, ship_spec)
