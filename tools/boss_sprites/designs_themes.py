"""Jefes de las ocho temáticas que no tenían (2026-12-29). Tres versiones de cada uno (a, b, c).

Mismas reglas que designs.py: frente hacia abajo, sin ojos ni bocas, nada en cian,
paleta de la temática. Ejecutar este archivo guarda cada versión como PNG:
    python3 tools/boss_sprites/designs_themes.py <carpeta> [diseño ...]
"""
import math
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from designs import (BRONZE, EMBER, STEEL, arc, both, dot, full_ring, gear, half, polar, rays)  # noqa: E402
import engine  # noqa: E402
from themes import BRASS, CRYS, GAS, GAS2, GUN, GUN2, HULK, HULK2, P, RUSTD  # noqa: E402
from themes_v3 import spec, taper  # noqa: E402
from themes_v5 import ngon  # noqa: E402
from themes_v6 import PALETTES  # noqa: E402

DER = dict(outline_color="#08090b", bevel=True, dither=.5)
NEB = dict(outline_color="#1a0a2e", bevel=True, dither=.25)
MAQ = dict(outline_color="#020403", bevel=True, dither=.5)
MIN = dict(outline_color="#07060c", bevel=True, dither=.5)
YEL, DGR, _ = PALETTES["miners"]
RED, CRM, _ = PALETTES["carnival"]
IVO, LAT, _ = PALETTES["clockmakers"]
OBS, OGO, _ = PALETTES["eclipse"]
GRY, MAG, _ = PALETTES["signal"]
LIME, LIME2 = "#9cff3a", "#e8ffc0"
BLACK = "#07060c"


def box(a, b, c, d):
    return ("rect", (a, b, c, d))


def stripes(x0, y0, x1, y1, k, slant=.03):
    """Franjas de peligro inclinadas dentro de un rectángulo."""
    w = (x1 - x0) / (2 * k)
    return [("poly", [(x0 + (2 * i + 1) * w, y0), (x0 + (2 * i + 2) * w, y0),
                      (min(x0 + (2 * i + 2) * w + slant, x1), y1), (min(x0 + (2 * i + 1) * w + slant, x1), y1)]) for i in range(k)]


def sector(cx, cy, r0, r1, a0, a1, n=8):
    out = [polar(cx, cy, r1, a0 + (a1 - a0) * i / n) for i in range(n + 1)]
    return ("poly", out + [polar(cx, cy, r0, a1 - (a1 - a0) * i / n) for i in range(n + 1)])


def compose(n, pieces):
    """Une piezas ya dibujadas: (rgba, cx, cy, grados), la primera queda debajo."""
    out = Image.new("RGBA", (n, n))
    for arr, cx, cy, deg in pieces:
        im = Image.fromarray(arr, "RGBA").rotate(deg, Image.NEAREST, expand=True)
        out.alpha_composite(im, (int(cx * n - im.width / 2), int(cy * n - im.height / 2)))
    return np.asarray(out)


# ============================ DRAGA CARROÑERA (Derrelictos) ============================
def dredger_a(n=180):
    """Draga: casco ancho de chatarra, tolva con dos rodillos trituradores y dos grúas."""
    grooves = [("line", [(x, y0), (x + .035, y1)], .010) for y0, y1 in ((.695, .76), (.90, .835)) for x in [.29 + k * .05 for k in range(8)]]
    claw = [("poly", [(.06, .66), (.03, .78), (.07, .90), (.085, .86), (.065, .78), (.09, .70)]),
            ("poly", [(.12, .66), (.17, .76), (.145, .90), (.125, .86), (.14, .77), (.105, .70)])]
    return spec(n, DER, [
        P(HULK, both([("line", [(.27, .30), (.12, .34)], .045), ("line", [(.12, .34), (.09, .66)], .035)]), h=.6, round=.04),
        P(RUSTD, both([dot(.12, .34, .045), dot(.095, .665, .04)]), h=.8, round=.04, lift=.2),
        P(HULK, both(claw), h=.6, round=.03, lift=.1),
        P(HULK2, [half([(.5, .03), (.36, .05), (.30, .14), (.22, .20), (.20, .44), (.24, .62), (.5, .66)])], round=.10, bright=.05),
        P(RUSTD, [("poly", [(.31, .16), (.46, .13), (.47, .27), (.40, .30), (.30, .28)]), ("poly", [(.60, .36), (.74, .34), (.75, .50), (.66, .54), (.59, .48)])], h=.4, round=.04, lift=.05),
        P(HULK, [("rect", (.55, .09, .67, .27)), ("rect", (.27, .37, .40, .50))], h=.6, round=.05, lift=.1),
        P(HULK, [half([(.5, .56), (.27, .56), (.17, .70), (.20, .93), (.27, .95), (.5, .95)])], h=.8, round=.07, lift=.1, bright=.06),
        P(HULK2, [box(.27, .68, .73, .91)], h=.1, round=.02, bright=-.35, lift=.2),
        P(RUSTD, [box(.28, .69, .72, .765), box(.28, .83, .72, .905)], h=.9, round=.04, lift=.2),
        P(HULK, [box(.44, .02, .47, .20), box(.53, .0, .56, .18)], h=.6, round=.02, lift=.3),
        P(HULK, [box(.425, .33, .575, .51)], h=.6, round=.03, lift=.3, bright=.1),
    ], [("#36160e", grooves), ("#16080a", [box(.445, .35, .555, .49)]), ("#e83a3a", [box(.45, .362 + k * .033, .55, .380 + k * .033) for k in range(4)]),
        ("#ffb0a0", [box(.47, .395, .53, .413)]),
        ("#c8961e", stripes(.21, .575, .79, .615, 9, .018)),
        ("#ff4a3a", both([dot(.215, .73, .010), dot(.205, .24, .010)])), ("#ffd0a0", [box(.57, .115, .60, .13), box(.62, .115, .65, .13)]),
        ("#08090b", [box(.565, .17, .655, .185), box(.565, .205, .655, .22), ("line", [(.33, .19), (.38, .23), (.36, .27)], .006), ("line", [(.63, .38), (.67, .44), (.72, .45)], .006)])])


def dredger_b(n=180):
    """Compactador: prensa de desguace con dos placas laterales y un cubo de chatarra ardiendo dentro."""
    cubes = [box(.36, .36, .47, .47), box(.48, .34, .60, .44), box(.37, .48, .50, .60), box(.51, .45, .64, .58), box(.42, .60, .58, .68)]
    return spec(n, DER, [
        P(HULK, both([box(.10, .30, .30, .36), box(.10, .46, .30, .52), box(.10, .62, .30, .68)]), h=.7, round=.03, bright=.15),
        P(HULK2, both([("poly", [(.02, .22), (.13, .18), (.13, .80), (.02, .76)])]), h=.8, round=.05, bright=.05),
        P(HULK, [half([(.5, .02), (.33, .04), (.24, .12), (.22, .24), (.5, .25)])], h=.9, round=.08),
        P(HULK, [half([(.5, .76), (.22, .76), (.25, .90), (.36, .97), (.5, .98)])], h=.9, round=.07),
        P(HULK2, [box(.26, .22, .74, .79)], h=.1, round=.02, bright=-.25),
        P(RUSTD, cubes[::2], h=.8, round=.03, lift=.2, bright=.1),
        P(HULK2, cubes[1::2], h=.8, round=.03, lift=.2, bright=.1),
        P(HULK, both([("poly", [(.24, .24), (.33, .28), (.33, .74), (.24, .78)])]), h=.8, round=.04, lift=.3, bright=.08),
        P(RUSTD, both([box(.22, .20, .27, .80)]), h=.7, round=.03, lift=.3),
        P(HULK, [box(.36, .06, .42, .18), box(.58, .06, .64, .18)], h=.5, round=.02, lift=.2),
    ], [("#c8961e", both(stripes(.03, .27, .12, .33, 2) + stripes(.03, .64, .12, .70, 2))),
        ("#e83a3a", [("line", [(.475, .36), (.475, .60)], .010), ("line", [(.37, .475), (.63, .45)], .010), ("line", [(.42, .60), (.58, .59)], .010), box(.46, .10, .54, .14)]),
        ("#ffb0a0", [box(.475, .11, .525, .122)]), ("#08090b", both([box(.37, .09, .41, .10), box(.37, .12, .41, .13), box(.37, .15, .41, .16)])),
        ("#8e4a28", [dot(x, y, .008) for x in (.245, .755) for y in (.26, .36, .46, .56, .66, .76)]),
        ("#ff4a3a", [box(.40, .84, .46, .855), box(.47, .84, .53, .855), box(.54, .84, .60, .855)])])


def dredger_c(n=184):
    """Grúa imán: un electroimán gigante con pecios pegados en órbita y cables colgando."""
    junk = [(.16, .22, .10, 10, HULK2), (.84, .27, .11, 40, HULK), (.10, .58, .10, 25, RUSTD), (.89, .66, .09, 5, HULK2), (.27, .86, .09, 50, HULK), (.72, .88, .10, 20, RUSTD)]
    parts = [P(HULK, [("line", [(.5, .5), (x, y)], .014) for x, y, *_ in junk], h=.3, round=.02, bright=-.1)]
    for i, (x, y, r, a, c) in enumerate(junk):
        parts.append(P(c, [ngon(x, y, r, 4 + i % 3, a)], h=.8, round=.05, bright=.08))
        parts.append(P(RUSTD if c is not RUSTD else HULK, [ngon(x + .012, y - .01, r * .5, 3 + i % 3, a + 30)], h=.5, round=.03, lift=.2))
    return spec(n, DER, parts + [
        P(HULK, [box(.44, .02, .56, .30)], h=.7, round=.04),
        P(HULK2, [dot(.5, .5, .27)], h=1, round=.10, bright=.05),
        P(RUSTD, [gear(.5, .5, .235, 14, .02)], h=.5, round=.04, lift=.2),
        P(HULK, [dot(.5, .5, .185)], h=.6, round=.05, lift=.3, bright=.05),
        P(BRONZE, full_ring(.5, .5, .165, .02) + full_ring(.5, .5, .135, .02) + full_ring(.5, .5, .105, .02), h=.5, round=.015, lift=.4),
        P(HULK, [dot(.5, .5, .065)], h=.7, round=.04, lift=.6),
    ], [("#c8961e", [sector(.5, .5, .245, .268, a, a + 11) for a in range(0, 360, 24)]), ("#e83a3a", [dot(.5, .5, .036)]), ("#ffb0a0", [dot(.492, .49, .013)]),
        ("#ff4a3a", [dot(x, y, .010) for x, y, *_ in junk]), ("#08090b", [box(.46, y, .54, y + .012) for y in (.06, .10, .14, .18)])])


# ============================ LA TUNELADORA (Consorcio Minero) ============================
def borer_a(n=184):
    """Tuneladora: tren de anillos amarillos con un cabezal ancho lleno de discos de corte."""
    cut = [dot(.17 + k * .11, .885 - .5 * (.5 - (.17 + k * .11)) ** 2 + .045, .052) for k in range(7)]
    segs = [(.05, .19), (.21, .36), (.38, .53)]
    return spec(n, MIN, [
        P(DGR, both([box(.21, a + .02, .33, b - .02) for a, b in segs]), h=.7, round=.04, bright=.05),
        P(DGR, [box(.40, .03, .60, .62)], h=.5, round=.05),
        P(YEL, [("poly", [(.30, a), (.70, a), (.73, a + .03), (.73, b - .03), (.70, b), (.30, b), (.27, b - .03), (.27, a + .03)]) for a, b in segs], h=1, round=.08),
        P(DGR, [box(.36, a + .035, .64, b - .035) for a, b in segs[:2]], h=.4, round=.03, lift=.1),
        P(YEL, both([("line", [(.31, .50), (.18, .68)], .05)]), h=.7, round=.03),
        P(DGR, both([("line", [(.40, .52), (.34, .72)], .045)]), h=.8, round=.03, bright=.2),
        P(DGR, cut, h=.8, round=.03, bright=.25),
        P(YEL, [half([(.5, .66), (.22, .66), (.10, .73), (.07, .82), (.12, .875), (.5, .90)])], h=1, round=.09, lift=.2),
        P(DGR, [half([(.5, .70), (.26, .70), (.18, .755), (.19, .80), (.5, .815)])], h=.4, round=.03, lift=.2),
        P(YEL, [dot(.5, .455, .055)], h=.8, round=.04, lift=.3),
    ], [("#0e0f12", stripes(.30, .845, .71, .872, 9, .02) + [box(.40, .08, .60, .092), box(.40, .11, .60, .122), box(.40, .14, .60, .152)]),
        ("#8c94a2", [dot(x, y, .012) for _, (x, y) in [(0, ((s[1][0] + s[1][2]) / 2, (s[1][1] + s[1][3]) / 2)) for s in cut]]),
        ("#fffbe0", [box(.24 + k * .11, .735, .30 + k * .11, .775) for k in range(5)]), ("#ffb020", [dot(.5, .45, .028)]), ("#fff4c0", [dot(.493, .443, .011)]),
        ("#0e0f12", [box(.41, .25, .47, .32), box(.53, .25, .59, .32)]), ("#ffdc1a", [box(.42, .265, .46, .28), box(.54, .265, .58, .28)])])


def borer_b(n=184):
    """Rueda de cangilones: excavadora de cantera con una noria de palas al frente y orugas."""
    c = (.5, .69)
    cups = [("poly", [polar(*c, .215, a - 9), polar(*c, .29, a - 13), polar(*c, .30, a + 7), polar(*c, .215, a + 9)]) for a in range(0, 360, 36)]
    spokes = [("line", [polar(*c, .05, a), polar(*c, .19, a)], .022) for a in range(0, 360, 45)]
    treads = both([box(.04, .10, .20, .50)])
    return spec(n, MIN, [
        P(DGR, treads, h=.8, round=.05),
        P(YEL, [half([(.5, .03), (.26, .05), (.18, .12), (.18, .42), (.26, .50), (.5, .52)])], h=1, round=.09),
        P(DGR, [box(.30, .10, .70, .25)], h=.5, round=.04, lift=.1),
        P(YEL, both([("line", [(.28, .40), (.20, .70)], .055)]), h=.8, round=.04, lift=.2),
        P(DGR, cups, h=.8, round=.03, bright=.2),
        P(YEL, full_ring(*c, .225, .05), h=.8, round=.03, lift=.2),
        P(DGR, spokes, h=.5, round=.02, bright=.2, lift=.1),
        P(YEL, [box(.18, .665, .82, .715)], h=.7, round=.03, lift=.5),
        P(DGR, [dot(*c, .07)], h=.9, round=.05, lift=.7),
    ], [("#2e3138", both([box(.05, .12 + k * .048, .19, .13 + k * .048) for k in range(8)])),
        ("#0e0f12", stripes(.24, .31, .76, .355, 10, .02)), ("#fffbe0", [box(.33 + k * .09, .14, .39 + k * .09, .19) for k in range(4)]),
        ("#ffb020", [dot(*c, .034)]), ("#fff4c0", [dot(.492, .682, .012)]),
        ("#c8961e", [dot(*polar(*c, .20, a), .008) for a in range(22, 382, 45)])])


def borer_c(n=184):
    """Tridente: bloque de obra con tres brocas cónicas en espiral y un foco central."""
    def drill(x, y0, y1, w):
        cone = [("poly", [(x - w, y0), (x + w, y0), (x + .006, y1), (x - .006, y1)])]
        k = 6
        grooves = []
        for i in range(k):
            f, g = i / k, (i + .55) / k
            grooves.append(("line", [(x - w * (1 - f), y0 + (y1 - y0) * f), (x + w * (1 - g), y0 + (y1 - y0) * g)], .013))
        return cone, grooves
    ds = [drill(.19, .62, .93, .10), drill(.5, .66, .995, .125), drill(.81, .62, .93, .10)]
    return spec(n, MIN, [
        P(DGR, both([box(.0, .14, .11, .54)]), h=.8, round=.05),
        P(YEL, [half([(.5, .04), (.30, .06), (.10, .14), (.09, .46), (.16, .56), (.5, .58)])], h=1, round=.10),
        P(DGR, [half([(.5, .10), (.33, .12), (.30, .22), (.34, .30), (.5, .31)])], h=.5, round=.05, lift=.1),
        P(DGR, [box(.09, .53, .29, .60), box(.36, .55, .64, .64), box(.71, .53, .91, .60)], h=.8, round=.03, lift=.1),
        P(YEL, [box(.08, .59, .30, .635), box(.35, .63, .65, .675), box(.70, .59, .92, .635)], h=.7, round=.03, lift=.2),
        *[P(STEEL, c, h=1, round=.12, bright=.1) for c, _ in ds],
        P(YEL, [dot(.5, .42, .085)], h=.9, round=.05, lift=.3),
    ], [("#1e2630", [g for _, gs in ds for g in gs]), ("#0e0f12", stripes(.13, .345, .37, .39, 5, .02) + stripes(.63, .345, .87, .39, 5, .02) + [dot(.5, .42, .058)]),
        ("#ffb020", [dot(.5, .42, .046)]), ("#fff4c0", [dot(.49, .408, .02)]), ("#fffbe0", [box(.37, .15, .44, .19), box(.465, .15, .535, .19), box(.56, .15, .63, .19)]),
        ("#8c94a2", both([box(.01, .17 + k * .045, .10, .18 + k * .045) for k in range(8)]))])


# ============================ EL MAESTRO DE PISTA (Circo Errante) ============================
def ringmaster_a(n=176):
    """Chistera gigante: ala ancha, cinta de lona a rayas, capa abierta y dos bastones flotando."""
    cape = both([("poly", [(.40, .46), (.22, .52), (.08, .70), (.05, .93), (.13, .87), (.18, .97), (.25, .87), (.32, .95), (.38, .82), (.45, .88), (.5, .70)])])
    lin = both([("poly", [(.44, .52), (.33, .58), (.27, .84), (.32, .90), (.38, .78), (.45, .84), (.5, .66)])])
    cane = both([("line", [(.10, .16), (.10, .62)], .026)])
    return spec(n, dict(outline_color="#12040a", bevel=True, dither=.5), [
        P(RED, cape, h=.9, round=.09),
        P(CRM, lin, h=.6, round=.06),
        P(RED, [half([(.5, .56), (.42, .60), (.40, .80), (.5, .92)])], h=.6, round=.05, bright=-.1, lift=.1),
        P(CRM, cane, h=.6, round=.02),
        P(BRASS, both([dot(.10, .14, .042), box(.08, .60, .12, .64)]), h=.8, round=.03, lift=.2),
        P(OBS[:1] + ["#1c1420", "#2e2232", "#443448", "#625064", "#8c7a8e"], [("ell", (.16, .37, .84, .56))], h=.7, round=.06, lift=.4),
        P(OBS[:1] + ["#1c1420", "#2e2232", "#443448", "#625064", "#8c7a8e"], [half([(.5, .03), (.31, .045), (.28, .08), (.33, .44), (.5, .49)])], h=1, round=.12, lift=.6),
        P(RED, [half([(.5, .335), (.315, .31), (.33, .43), (.5, .475)])], h=.8, round=.05, lift=.9),
        P(CRM, [("poly", [(x, .315 + .02 * (1 - abs(x - .5) * 5)), (x + .03, .315 + .02 * (1 - abs(x - .5) * 5)), (x + .03, .46), (x, .46)]) for x in (.355, .425, .545, .615)], h=.8, round=.03, lift=.9),
        P(BRASS, [ngon(.5, .395, .052, 8, 22)], h=.8, round=.03, lift=1.3),
        P(BRASS, both([dot(.44, .63, .018), dot(.43, .72, .018)]), h=.6, round=.02, lift=.5),
    ], [("#ff2f6a", [dot(.5, .395, .024)]), ("#fff0f4", [dot(.495, .388, .010)]),
        ("#fff2a0", [dot(.5 + .32 * math.cos(math.radians(a)), .465 + .085 * math.sin(math.radians(a)), .010) for a in range(10, 180, 20)]),
        ("#ff2f6a", both([dot(.10, .14, .016)]))])


def ringmaster_b(n=184):
    """Carrusel: techo de lona a gajos visto desde arriba, bombillas y ocho barras con pelotas."""
    r = .30
    seg = [sector(.5, .5, .0, r, a, a + 22.5) for a in range(0, 360, 45)]
    seg2 = [sector(.5, .5, .0, r, a + 22.5, a + 45) for a in range(0, 360, 45)]
    scal = [dot(*polar(.5, .5, r, a + 11.25), .058) for a in range(0, 360, 45)]
    scal2 = [dot(*polar(.5, .5, r, a + 33.75), .058) for a in range(0, 360, 45)]
    balls = [polar(.5, .5, .435, a + 22.5) for a in range(0, 360, 45)]
    return spec(n, dict(outline_color="#12040a", bevel=True, dither=.5), [
        P(BRASS, [("line", [(.5, .5), b], .02) for b in balls], h=.5, round=.02),
        P(RED, [dot(*b, .056) for b in balls[::2]], h=1, round=.05),
        P(CRM, [dot(*b, .056) for b in balls[1::2]], h=1, round=.05),
        P(RED, scal, h=.7, round=.05), P(CRM, scal2, h=.7, round=.05),
        P(RED, seg, h=.8, round=.07, lift=.3), P(CRM, seg2, h=.8, round=.07, lift=.3),
        P(BRASS, full_ring(.5, .5, .17, .02), h=.6, round=.02, lift=.7),
        P(RED, [dot(.5, .5, .10)], h=1, round=.06, lift=.7),
        P(BRASS, [ngon(.5, .5, .062, 8, 22)] + rays(.5, .5, .06, .15, range(0, 360, 90), .016), h=.8, round=.03, lift=1.2),
    ], [("#fff2a0", [dot(*polar(.5, .5, .275, a), .011) for a in range(0, 360, 15)]), ("#ff2f6a", [dot(.5, .5, .034)]), ("#fff0f4", [dot(.492, .49, .013)])])


def ringmaster_c(n=184):
    """Organillo rodante: caja de feria con tubos de latón, telón abierto y dos ruedas de radios."""
    pipes = [(.27 + k * .046, .02 + .11 * abs(k - 5) / 5) for k in range(11)]
    wheel = [("line", [polar(.13, .66, .10, a), polar(.13, .66, .10, a + 180)], .018) for a in range(0, 180, 45)]
    return spec(n, dict(outline_color="#12040a", bevel=True, dither=.5), [
        P(BRASS, [box(x - .019, y, x + .019, .36) for x, y in pipes], h=.9, round=.03),
        P(RED, both([dot(.13, .66, .125)]), h=.7, round=.04),
        P(CRM, both(full_ring(.13, .66, .13, .03) + wheel), h=.6, round=.02, lift=.3),
        P(RED, [half([(.5, .30), (.24, .32), (.19, .40), (.21, .82), (.28, .90), (.5, .92)])], h=1, round=.08, lift=.2),
        P(CRM, [("poly", [(.17 + k * .0733, .335), (.2433 + k * .0733, .335), (.2433 + k * .0733, .39), (.2067 + k * .0733, .425), (.17 + k * .0733, .39)]) for k in range(0, 9, 2)], h=.6, round=.03, lift=.7),
        P(RED, [("poly", [(.17 + k * .0733, .335), (.2433 + k * .0733, .335), (.2433 + k * .0733, .39), (.2067 + k * .0733, .425), (.17 + k * .0733, .39)]) for k in range(1, 9, 2)], h=.6, round=.03, lift=.7, bright=.1),
        P(BRASS, [box(.29, .46, .71, .80)], h=.6, round=.03, lift=.5),
        P(CRM, [box(.315, .485, .685, .775)], h=.1, round=.02, lift=.5, bright=-.4),
        P(RED, both([("poly", [(.315, .485), (.44, .485), (.40, .60), (.345, .70), (.34, .775), (.315, .775)])]), h=.7, round=.04, lift=.8, bright=.1),
        P(BRASS, [("line", [(.80, .52), (.90, .44)], .022), dot(.91, .43, .03)], h=.7, round=.02, lift=.5),
        P(BRASS, both([dot(.13, .66, .035)]), h=.8, round=.03, lift=.9),
    ], [("#2e0410", [box(.435, .485, .565, .775)]), ("#fff2a0", [("poly", [polar(.5, .64, .085 if k % 2 == 0 else .036, -90 + 36 * k) for k in range(10)])]), ("#ff2f6a", [("poly", [polar(.5, .64, .045 if k % 2 == 0 else .019, -90 + 36 * k) for k in range(10)])]),
        ("#fff2a0", [dot(.225 + k * .055, .85, .012) for k in range(11)]), ("#3a2406", [box(x - .008, y + .05, x + .008, y + .075) for x, y in pipes])])


# ============================ MEDUSA DE NEBULOSA (Nebulosa) ============================
def wave(x, y0, y1, amp, phase, w0, w1, k=16):
    """Tentáculo ondulado que se afina hacia la punta."""
    c = [(x + amp * math.sin(phase + 6.5 * i / k) * (i / k) ** .7, y0 + (y1 - y0) * i / k) for i in range(k + 1)]
    ws = [w0 + (w1 - w0) * i / k for i in range(k + 1)]
    return ("poly", [(p[0] - w, p[1]) for p, w in zip(c, ws)] + [(p[0] + w, p[1]) for p, w in reversed(list(zip(c, ws)))])


def dome(cx, cy, rx, ry, frill=0.0, k=7):
    top = [(cx - rx * math.cos(t / 20 * math.pi), cy - ry * math.sin(t / 20 * math.pi)) for t in range(21)]
    low = [(cx + rx - 2 * rx * i / (2 * k), cy + (frill if i % 2 else 0)) for i in range(1, 2 * k)]
    return ("poly", top + low)


def medusa_a(n=188):
    """Medusa: campana de gas con cúpula interior luminosa, faldón ondulado y tentáculos largos."""
    veins = [("line", [(.5 + .30 * math.cos(math.radians(a)), .40 + .27 * math.sin(math.radians(a))), (.5 + .16 * math.cos(math.radians(a)), .38 + .14 * math.sin(math.radians(a)))], .007) for a in range(190, 360, 20)]
    return spec(n, dict(NEB, halo=("#7c3cb0", 5, 90)), [
        P(CRYS, [wave(x, .42, y, .035, p, .014, .004) for x, y, p in ((.17, .90, 0), (.27, .99, 1.5), (.73, .97, 3.4), (.83, .88, 5))], h=.5, round=.02, bright=.1),
        P(GAS2, [wave(x, .42, y, .05, p, .032, .006) for x, y, p in ((.38, .90, .6), (.5, .97, 2.4), (.62, .88, 4.2))], h=.7, round=.04),
        P(GAS, [wave(x, .42, y, .04, p, .038, .010) for x, y, p in ((.43, .74, 3.5), (.57, .78, .4))], h=.8, round=.05, lift=.1),
        P(CRYS, [dome(.5, .43, .43, .30, .055, 9)], h=.5, round=.05),
        P(GAS, [dome(.5, .41, .42, .36, .04, 6)], h=1.1, round=.18, lift=.2),
        P(GAS2, [dome(.5, .37, .27, .24, .02, 4)], h=.9, round=.14, lift=.6),
        P(CRYS, [("poly", [(.5, .16), (.56, .26), (.5, .37), (.44, .26)])], h=.7, round=.04, lift=1.2, bright=.25),
    ], [("#ffa8dc", veins + [dot(.5 + .37 * math.cos(math.radians(a)), .40 + .30 * math.sin(math.radians(a)), .011) for a in range(195, 350, 18)]),
        ("#ffffff", [("line", [(.485, .20), (.46, .26)], .009), dot(.24, .22, .012)]),
        ("#fff0fa", [dot(x, y, .009) for x, y in ((.38, .89), (.5, .955), (.62, .87))])])


def medusa_b(n=184):
    """Flor de plasma: medusa vista desde arriba, ocho brazos en espiral alrededor de un núcleo blanco."""
    def arm(a, r1, w, turn):
        pts = [polar(.5, .5, .14 + (r1 - .14) * i / 14, a + turn * (i / 14) ** 1.4) for i in range(15)]
        L, R = [], []
        for i, (x, y) in enumerate(pts):
            j = min(i, 13)
            dx, dy = pts[j + 1][0] - pts[j][0], pts[j + 1][1] - pts[j][1]
            q = math.hypot(dx, dy)
            ww = w * (1 - i / 14) ** .8 + .004
            L.append((x - dy / q * ww, y + dx / q * ww))
            R.append((x + dy / q * ww, y - dx / q * ww))
        return ("poly", L + R[::-1])
    petals = [("poly", [polar(.5, .5, .10, a - 20), polar(.5, .5, .25, a - 15), polar(.5, .5, .30, a), polar(.5, .5, .25, a + 15), polar(.5, .5, .10, a + 20)]) for a in range(0, 360, 45)]
    return spec(n, dict(NEB, halo=("#7c3cb0", 5, 90)), [
        P(CRYS, [arm(a + 22.5, .47, .025, 70) for a in range(0, 360, 45)], h=.6, round=.03, bright=.05),
        P(GAS2, [arm(a, .49, .042, 55) for a in range(0, 360, 45)], h=.8, round=.05),
        P(GAS, petals, h=.8, round=.06, lift=.3),
        P(GAS, [dot(.5, .5, .20)], h=1, round=.12, lift=.4, bright=.05),
        P(GAS2, [gear(.5, .5, .15, 10, .025)], h=.8, round=.06, lift=.8),
    ], [("#ffa8dc", full_ring(.5, .5, .10, .014)), ("#fff0fa", [dot(.5, .5, .062)]), ("#ffffff", [dot(.5, .5, .035)]),
        ("#ffa8dc", [dot(*polar(.5, .5, .255, a), .010) for a in range(0, 360, 45)]), ("#d8d2ff", [dot(*polar(.5, .5, .175, a + 22), .008) for a in range(0, 360, 45)])])


def medusa_c(n=188):
    """Medusa de cristal: campana facetada como una geoda y collares de esquirlas en vez de tentáculos."""
    facets = [(.08, .44), (.14, .24), (.30, .09), (.5, .03), (.70, .09), (.86, .24), (.92, .44)]
    chain = []
    for x, k, s in ((.18, 5, 0), (.31, 7, 1), (.44, 6, 0), (.56, 7, 1), (.69, 6, 0), (.82, 5, 1)):
        for i in range(k):
            y = .52 + i * .068
            r = .034 * (1 - i / (k + 2))
            xx = x + .018 * math.sin(i * 1.1 + s * 2)
            chain.append(("poly", [(xx, y - r * 1.5), (xx + r, y), (xx, y + r * 1.5), (xx - r, y)]))
    return spec(n, dict(NEB, halo=("#6466d4", 4, 80)), [
        P(CRYS, chain[::2], h=.9, round=.03, bright=.1), P(GAS2, chain[1::2], h=.9, round=.03, bright=.05),
        *[P(CRYS if i % 2 else GAS, [("poly", [facets[i], facets[i + 1], (.5, .30)])], h=.3, round=.04, bright=(-.02, .16, .24, .12, -.06, -.16)[i]) for i in range(6)],
        *[P(GAS2 if i % 2 else CRYS, [("poly", [(.08 + i * .14, .44), (.22 + i * .14, .44), (.5, .30)])], h=.3, round=.04, bright=(.0, .1, .16, .16, 0, -.1)[i]) for i in range(6)],
        P(GAS, [("poly", [(.06 + i * .11, .43), (.17 + i * .11, .43), (.115 + i * .11, .535)]) for i in range(8)], h=.8, round=.03, lift=.4),
        P(GAS2, [("poly", [(.5, .15), (.60, .30), (.5, .45), (.40, .30)])], h=.8, round=.06, lift=.8, bright=.1),
    ], [("#fff0fa", [("poly", [(.5, .22), (.55, .30), (.5, .38), (.45, .30)])]), ("#ffffff", [("line", [(.17, .25), (.30, .12)], .009), ("line", [(.45, .29), (.49, .21)], .008)])])


# ============================ MEDIANOCHE (Relojeros) ============================
def clock_face(cx, cy, r):
    marks = [("line", [polar(cx, cy, r * (.76 if a % 90 else .66), a), polar(cx, cy, r * .90, a)], .010 if a % 90 else .018) for a in range(0, 360, 30)]
    return marks


def hands(cx, cy, r, h_deg, m_deg):
    return [taper(cx, cy, *polar(cx, cy, r * .52, h_deg), .016, .008), ("poly", [polar(cx, cy, r * .52, h_deg - 7), polar(cx, cy, r * .66, h_deg), polar(cx, cy, r * .52, h_deg + 7), polar(cx, cy, r * .44, h_deg)]),
            taper(cx, cy, *polar(cx, cy, r * .80, m_deg), .012, .005), taper(cx, cy, *polar(cx, cy, -r * .2, m_deg), .012, .010)]


def midnight_a(n=188):
    """Campanario: torre de latón con la esfera al frente, dos campanas a los lados y péndulo."""
    bell = [("poly", [(.115, .40), (.08, .44), (.07, .54), (.025, .61), (.205, .61), (.16, .54), (.15, .44)])]
    return spec(n, dict(outline_color="#140c04", bevel=True, dither=.45), [
        P(LAT, [("line", [(.5, .60), (.5, .88)], .022)], h=.6, round=.02),
        P(LAT, [dot(.5, .895, .075)], h=1, round=.06),
        P(LAT, both([("line", [(.30, .30), (.115, .36)], .035), box(.105, .34, .125, .42)]), h=.7, round=.03),
        P(LAT, both(bell), h=1, round=.07, bright=.05),
        P(IVO, [half([(.5, .22), (.27, .24), (.25, .30), (.27, .66), (.32, .74), (.42, .70), (.5, .72)])], h=.7, round=.06),
        P(LAT, [half([(.5, .0), (.482, .06), (.40, .15), (.28, .22), (.26, .27), (.5, .27)])], h=1, round=.07, lift=.2),
        P(LAT, both([box(.265, .27, .30, .68)]), h=.7, round=.03, lift=.3),
        P(LAT, [dot(.5, .46, .215)], h=1, round=.04, lift=.4),
        P(IVO, [dot(.5, .46, .180)], h=.25, round=.03, lift=.6, bright=.05),
    ], [("#3a2f22", clock_face(.5, .46, .19)), ("#07060c", hands(.5, .46, .19, -97, -90)), ("#e0b04a", [dot(.5, .46, .022)]),
        ("#fff0b0", [dot(.5, .885, .026), ("poly", [(.5, .11), (.52, .15), (.5, .19), (.48, .15)])]), ("#5a360c", both([dot(.115, .625, .022)])),
        ("#fffaea", both([("line", [(.095, .45), (.088, .53)], .008)]))])


def midnight_b(n=184):
    """Maquinaria abierta: esfera calada con engranajes a la vista, doce agujas largas y corona de cuerda."""
    return spec(n, dict(outline_color="#140c04", bevel=True, dither=.45), [
        P(LAT, [taper(*polar(.5, .52, .34, a), *polar(.5, .52, .475 if a % 90 else .49, a), .022 if a % 90 == 0 else .014, .003) for a in range(0, 360, 30)], h=.8, round=.02),
        P(LAT, full_ring(.5, .52, .36, .055), h=1, round=.03, lift=.2),
        P(IVO, [dot(.5, .52, .308)], h=.1, round=.02, bright=-.42),
        P(LAT, [gear(.41, .43, .135, 14, .022)], h=.6, round=.04, lift=.2),
        P(IVO, [gear(.61, .58, .12, 12, .022)], h=.6, round=.04, lift=.3, bright=-.05),
        P(LAT, [gear(.43, .66, .10, 10, .022)], h=.6, round=.04, lift=.4, bright=-.05),
        P(IVO, [gear(.60, .39, .075, 9, .018)], h=.6, round=.03, lift=.4),
        P(IVO, full_ring(.5, .52, .312, .045), h=.4, round=.02, lift=.7, bright=.05),
        P(IVO, hands(.5, .52, .31, -92, -88), h=.7, round=.02, lift=1.0, bright=.2),
        P(LAT, [dot(.5, .52, .042)], h=.9, round=.03, lift=1.4),
    ], [("#3a2f22", [("line", [polar(.5, .52, .275, a), polar(.5, .52, .305, a)], .012 if a % 90 else .02) for a in range(0, 360, 30)]),
        ("#1c1208", [dot(.41, .43, .03), dot(.61, .58, .026), dot(.43, .66, .02), dot(.60, .39, .016)] + [dot(*polar(.41, .43, .075, a), .018) for a in range(0, 360, 60)] + [dot(*polar(.61, .58, .066, a), .015) for a in range(30, 390, 72)]),
        ("#fff0b0", [dot(.5, .52, .018)] + [dot(*polar(.5, .52, .335, a + 15), .008) for a in range(0, 360, 30)])])


def midnight_c(n=188):
    """Reloj de bolsillo: tapa abierta con la luna grabada, cadena gruesa y la esfera debajo."""
    links = [(.765, .375), (.80, .295), (.855, .23), (.915, .29), (.93, .385), (.925, .48), (.905, .575), (.88, .665)]
    return spec(n, dict(outline_color="#140c04", bevel=True, dither=.45), [
        P(LAT, [p for i, (x, y) in enumerate(links) for p in full_ring(x, y, .056, .019, .034, (-65, -55, -20, 50, 80, 95, 105, 108)[i])], h=.7, round=.02),
        P(LAT, [dot(.42, .255, .235)], h=.9, round=.05),
        P(OBS[:1] + ["#141830", "#202a4c", "#30406c", "#4a5e90", "#7c90bc"], [dot(.42, .255, .195)], h=.3, round=.03, lift=.1),
        P(IVO, [dot(.42, .255, .105)], h=.8, round=.07, lift=.3, bright=.05),
        P(LAT, [box(.34, .455, .50, .495)], h=.8, round=.03, lift=.3),
        P(LAT, [box(.655, .455, .725, .54), dot(.73, .45, .045)], h=.9, round=.03, lift=.1),
        P(LAT, [dot(.48, .705, .275)], h=1, round=.04, lift=.4),
        P(IVO, [dot(.48, .705, .235)], h=.25, round=.03, lift=.6, bright=.05),
        P(LAT, [gear(.48, .795, .055, 9, .012)], h=.5, round=.03, lift=.7),
    ], [("#202a4c", [dot(.465, .225, .085)]), ("#fff0b0", [dot(x, y, .007) for x, y in ((.29, .20), (.33, .33), (.53, .33), (.48, .12), (.30, .27), (.55, .22), (.42, .40))]),
        ("#3a2f22", clock_face(.48, .705, .245)), ("#07060c", hands(.48, .705, .245, -95, -90)), ("#e0b04a", [dot(.48, .705, .026)]), ("#fff0b0", [dot(.48, .705, .011)])])


# ============================ SIERPE ORBITAL (Máquinas) ============================
CURVE = [(.80, .10), (.62, .085), (.44, .10), (.27, .155), (.17, .29), (.24, .43), (.40, .49), (.57, .53), (.70, .63), (.66, .79)]


def chain(n, head, seg, scale=1.0, tail=.62, links=None):
    """Coloca la cabeza y nueve segmentos sobre la curva; el tamaño baja hacia la cola."""
    pieces = []
    for i in range(len(CURVE) - 1):
        (x0, y0), (x1, y1) = CURVE[i], CURVE[i + 1]
        deg = -math.degrees(math.atan2(y1 - y0, x1 - x0)) + 90
        size = int(seg[1] * scale * (tail + (1 - tail) * i / 8))
        pieces.append((engine.render(seg[0](size, i)), x0, y0, deg))
    (x0, y0), (x1, y1) = CURVE[-2], CURVE[-1]
    pieces.append((engine.render(head[0](head[1])), x1, y1 + .02, -math.degrees(math.atan2(y1 - y0, x1 - x0)) + 90))
    return compose(n, pieces)


def orbital_a(n=208):
    """Tren de satélites: cada segmento es un satélite con paneles; la cabeza lleva un cañón entre dos garras."""
    def seg(m, i):
        return spec(m, MAQ, [
            P(["#0a1408", "#122410", "#1c3a16", "#2c5420", "#40742c", "#60a03c"], both([box(.0, .34, .27, .66)]), h=.3, round=.03),
            P(GUN2, both([box(.0, .30, .27, .345), box(.0, .655, .27, .70)]) + [box(.44, .0, .56, 1)], h=.6, round=.03, bright=.1),
            P(STEEL, [ngon(.5, .5, .30, 8, 22.5)], h=1, round=.12, bright=-.05),
            P(GUN2, [dot(.5, .5, .16)], h=.7, round=.06, lift=.3),
        ], [(LIME, [dot(.5, .5, .085)]), (LIME2, [dot(.47, .46, .035)]), ("#020403", both([box(.12, .35, .145, .65)]))])

    def head(m):
        return spec(m, MAQ, [
            P(STEEL, both([("poly", [(.34, .40), (.12, .46), (.06, .68), (.16, .96), (.21, .93), (.18, .70), (.30, .60)])]), h=.8, round=.05),
            P(GUN2, [box(.42, .60, .58, .98)], h=.8, round=.05, bright=.1),
            P(STEEL, [half([(.5, .06), (.32, .10), (.22, .28), (.24, .54), (.36, .72), (.5, .74)])], h=1, round=.12),
            P(GUN2, [half([(.5, .16), (.39, .19), (.36, .36), (.40, .48), (.5, .50)])], h=.6, round=.05, lift=.3),
            P(BRONZE, [box(.39, .88, .61, .95)], h=.7, round=.03, lift=.2),
        ], [(LIME, [box(.44, .24, .56, .29), box(.44, .33, .56, .38), box(.46, .94, .54, .985)] + both([dot(.28, .34, .022)])), (LIME2, [box(.46, .25, .54, .27)])])
    return chain(n, (head, 78), (seg, 50))


def orbital_b(n=208):
    """Locomotora: vagones blindados de línea de montaje con cañones a los lados y una quilla dentada delante."""
    def seg(m, i):
        return spec(m, MAQ, [
            P(GUN2, both([box(.02, .42, .30, .58)]), h=.7, round=.04, bright=.15),
            P(GUN, [box(.40, .0, .60, 1)], h=.5, round=.03, bright=.1),
            P(GUN, [("poly", [(.26, .10), (.74, .10), (.82, .20), (.82, .80), (.74, .90), (.26, .90), (.18, .80), (.18, .20)])], h=1, round=.09, bright=.12),
            P(STEEL, [box(.30, .22, .70, .40), box(.30, .60, .70, .78)], h=.5, round=.04, lift=.2),
        ], [(LIME, [box(.34, .47, .66, .53)] + both([box(.02, .46, .06, .54)])), ("#020403", [box(.36 + k * .08, .25, .39 + k * .08, .37) for k in range(4)])])

    def head(m):
        return spec(m, MAQ, [
            P(GUN, [half([(.5, .04), (.26, .06), (.18, .16), (.18, .62), (.5, .66)])], h=1, round=.10, bright=.12),
            P(STEEL, [half([(.5, .58), (.10, .58), (.05, .70), (.20, .84), (.5, .99)])], h=.9, round=.07, lift=.2),
            P(GUN2, both([box(.22, .10, .30, .54)]), h=.6, round=.03, lift=.2, bright=.15),
            P(BRONZE, full_ring(.5, .34, .15, .045), h=.7, round=.03, lift=.3),
        ], [("#0a1408", [dot(.5, .34, .105)]), (LIME, [dot(.5, .34, .075)]), (LIME2, [dot(.48, .32, .03)]),
            ("#1e2630", both([("line", [(.42 - k * .10, .62), (.44 - k * .08, .86 - k * .05)], .012) for k in range(4)])), (LIME, [box(.38, .54, .62, .56)])])
    return chain(n, (head, 80), (seg, 48), tail=.72)


def orbital_gear(m, i):
    """Un engranaje de la Sierpe: impar de bronce, par de acero."""
    return spec(m, MAQ, [
        P(BRONZE if i % 2 else STEEL, [gear(.5, .5, .48, 12, .07)], h=.8, round=.08),
        P(GUN, [dot(.5, .5, .33)], h=.3, round=.04, lift=.1, bright=.05),
        P(STEEL if i % 2 else BRONZE, full_ring(.5, .5, .25, .07), h=.7, round=.04, lift=.3),
    ], [(LIME, [dot(.5, .5, .12)]), (LIME2, [dot(.46, .45, .045)]), ("#b4c2cc", [dot(*polar(.5, .5, .34, a), .022) for a in range(0, 360, 60)])])


def orbital_head(m):
    """La broca de tres garras que va delante."""
    claws = both([("poly", [(.30, .52), (.10, .62), (.10, .82), (.27, .99), (.24, .80), (.40, .68)])])
    return spec(m, MAQ, [
        P(STEEL, claws + [("poly", [(.42, .60), (.58, .60), (.54, .86), (.5, .97), (.46, .86)])], h=.9, round=.05),
        P(BRONZE, [gear(.5, .38, .37, 16, .045)], h=.9, round=.07, lift=.1),
        P(GUN, [dot(.5, .38, .27)], h=.4, round=.04, lift=.2, bright=.05),
        P(STEEL, [ngon(.5, .38, .20, 6, 0)], h=.9, round=.08, lift=.4),
    ], [(LIME, full_ring(.5, .38, .245, .025) + [dot(.5, .38, .075)]), (LIME2, [dot(.48, .36, .03)])])


def orbital_c(n=208):
    """Columna de engranajes: anillos dentados encajados que giran; la cabeza es una broca de tres garras."""
    return chain(n, (orbital_head, 80), (orbital_gear, 46), tail=.7)


# ============================ EL REY APAGADO (Corte del Eclipse) ============================
SILK = ["#08060a", "#141018", "#221c28", "#342c3c", "#4c4256", "#6e6278"]


def king_a(n=188):
    """Sol tapado: disco de obsidiana con corona de puntas de oro y un filo de luz blanca."""
    pts = [taper(*polar(.5, .5, .29, a), *polar(.5, .5, .49 if i % 3 == 0 else (.43 if i % 3 == 1 else .39), a), .030 if i % 3 == 0 else .020, .002) for i, a in enumerate(range(-90, 270, 15))]
    return spec(n, dict(outline_color="#000000", bevel=True, dither=.4), [
        P(OGO, pts, h=.9, round=.03),
        P(OGO, full_ring(.5, .5, .325, .04), h=.9, round=.02, lift=.2, bright=.1),
        P(OBS, [dot(.5, .5, .275)], h=1.2, round=.16, lift=.1, bright=-.05),
        P(OBS, [arc(.5, .5, .20, .022, a, a + 70) for a in (10, 130, 250)], h=.5, round=.015, lift=.4, bright=.2),
        P(OGO, [ngon(.5, .5, .065, 4, 45)], h=.7, round=.03, lift=.9),
    ], [("#ffffff", full_ring(.5, .5, .287, .013) + [("poly", [(.5, .462), (.53, .5), (.5, .538), (.47, .5)])]),
        ("#fff6d8", [dot(*polar(.5, .5, .306, a), .007) for a in range(0, 360, 15)])])


def king_b(n=184):
    """Corona vacía: una corona enorme de cinco puntas que gira sobre un manto negro; no hay nadie debajo."""
    mantle = [half([(.5, .50), (.27, .52), (.14, .66), (.07, .92), (.16, .86), (.21, .97), (.30, .87), (.38, .985), (.45, .88), (.5, .95)])]
    crown = [half([(.5, .06), (.45, .24), (.385, .30), (.32, .10), (.265, .31), (.20, .33), (.115, .18), (.16, .52), (.22, .575), (.5, .60)])]
    return spec(n, dict(outline_color="#000000", bevel=True, dither=.4), [
        P(SILK, mantle, h=1, round=.10),
        P(OGO, both([("poly", [(.30, .60), (.24, .78), (.21, .97), (.235, .92), (.27, .80), (.335, .62)])]), h=.6, round=.03, lift=.1),
        P(SILK, both([("line", [(.42, .60), (.40, .92)], .014)]), h=.6, round=.02, lift=.1, bright=.15),
        P(OGO, crown, h=.9, round=.08, lift=.3),
        P(OBS, [half([(.5, .335), (.33, .36), (.245, .42), (.23, .50), (.5, .53)])], h=.3, round=.04, lift=.5, bright=.02),
        P(OGO, [half([(.5, .44), (.20, .43), (.17, .50), (.20, .60), (.5, .63)])], h=.8, round=.05, lift=1.0),
        P(OGO, full_ring(.5, .53, .118, .035), h=.7, round=.02, lift=1.4, bright=.1),
        P(OBS, [dot(.5, .53, .088)], h=.9, round=.05, lift=1.3, bright=-.05),
    ], [("#ffffff", full_ring(.5, .53, .092, .012)),
        ("#fffbe8", [dot(.5, .05, .018)] + both([dot(.32, .092, .016), dot(.115, .172, .016)])),
        ("#120d08", both([box(.20 + k * .062, .51, .235 + k * .062, .555) for k in range(3)])),
        ("#332718", [("line", [(.5, .16), (.5, .30)], .006)] + both([("line", [(.32, .20), (.33, .33)], .006)]))])


def king_c(n=188):
    """Palacio volador: nave de obsidiana en punta, con un eclipse encajado en el arco central y dos alas de aguja."""
    return spec(n, dict(outline_color="#000000", bevel=True, dither=.4), [
        P(OBS, both([("poly", [(.40, .30), (.20, .16), (.02, .10), (.10, .26), (.05, .30), (.16, .42), (.12, .48), (.26, .56), (.42, .60)])]), h=.9, round=.05, bright=.08),
        P(OGO, both([taper(.38, .33, .03, .105, .012, .003), taper(.38, .42, .06, .305, .010, .003), taper(.38, .50, .13, .48, .010, .003)]), h=.6, round=.02, lift=.2),
        P(OBS, [half([(.5, .0), (.46, .10), (.40, .16), (.35, .34), (.36, .62), (.42, .80), (.47, .90), (.5, 1.0)])], h=1, round=.08, lift=.2),
        P(OGO, both([("poly", [(.40, .16), (.375, .02), (.43, .13)]), ("poly", [(.35, .34), (.30, .11), (.375, .25)])]), h=.7, round=.02, lift=.3),
        P(OGO, full_ring(.5, .42, .165, .035), h=.9, round=.02, lift=.5),
        P(OBS, [dot(.5, .42, .122)], h=1, round=.08, lift=.4, bright=-.12),
        P(OGO, [half([(.5, .62), (.455, .64), (.46, .80), (.5, .90)])], h=.6, round=.03, lift=.5),
        P(OGO, rays(.5, .42, .165, .235, (205, 230, 270, 310, 335), .014), h=.6, round=.02, lift=.7),
    ], [("#ffffff", full_ring(.5, .42, .134, .013) + [("poly", [(.5, .68), (.517, .74), (.5, .80), (.483, .74)])]),
        ("#fff6d8", both([dot(.03, .108, .010), dot(.058, .304, .010), dot(.128, .482, .010)]) + [box(.485, .10, .515, .11), box(.48, .14, .52, .15)])])


# ============================ FUENTE DESCONOCIDA (La Señal) ============================
def glitch(arr, seed, cuts):
    """Corta el dibujo en franjas y las desplaza; deja un rastro magenta en el lado que se movió."""
    rnd = np.random.default_rng(seed)
    n = arr.shape[0]
    out = np.zeros((n, n + 48, 4), np.uint8)
    out[:, 24:-24] = arr
    src = out.copy()
    for y, h, dx in cuts:
        y0, y1 = int(y * n), int((y + h) * n)
        row = np.roll(src[y0:y1], dx, 1)
        ghost = np.roll(src[y0:y1], dx + (7 if dx < 0 else -7), 1)
        band = np.zeros_like(row)
        g = ghost[..., 3] > 0
        band[g] = (255, 44, 240, 255)
        keep = rnd.random((y1 - y0, 1)) < .55
        band[~np.repeat(keep, n + 48, 1)] = 0
        m = row[..., 3] > 0
        band[m] = row[m]
        out[y0:y1] = band
    return out


def source_a(n=176):
    """Antena rota: plato enorme de tres pétalos desencajados, con el emisor magenta en el centro."""
    c = (.5, .47)
    petals = [[sector(c[0] + dx, c[1] + dy, .10, .40, a, a + 104, 16)] for a, dx, dy in ((-82, .025, -.01), (38, .0, .03), (158, -.03, -.015))]
    inner = [[sector(c[0] + dx, c[1] + dy, .14, .30, a + 8, a + 96, 14)] for a, dx, dy in ((-82, .025, -.01), (38, .0, .03), (158, -.03, -.015))]
    arr = engine.render(spec(n, dict(outline_color="#08040e", bevel=True, dither=.4), [
        P(GRY, [("line", [(.5, .5), (.30, .97)], .035), ("line", [(.5, .5), (.70, .97)], .035), ("line", [(.36, .84), (.64, .84)], .022), box(.24, .945, .36, .985), box(.64, .945, .76, .985)], h=.6, round=.03, bright=-.15),
        *[P(GRY, p, h=1, round=.10, bright=b) for p, b in zip(petals, (.02, -.06, .08))],
        *[P(MAG, p, h=.4, round=.05, lift=.1, bright=-.16) for p in inner],
        P(GRY, [("line", [polar(*c, .36, a), c], .016) for a in (-30, 90, 210)], h=.5, round=.02, lift=.6),
        P(GRY, [dot(*c, .085)], h=1, round=.06, lift=.8),
    ], [("#ff2cf0", full_ring(*c, .066, .016) + [arc(c[0], c[1], r, .010, a, a + 50) for r in (.19, .25) for a in (-60, 60, 180)]), ("#ffffff", [dot(*c, .026)]),
        ("#17191d", [("line", [polar(*c, r, a), polar(*c, .39, a)], .005) for a in range(-75, 285, 20) for r in (.32,)])]))
    return glitch(arr, 3, [(.16, .06, 12), (.34, .03, -9), (.56, .07, -14), (.74, .03, 10)])


def source_b(n=176):
    """Muro de pantallas: monitores apilados sin orden, cada uno con otra carta de ajuste; cables sueltos."""
    scr = [(.05, .20, .33, .43), (.36, .08, .64, .30), (.67, .16, .95, .38), (.12, .47, .36, .67), (.39, .34, .70, .60), (.73, .42, .97, .62), (.20, .70, .46, .90), (.50, .64, .78, .84)]
    frames = [box(*s) for s in scr]
    glass = [box(a + .022, b + .022, c - .022, d - .022) for a, b, c, d in scr]
    bars, white = [], []
    for i, (a, b, c, d) in enumerate(scr):
        a, b, c, d = a + .032, b + .032, c - .032, d - .032
        if i == 4:
            m = ((a + c) / 2, (b + d) / 2)
            bars += full_ring(*m, .075, .018)
            white += [dot(*m, .03), box(a, m[1] - .004, a + .04, m[1] + .004), box(c - .04, m[1] - .004, c, m[1] + .004)]
        elif i % 3 == 0:
            bars += [box(a + (c - a) * k / 6, b, a + (c - a) * (k + .55) / 6, d) for k in range(6)]
        elif i % 3 == 1:
            bars += [box(a, b + (d - b) * k / 5, c - .05 * ((k * 7) % 3), b + (d - b) * (k + .45) / 5) for k in range(5)]
        else:
            bars += [("line", [(a + (c - a) * k / 8, (b + d) / 2 + (.045 if k % 2 else -.045) * (1 - abs(k - 4) / 6)) for k in range(9)], .010)]
    arr = engine.render(spec(n, dict(outline_color="#08040e", bevel=True, dither=.4), [
        P(GRY, [("line", [(.42, .10), (.34, .0)], .010), ("line", [(.52, .10), (.62, .0)], .010), wave(.28, .86, .99, .05, 1, .012, .008), wave(.62, .80, .99, .05, 3, .012, .008), wave(.86, .58, .80, .05, 2, .012, .006)], h=.4, round=.02, bright=-.2),
        P(GRY, [box(.18, .22, .86, .78)], h=.3, round=.04, bright=-.35),
        *[P(GRY, [f], h=.9, round=.035, lift=.1 + .1 * (i % 3), bright=(0, .08, -.08)[i % 3]) for i, f in enumerate(frames)],
        P(["#0c0210", "#1c0620", "#300a34", "#480e4c", "#661468", "#8a2088"], glass, h=.3, round=.03, lift=.4, bright=-.1),
    ], [("#ff2cf0", bars), ("#ffffff", white)]))
    return glitch(arr, 5, [(.24, .04, 9), (.50, .05, -11), (.79, .04, 13)])


def source_c(n=180):
    """Monolito en el aire: una torre de transmisión cortada en seis bloques que no encajan, unidos por un haz."""
    blocks = [(.42, .02, .58, .13), (.36, .16, .60, .29), (.33, .32, .71, .47), (.28, .50, .66, .66), (.36, .69, .74, .81), (.40, .84, .60, .92)]
    arr = engine.render(spec(n, dict(outline_color="#08040e", bevel=True, dither=.4), [
        P(MAG, [box(.482, .0, .518, 1)], h=.6, round=.02, bright=.25),
        P(GRY, [("line", [(.40, .23), (.12, .15)], .016), ("line", [(.66, .40), (.93, .30)], .016), ("line", [(.32, .58), (.06, .66)], .016), ("line", [(.70, .75), (.92, .82)], .016)], h=.5, round=.02, bright=-.1),
        P(GRY, [dot(.12, .15, .040), dot(.93, .30, .045), dot(.06, .66, .045), dot(.92, .82, .040)], h=.9, round=.03),
        *[P(GRY, [box(*b)], h=.9, round=.04, lift=.2, bright=(.05, -.06, .06, -.02, .04, -.08)[i]) for i, b in enumerate(blocks)],
        P(MAG, [box(a + .03, b + .035, c - .03, d - .035) for a, b, c, d in blocks[1:5]], h=.3, round=.02, lift=.3, bright=-.15),
    ], [("#ff2cf0", [box(.39, .20, .44, .25), box(.47, .20, .57, .25), box(.36, .365, .50, .385), box(.36, .405, .67, .425), box(.31, .55, .36, .61), box(.38, .55, .43, .61), box(.45, .55, .62, .61), box(.40, .735, .70, .755)]
         + [dot(.12, .15, .018), dot(.93, .30, .020), dot(.06, .66, .020), dot(.92, .82, .018)]),
        ("#ffffff", [box(.54, .365, .67, .385), box(.48, .57, .58, .59), box(.49, .0, .51, .02), box(.49, .92, .51, 1)])]))
    return glitch(arr, 8, [(.10, .03, -8), (.36, .035, 15), (.62, .03, -13), (.88, .025, 9)])

# ---- Segunda vuelta (elecciones de Juan, 2026-12-29) ----
ROPE = ["#2e1c0c", "#54381a", "#80592c", "#ac8044", "#d0a868", "#f0d49c"]
HAT = ["#060403", "#1c1420", "#2e2232", "#443448", "#625064", "#8c7a8e"]


def nut(x, y, r=.022, a=0):
    return ngon(x, y, r, 6, a)


def midnight_d(n=188):
    """Maquinaria rota: a la esfera le falta un trozo y la sujetan cuerdas, chapas con tuercas y engranajes de repuesto."""
    c = (.5, .52)
    spikes = [(a, .475 if a % 90 else .49) for a in range(0, 360, 30) if a not in (300, 330)]
    ropes = [("line", [(.13, .42), (.34, .33), (.62, .235), (.80, .20)], .024), ("line", [(.17, .70), (.36, .76), (.60, .80), (.83, .72)], .024),
             ("line", [(.70, .24), (.80, .40), (.86, .56)], .020)]
    twist = [("line", [(x - .010, y + .012), (x + .010, y - .012)], .006) for pts in ([(.13, .42), (.34, .33), (.62, .235), (.80, .20)], [(.17, .70), (.36, .76), (.60, .80), (.83, .72)], [(.70, .24), (.80, .40), (.86, .56)])
             for (x0, y0), (x1, y1) in zip(pts, pts[1:]) for k in range(6) for x, y in [(x0 + (x1 - x0) * k / 6, y0 + (y1 - y0) * k / 6)]]
    plates = [("poly", [(.70, .28), (.80, .25), (.83, .33), (.73, .37)]), ("poly", [(.16, .60), (.25, .57), (.28, .66), (.19, .69)]), ("poly", [(.42, .83), (.56, .83), (.56, .90), (.42, .90)])]
    coil = [(.70 + .012 * k + (.024 if k % 2 else -.024), .20 - .020 * k) for k in range(8)]
    bolts = [(.728, .312), (.80, .300), (.193, .622), (.245, .640), (.45, .865), (.53, .865)]
    return spec(n, dict(outline_color="#140c04", bevel=True, dither=.45), [
        P(LAT, [taper(*polar(*c, .34, a), *polar(*c, r, a), .022 if a % 90 == 0 else .014, .003) for a, r in spikes], h=.8, round=.02),
        P(LAT, [("line", coil, .010)], h=.6, round=.01, bright=.1),
        P(LAT, [arc(*c, .36, .055, -28, 88), arc(*c, .36, .055, 92, 203), arc(*c, .352, .055, 208, 292)], h=1, round=.03, lift=.2),
        P(IVO, [sector(*c, 0, .308, -25, 294, 40)], h=.1, round=.02, bright=-.42),
        P(LAT, [gear(.41, .43, .135, 14, .022)], h=.6, round=.04, lift=.2),
        P(IVO, [gear(.61, .60, .12, 12, .022)], h=.6, round=.04, lift=.3, bright=-.05),
        P(LAT, [gear(.43, .66, .10, 10, .022)], h=.6, round=.04, lift=.4, bright=-.05),
        P(STEEL, [gear(.655, .335, .085, 9, .020)], h=.7, round=.03, lift=.4),
        P(IVO, [arc(*c, .312, .045, -24, 60), arc(*c, .312, .045, 64, 150), arc(*c, .312, .045, 154, 292)], h=.4, round=.02, lift=.7, bright=.05),
        P(IVO, [taper(.5, .52, .455, .375, .016, .009), taper(.455, .375, .485, .285, .009, .003), taper(.5, .52, .405, .57, .014, .008), taper(.405, .57, .36, .545, .012, .003)], h=.7, round=.02, lift=1.0, bright=.2),
        P(ROPE, ropes, h=.8, round=.02, lift=1.2),
        P(ROPE, [dot(.62, .235, .026), dot(.36, .76, .026), dot(.80, .40, .024)], h=.9, round=.02, lift=1.4),
        P(HULK, plates, h=.7, round=.03, lift=1.3, bright=.12),
        P(LAT, [nut(x, y, .021, 12) for x, y in bolts], h=.8, round=.02, lift=1.7),
        P(LAT, [gear(.86, .60, .075, 9, .018), gear(.16, .33, .062, 8, .016)], h=.8, round=.03, lift=1.3),
        P(LAT, [dot(.5, .52, .042)], h=.9, round=.03, lift=1.6),
    ], [("#3a2f22", [("line", [polar(*c, .275, a), polar(*c, .305, a)], .012 if a % 90 else .02) for a in range(0, 360, 30) if a not in (300, 330)]),
        ("#1c1208", [dot(.41, .43, .03), dot(.61, .60, .026), dot(.43, .66, .02), dot(.655, .335, .02), dot(.86, .60, .018), dot(.16, .33, .016)] + [dot(*polar(.41, .43, .075, a), .018) for a in range(0, 360, 60)] + [dot(x, y, .007) for x, y in bolts]),
        ("#54381a", twist), ("#1c1208", [("line", [polar(*c, .30, 150), (.31, .60), (.35, .63), (.33, .69)], .007), ("line", [polar(*c, .30, 62), (.60, .72), (.57, .69)], .007), ("line", [polar(*c, .358, 40), polar(*c, .315, 44), polar(*c, .27, 38)], .007)]),
        ("#fff0b0", [dot(.5, .52, .018)])])


def ringmaster_d(n=188):
    """Director de pista: chistera enorme sobre una casaca de gala vacía, guantes blancos, bastón y megáfono."""
    coat = half([(.5, .475), (.40, .48), (.30, .52), (.27, .60), (.33, .74), (.37, .80), (.5, .82)])
    tails = both([("poly", [(.36, .74), (.25, .82), (.20, .97), (.30, .93), (.37, .985), (.43, .88), (.47, .80)])])
    sleeve = [("line", [(.31, .545), (.17, .62), (.14, .52)], .075), ("line", [(.69, .545), (.82, .63), (.86, .72)], .075)]
    return spec(n, dict(outline_color="#12040a", bevel=True, dither=.5), [
        P(CRM, [("line", [(.135, .14), (.115, .86)], .020)], h=.6, round=.02),
        P(BRASS, [dot(.137, .125, .042), box(.098, .84, .132, .88)], h=.8, round=.03, lift=.2),
        P(RED, tails, h=.8, round=.06, bright=-.08),
        P(RED, sleeve, h=.9, round=.05),
        P(RED, [coat], h=1, round=.09, lift=.1),
        P(CRM, [half([(.5, .49), (.445, .50), (.44, .66), (.5, .79)])], h=.6, round=.04, lift=.3),
        P(OBS[:1] + ["#1c1420", "#2e2232", "#443448", "#625064", "#8c7a8e"], both([("poly", [(.45, .485), (.39, .50), (.375, .60), (.445, .73), (.455, .62)])]), h=.7, round=.03, lift=.4),
        P(BRASS, both([dot(.315, .535, .055)]), h=.9, round=.04, lift=.5),
        P(BRASS, both([taper(.275 + k * .022, .575, .262 + k * .022, .635, .009, .005) for k in range(5)]), h=.6, round=.01, lift=.5),
        P(BRASS, both([("line", [(.335, .62 + k * .055), (.385, .625 + k * .055)], .014) for k in range(3)]), h=.6, round=.01, lift=.5),
        P(BRASS, [box(.145 - .045, .485, .145 + .04, .515), ("line", [(.832, .705), (.892, .675)], .03)], h=.7, round=.02, lift=.4),
        P(CRM, [dot(.13, .452, .045), box(.095, .425, .165, .445), dot(.875, .745, .042)], h=1, round=.04, lift=.6, bright=.1),
        P(BRASS, [("poly", [(.80, .735), (.80, .775), (.90, .87), (.985, .80), (.89, .72)])], h=.8, round=.04, lift=.5),
        P(RED, both([("poly", [(.5, .495), (.435, .455), (.43, .535)])]) + [dot(.5, .495, .016)], h=.8, round=.03, lift=.9, bright=.1),
        P(HAT, [("ell", (.12, .325, .88, .475))], h=.7, round=.05, lift=1.1),
        P(HAT, [half([(.5, .005), (.30, .012), (.245, .035), (.29, .20), (.305, .375), (.5, .42)])], h=1, round=.13, lift=1.3),
        P(RED, [half([(.5, .285), (.295, .262), (.305, .365), (.5, .41)])], h=.8, round=.05, lift=1.6),
        P(BRASS, [("line", [(.297, .262), (.40, .278), (.5, .285), (.60, .278), (.703, .262)], .013), ("line", [(.305, .368), (.40, .395), (.5, .41), (.60, .395), (.695, .368)], .013)], h=.6, round=.01, lift=1.9),
        P(BRASS, [("poly", [polar(.5, .335, .062 if k % 2 == 0 else .030, -90 + 36 * k) for k in range(10)])], h=.8, round=.03, lift=2.0),
        P(RED, [taper(.665, .33, .78, .10, .022, .012), taper(.655, .33, .72, .06, .016, .004)], h=.7, round=.03, lift=1.8, bright=.12),
    ], [("#ff2f6a", [dot(.5, .337, .020), dot(.137, .125, .015)]), ("#fff0f4", [dot(.495, .331, .008)]),
        ("#12040a", [("ell", (.885, .775, .965, .860))]), ("#625064", [("line", [(.285, .06), (.32, .24)], .008)]),
        ("#fff2a0", [dot(.5 + .355 * math.cos(math.radians(a)), .405 + .062 * math.sin(math.radians(a)), .010) for a in range(8, 180, 18)]),
        ("#c8961e", [dot(.5, y, .010) for y in (.57, .62, .67)])])


SHOW = dict(outline_color="#12040a", bevel=True, dither=.5)
JET = ["#2a0a08", "#7a1c10", "#d8501c", "#ff9a34", "#ffd870", "#fff6d0"]


def star5(cx, cy, r, r2=None):
    return ("poly", [polar(cx, cy, r if k % 2 == 0 else (r2 or r * .48), 90 + 36 * k) for k in range(10)])


def ringmaster_e(n=192):
    """La chistera es el casco: copa larga con toberas atrás, ala de sombrero como alas y cañones de feria al frente."""
    return spec(n, SHOW, [
        P(JET, both([taper(.43, .10, .43, .005, .030, .006)]) + [taper(.5, .09, .5, .0, .034, .008)], h=.5, round=.03),
        P(BRASS, [box(.395, .07, .465, .13), box(.46, .06, .54, .13), box(.535, .07, .605, .13)], h=.8, round=.03),
        # Colas de la casaca: timones traseros.
        P(RED, both([("poly", [(.31, .40), (.20, .24), (.12, .09), (.10, .30), (.03, .22), (.09, .52), (.30, .58)])]), h=.8, round=.06),
        P(BRASS, both([("line", [(.30, .45), (.115, .13)], .012)]), h=.6, round=.01, lift=.5),
        # Cañones bajo el ala.
        P(GUN2, both([box(.205, .60, .265, .90), box(.085, .56, .130, .78)]), h=.9, round=.04),
        P(BRASS, both([box(.192, .87, .278, .925), box(.192, .76, .278, .785), box(.075, .755, .140, .800)]), h=.9, round=.03, lift=.2),
        # Ala ancha del sombrero.
        P(HAT, [half([(.5, .50), (.32, .49), (.13, .45), (.015, .37), (.02, .50), (.09, .63), (.22, .735), (.38, .79), (.5, .80)])], h=.9, round=.08, lift=.4),
        P(BRASS, both([("line", [(.02, .40), (.03, .50), (.095, .62), (.22, .722), (.38, .777), (.5, .787)], .014)]), h=.6, round=.01, lift=.8),
        P(RED, both([("poly", [(.31, .505), (.05, .435), (.075, .515), (.145, .60), (.24, .655), (.32, .68)])]), h=.6, round=.05, lift=.6),
        P(CRM, both([("poly", [(x, .505 - (.31 - x) * .27), (x - .035, .505 - (.345 - x) * .27), (x - .035, .665 - (.345 - x) * .62), (x, .665 - (.31 - x) * .62)]) for x in (.285, .215, .145)]), h=.6, round=.04, lift=.7),
        # Copa.
        P(HAT, [half([(.5, .10), (.35, .11), (.285, .15), (.32, .36), (.33, .60), (.40, .655), (.5, .67)])], h=1, round=.13, lift=1.0),
        P(RED, [half([(.5, .47), (.325, .445), (.33, .60), (.40, .655), (.5, .67)])], h=.8, round=.05, lift=1.3),
        P(BRASS, both([("line", [(.322, .442), (.41, .462), (.5, .468)], .015), ("line", [(.328, .60), (.40, .652), (.5, .667)], .015)]), h=.6, round=.01, lift=1.6),
        P(HAT, both([box(.375, .17, .392, .42)]) + [box(.44, .15, .56, .165)], h=.2, round=.01, lift=1.3, bright=-.25),
        P(BRASS, [star5(.5, .565, .075)], h=.8, round=.03, lift=1.8),
        # Morro: pajarita y cañón central.
        P(GUN2, [box(.462, .79, .538, .955)], h=.9, round=.04, lift=.5),
        P(BRASS, [box(.448, .93, .552, .985)], h=.9, round=.03, lift=.7),
        P(RED, both([("poly", [(.5, .815), (.385, .765), (.375, .875)])]) + [dot(.5, .815, .026)], h=.9, round=.04, lift=1.2, bright=.1),
    ], [("#ff2f6a", [dot(.5, .565, .026)]), ("#fff0f4", [dot(.493, .557, .010)]),
        ("#fff2a0", both([dot(x, y, .011) for x, y in ((.055, .50), (.105, .585), (.165, .655), (.245, .705), (.335, .742), (.42, .758))])),
        ("#12040a", both([box(.215, .905, .255, .925)]) + [box(.472, .960, .528, .985)])])


def ringmaster_f(n=192):
    """Caza de gala: la casaca es el fuselaje, las colas son alas, las charreteras cañones y la chistera el puente."""
    fringe = [box(.105 + k * .026, .60, .121 + k * .026, .72) for k in range(6)]
    return spec(n, SHOW, [
        P(JET, both([taper(.405, .11, .405, .01, .032, .006)]), h=.5, round=.03),
        P(BRASS, both([box(.365, .08, .445, .15)]), h=.8, round=.03),
        # Alas: colas de frac abiertas.
        P(RED, both([("poly", [(.44, .20), (.30, .19), (.13, .03), (.15, .22), (.02, .16), (.05, .42), (.06, .60), (.30, .66)])]), h=.8, round=.08, bright=-.05),
        P(CRM, both([("poly", [(.36, .27), (.18, .14), (.19, .27), (.10, .25), (.115, .42), (.30, .50)])]), h=.4, round=.04, lift=.2),
        P(RED, both([("poly", [(.34, .32), (.225, .23), (.225, .32), (.16, .31), (.17, .42), (.31, .47)])]), h=.4, round=.03, lift=.3),
        # Charreteras con flecos: baterías laterales.
        P(BRASS, both(fringe), h=.8, round=.015, lift=.2),
        P(BRASS, both([("ell", (.075, .48, .275, .64))]), h=1, round=.07, lift=.5),
        P(RED, both([star5(.175, .557, .050)]), h=.7, round=.02, lift=.9),
        # Fuselaje: casaca cruzada que acaba en punta.
        P(RED, [half([(.5, .12), (.38, .14), (.32, .30), (.29, .48), (.31, .64), (.40, .82), (.5, .90)])], h=1, round=.12, lift=.4),
        P(HAT, both([("poly", [(.47, .44), (.36, .47), (.345, .60), (.42, .76), (.5, .87), (.485, .70)])]), h=.8, round=.04, lift=.8),
        P(CRM, [half([(.5, .52), (.455, .54), (.462, .70), (.5, .80)])], h=.7, round=.04, lift=.9),
        P(BRASS, both([("line", [(.325, .52 + k * .055), (.365, .53 + k * .055)], .013) for k in range(3)]), h=.6, round=.01, lift=1.1),
        # Bastón: cañón largo de proa.
        P(CRM, [box(.482, .80, .518, .955)], h=.9, round=.02, lift=.7),
        P(BRASS, [dot(.5, .955, .036), box(.468, .84, .532, .865)], h=.9, round=.03, lift=.9),
        P(RED, both([("poly", [(.5, .545), (.415, .505), (.41, .59)])]) + [dot(.5, .547, .02)], h=.9, round=.03, lift=1.3, bright=.12),
        # Chistera inclinada hacia atrás sobre el puente.
        P(HAT, [("ell", (.235, .355, .765, .515))], h=.8, round=.05, lift=1.5),
        P(HAT, [half([(.5, .12), (.38, .13), (.345, .155), (.37, .29), (.375, .43), (.43, .465), (.5, .475)])], h=1, round=.10, lift=1.7),
        P(RED, [half([(.5, .365), (.372, .345), (.375, .43), (.43, .465), (.5, .475)])], h=.8, round=.04, lift=2.0),
        P(BRASS, both([("line", [(.370, .345), (.43, .36), (.5, .365)], .012)]) + [star5(.5, .42, .046)], h=.8, round=.02, lift=2.3),
    ], [("#ff2f6a", [dot(.5, .42, .016), dot(.5, .957, .015)]),
        ("#fff2a0", [dot(.5 + .235 * math.cos(math.radians(a)), .437 + .062 * math.sin(math.radians(a)), .009) for a in range(6, 180, 21)]),
        ("#c8961e", [dot(.5, y, .009) for y in (.62, .66, .70)])])


def ringmaster_g(n=200):
    """Nave insignia del circo: carpa a rayas como casco, chistera de puente y dos cañones de hombre bala."""
    def rib(t, y):
        # Medio ancho de la carpa a la altura y (0 atrás, 1 delante).
        return .5 + t * .27 * math.sin(math.pi * (.16 + .74 * y)) ** .75

    ys = [k / 14 for k in range(15)]
    gore = lambda a, b: ("poly", [(rib(a, y), .17 + .66 * y) for y in ys] + [(rib(b, y), .17 + .66 * y) for y in reversed(ys)])  # noqa: E731
    cuts = [-1 + 2 * k / 9 for k in range(10)]
    scallops = [dot(rib((cuts[k] + cuts[k + 1]) / 2, .80), .70, .028) for k in range(9)]
    return spec(n, SHOW, [
        P(JET, both([taper(.125, .22, .125, .07, .036, .008), taper(.40, .15, .40, .04, .028, .006)]), h=.5, round=.03),
        P(BRASS, both([box(.36, .11, .44, .24)]), h=.8, round=.03),
        P(RED, both([("poly", [(.09, .36), (.0, .27), (.02, .41), (.0, .53), (.09, .50)])]), h=.7, round=.05),
        P(BRASS, both([("line", [(.12, .36), (.30, .36)], .04), ("line", [(.12, .60), (.30, .58)], .04)]), h=.7, round=.03),
        P(HAT, both([("poly", [(.075, .22), (.175, .22), (.19, .40), (.178, .74), (.195, .90), (.055, .90), (.072, .74), (.06, .40)])]), h=1, round=.08, lift=.2),
        P(RED, both([box(.062, .36, .188, .43), box(.072, .62, .178, .67)]), h=.9, round=.05, lift=.5),
        P(BRASS, both([box(.045, .865, .205, .925), box(.065, .21, .185, .245)]), h=.9, round=.03, lift=.5),
        P(BRASS, both([star5(.125, .525, .042)]), h=.8, round=.02, lift=.8),
        P(GUN2, [half([(.5, .76), (.42, .77), (.44, .91), (.5, .97)])], h=.9, round=.05, lift=.3),
        P(RED, [gore(cuts[k], cuts[k + 1]) for k in range(0, 9, 2)], h=1, round=.05, lift=.5),
        P(CRM, [gore(cuts[k], cuts[k + 1]) for k in range(1, 9, 2)], h=1, round=.05, lift=.5),
        P(CRM, scallops[::2], h=.8, round=.03, lift=.9), P(RED, scallops[1::2], h=.8, round=.03, lift=.9),
        P(BRASS, [("line", [(rib(t, .76), .67) for t in (-1, 0, 1)], .018)], h=.7, round=.01, lift=1.2),
        P(RED, both([("poly", [(.5, .815), (.40, .765), (.39, .875)])]) + [dot(.5, .815, .026)], h=.9, round=.04, lift=1.4, bright=.12),
        P(HAT, [("ell", (.315, .465, .685, .615))], h=.8, round=.05, lift=1.6),
        P(HAT, [half([(.5, .23), (.415, .24), (.385, .26), (.408, .40), (.41, .53), (.45, .565), (.5, .575)])], h=1, round=.10, lift=1.9),
        P(RED, [half([(.5, .465), (.409, .448), (.41, .53), (.45, .565), (.5, .575)])], h=.8, round=.04, lift=2.2),
        P(BRASS, both([("line", [(.407, .447), (.45, .458), (.5, .463)], .012)]) + [star5(.5, .52, .044)], h=.8, round=.02, lift=2.5),
    ], [("#ff2f6a", [dot(.5, .52, .015)]), ("#12040a", both([("ell", (.075, .885, .175, .918))])),
        ("#fff2a0", [dot(.5 + .165 * math.cos(math.radians(a)), .542 + .056 * math.sin(math.radians(a)), .008) for a in range(4, 180, 21)]),
        ("#fff2a0", [dot(rib(t, .76), .67, .009) for t in cuts]), ("#fff2a0", [dot(.5, .915, .018)])])


def source_antenna(n=120):
    """Antena repetidora de Fuente Desconocida: plato sobre un trípode gris, con la señal en magenta."""
    return spec(n, dict(outline_color="#08040e", bevel=True, dither=.4), [
        P(GRY, [("line", [(.5, .55), (.5, .95)], .06), ("line", [(.5, .60), (.20, .93)], .05), ("line", [(.5, .60), (.80, .93)], .05)], h=.6, round=.03),
        P(GRY, [half([(.5, .20), (.24, .22), (.08, .34), (.14, .50), (.32, .62), (.5, .66)])], h=1, round=.10, lift=.2),
        P(MAG, [half([(.5, .28), (.29, .30), (.19, .37), (.25, .47), (.5, .56)])], h=.4, round=.05, lift=.4, bright=-.15),
        P(GRY, [("line", [(.5, .42), (.5, .08)], .045)], h=.7, round=.03, lift=.8),
    ], [("#ff2cf0", [dot(.5, .08, .055)]), ("#ffffff", [dot(.49, .07, .022)])])


def source_blades(n=150):
    """Tres cristales cruzados: el corte del Doble Espejo, para la silueta de Fuente Desconocida."""
    blades = [("poly", [polar(.5, .5, .46, a), polar(.5, .5, .09, a + 60), polar(.5, .5, .46, a + 180), polar(.5, .5, .09, a + 240)]) for a in (30, 90, 150)]
    return spec(n, dict(outline_color="#08040e", bevel=True, dither=.4), [P(CRYS, [b], h=.9, round=.05, lift=.2 * i) for i, b in enumerate(blades)], [])


DESIGNS = {f"{boss}_{v}": globals()[f"{boss}_{v}"] for boss in
           ("dredger", "borer", "ringmaster", "medusa", "midnight", "orbital", "king", "source") for v in "abc"}
DESIGNS.update(midnight_d=midnight_d, ringmaster_d=ringmaster_d,
               ringmaster_e=ringmaster_e, ringmaster_f=ringmaster_f, ringmaster_g=ringmaster_g)


def draw(key):
    """RGBA del diseño, sea ficha del motor o imagen ya compuesta."""
    out = DESIGNS[key]()
    return engine.render(out) if isinstance(out, dict) else out


def _save(job):
    folder, key = job
    Image.fromarray(np.ascontiguousarray(draw(key)), "RGBA").save(os.path.join(folder, key + ".png"))
    return key


if __name__ == "__main__":
    folder = sys.argv[1]
    os.makedirs(folder, exist_ok=True)
    with Pool(4) as pool:
        for key in pool.imap_unordered(_save, [(folder, k) for k in sys.argv[2:] or DESIGNS]):
            print(key, end=" ", flush=True)
