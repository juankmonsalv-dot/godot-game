"""Diseños de jefes en pixel art (motor de tools/enemy_sprites). Cada jefe tiene 3 versiones.

Coordenadas 0-1 del lienzo, la proa o el frente hacia abajo (hacia el jugador).
Regla de diseño: pocos ojos y bocas. Paletas de temática; nada en cian (balas del jugador).
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "enemy_sprites"))
from engine import BAYER, hexc  # noqa: E402
from themes import (P, WOOD, RUST, SAIL, IRON, BRASS, VOID, VGOLD, VEIL, GUN, GUN2)  # noqa: E402
from themes_v3 import ring_half, taper, spec  # noqa: E402

PIR = dict(outline_color="#120804", bevel=True, dither=.5)
CUL = dict(outline_color="#000000", bevel=True, dither=.5)
MAQ = dict(outline_color="#020403", bevel=True, dither=.5)

STEEL = ["#0e1218", "#1e2630", "#34404c", "#52606e", "#7c8c9a", "#b4c2cc"]
BRONZE = ["#1e0e06", "#40200e", "#6e3e18", "#a06428", "#d09448", "#f6cc86"]
EMBER = ["#3a0a04", "#6e1606", "#b03408", "#e8641a", "#ffa43c", "#ffe08a"]
RED = ["#260608", "#4c0c10", "#7c161a", "#ac2826", "#d84a38", "#f48860"]
BLACKW = ["#0c0a10", "#1a161e", "#2c2630", "#443c46", "#625862", "#8a7e86"]
AMETH = ["#1c0a3a", "#38186c", "#5e2ea6", "#8c50d8", "#b88af4", "#ecd8ff"]


def both(shapes):
    out = []
    for s in shapes:
        out.append(s)
        if s[0] == "poly":
            out.append(("poly", [(1 - x, y) for x, y in s[1]]))
        elif s[0] in ("rect", "ell"):
            a, b, c, d = s[1]
            out.append((s[0], (1 - c, b, 1 - a, d)))
        else:
            out.append(("line", [(1 - x, y) for x, y in s[1]], s[2]))
    return out


def half(pts):
    return ("poly", list(pts) + [(1 - x, y) for x, y in reversed(pts)])


def dot(x, y, r):
    return ("ell", (x - r, y - r, x + r, y + r))


def full_ring(cx, cy, r, th, ry=None, ang=0):
    ry = ry or r
    return [ring_half(cx, cy, r, ry, ang, th, True, 40), ring_half(cx, cy, r, ry, ang, th, False, 40)]


def arc(cx, cy, r, th, a0, a1, n=24):
    pts = [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
    inn = [(cx + (r - th) * math.cos(math.radians(a1 - (a1 - a0) * i / n)), cy + (r - th) * math.sin(math.radians(a1 - (a1 - a0) * i / n))) for i in range(n + 1)]
    return ("poly", pts + inn)


def polar(cx, cy, r, deg):
    return (cx + r * math.cos(math.radians(deg)), cy + r * math.sin(math.radians(deg)))


def gear(cx, cy, r, teeth, depth):
    pts = []
    for i in range(teeth):
        for k, rr in ((0, r - depth), (.22, r), (.5, r), (.72, r - depth)):
            pts.append(polar(cx, cy, rr, 360 * (i + k) / teeth))
    return ("poly", pts)


ANCHOR = [("rect", (.482, .66, .518, .90)), ("rect", (.43, .70, .57, .725)),
          ("poly", [(.36, .80), (.40, .885), (.5, .955), (.60, .885), (.64, .80), (.665, .87), (.60, .95), (.5, .995), (.40, .95), (.335, .87)]),
          ("poly", [(.345, .775), (.325, .865), (.40, .84)]), ("poly", [(.655, .775), (.675, .865), (.60, .84)])]


# ============================ CORSARIO ANCLA ============================
def corsair_a(n=164):
    """Galeón: casco de madera, tres vergas con velas rasgadas, 8 cañones de bronce y ancla en la proa."""
    ys = [.30, .41, .52, .63]
    planks = [("line", [(.5 + s * k * .035, .20 + abs(k) * .02), (.5 + s * k * .037, .74 - abs(k) * .03)], .005) for k in (1, 2, 3) for s in (-1, 1)]
    return spec(n, PIR, [
        P(BRONZE, both([("rect", (.13, y - .016, .30, y + .016)) for y in ys]), h=.5, round=.05),
        P(IRON, both([("rect", (.115, y - .024, .155, y + .024)) for y in ys]), h=.5, round=.05),
        P(WOOD, [half([(.5, .015), (.38, .03), (.31, .09), (.27, .22), (.265, .46), (.29, .64), (.37, .80), (.44, .90), (.5, .94)])], round=.12),
        P(IRON, both([("rect", (.262, y - .035, .295, y + .035)) for y in ys]), h=.4, round=.04, lift=.05),
        P(WOOD, [half([(.5, .17), (.38, .18), (.355, .30), (.36, .56), (.40, .72), (.5, .82)])], h=.35, bright=.16, round=.05),
        P(RUST, [half([(.5, .035), (.40, .05), (.36, .10), (.36, .165), (.5, .175)])], h=.6, round=.06, lift=.1),
        P(BRASS, [("rect", (.40, .07, .60, .085)), ("rect", (.38, .135, .62, .15))], h=.3, round=.03),
        P(SAIL, [("poly", [(.17, .235), (.83, .235), (.80, .30), (.72, .285), (.66, .325), (.58, .30), (.5, .335), (.40, .30), (.33, .33), (.26, .285), (.19, .31)])], h=.5, round=.05, lift=.3),
        P(SAIL, [("poly", [(.21, .455), (.79, .455), (.77, .515), (.68, .50), (.61, .55), (.52, .52), (.44, .555), (.36, .51), (.28, .54), (.23, .50)])], h=.5, round=.05, lift=.3),
        P(WOOD, [("rect", (.14, .222, .86, .24)), ("rect", (.18, .442, .82, .46)), dot(.5, .24, .03), dot(.5, .455, .03)], h=.4, round=.03, lift=.5),
        P(IRON, ANCHOR, h=.6, round=.04, lift=.5),
        P(BRASS, full_ring(.5, .665, .035, .014), h=.4, round=.02, lift=.5),
    ], [("#4a2412", planks), ("#ffd070", both([("rect", (.12, y - .008, .13, y + .008)) for y in ys])),
        ("#ff9a2e", [("rect", (.43, .10, .47, .12)), ("rect", (.49, .10, .51, .12)), ("rect", (.53, .10, .57, .12))]),
        ("#120804", [("ell", (.26, .26, .275, .275)), ("ell", (.62, .265, .64, .285)), ("ell", (.55, .475, .57, .495)), ("ell", (.33, .48, .345, .495))]),
        ("#ac2826", [("line", [(.46, .26), (.54, .30)], .014), ("line", [(.54, .26), (.46, .30)], .014)])])


def corsair_b(n=164):
    """Acorazado negro: hierro remachado, espolón rojo, chimeneas y el ancla colgando de un cabrestante."""
    ys = [.36, .47, .58, .69]
    riv = both([dot(.335 + .008 * math.sin(k), .22 + k * .05, .006) for k in range(11)])
    return spec(n, PIR, [
        P(BRONZE, both([("rect", (.10, y - .013, .27, y + .013)) for y in ys]), h=.5, round=.05),
        P(BLACKW, both([("poly", [(.19, .30), (.31, .22), (.31, .80), (.19, .74)])]), h=.7, round=.06),
        P(BLACKW, [half([(.5, .02), (.40, .03), (.33, .10), (.29, .30), (.29, .68), (.36, .84), (.5, .985)])], round=.12, bright=.05),
        P(RED, [half([(.5, .985), (.36, .84), (.33, .775), (.42, .80), (.5, .86)])], h=.7, round=.05, lift=.2),
        P(IRON, [half([(.5, .14), (.40, .16), (.37, .30), (.37, .66), (.42, .76), (.5, .80)])], h=.35, round=.05),
        P(RED, [("rect", (.375, .525, .625, .55)), ("rect", (.375, .655, .625, .68))], h=.3, round=.03, lift=.05),
        P(IRON, [dot(.5, .215, .062)], h=.7, round=.04, lift=.2),
        P(IRON, [dot(.5, .435, .062), dot(.5, .325, .040)], h=.7, round=.04, lift=.3),
        P(BRONZE, full_ring(.5, .215, .066, .017) + full_ring(.5, .435, .066, .017), h=.4, round=.02, lift=.4),
        P(WOOD, both([("rect", (.385, .57, .455, .635))]), h=.5, round=.05, lift=.3),
        P(IRON, ANCHOR, h=.6, round=.04, lift=.5),
    ], [("#8a7e86", riv), ("#ff9a2e", both([("rect", (.10, y - .006, .115, y + .006)) for y in ys])),
        ("#120804", [dot(.5, .215, .038), dot(.5, .435, .038), dot(.5, .325, .02)]),
        ("#e8641a", [dot(.5, .22, .02), dot(.5, .44, .02)]),
        ("#ffd070", both([("rect", (.335, y, .35, y + .02)) for y in (.45, .52)])),
        ("#4a2412", both([("rect", (.385, .598, .455, .606))]))])


def corsair_c(n=170):
    """Catamarán saqueador: dos cascos, vela roja en abanico y el ancla en un arpón central."""
    hull = [(.20, .04), (.10, .16), (.075, .42), (.10, .72), (.19, .96), (.28, .72), (.305, .42), (.28, .16)]
    ys = [.30, .43, .56, .69]
    return spec(n, PIR, [
        P(WOOD, [("rect", (.20, .28, .80, .335)), ("rect", (.20, .60, .80, .655))], h=.5, round=.04),
        P(BRONZE, both([("rect", (.005, y - .014, .12, y + .014)) for y in ys]), h=.5, round=.05),
        P(WOOD, both([("poly", hull)]), round=.10),
        P(RUST, both([("poly", [(.20, .12), (.15, .22), (.14, .42), (.155, .66), (.19, .82), (.225, .66), (.24, .42), (.23, .22)])]), h=.4, round=.05, bright=.05),
        P(BRASS, both([("poly", [(.19, .98), (.15, .86), (.23, .86)])]), h=.5, round=.03, lift=.2),
        P(RED, [("poly", [(.5, .02), (.30, .12), (.20, .34), (.34, .30), (.42, .40), (.5, .34), (.58, .40), (.66, .30), (.80, .34), (.70, .12)])], h=.7, round=.10, lift=.3),
        P(WOOD, [("line", [(.5, .04), (.22, .33)], .014), ("line", [(.5, .04), (.78, .33)], .014), ("line", [(.5, .04), (.5, .44)], .02), ("line", [(.5, .04), (.36, .33)], .01), ("line", [(.5, .04), (.64, .33)], .01)], h=.3, round=.03, lift=.5),
        P(IRON, [("rect", (.43, .44, .57, .68))], h=.7, round=.06, lift=.1),
        P(BRASS, [("rect", (.415, .48, .585, .50)), ("rect", (.415, .62, .585, .64))], h=.4, round=.03, lift=.2),
        P(IRON, ANCHOR, h=.6, round=.04, lift=.5),
    ], [("#ffd070", both([("rect", (.008, y - .007, .02, y + .007)) for y in ys] + [dot(.19, .30, .014), dot(.19, .44, .014), dot(.19, .58, .014)])),
        ("#ff9a2e", [("rect", (.47, .53, .53, .59))]), ("#ffd070", [("rect", (.485, .545, .515, .575))]),
        ("#fff3d6", [("line", [(.46, .18), (.54, .26)], .016), ("line", [(.54, .18), (.46, .26)], .016)])])


# ============================ ORÁCULO DEL VACÍO ============================
def rays(cx, cy, r0, r1, angles, w=.014):
    return [taper(*polar(cx, cy, r0, a), *polar(cx, cy, r1, a), w, .003) for a in angles]


def oracle_a(n=164):
    """Hierofante: túnica en capas, capucha sin rostro con un vacío dentro y un halo de oro partido."""
    folds = [("line", [(.5 + s * a, .46), (.5 + s * b, .94)], .006) for a, b in ((.05, .07), (.10, .17)) for s in (-1, 1)]
    return spec(n, CUL, [
        P(VGOLD, [arc(.5, .24, .235, .032, 150, 262), arc(.5, .24, .235, .032, 278, 390)], h=.5, round=.03),
        P(VGOLD, rays(.5, .24, .235, .32, (165, 190, 215, 240, 300, 325, 350, 375)), h=.4, round=.02),
        P(VEIL, both([("poly", [(.36, .36), (.18, .44), (.06, .62), (.03, .82), (.11, .76), (.15, .86), (.21, .74), (.27, .80), (.34, .60)])]), h=.7, round=.08),
        P(VOID, [half([(.5, .30), (.37, .36), (.31, .56), (.25, .92), (.31, .87), (.35, .985), (.41, .89), (.46, .995), (.5, .90)])], round=.12, bright=.1),
        P(VEIL, [half([(.5, .32), (.40, .37), (.38, .56), (.355, .82), (.41, .78), (.44, .88), (.5, .80)])], h=.6, round=.08, lift=.1),
        P(VGOLD, [half([(.5, .40), (.465, .42), (.46, .74), (.5, .79)])], h=.4, round=.03, lift=.2),
        P(VGOLD, both([("poly", [(.5, .47), (.37, .355), (.33, .40), (.40, .455), (.5, .525)])]), h=.5, round=.04, lift=.3),
        P(VEIL, [half([(.5, .06), (.42, .10), (.37, .20), (.37, .32), (.42, .40), (.5, .455)])], h=.9, round=.10, lift=.4),
        P(VGOLD, [half([(.5, .025), (.478, .09), (.487, .15), (.5, .165)])], h=.4, round=.02, lift=.7),
    ], [("#000000", [half([(.5, .15), (.435, .19), (.42, .28), (.45, .365), (.5, .405)])]),
        ("#1c1028", folds),
        ("#5e2ea6", [dot(.5, .28, .038)]), ("#b88af4", [dot(.5, .28, .022)]), ("#ffffff", [dot(.5, .28, .009)]),
        ("#b05cff", [("poly", [(.5, .50), (.523, .535), (.5, .57), (.477, .535)])]), ("#ecd8ff", [dot(.5, .53, .008)]),
        ("#6a420c", [("rect", (.475, .62, .525, .628)), ("rect", (.475, .66, .525, .668)), ("rect", (.475, .70, .525, .708))]),
        ("#fff0b0", both([dot(.13, .70, .010), dot(.21, .65, .008)]))])


def oracle_b(n=164):
    """Relicario: un cristal del vacío en un altar de oro, con velos que cuelgan y candelas."""
    return spec(n, CUL, [
        P(VEIL, both([("poly", [(.34, .52), (.20, .60), (.10, .80), (.13, .97), (.19, .86), (.25, .985), (.31, .84), (.38, .93), (.42, .66)])]), h=.7, round=.07),
        P(VGOLD, both([("poly", [(.42, .60), (.24, .56), (.08, .40), (.05, .16), (.13, .34), (.26, .45), (.40, .48)])]), h=.7, round=.06),
        P(VGOLD, both([("poly", [(.40, .50), (.28, .36), (.24, .10), (.33, .28), (.42, .40)])]), h=.6, round=.05, bright=.05),
        P(VOID, [half([(.5, .56), (.33, .57), (.30, .64), (.36, .72), (.43, .90), (.5, .985)])], h=.9, round=.08, bright=.2),
        P(VGOLD, [("poly", [(.29, .555), (.71, .555), (.73, .60), (.69, .645), (.31, .645), (.27, .60)])], h=.6, round=.04, lift=.2),
        P(AMETH, [("poly", [(.5, .02), (.40, .20), (.375, .40), (.44, .57), (.5, .57)])], h=.6, round=.03, lift=.3, bright=.12),
        P(AMETH, [("poly", [(.5, .02), (.60, .20), (.625, .40), (.56, .57), (.5, .57)])], h=.5, round=.03, lift=.3, bright=-.15),
        P(AMETH, [("poly", [(.5, .16), (.555, .30), (.5, .50), (.445, .30)])], h=.5, round=.05, lift=.5, bright=.2),
    ], [("#fff0b0", both([dot(.055, .15, .014), dot(.245, .09, .014)])), ("#ffffff", both([dot(.055, .148, .006), dot(.245, .088, .006)])),
        ("#000000", [("poly", [(.5, .24), (.522, .31), (.5, .40), (.478, .31)])]), ("#ecd8ff", [("line", [(.455, .16), (.425, .27)], .008)]),
        ("#b05cff", [("rect", (.36, .59, .38, .612)), ("rect", (.43, .59, .45, .612)), ("rect", (.49, .59, .51, .612)), ("rect", (.55, .59, .57, .612)), ("rect", (.62, .59, .64, .612)),
                     ("line", [(.5, .68), (.5, .88)], .008), ("line", [(.46, .73), (.54, .73)], .008), ("line", [(.475, .79), (.525, .79)], .008)])])


def oracle_c(n=170):
    """Astrolabio: anillos de oro grabados que giran alrededor de un agujero de vacío."""
    marks = [("line", [polar(.5, .5, .425, a), polar(.5, .5, .45, a)], .008) for a in range(0, 360, 15)]
    return spec(n, CUL, [
        P(VOID, [half([(.5, .0), (.46, .10), (.46, .90), (.5, 1.0)]), ("poly", [(0, .5), (.10, .46), (.90, .46), (1, .5), (.90, .54), (.10, .54)])], h=.6, round=.04, bright=.2),
        P(VGOLD, [arc(.5, .5, .46, .05, 8, 172), arc(.5, .5, .46, .05, 188, 300), arc(.5, .5, .46, .05, 318, 352)], h=.6, round=.03),
        P(VGOLD, [gear(.5, .5, .345, 18, .022)], h=.5, round=.04),
        P(VEIL, [dot(.5, .5, .30)], h=.5, round=.05),
        P(VGOLD, full_ring(.5, .5, .285, .022, .13, 35) + full_ring(.5, .5, .285, .022, .13, -35), h=.6, round=.02, lift=.3),
        P(VOID, [dot(.5, .5, .15)], h=.9, round=.08, lift=.4, bright=.1),
        P(VGOLD, full_ring(.5, .5, .155, .022), h=.5, round=.02, lift=.6),
        P(AMETH, [("poly", [polar(.5, .5, .055, a - 14), polar(.5, .5, .055, a + 14), (polar(.5, .5, .10, a))]) for a in range(0, 360, 60)], h=.4, round=.02, lift=.6),
        P(AMETH, [("poly", [(x, y - .045), (x + .028, y), (x, y + .045), (x - .028, y)]) for x, y in ((.5, .075), (.5, .925), (.075, .5), (.925, .5))], h=.6, round=.02, lift=.7, bright=.15),
    ], [("#6a420c", marks), ("#000000", [dot(.5, .5, .052)]), ("#b05cff", full_ring(.5, .5, .055, .010)), ("#ffffff", [dot(.5, .5, .012)]),
        ("#fff0b0", [dot(*polar(.5, .5, .325, a), .006) for a in range(10, 370, 20)])])


# ============================ FORJA TITÁN ============================
HAMMER = [P(BRONZE, [("rect", (.02, .70, .25, .92))], h=.8, round=.05),
          P(STEEL, [("rect", (.01, .87, .26, .965)), ("rect", (.03, .69, .24, .72))], h=.6, round=.03, lift=.1)]
HAMMER_LIGHTS = [("#402008", [("line", [(.06 + k * .05, .745), (.06 + k * .05, .85)], .006) for k in range(4)])]


def forge_a(n=176, hammer=True):
    """Titán herrero: martillo pilón y tenaza, crisol en el pecho, tres chimeneas.
    `hammer=False` deja el brazo sin la cabeza del martillo (en el juego sale volando)."""
    riv = [dot(x, y, .006) for x, y in ((.33, .21), (.40, .205), (.60, .205), (.67, .21), (.35, .56), (.65, .56), (.345, .48), (.655, .48))]
    return spec(n, MAQ, [
        P(GUN, [("rect", (.30, .01, .355, .20)), ("rect", (.645, .01, .70, .20)), ("rect", (.375, .04, .415, .18)), ("rect", (.585, .04, .625, .18))], h=.7, round=.03, bright=.1),
        P(BRONZE, [("rect", (.29, .03, .365, .05)), ("rect", (.635, .03, .71, .05))], h=.5, round=.02),
        P(GUN2, [("rect", (.105, .40, .165, .72)), ("rect", (.845, .40, .895, .68))], h=.6, round=.03, bright=.1),
        P(STEEL, both([("poly", [(.08, .30), (.21, .30), (.20, .58), (.085, .58)])]), h=.7, round=.05),
        *(HAMMER if hammer else []),
        P(STEEL, [("poly", [(.80, .66), (.94, .66), (.985, .80), (.94, .96), (.915, .94), (.935, .80), (.90, .73)]), ("poly", [(.80, .66), (.88, .72), (.83, .80), (.85, .94), (.825, .96), (.775, .80)])], h=.6, round=.03),
        P(STEEL, [half([(.5, .14), (.28, .155), (.235, .22), (.27, .42), (.33, .64), (.5, .66)])], round=.10),
        P(GUN2, [half([(.5, .63), (.37, .63), (.35, .68), (.41, .74), (.38, .80), (.29, .84), (.29, .90), (.5, .90)])], h=.8, round=.06, bright=.12),
        P(BRONZE, both([dot(.17, .26, .105)]), h=1, round=.09, lift=.2),
        P(GUN, both([dot(.17, .26, .045)]), h=.5, round=.03, lift=.8, bright=.1),
        P(STEEL, [half([(.5, .065), (.42, .075), (.395, .13), (.41, .20), (.5, .215)])], h=.8, round=.05, lift=.4),
        P(BRONZE, full_ring(.5, .39, .145, .035), h=.6, round=.03, lift=.4),
        P(EMBER, [dot(.5, .39, .11)], h=.9, round=.08, lift=.2, bright=.2),
    ], [("#fff4c8", [dot(.5, .385, .05)]), ("#ffe08a", [("rect", (.435, .128, .565, .146))]),
        ("#b4c2cc", riv), ("#e8641a", [("line", [(.40, .50), (.35, .60)], .008), ("line", [(.60, .50), (.65, .60)], .008), ("line", [(.5, .535), (.5, .63)], .010), ("line", [(.38, .32), (.29, .22)], .008), ("line", [(.62, .32), (.71, .22)], .008)]),
        ("#9cff3a", both([dot(.17, .26, .014)]) + [("rect", (.44, .70, .47, .712)), ("rect", (.485, .70, .515, .712)), ("rect", (.53, .70, .56, .712))]),
        ("#ffa43c", [("rect", (.31, .012, .345, .024)), ("rect", (.655, .012, .69, .024))]),
        *(HAMMER_LIGHTS if hammer else [])])


def forge_b(n=184):
    """Fundición andante: fábrica ancha con dos cintas, tolvas y una prensa central."""
    slats = both([("line", [(.03 + k * .028, .47), (.03 + k * .028, .575)], .006) for k in range(9)])
    return spec(n, MAQ, [
        P(GUN, [("rect", (.36, .02, .42, .24)), ("rect", (.47, .0, .53, .24)), ("rect", (.58, .02, .64, .24))], h=.7, round=.03, bright=.1),
        P(BRONZE, [("rect", (.35, .045, .43, .065)), ("rect", (.46, .025, .54, .045)), ("rect", (.57, .045, .65, .065))], h=.5, round=.02),
        P(GUN2, both([("rect", (.005, .45, .32, .595))]), h=.5, round=.03, bright=.05),
        P(STEEL, both([("rect", (.0, .435, .32, .46)), ("rect", (.0, .585, .32, .61))]), h=.5, round=.02),
        P(BRONZE, both([dot(.035, .522, .05)]), h=.7, round=.04, lift=.1),
        P(STEEL, both([("poly", [(.10, .16), (.31, .16), (.27, .30), (.25, .43), (.16, .43), (.14, .30)])]), h=.8, round=.06),
        P(STEEL, [half([(.5, .15), (.32, .17), (.255, .26), (.255, .66), (.32, .74), (.5, .75)])], round=.10),
        P(BRONZE, both([("rect", (.255, .24, .285, .68))]), h=.5, round=.03, lift=.1),
        P(GUN, [("rect", (.34, .52, .66, .745))], h=.5, round=.04, bright=.05),
        P(STEEL, both([("rect", (.375, .60, .405, .87))]), h=.6, round=.02, lift=.2),
        P(BRONZE, [("poly", [(.33, .83), (.67, .83), (.70, .90), (.66, .985), (.34, .985), (.30, .90)])], h=.9, round=.06, lift=.2),
        P(BRONZE, [half([(.5, .245), (.36, .245), (.335, .30), (.335, .44), (.37, .495), (.5, .495)])], h=.6, round=.03, lift=.3),
        P(EMBER, [half([(.5, .275), (.385, .275), (.365, .315), (.365, .43), (.39, .465), (.5, .465)])], h=.8, round=.07, lift=.1, bright=.15),
    ], [("#4a545e", slats), ("#fff4c8", [("ell", (.42, .33, .58, .42))]),
        ("#101416", [("rect", (.425 + k * .05, .275, .437 + k * .05, .465)) for k in range(4)]),
        ("#e8641a", [("rect", (.365, .015, .415, .03)), ("rect", (.475, .0, .525, .012)), ("rect", (.585, .015, .635, .03)), ("rect", (.42, .56, .58, .59))]),
        ("#ffe08a", [("rect", (.44, .568, .56, .582))]),
        ("#9cff3a", both([dot(.035, .522, .013), ("rect", (.18, .20, .23, .215)), ("rect", (.285, .20, .30, .215))])),
        ("#b4c2cc", both([dot(.29, .19, .005), dot(.30, .70, .006), dot(.36, .71, .006), dot(.12, .18, .005)])),
        ("#402008", [("line", [(.38 + k * .06, .86), (.38 + k * .06, .955)], .006) for k in range(5)])])


def forge_c(n=184):
    """Yunque orbital: nave-herrería con dos martillos simétricos y un anillo dentado de fundición."""
    return spec(n, MAQ, [
        P(GUN2, both([("poly", [(.40, .30), (.22, .20), (.14, .22), (.14, .30), (.24, .32), (.40, .44)])]), h=.7, round=.04, bright=.12),
        P(GUN, both([("rect", (.115, .24, .175, .62))]), h=.6, round=.03, bright=.1),
        P(BRONZE, both([("rect", (.03, .58, .26, .80))]), h=.8, round=.05),
        P(STEEL, both([("rect", (.02, .75, .27, .84)), ("rect", (.045, .565, .245, .60))]), h=.6, round=.03, lift=.1),
        P(STEEL, [half([(.5, .01), (.44, .03), (.40, .12), (.38, .30), (.40, .70), (.44, .88), (.5, .99)])], round=.08),
        P(BRONZE, [gear(.5, .44, .24, 16, .03)], h=.6, round=.05, lift=.2),
        P(GUN2, [dot(.5, .44, .185)], h=.5, round=.04, lift=.3, bright=.12),
        P(EMBER, [dot(.5, .44, .135)], h=.9, round=.09, lift=.2, bright=.2),
        P(STEEL, [("rect", (.487, .29, .513, .59)), ("rect", (.35, .427, .65, .453))], h=.4, round=.02, lift=.6),
        P(STEEL, [dot(.5, .44, .05)], h=.7, round=.04, lift=.6),
        P(BRONZE, both([dot(.145, .25, .052)]), h=.8, round=.04, lift=.3),
        P(BRONZE, [half([(.5, .74), (.455, .75), (.46, .86), (.5, .93)])], h=.5, round=.03, lift=.2),
    ], [("#fff4c8", [dot(.45, .39, .020), dot(.55, .39, .020), dot(.45, .49, .020), dot(.55, .49, .020)]), ("#9cff3a", both([dot(.145, .25, .016)]) + [dot(.5, .44, .018), ("rect", (.485, .10, .515, .16))]),
        ("#e8ffc0", [dot(.5, .44, .008)]), ("#e8641a", [("rect", (.487, .78, .513, .86))]),
        ("#402008", both([("line", [(.08 + k * .043, .625), (.08 + k * .043, .73)], .006) for k in range(4)])),
        ("#b4c2cc", [dot(*polar(.5, .44, .205, a), .006) for a in range(0, 360, 30)])])


# ============================ DOBLE ESPEJO ============================
def mirror(ship, style):
    """Copia hostil de la nave del jugador: `ship` es su sprite (RGBA, mirando a +x), `style` a, b o c.
    a = eclipse (casco negro con filo magenta) · b = cristal roto · c = negativo con interferencia."""
    img = np.rot90(np.asarray(ship.convert("RGBA")), -1).copy()
    n = img.shape[0]
    solid = img[..., 3] > 0
    lum = (img[..., :3].astype(np.float32) @ np.array([.3, .59, .11], np.float32)) / 255
    yy, xx = np.mgrid[0:n, 0:n]
    bay = BAYER[yy % 4, xx % 4]

    def ramp(cols, v):
        table = np.array([hexc(c) for c in cols], np.uint8)
        return table[np.clip(v * len(cols) + (bay - .5) * .8, 0, len(cols) - 1).astype(int)]

    if style == "a":
        out = ramp(["#050308", "#0e0916", "#1a1026", "#2a1838", "#40224e", "#6a2f6c"], lum * 1.05 - .1)
        hot = solid & (img[..., 0].astype(int) > img[..., 1].astype(int) + 90)
        out[hot] = hexc("#ff3ea5")
        inner = solid.copy()
        for axis in (0, 1):
            for step in (1, -1):
                inner &= np.roll(solid, step * 3, axis)
        out[solid & ~inner] = hexc("#ff3ea5")
        cracks = [[(.5, .30), (.46, .42), (.53, .50), (.48, .62), (.52, .76)], [(.30, .30), (.36, .38), (.33, .46)], [(.70, .28), (.65, .37), (.69, .45)]]
    elif style == "b":
        rnd = np.random.default_rng(4)
        seeds = rnd.random((26, 2)) * n
        d = np.stack([(xx - a) ** 2 + (yy - b) ** 2 for a, b in seeds])
        order = np.argsort(d, axis=0)
        tone = rnd.uniform(-.28, .34, 26)[order[0]]
        near = np.sqrt(np.take_along_axis(d, order[1:2], 0)[0]) - np.sqrt(np.take_along_axis(d, order[:1], 0)[0])
        out = ramp(["#1a1430", "#38305e", "#625a90", "#9088bc", "#c2bce0", "#f6f2ff"], lum * .7 + .12 + tone)
        out[near < 2.4] = hexc("#0c0818")
        streak = ((xx + yy) % 58 < 5) & (tone > .1)
        out[streak] = hexc("#ffffff")
        cracks = []
    else:
        out = 255 - img[..., :3]
        out = np.clip(out * np.array([1.05, .55, .45]) + np.array([20, 0, 10]), 0, 255).astype(np.uint8)
        rnd = np.random.default_rng(9)
        shifted, mask = out.copy(), solid.copy()
        y = 0
        while y < n:
            h, dx = int(rnd.integers(4, 15)), int(rnd.choice([0, 0, 0, -9, 8, -5, 13]))
            shifted[y:y + h] = np.roll(out[y:y + h], dx, 1)
            mask[y:y + h] = np.roll(solid[y:y + h], dx, 1)
            if dx:
                shifted[y] = hexc("#ffe08a")
            y += h
        out, solid = shifted, mask
        cracks = []
    if cracks:
        im = Image.fromarray(out)
        d = ImageDraw.Draw(im)
        for c in cracks:
            d.line([(x * n, y * n) for x, y in c], fill=hexc("#ff3ea5"), width=3)
            d.line([(x * n, y * n) for x, y in c], fill=hexc("#ffd0ec"), width=1)
        out = np.asarray(im)
    res = np.zeros((n + 8, n + 8, 4), np.uint8)
    res[4:-4, 4:-4, :3] = np.where(solid[..., None], out, 0)
    res[4:-4, 4:-4, 3] = solid * 255
    grown = np.asarray(Image.fromarray(res[..., 3]).filter(ImageFilter.MaxFilter(5))) > 0
    edge = grown & (res[..., 3] == 0)
    res[edge] = (*hexc("#0a0410"), 255)
    return res


# ============================ PIEZAS SUELTAS ============================
def forge_hammer(n=176):
    return spec(n, MAQ, HAMMER, HAMMER_LIGHTS)


def forge_belt(n=84):
    """Cinta transportadora, vista desde arriba; sale hacia +y."""
    return spec(n, MAQ, [
        P(GUN2, [("rect", (.24, .04, .76, .96))], h=.4, round=.05, bright=.05),
        P(STEEL, both([("rect", (.16, .02, .27, .98))]), h=.6, round=.04),
        P(BRONZE, [("rect", (.12, .02, .88, .13)), ("rect", (.12, .85, .88, .97))], h=.7, round=.05, lift=.1),
    ], [("#4a545e", [("rect", (.30, y, .70, y + .025)) for y in (.20, .30, .40, .50, .60, .70, .79)]),
        ("#9cff3a", [("rect", (.44, .055, .56, .095)), ("rect", (.44, .89, .56, .93))])])


def oracle_mirror(n=92):
    """Espejo de cristal del vacío con marco de oro. El juego lo pone de canto: refleja hacia +x."""
    return spec(n, CUL, [
        P(VGOLD, [("poly", [(.5, .0), (.70, .22), (.76, .5), (.70, .78), (.5, 1.0), (.30, .78), (.24, .5), (.30, .22)])], h=.6, round=.05),
        P(AMETH, [("poly", [(.5, .10), (.34, .28), (.31, .5), (.34, .72), (.5, .90)])], h=.4, round=.04, lift=.2, bright=.15),
        P(AMETH, [("poly", [(.5, .10), (.66, .28), (.69, .5), (.66, .72), (.5, .90)])], h=.4, round=.04, lift=.2, bright=-.05),
    ], [("#ffffff", [("line", [(.44, .24), (.38, .40)], .03)]), ("#ecd8ff", [("line", [(.60, .58), (.55, .74)], .022)]),
        ("#fff0b0", [dot(.5, .05, .022), dot(.5, .95, .022)])])


def corsair_anchor(n=240):
    return spec(n, PIR, [P(IRON, ANCHOR, h=.6, round=.04), P(BRASS, full_ring(.5, .665, .035, .014), h=.4, round=.02, lift=.5)], [])


# ============================ NÚCLEO SINGULAR ============================
INDIGO = ["#0c1030", "#1a2254", "#2e3c86", "#4a62bc", "#7c98e8", "#c4d4ff"]
SING = dict(outline_color="#06030f", bevel=True, dither=.5)


def _ring_arcs(gaps, gap, r, th, a0=0.0, a1=1.0):
    """Arcos entre los huecos. El hueco 0 está centrado en el ángulo 0, como en RingPart."""
    sector = 360 / gaps
    span = sector - gap
    return [arc(.5, .5, r, th, k * sector + gap / 2 + span * a0, k * sector + gap / 2 + span * a1) for k in range(gaps)]


def singular_outer(n=592):
    """Anillo exterior: blindaje índigo con costillas de bronce y garras en las puntas (3 huecos de 56°)."""
    r, th, gaps, gap = 288 / 592, 48 / 592, 3, 56
    ribs = [arc(.5, .5, r, th, c - 1.6, c + 1.6) for k in range(gaps) for c in (k * 120 + 43, k * 120 + 60, k * 120 + 77)]
    lamps = [dot(*polar(.5, .5, r - th / 2, k * 120 + c), .0075) for k in range(gaps) for c in (51.5, 68.5)]
    tips = _ring_arcs(gaps, gap, r, th, 0, .085) + _ring_arcs(gaps, gap, r, th, .915, 1)
    return spec(n, SING, [
        P(INDIGO, _ring_arcs(gaps, gap, r, th), h=.8, round=.03),
        P(INDIGO, _ring_arcs(gaps, gap, r - th * .28, th * .44, .1, .9), h=.4, round=.015, lift=.2, bright=-.2),
        P(BRONZE, ribs, h=.6, round=.012, lift=.3),
        P(BRONZE, tips, h=.8, round=.02, lift=.3),
    ], [("#ff7ad8", lamps), ("#ffffff", [dot(*polar(.5, .5, r - th / 2, k * 120 + c), .003) for k in range(gaps) for c in (51.5, 68.5)]),
        ("#0c1030", [("line", [polar(.5, .5, r - th * .2, k * 120 + 34), polar(.5, .5, r - th * .75, k * 120 + 38)], .0035) for k in range(gaps)])])


def singular_inner(n=416):
    """Anillo interior: cristal del vacío engarzado, más viejo y agrietado (4 huecos de 46°)."""
    r, th, gaps, gap = 200 / 416, 48 / 416, 4, 46
    gems = []
    for k in range(gaps):
        for c in (34, 56):
            a = k * 90 + c
            gems.append(("poly", [polar(.5, .5, r - th * .12, a), polar(.5, .5, r - th / 2, a + 4.5), polar(.5, .5, r - th * .88, a), polar(.5, .5, r - th / 2, a - 4.5)]))
    return spec(n, SING, [
        P(VOID, _ring_arcs(gaps, gap, r, th), h=.8, round=.04, bright=.22),
        P(VGOLD, _ring_arcs(gaps, gap, r, th * .16) + _ring_arcs(gaps, gap, r - th * .84, th * .16), h=.4, round=.01, lift=.2),
        P(VGOLD, _ring_arcs(gaps, gap, r, th, 0, .07) + _ring_arcs(gaps, gap, r, th, .93, 1), h=.6, round=.015, lift=.3),
        P(AMETH, gems, h=.7, round=.02, lift=.4, bright=.1),
    ], [("#b05cff", [("line", [polar(.5, .5, r - th * .3, k * 90 + 43), polar(.5, .5, r - th * .5, k * 90 + 46), polar(.5, .5, r - th * .72, k * 90 + 44)], .006) for k in range(gaps)])])


MAGMA = ["#2a0626", "#5a0f50", "#982083", "#d83cae", "#ff86d6", "#ffe0f6"]


def singular_core(n=176):
    """La singularidad: disco magenta en espiral, anillo de fotones y el agujero negro en el centro."""
    blades = [("poly", [polar(.5, .5, .20, a), polar(.5, .5, .40, a + 14), polar(.5, .5, .485, a + 52), polar(.5, .5, .37, a + 44), polar(.5, .5, .24, a + 40)]) for a in range(0, 360, 60)]
    return spec(n, SING, [
        P(MAGMA, blades, h=.6, round=.05, bright=-.1),
        P(MAGMA, [dot(.5, .5, .33)], h=1, round=.16, lift=.2, bright=.1),
    ], [("#ff86d6", full_ring(.5, .5, .265, .02)), ("#ffffff", full_ring(.5, .5, .225, .03)), ("#000000", [dot(.5, .5, .195)]),
        ("#5a0f50", [arc(.5, .5, .16, .012, 200, 300)])])


DESIGNS = {
    "singular_core": singular_core, "singular_inner": singular_inner, "singular_outer": singular_outer,
    "corsair_a": corsair_a, "corsair_b": corsair_b, "corsair_c": corsair_c,
    "oracle_a": oracle_a, "oracle_b": oracle_b, "oracle_c": oracle_c,
    "forge_a": forge_a, "forge_b": forge_b, "forge_c": forge_c,
}
