"""Sprites de lo que los objetos ponen en la nave y la arena, con el pixel art de las naves.

Uso: python3 tools/item_sprites/export_item_sprites.py   (necesita numpy y Pillow)
Escribe game/assets/textures/item_props/<nombre>.png con contorno oscuro y anillo cian del jugador.
1 texel = PixelArt.TEXEL (0,5 unidades). Las piezas de TURNED miran hacia +x, como las naves.
"""
import math
import os
import sys
from multiprocessing import Pool

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools", "enemy_sprites"))
from engine import render, sym  # noqa: E402

OUT = os.path.join(ROOT, "game", "assets", "textures", "item_props")
OUTLINE = "#0a0710"
PLAYER_RING = "#8eeaff"  # PixelArt.PLAYER_EDGE
MARGIN = 2

STEEL = ["#141826", "#2a3148", "#46506e", "#6c7a9c", "#a2b0cc", "#eaf2ff"]
DARK = ["#0c0e18", "#1a1e2e", "#2a3046", "#424a66", "#646e8e", "#98a4c0"]
CAP = ["#1c0c10", "#45201c", "#743a2a", "#a6603c", "#d49660", "#ffe0ac"]
CREAM = ["#33241e", "#6b5242", "#a08568", "#cdb692", "#efe0be", "#fffbe8"]
SPORE = ["#04281c", "#0a5236", "#148a56", "#28c47c", "#6cf5ae", "#e0fff0"]
LEAF = ["#0c240e", "#1c4a1a", "#34782c", "#58ac44", "#96de70", "#e6ffc8"]
GOLD = ["#241404", "#5a3608", "#966212", "#d09a26", "#f6cf5c", "#fff4c0"]
RUST = ["#1c0c06", "#46200e", "#7c3c18", "#b06028", "#dc9448", "#ffdca0"]
WOOD = ["#1a0e08", "#3c2212", "#64401f", "#8e6030", "#ba8a4c", "#e8c488"]
RUBBER = ["#2c0414", "#660a2a", "#a81440", "#e62c58", "#ff6e88", "#ffd8dc"]
RED = ["#24060a", "#560e14", "#981c1e", "#dc3c2a", "#ff7a4a", "#ffe0b0"]
ICE = ["#122a54", "#285a96", "#4c92cc", "#86c6ee", "#c4ecff", "#ffffff"]
PLANET = ["#06281a", "#0e5230", "#1c8a48", "#3cc466", "#8af59a", "#eaffe0"]
PINK = ["#3a0a2c", "#7a1c58", "#b83a86", "#f068b4", "#ffa4d8", "#ffe8f6"]


def poly(*points): return ("poly", list(points))
def ell(*box): return ("ell", box)
def disc(x, y, r): return ("ell", (x - r, y - r, x + r, y + r))
def rect(*box): return ("rect", box)
def line(points, width): return ("line", points, width)


def part(ramp, shapes, mirror=False, **extra):
    return dict(ramp=ramp, shapes=shapes, mirror=mirror, **extra)


def spec(n, parts, lights):
    return dict(n=n, parts=parts, lights=lights, bevel=True, dither=.35, outline=False)


def polar(angle, radius, center=(.5, .5)):
    return (center[0] + math.cos(angle) * radius, center[1] + math.sin(angle) * radius)


def arc(center, rx, ry, start, end, steps=24, tilt=0.0):
    points = []
    for i in range(steps + 1):
        a = math.radians(start + (end - start) * i / steps)
        x, y = math.cos(a) * rx, math.sin(a) * ry
        points.append((center[0] + x * math.cos(tilt) - y * math.sin(tilt),
                       center[1] + x * math.sin(tilt) + y * math.cos(tilt)))
    return points


def saw(teeth=10, inner=.33, outer=.49):
    points = []
    for i in range(teeth):
        a = math.tau * i / teeth
        points += [polar(a, inner), polar(a + .42, outer)]
    return points


def mushroom(x, base, height, width):
    """[pie, sombrero, borde] de una seta vista de lado."""
    top = base - height
    rim = top + width * .55
    stem = poly((x - width * .13, rim), (x + width * .13, rim), (x + width * .2, base), (x - width * .2, base))
    cap = poly(*arc((x, rim), width * .5, width * .55, 180, 360))
    edge = poly((x - width * .5, rim - width * .04), (x + width * .5, rim - width * .04), (x + width * .4, rim + width * .1), (x - width * .4, rim + width * .1))
    return stem, cap, edge


def fruiting():
    small, big, side = mushroom(.24, .86, .40, .34), mushroom(.52, .90, .74, .56), mushroom(.80, .87, .30, .28)
    parts = [part(LEAF, [ell(.08, .80, .94, .97)], h=.5)]
    for stem, cap, edge in (small, side, big):
        parts += [part(CREAM, [stem], h=.7), part(DARK, [edge], h=.3), part(SPORE, [cap], h=1)]
    dots = [disc(.42, .36, .045), disc(.58, .28, .055), disc(.66, .41, .035), disc(.19, .60, .028), disc(.29, .56, .024), disc(.80, .65, .026)]
    return spec(76, parts, [("#e0fff0", dots)])


SOCKETS = (.266, .5, .734)

# nombre: diseño. En el sombrero, la nave queda debajo (tras girar, a la izquierda).
SPRITES = {
    # Sombrero escudo: radio 30 u; los tres huecos los enciende el juego, uno por bala que aún para.
    "cap_shield": spec(128, [
        part(CREAM, [poly((.42, .50), (.58, .50), (.61, .66), (.59, .75), (.41, .75), (.39, .66))], h=1),
        part(CREAM, [poly((.34, .57), (.66, .57), (.62, .64), (.38, .64))], h=.7, lift=.2),
        part(CREAM, [poly((.05, .47), (.95, .47), (.82, .57), (.18, .57))], h=.4),
        part(SPORE, [poly(*arc((.5, .49), .47, .27, 180, 360), (.95, .51), (.05, .51))], h=1.3, round=.3),
        part(DARK, [disc(x, .39, .062) for x in SOCKETS], h=.2, lift=.5)],
        [("#6b5242", [line([(.5 + k * .055, .525), (.5 + k * .047, .56)], .008) for k in range(-7, 8)]),
         ("#e0fff0", [ell(.35, .26, .41, .295), ell(.60, .25, .64, .275), ell(.13, .41, .17, .44), ell(.83, .42, .865, .445), ell(.365, .43, .39, .45), ell(.61, .44, .635, .46)])]),
    "fruiting_body": fruiting(),
    # Dron chatarrero: visto desde arriba, dos rotores y una pinza al frente.
    "salvage_drone": spec(56, [
        part(DARK, [line([(.34, .52), (.16, .44)], .07)], True, h=.5),
        part(STEEL, [disc(.16, .44, .15)], True, h=.5),
        part(DARK, [disc(.16, .44, .105)], True, h=.2),
        part(STEEL, [line([(.42, .30), (.32, .16), (.42, .05)], .06)], True, h=.6),
        part(LEAF, [poly(*sym([(.5, .22), (.38, .28), (.32, .48), (.35, .74), (.43, .84)]))], h=1.2),
        part(GOLD, [rect(.38, .62, .62, .70)], h=.4)],
        [("#a2b0cc", [line([(.08, .38), (.24, .50)], .025)], True), ("#5ff6ff", [ell(.42, .32, .58, .50)]), ("#eaffff", [ell(.45, .34, .51, .40)]), ("#a8ffff", [rect(.44, .86, .56, .92)])]),
    # Vagoneta con mineral, de lado.
    "ore_cart": spec(108, [
        part(DARK, [disc(.29, .80, .115), disc(.71, .80, .115)], h=.8),
        part(STEEL, [disc(.29, .80, .075), disc(.71, .80, .075)], h=.7),
        part(GOLD, [poly((.16, .40), (.22, .24), (.34, .20), (.42, .30), (.44, .42)), poly((.60, .42), (.62, .26), (.74, .20), (.84, .30), (.86, .42))], h=1),
        part(GOLD, [poly((.34, .42), (.38, .20), (.50, .11), (.62, .18), (.67, .42))], h=1.1),
        part(RUST, [poly((.09, .40), (.91, .40), (.80, .73), (.20, .73))], h=1.1, round=.1),
        part(STEEL, [rect(.05, .37, .95, .45)], h=.7, lift=.3),
        part(STEEL, [poly((.27, .45), (.33, .45), (.36, .73), (.31, .73)), poly((.67, .45), (.73, .45), (.69, .73), (.64, .73))], h=.5, lift=.3),
        part(DARK, [rect(.17, .70, .83, .76)], h=.5, lift=.2)],
        [("#fff4c0", [poly((.46, .20), (.52, .17), (.50, .27)), poly((.26, .28), (.31, .26), (.29, .33)), poly((.72, .27), (.77, .27), (.73, .33))]),
         ("#eaf2ff", [disc(.10, .41, .013), disc(.90, .41, .013), disc(.30, .59, .012), disc(.70, .59, .012)]), ("#5ff6ff", [rect(.45, .54, .55, .62)]), ("#0c0e18", [disc(.29, .80, .022), disc(.71, .80, .022)])]),
    # Antena casera: parabólica remendada sobre un trípode de madera.
    "homemade_antenna": spec(112, [
        part(WOOD, [line([(.50, .56), (.22, .93)], .05), line([(.50, .56), (.78, .93)], .05), line([(.31, .81), (.69, .81)], .035)], h=.7),
        part(STEEL, [rect(.465, .45, .535, .93)], h=.8),
        part(RUST, [rect(.38, .63, .62, .78)], h=.7, lift=.2),
        part(STEEL, [ell(.14, .10, .82, .58)], h=1),
        part(DARK, [ell(.19, .13, .77, .53)], h=.3),
        part(RUST, [poly((.60, .38), (.72, .34), (.70, .46), (.61, .49))], h=.3, lift=.3),
        part(STEEL, [line([(.26, .22), (.50, .28)], .025), line([(.70, .20), (.50, .28)], .025), line([(.47, .50), (.50, .28)], .025)], h=.5, lift=.4),
        part(PINK, [disc(.50, .27, .062)], h=.9, lift=.6)],
        [("#646e8e", [line(arc((.48, .33), .20, .13, 110, 250), .012)]), ("#ffe8f6", [disc(.485, .255, .022)]), ("#ff7ad0", [rect(.42, .67, .46, .71)]), ("#6cf5ae", [rect(.50, .67, .58, .69), rect(.50, .72, .55, .74)])]),
    # Carga adhesiva: bomba con temporizador y garras.
    "sticky_charge": spec(40, [
        part(STEEL, [line([polar(a, .2), polar(a, .45)], .11) for a in (.785, 2.356, 3.927, 5.498)], h=.6),
        part(DARK, [disc(.5, .5, .33)], h=1),
        part(GOLD, [disc(.5, .5, .24)], h=.7, lift=.2),
        part(RED, [disc(.5, .5, .13)], h=.9, lift=.5)],
        [("#ffe0b0", [disc(.46, .46, .045)])]),
    # Pelota de goma: radio 24 u; gira al rodar.
    "rubber_ball": spec(100, [
        part(RUBBER, [disc(.5, .5, .485)], h=1.6, round=.5),
        ] + [part(CREAM, [poly((.5, .5), *[polar(math.tau * k / 3 + s * .1, .465) for s in range(8)])], h=1.1, lift=.5) for k in range(3)] + [
        part(GOLD, [disc(.5, .5, .135)], h=1, lift=1.2)],
        [("#ffffff", [ell(.22, .15, .36, .24)])]),
    # Lanzamisiles orbital: vaina con dos misiles.
    "orbit_drone": spec(40, [
        part(DARK, [rect(.12, .40, .88, .64)], h=.5),
        part(RED, [poly((.18, .10), (.10, .26), (.26, .26))], True, h=.9),
        part(STEEL, [rect(.09, .26, .27, .74)], True, h=.9),
        part(LEAF, [poly(*sym([(.5, .16), (.36, .34), (.34, .70), (.42, .84)]))], h=1.2)],
        [("#5ff6ff", [ell(.43, .30, .57, .48)]), ("#a8ffff", [rect(.44, .86, .56, .94)]), ("#ffd080", [rect(.13, .76, .23, .82)], True)]),
    # Sierra del bumerán.
    "saw": spec(136, [
        part(RED, [poly(*saw())], h=.7, round=.06),
        part(STEEL, [disc(.5, .5, .315)], h=.9, round=.06),
        part(DARK, [disc(.5, .5, .26)], h=.5),
        part(STEEL, [line([(.5, .5), polar(math.tau * k / 3, .27)], .075) for k in range(3)], h=.8, lift=.2),
        part(RED, [disc(.5, .5, .10)], h=1, lift=.5)],
        [("#eaf2ff", [disc(*polar(math.tau * (k + .5) / 6, .288), .010) for k in range(6)]), ("#ffe0b0", [disc(.48, .48, .032)])]),
    # Mina del Minador.
    "mine": spec(44, [
        part(STEEL, [poly(polar(a - .35, .3), polar(a, .49), polar(a + .35, .3)) for a in [math.tau * k / 8 for k in range(8)]], h=.6),
        part(DARK, [disc(.5, .5, .35)], h=1.1, round=.4),
        part(RED, [disc(.5, .5, .15)], h=.9, lift=.6)],
        [("#ffe0b0", [disc(.46, .46, .045)])]),
    # Bola de nieve a tamaño máximo: radio 22,5 u.
    "snowball": spec(90, [
        part(ICE, [disc(.5, .5, .485)], h=1.5, round=.5, bright=.12),
        part(ICE, [poly((.20, .42), (.36, .30), (.44, .46), (.30, .58)), poly((.56, .18), (.74, .26), (.70, .42), (.55, .36)), poly((.50, .62), (.70, .56), (.76, .72), (.58, .82))], h=.7, lift=1.2)],
        [("#4c92cc", [line([(.30, .74), (.38, .68), (.42, .76)], .014), line([(.80, .48), (.86, .56)], .014)]), ("#ffffff", [disc(.28, .24, .035), disc(.38, .18, .018)])]),
    # Planeta de la sinergia bola de nieve + órbita: radio 17 u.
    "planet": spec(124, [
        part(PINK, [line(arc((.5, .5), .46, .13, 180, 360, tilt=-.4), .045)], h=.5),
        part(PLANET, [disc(.5, .5, .275)], h=1.6, round=.5),
        part(PLANET, [ell(.36, .30, .54, .40), ell(.52, .52, .70, .60), ell(.32, .55, .44, .61)], h=.5, lift=1.0),
        part(PINK, [line(arc((.5, .5), .46, .13, 0, 180, tilt=-.4), .045)], h=.6, lift=1.8)],
        [("#eaffe0", [ell(.36, .33, .42, .37)])]),
    # Pepita de las rocas de la Veta madre.
    "gold_nugget": spec(52, [
        part(GOLD, [poly((.10, .55), (.22, .24), (.50, .30), (.46, .78), (.20, .82))], h=1),
        part(GOLD, [poly((.40, .40), (.62, .10), (.90, .34), (.86, .74), (.54, .88))], h=1.2)],
        [("#fff4c0", [poly((.58, .24), (.66, .20), (.62, .38)), poly((.24, .36), (.32, .34), (.26, .48))])]),
}
TURNED = {"cap_shield", "salvage_drone", "orbit_drone"}
# Las pepitas van pegadas a la roca, que es neutral: sin anillo.
WITHOUT_RING = {"gold_nugget"}


def export(name, sprite):
    size = sprite["n"] + MARGIN * 2
    # El contorno se dibuja en el lienzo ampliado para que no se corte.
    grow = sprite["n"] / size
    offset = MARGIN / size
    sprite = dict(sprite, n=size, outline=True, outline_color=OUTLINE)
    if name not in WITHOUT_RING:
        sprite["ring"] = PLAYER_RING
    sprite["parts"] = [dict(p, shapes=[_fit(s, grow, offset) for s in p["shapes"]]) for p in sprite["parts"]]
    sprite["lights"] = [(light[0], [_fit(s, grow, offset) for s in light[1]], *light[2:]) for light in sprite["lights"]]
    image = Image.fromarray(render(sprite), "RGBA")
    if name in TURNED:
        image = image.transpose(Image.ROTATE_270)
    image.save(os.path.join(OUT, name + ".png"))
    print(name, image.size)


def _fit(shape, grow, offset):
    kind = shape[0]
    if kind in ("ell", "rect"):
        return (kind, tuple(v * grow + offset for v in shape[1]))
    points = [(x * grow + offset, y * grow + offset) for x, y in shape[1]]
    return (kind, points) if kind == "poly" else (kind, points, shape[2] * grow)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with Pool() as pool:
        pool.starmap(export, SPRITES.items())
