"""Ronda 3: Nebulosa limpia, Máquinas con volumen, Titanes como naves."""
import math
from engine import sym
from themes import P, GAS, GAS2, CRYS, GUN, GUN2, TSTEEL, TORANGE, TPLATE, THEMES
from themes_v2 import ep, riv

GUN3 = ["#0e1114", "#1c2228", "#2c343c", "#404a54", "#5c6873", "#8494a0"]
DARK = "#0a0c0e"
LIME, LIME2, LIMED = "#9cff3a", "#e8ffc0", "#4a8a1a"
OR, OR2, ORD = "#ff8a1e", "#ffd070", "#86300a"


def ring_half(cx, cy, rx, ry, ang, th, front, n=20):
    a = math.radians(ang)
    t0, t1 = (0, math.pi) if front else (math.pi, 2 * math.pi)

    def pt(t, rx_, ry_):
        x, y = rx_ * math.cos(t), ry_ * math.sin(t)
        return (cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a))
    outer = [pt(t0 + (t1 - t0) * i / n, rx, ry) for i in range(n + 1)]
    inner = [pt(t1 - (t1 - t0) * i / n, rx - th, ry - th * ry / rx) for i in range(n + 1)]
    return ("poly", outer + inner)


def taper(x0, y0, x1, y1, w0, w1=0.0):
    dx, dy = x1 - x0, y1 - y0
    L = math.hypot(dx, dy) or 1
    nx, ny = -dy / L, dx / L
    return ("poly", [(x0 + nx * w0, y0 + ny * w0), (x1 + nx * w1, y1 + ny * w1), (x1 - nx * w1, y1 - ny * w1), (x0 - nx * w0, y0 - ny * w0)])


def spec(n, base, parts, lights):
    d = dict(base)
    d.update(n=n, parts=parts, lights=lights)
    return d


NEB = dict(outline_color="#1a0a2e", ring="#ff7ad0", dither=0, halo=("#7c3cb0", 3, 110))
MAQ = dict(outline_color="#020403", ring=LIME, bevel=True, dither=.5)
TIT = dict(outline_color="#0a0604", ring=OR, bevel=True, dither=.5)

# ======================= NEBULOSA =======================
dome = [(.5 - .40 * math.cos(t / 12 * math.pi), .44 - .36 * math.sin(t / 12 * math.pi)) for t in range(13)]
neb_a = [
    ("Medusa", "interferidor", spec(60, NEB, [
        P(GAS2, [("line", [(.24, .46), (.18, .64), (.26, .80), (.20, .96)], .035), ("line", [(.36, .48), (.32, .70), (.38, .90)], .035)], mirror=True, h=.3, alpha=170),
        P(GAS, [taper(.44, .46, .40, .86, .05, .02), taper(.56, .46, .60, .82, .05, .02)], h=.6),
        P(GAS, [("poly", dome + [(.86, .48), (.74, .44), (.62, .50), (.5, .44), (.38, .50), (.26, .44), (.14, .48)])], round=.3),
        P(GAS2, [("poly", [(.5 - .26 * math.cos(t / 12 * math.pi), .40 - .22 * math.sin(t / 12 * math.pi)) for t in range(13)])], h=.7, round=.4, lift=.2, alpha=230),
    ], [("#fff0fa", [("ell", (.36, .26, .44, .34)), ("ell", (.56, .26, .64, .34)), ("ell", (.44, .20, .56, .30))]),
        ("#ffa8dc", [("ell", (.46, .32, .54, .40))])])),
    ("Anémona", "succionador", spec(60, NEB, [
        P(GAS2, [taper(.5 + .18 * math.cos(k * math.pi / 4 + .4), .5 + .18 * math.sin(k * math.pi / 4 + .4),
                       .5 + .46 * math.cos(k * math.pi / 4 + .6), .5 + .46 * math.sin(k * math.pi / 4 + .6), .06, .015) for k in range(8)], h=.5),
        P(GAS, [("ell", (.24, .24, .76, .76))], round=.35),
        P(GAS2, [("ell", (.34, .34, .66, .66))], h=.5, lift=.2),
    ], [("#180a26", [("ell", (.40, .40, .60, .60))]), ("#ff7ad0", [("ell", (.44, .44, .56, .56))]), ("#fff0fa", [("ell", (.475, .475, .525, .525))]),
        ("#fff0fa", [("rect", (.39, .46, .41, .48)), ("rect", (.59, .52, .61, .54)), ("rect", (.48, .38, .50, .40)), ("rect", (.50, .60, .52, .62))])])),
    ("Velero de plasma", "fantasma", spec(56, NEB, [
        P(GAS2, [("line", [(.30, .56), (.26, .76), (.32, .96)], .03), ("line", [(.42, .58), (.44, .80), (.40, .98)], .03),
                 ("line", [(.58, .58), (.56, .76), (.62, .94)], .03), ("line", [(.70, .56), (.74, .74), (.68, .90)], .03)], h=.3, alpha=170),
        P(GAS, [("ell", (.16, .30, .84, .62))], round=.35),
        P(GAS2, [("poly", [(.24, .36), (.40, .06), (.56, .12), (.76, .36), (.5, .42)])], h=.6, round=.25, alpha=220),
    ], [("#fff0fa", [("line", [(.34, .30), (.42, .12), (.54, .16), (.68, .32)], .018)]), ("#ffa8dc", [("ell", (.30, .44, .38, .52)), ("ell", (.62, .44, .70, .52))])])),
    ("Medusa caja", "espectro", spec(56, NEB, [
        P(CRYS, [("line", [(.22, .60), (.14, .80), (.20, .98)], .03), ("line", [(.36, .62), (.38, .92)], .03)], mirror=True, h=.3, alpha=170),
        P(CRYS, [("poly", [(.18, .14), (.82, .14), (.86, .62), (.14, .62)])], round=.15, alpha=225),
        P(GAS2, [("poly", [(.34, .24), (.66, .24), (.62, .50), (.38, .50)])], h=.6, lift=.3, round=.2),
    ], [("#fff0fa", [("rect", (.45, .32, .55, .42))]), ("#d8d2ff", [("rect", (.16, .60, .84, .63)), ("rect", (.22, .18, .40, .20))])])),
]
neb_b = [
    ("Astro anillado", "interferidor", spec(60, NEB, [
        P(GAS2, [ring_half(.5, .48, .46, .16, -16, .07, False)], h=.4),
        P(GAS, [("poly", [(.40, .62), (.60, .62), (.64, .98), (.5, .88), (.36, .98)])], h=.4, alpha=170),
        P(GAS, [("ell", (.28, .26, .72, .70))], round=.45),
        P(GAS2, [ring_half(.5, .48, .46, .16, -16, .07, True)], h=.4),
    ], [("#fff0fa", [("ell", (.36, .32, .48, .44))]), ("#d896ee", [("ell", (.52, .52, .62, .60))])])),
    ("Agujero vivo", "succionador", spec(60, NEB, [
        P(GAS, [taper(.5, .5, .5, .02, .07, .02), taper(.5, .5, .5, .98, .07, .02)], h=.4, alpha=160),
        P(GAS2, [ring_half(.5, .5, .44, .20, 18, .14, False)], h=.5),
        P(CRYS, [("ell", (.36, .36, .64, .64))], h=.3),
        P(GAS2, [ring_half(.5, .5, .44, .20, 18, .14, True)], h=.5),
    ], [("#06020c", [("ell", (.40, .40, .60, .60))]), ("#fff0fa", [("rect", (.44, .38, .56, .40))])])),
    ("Cometa", "fantasma", spec(56, NEB, [
        P(GAS, [("poly", [(.26, .30), (.74, .30), (.80, .70), (.64, .98), (.50, .78), (.36, .98), (.20, .70)])], round=.3, alpha=200),
        P(GAS2, [("poly", [(.34, .30), (.66, .30), (.64, .66), (.5, .82), (.36, .66)])], h=.6, round=.3, alpha=225),
        P(GAS2, [("ell", (.30, .06, .70, .46))], h=.9, round=.4, lift=.3),
    ], [("#fff0fa", [("ell", (.38, .12, .62, .36))]), ("#ffffff", [("ell", (.44, .18, .54, .28))])])),
    ("Geoda", "espectro", spec(56, NEB, [
        P(GAS, [("ell", (.06, .50, .94, .94))], round=.35, alpha=210),
        P(CRYS, [("poly", [(.24, .30), (.36, .50), (.32, .78), (.20, .76), (.16, .50)]), ("poly", [(.76, .36), (.84, .56), (.80, .78), (.66, .78), (.64, .54)])], h=.7, round=.08),
        P(CRYS, [("poly", [(.5, .04), (.62, .40), (.58, .80), (.42, .80), (.38, .40)])], round=.08),
        P(GAS2, [("poly", [(.5, .04), (.62, .40), (.5, .46)])], h=.5, bright=.15, round=.08),
    ], [("#fff0fa", [("rect", (.48, .28, .52, .34)), ("rect", (.22, .44, .24, .48))])])),
]

# ======================= MÁQUINAS =======================
vents = lambda x0, y0, x1, k, dy=.04: [("rect", (x0, y0 + j * dy, x1, y0 + j * dy + .015)) for j in range(k)]
maq_a = [
    ("Trazador", "trazador", spec(52, MAQ, [
        P(GUN, [("poly", [(.40, .30), (.06, .70), (.10, .78), (.40, .62)])], mirror=True, h=.6, round=.08),
        P(GUN3, [("poly", [(.40, .36), (.16, .66), (.22, .68), (.40, .56)])], mirror=True, h=.5, round=.08),
        P(GUN2, [("rect", (.34, .72, .46, .92))], mirror=True, h=.7, round=.1),
        P(GUN3, [("poly", sym([(.5, .04), (.40, .24), (.36, .70), (.40, .84), (.5, .86)]))], round=.12),
        P(GUN2, [("poly", [(.5, .40), (.58, .46), (.58, .60), (.5, .66), (.42, .60), (.42, .46)])], h=.9, lift=.3, round=.15),
    ], [(LIME, [("line", [(.36, .44), (.16, .70)], .014)], True), (LIME, [("rect", (.47, .48, .53, .58))]), (LIME2, [("rect", (.48, .50, .52, .54))]),
        (DARK, [("rect", (.36, .88, .44, .93))], True), (LIMED, [("rect", (.37, .90, .43, .93))], True),
        (DARK, vents(.45, .70, .55, 3))])),
    ("Enlazador", "enlazador", spec(56, MAQ, [
        P(GUN, [taper(.5, .5, .5, .06, .05, .04), taper(.5, .5, .12, .74, .05, .04), taper(.5, .5, .88, .74, .05, .04)], h=.6),
        P(GUN3, [("ell", (.42, .00, .58, .14)), ("ell", (.04, .66, .20, .82)), ("ell", (.80, .66, .96, .82))], h=.9),
        P(GUN2, [ep(.5, .5, .30, .30, 0, 6)], round=.15),
        P(GUN3, [ep(.5, .5, .20, .20, 30, 6)], h=.8, lift=.3, round=.15),
    ], [(DARK, [("ell", (.40, .40, .60, .60))]), (LIME, [("ell", (.43, .43, .57, .57))]), (LIME2, [("ell", (.46, .45, .51, .50))]),
        (LIME, [("ell", (.47, .04, .53, .10)), ("ell", (.09, .71, .15, .77)), ("ell", (.85, .71, .91, .77))]),
        (DARK, [("line", [(.30, .38), (.36, .34)], .012), ("line", [(.70, .38), (.64, .34)], .012), ("line", [(.5, .76), (.5, .70)], .012)])])),
    ("Barredor", "barredor", spec(60, MAQ, [
        P(GUN, [("rect", (.06, .44, .30, .56))], mirror=True, h=.6),
        P(GUN3, [("rect", (.04, .36, .12, .64)), ("rect", (.16, .38, .24, .62))], mirror=True, h=.8, round=.1),
        P(GUN2, [("poly", [(.30, .30), (.70, .30), (.78, .50), (.70, .72), (.30, .72), (.22, .50)])], round=.12),
        P(GUN3, [("ell", (.36, .30, .64, .66))], h=1.1, lift=.3),
    ], [(DARK, [("ell", (.40, .34, .60, .58))]), (LIME, [("ell", (.43, .37, .57, .55))]), (LIME2, [("ell", (.46, .39, .52, .45))]),
        (DARK, vents(.06, .40, .10, 6), True), (LIMED, [("rect", (.17, .48, .23, .52))], True),
        (LIME, [("rect", (.30, .66, .34, .70)), ("rect", (.66, .66, .70, .70))])])),
    ("Dron rotor", "nuevo (propuesta)", spec(48, MAQ, [
        P(GUN3, [ring_half(.20, .20, .18, .18, 0, .05, True), ring_half(.20, .20, .18, .18, 0, .05, False),
                 ring_half(.20, .80, .18, .18, 0, .05, True), ring_half(.20, .80, .18, .18, 0, .05, False)], mirror=True, h=.6),
        P(GUN, [taper(.5, .5, .2, .2, .05, .04), taper(.5, .5, .2, .8, .05, .04)], mirror=True, h=.5),
        P(GUN2, [ep(.5, .5, .26, .26, 22.5, 8)], round=.15),
        P(GUN3, [("ell", (.38, .38, .62, .62))], h=1.1, lift=.3),
    ], [(DARK, [("line", [(.10, .14), (.30, .26)], .02), ("line", [(.10, .86), (.30, .74)], .02)], True),
        (LIME, [("ell", (.44, .44, .56, .56))]), (LIME2, [("rect", (.46, .46, .50, .50))])])),
]
maq_b = [
    ("Satélite flecha", "trazador", spec(60, MAQ, [
        P(GUN, [("rect", (.02, .42, .34, .66))], mirror=True, h=.4, round=.05),
        P(GUN3, [("rect", (.30, .50, .40, .58))], mirror=True, h=.5),
        P(GUN3, [("poly", sym([(.5, .04), (.42, .16), (.40, .80), (.44, .92), (.5, .94)]))], round=.15),
        P(GUN2, [("rect", (.39, .30, .61, .38)), ("rect", (.39, .62, .61, .70))], h=.8, lift=.3),
    ], [(DARK, [("rect", (.04, .44, .32, .64))], True),
        ("#1e3a14", [("rect", (.05 + i * .07, .45, .10 + i * .07, .53)) for i in range(4)] + [("rect", (.05 + i * .07, .55, .10 + i * .07, .63)) for i in range(4)], True),
        (LIMED, [("rect", (.05, .45, .07, .47)), ("rect", (.19, .55, .21, .57))], True),
        (LIME, [("rect", (.47, .10, .53, .16))]), (LIME2, [("rect", (.48, .11, .50, .13))]),
        (DARK, [("rect", (.44, .90, .56, .95))]), (LIMED, [("rect", (.46, .92, .54, .95))])])),
    ("Antena parabólica", "enlazador", spec(60, MAQ, [
        P(GUN, [("rect", (.36, .64, .64, .94))], h=.7, round=.1),
        P(GUN3, [("rect", (.24, .74, .36, .90)), ("rect", (.64, .74, .76, .90))], h=.6),
        P(GUN3, [ep(.5, .38, .42, .30)], h=.5, round=.4),
        P(GUN2, [ep(.5, .36, .32, .22)], h=.3, round=.4),
        P(GUN, [("line", [(.24, .48), (.5, .14)], .02), ("line", [(.76, .48), (.5, .14)], .02), ("rect", (.48, .14, .52, .40))], h=.4, lift=.4),
    ], [(LIME, [("ell", (.44, .08, .56, .20))]), (LIME2, [("rect", (.48, .11, .51, .14))]),
        (DARK, [ring_half(.5, .36, .22, .15, 0, .012, True), ring_half(.5, .36, .22, .15, 0, .012, False)]),
        (DARK, vents(.42, .70, .58, 4)), (LIMED, [("rect", (.26, .78, .34, .80)), ("rect", (.66, .78, .74, .80))])])),
    ("Viga láser", "barredor", spec(64, MAQ, [
        P(GUN, [("rect", (.14, .44, .86, .48)), ("rect", (.14, .54, .86, .58))], h=.4),
        P(GUN3, [("rect", (.02, .28, .16, .72))], mirror=True, h=.8, round=.08),
        P(GUN2, [("poly", [(.34, .32), (.66, .32), (.74, .50), (.66, .68), (.34, .68), (.26, .50)])], round=.12),
    ], [(DARK, [("line", [(.16 + i * .06, .48), (.19 + i * .06, .54)], .012) for i in range(3)], True),
        (DARK, vents(.04, .32, .14, 9), True), (LIME, [("rect", (.07, .30, .11, .32))], True),
        (DARK, [("ell", (.40, .38, .60, .62))]), (LIME, [("ell", (.43, .41, .57, .59))]), (LIME2, [("ell", (.46, .43, .52, .49))])])),
    ("Estación nodo", "nuevo (propuesta)", spec(56, MAQ, [
        P(GUN, [("rect", (.02, .40, .26, .60))], mirror=True, h=.4, round=.05),
        P(GUN3, [("rect", (.40, .04, .60, .30)), ("rect", (.40, .70, .60, .96))], h=.8, round=.1),
        P(GUN2, [("ell", (.30, .30, .70, .70))], round=.3),
        P(GUN3, [("ell", (.40, .40, .60, .60))], h=1.0, lift=.3),
    ], [(DARK, [("rect", (.04, .42, .24, .58))], True),
        ("#1e3a14", [("rect", (.05, .43, .11, .49)), ("rect", (.13, .43, .19, .49)), ("rect", (.05, .51, .11, .57)), ("rect", (.13, .51, .19, .57))], True),
        (LIME, [("rect", (.47, .06, .53, .10)), ("rect", (.47, .90, .53, .94))]), (LIME, [("ell", (.46, .46, .54, .54))]),
        (DARK, vents(.43, .14, .57, 3) + vents(.43, .76, .57, 3))])),
]

# ======================= TITANES (naves) =======================
tit_a = [
    ("Acorazado imán", "imán", spec(66, TIT, [
        P(TSTEEL, [("poly", [(.34, .04), (.40, .04), (.42, .40), (.36, .44)])], mirror=True, h=.7, round=.1),
        P(TORANGE, [("rect", (.32, .12, .44, .16)), ("rect", (.33, .22, .43, .26)), ("rect", (.34, .32, .43, .36))], mirror=True, h=.5),
        P(TPLATE, [("poly", [(.34, .56), (.10, .72), (.12, .84), (.34, .80)])], mirror=True, h=.6, round=.08),
        P(TSTEEL, [("poly", sym([(.5, .34), (.36, .40), (.32, .70), (.36, .92), (.5, .96)]))]),
        P(TPLATE, [("poly", sym([(.5, .44), (.42, .48), (.40, .72), (.5, .78)]))], h=.8, lift=.2),
    ], [(OR, [("ell", (.42, .10, .58, .26))]), (OR2, [("ell", (.46, .14, .54, .22))]),
        (OR, [("rect", (.38, .93, .46, .97)), ("rect", (.54, .93, .62, .97))]), ("#2a1a10", riv([(.42, .52), (.42, .66), (.16, .74), (.30, .76)]), True),
        ("#120c08", [("rect", (.47, .56, .53, .70))]), (OR, [("line", [(.12, .80), (.30, .78)], .014)], True)])),
    ("Cañonera abanico", "torreta de abanico", spec(64, TIT, [
        P(TSTEEL, [taper(.5 + .30 * math.sin(a), .40 - .06 * math.cos(a), .5 + .30 * math.sin(a) + .16 * math.sin(a * .6), .40 - .06 * math.cos(a) - .22, .03, .025) for a in (-.9, -.45, 0, .45, .9)], h=.5),
        P(TPLATE, [("poly", [(.18, .34), (.82, .34), (.76, .46), (.24, .46)])], h=.7, round=.1),
        P(TPLATE, [("poly", [(.30, .46), (.04, .56), (.06, .74), (.30, .70)])], mirror=True, h=.6, round=.08),
        P(TSTEEL, [("poly", sym([(.5, .30), (.30, .38), (.26, .82), (.34, .94), (.5, .96)]))]),
        P(TORANGE, [("ell", (.36, .28, .64, .52))], h=1.0, lift=.3),
    ], [(OR2, [("ell", (.46, .36, .54, .44))]), ("#2a1a10", riv([(.10, .60), (.22, .58), (.10, .70), (.30, .74), (.30, .86)]), True),
        (OR, [("rect", (.38, .92, .46, .97))], True), ("#120c08", [("rect", (.40, .60, .60, .64)), ("rect", (.40, .68, .60, .72))])])),
    ("Dreadnought", "guardián", spec(68, TIT, [
        P(TSTEEL, [("poly", sym([(.5, .02), (.38, .12), (.30, .40), (.28, .82), (.34, .94), (.5, .96)]))]),
        P(TPLATE, [("poly", sym([(.5, .10), (.40, .18), (.36, .40), (.5, .42)])), ("rect", (.34, .46, .66, .62))], h=.6, lift=.2),
        P(TORANGE, [("rect", (.22, .50, .30, .76))], mirror=True, h=.6),
        P(TPLATE, [("ell", (.42, .18, .58, .32)), ("ell", (.42, .66, .58, .80))], h=1.0, lift=.4),
        P(TSTEEL, [("rect", (.465, .06, .485, .22)), ("rect", (.515, .06, .535, .22)), ("rect", (.465, .54, .485, .70)), ("rect", (.515, .54, .535, .70))], h=.4, lift=.6),
    ], [("#120c08", [("rect", (.38, .50, .62, .52)), ("rect", (.38, .56, .62, .58))]), (OR2, [("rect", (.48, .48, .52, .50))]),
        (OR, [("rect", (.36, .94, .44, .98)), ("rect", (.56, .94, .64, .98)), ("rect", (.47, .95, .53, .99))]),
        ("#2a1a10", riv([(.33, .30), (.31, .44), (.31, .86), (.25, .54), (.25, .72)]), True)])),
    ("Ariete", "nuevo (propuesta)", spec(64, TIT, [
        P(TSTEEL, [("poly", sym([(.5, .24), (.34, .30), (.30, .80), (.36, .94), (.5, .94)]))]),
        P(TPLATE, [("rect", (.20, .62, .32, .90))], mirror=True, h=.7, round=.1),
        P(TORANGE, [("poly", sym([(.5, .02), (.30, .16), (.18, .34), (.34, .32), (.5, .28)]))], h=.9, round=.1),
        P(TPLATE, [("poly", sym([(.5, .38), (.40, .44), (.40, .74), (.5, .78)]))], h=.8, lift=.3),
    ], [(ORD, [("line", [(.5, .06), (.5, .26)], .012), ("line", [(.30, .22), (.44, .14)], .012), ("line", [(.70, .22), (.56, .14)], .012)]),
        (OR, [("rect", (.22, .88, .30, .93)), ("rect", (.70, .88, .78, .93)), ("rect", (.44, .92, .56, .97))]),
        ("#2a1a10", riv([(.36, .36), (.44, .50), (.44, .66), (.24, .66), (.24, .84)]), True), (OR2, [("rect", (.48, .54, .52, .62))])])),
]
scales = lambda y0, n, x0, x1, dy: [("poly", [(x0, y0 + k * dy), (.5, y0 + k * dy - .04), (x1, y0 + k * dy), (x1 - .02, y0 + k * dy + .05), (.5, y0 + k * dy + .01), (x0 + .02, y0 + k * dy + .05)]) for k in range(n)]
tit_b = [
    ("Arca imán", "imán", spec(66, TIT, [
        P(TSTEEL, [("poly", [(.32, .36), (.22, .14), (.28, .10), (.40, .32)])], mirror=True, h=.6, round=.1),
        P(TSTEEL, [("poly", sym([(.5, .28), (.30, .34), (.16, .58), (.24, .88), (.5, .96)]))], round=.12),
        P(TPLATE, scales(.44, 3, .24, .76, .13), h=.6, lift=.2),
        P(TORANGE, [("poly", [(.20, .70), (.08, .80), (.14, .92), (.26, .86)])], mirror=True, h=.6),
    ], [(ORD, [("ell", (.38, .10, .62, .34))]), (OR, [("ell", (.41, .13, .59, .31))]), (OR2, [("ell", (.46, .18, .54, .26))]),
        (OR, [("rect", (.23, .14, .27, .17))], True), (OR, [("rect", (.44, .92, .56, .97))])])),
    ("Manta artillera", "torreta de abanico", spec(66, TIT, [
        P(TSTEEL, [("poly", [(.5, .20), (.30, .26), (.04, .50), (.10, .60), (.30, .58), (.40, .84), (.5, .90)])], mirror=True, round=.1),
        P(TPLATE, scales(.34, 3, .30, .70, .12), h=.6, lift=.2),
    ], [("#120c08", [("rect", (.5 + dx - .02, .22 + abs(dx) * .6, .5 + dx + .02, .27 + abs(dx) * .6)) for dx in (-.24, -.12, 0, .12, .24)]),
        (OR, [("rect", (.5 + dx - .012, .23 + abs(dx) * .6, .5 + dx + .012, .26 + abs(dx) * .6)) for dx in (-.24, -.12, 0, .12, .24)]),
        (OR, [("line", [(.12, .55), (.30, .54)], .014)], True), (OR, [("rect", (.44, .86, .56, .91))])])),
    ("Arca escudo", "guardián", spec(68, TIT, [
        P(TSTEEL, [("poly", sym([(.5, .16), (.30, .26), (.24, .70), (.32, .92), (.5, .96)]))]),
        P(TPLATE, scales(.10, 3, .14, .86, .09), h=.8, round=.1),
        P(TORANGE, [("poly", [(.24, .56), (.14, .62), (.16, .86), (.26, .82)])], mirror=True, h=.6),
        P(TPLATE, [("ell", (.40, .58, .60, .76))], h=.9, lift=.3),
    ], [(OR2, [("ell", (.46, .64, .54, .70))]), (OR, [("rect", (.36, .92, .44, .97)), ("rect", (.56, .92, .64, .97))]),
        (OR, [("line", [(.30, .14), (.5, .08), (.70, .14)], .012)]), ("#2a1a10", riv([(.30, .44), (.28, .58), (.30, .84)]), True)])),
    ("Lancero", "nuevo (propuesta)", spec(66, TIT, [
        P(TSTEEL, [("poly", [(.40, .60), (.14, .78), (.20, .88), (.40, .80)])], mirror=True, h=.6),
        P(TPLATE, [("poly", sym([(.5, .00), (.46, .30), (.40, .40), (.38, .86), (.44, .96), (.5, .96)]))]),
        P(TORANGE, [ring_half(.5, .78, .22, .12, 0, .06, True), ring_half(.5, .78, .22, .12, 0, .06, False)], h=.6),
        P(TSTEEL, [("poly", sym([(.5, .36), (.44, .42), (.44, .66), (.5, .70)]))], h=.9, lift=.3),
    ], [(OR, [("line", [(.5, .04), (.5, .30)], .015)]), (OR2, [("rect", (.48, .48, .52, .58))]),
        (OR, [("rect", (.44, .94, .56, .98))]), ("#2a1a10", riv([(.42, .78)]), True)])),
]

_base = {t[0]: t for t in THEMES}


def variant(key, title, idea, sprites):
    t = _base[key]
    return (t[0], title, t[2], idea, t[4], t[5], t[6], t[7], sprites)


ROUNDS = {
    "nebulosa-r3": [
        variant("neb", "Nebulosa · Medusas", "Misma idea, sin grano: bordes limpios, cuerpo translúcido y halo suave.", neb_a),
        variant("neb", "Nebulosa · Astros vivos", "Misma idea, sin grano: anillos con volumen, cometa y geoda.", neb_b),
    ],
    "maquinas-r3": [
        variant("maq", "Máquinas · Geométricas", "Módulos con biseles, rejillas, núcleos y propulsores.", maq_a),
        variant("maq", "Máquinas · Satélites", "Paneles solares con celdas, antenas y vigas con volumen.", maq_b),
    ],
    "titanes-r3": [
        variant("tit", "Titanes · Acorazados", "Naves de guerra pesadas: torretas, cubiertas y motores.", tit_a),
        variant("tit", "Titanes · Arcas antiguas", "Naves curvas con escamas de blindaje y luces de forja.", tit_b),
    ],
}
