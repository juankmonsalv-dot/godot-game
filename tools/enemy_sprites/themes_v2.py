"""Iteraciones 2 y 3 de Nebulosa, Máquinas y Titanes."""
import math
from engine import sym
from themes import (P, CUT, GAS, GAS2, CRYS, GUN, GUN2, TSTEEL, TORANGE, TPLATE, THEMES)

STONE = ["#141010", "#2a2220", "#403632", "#5a4c46", "#76665c", "#968474"]
VOIDP = ["#06020c", "#0e0618", "#180a26", "#240e36", "#321448", "#44205c"]


def ep(cx, cy, rx, ry, ang=0.0, n=28):
    a = math.radians(ang)
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        x, y = rx * math.cos(t), ry * math.sin(t)
        pts.append((cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)))
    return ("poly", pts)


NEB = dict(outline=False, soft=True, ring="#ff7ad0", ring_dither=True)
MAQ = dict(outline_color="#020403", ring="#9cff3a")
TIT = dict(outline_color="#0a0604", ring="#ff8a1e")
LAVA, LAVA2 = "#ff8a1e", "#ffd070"
DARKG = "#0c0e10"


def spec(n, base, parts, lights):
    d = dict(base)
    d.update(n=n, parts=parts, lights=lights)
    return d


# ---------------- Nebulosa V2: medusas de plasma ----------------
neb2 = [
    ("Medusa", "interferidor", spec(52, NEB, [
        P(GAS2, [("line", [(.26, .44), (.20, .62), (.28, .80), (.22, .96)], .05), ("line", [(.40, .46), (.44, .66), (.36, .84), (.40, .98)], .05)], mirror=True, h=.4),
        P(GAS, [("poly", [(.12, .46)] + [(.5 - .38 * math.cos(t / 10 * math.pi), .46 - .38 * math.sin(t / 10 * math.pi)) for t in range(11)] + [(.88, .46), (.78, .52), (.66, .46), (.5, .52), (.34, .46), (.22, .52)])], round=.3),
        P(GAS2, [("ell", (.34, .18, .66, .42))], h=.6, round=.4, lift=.3),
    ], [("#fff0fa", [("ell", (.42, .24, .50, .32)), ("ell", (.52, .30, .58, .36))]),
        ("#ffa8dc", [("rect", (.16, .44, .84, .46))])])),
    ("Anémona", "succionador", spec(52, NEB, [
        P(GAS2, [("line", [(.5, .5), (.5 + .44 * math.cos(k * math.pi / 4 + .3), .5 + .44 * math.sin(k * math.pi / 4 + .3))], .07) for k in range(8)], h=.4),
        P(GAS, [("ell", (.22, .22, .78, .78))], round=.3),
    ], [("#180a26", [("ell", (.38, .38, .62, .62))]), ("#ff7ad0", [("ell", (.42, .42, .58, .58))]), ("#fff0fa", [("ell", (.47, .47, .53, .53))]),
        ("#ffa8dc", [("ell", (.06, .40, .12, .46)), ("ell", (.84, .70, .90, .76)), ("ell", (.60, .04, .66, .10))])])),
    ("Sifonóforo", "fantasma", spec(48, NEB, [
        P(GAS2, [("line", [(.5, .70), (.56, .84), (.48, .98)], .05)], h=.3),
        P(GAS, [("ell", (.38, .54, .62, .74))], round=.35),
        P(GAS, [("ell", (.32, .32, .68, .58))], round=.35),
        P(GAS, [("ell", (.26, .04, .74, .40))], round=.35),
    ], [("#fff0fa", [("ell", (.38, .16, .46, .24)), ("ell", (.54, .16, .62, .24))]), ("#ffa8dc", [("ell", (.46, .42, .54, .48)), ("ell", (.47, .60, .53, .66))])])),
    ("Medusa caja", "espectro", spec(48, NEB, [
        P(CRYS, [("line", [(.24, .56), (.16, .78), (.22, .96)], .05), ("line", [(.40, .58), (.42, .90)], .05)], mirror=True, h=.4),
        P(CRYS, [("poly", [(.20, .12), (.80, .12), (.84, .58), (.16, .58)])], round=.15),
        P(GAS2, [("poly", [(.34, .22), (.66, .22), (.62, .46), (.38, .46)])], h=.6, lift=.3, round=.2),
    ], [("#fff0fa", [("rect", (.46, .30, .54, .38))]), ("#d8d2ff", [("rect", (.18, .56, .82, .58))])])),
]

# ---------------- Nebulosa V3: astros vivos ----------------
neb3 = [
    ("Astro anillado", "interferidor", spec(56, NEB, [
        P(GAS, [("poly", [(.40, .56), (.60, .56), (.66, .98), (.5, .86), (.34, .98)])], h=.3, round=.3),
        P(GAS2, [ep(.5, .42, .46, .14, -18)], h=.4, round=.2),
        CUT([ep(.5, .42, .34, .08, -18)]),
        P(GAS, [("ell", (.30, .22, .70, .62))], round=.4),
    ], [("#fff0fa", [("ell", (.40, .30, .52, .42))]),
        ("#e66ab8", [("line", ep(.5, .42, .40, .11, -18, 40)[1][:21], .05)])])),
    ("Agujero vivo", "succionador", spec(56, NEB, [
        P(GAS, [("line", [(.5, .5), (.80, .30), (.88, .62)], .08), ("line", [(.5, .5), (.20, .70), (.12, .38)], .08)], h=.4),
        P(GAS2, [ep(.5, .5, .32, .22, 20)], round=.3),
    ], [("#06020c", [("ell", (.38, .38, .62, .62))]), ("#fff0fa", [("rect", (.36, .36, .40, .40)), ("rect", (.62, .58, .65, .61))])])),
    ("Cometa", "fantasma", spec(52, NEB, [
        P(GAS, [("poly", [(.34, .34), (.66, .34), (.78, .70), (.60, .98), (.52, .80), (.42, .96), (.30, .76), (.18, .90), (.22, .60)])], round=.25),
        P(GAS2, [("ell", (.30, .06, .70, .46))], h=.8, round=.4, lift=.2),
    ], [("#fff0fa", [("ell", (.40, .14, .60, .34))]), ("#ffffff", [("ell", (.46, .20, .54, .28))])])),
    ("Geoda", "espectro", spec(52, dict(NEB, soft=True), [
        P(GAS, [("ell", (.08, .46, .92, .94))], round=.3),
        P(CRYS, [("poly", [(.5, .04), (.62, .40), (.56, .76), (.44, .76), (.38, .40)])], round=.08),
        P(CRYS, [("poly", [(.26, .26), (.38, .50), (.34, .76), (.22, .74), (.18, .50)]), ("poly", [(.76, .32), (.82, .54), (.78, .76), (.66, .76), (.64, .52)])], h=.7, round=.08),
        P(GAS2, [("poly", [(.5, .04), (.62, .40), (.5, .44)])], h=.5, bright=.15, round=.08, lift=.4),
    ], [("#fff0fa", [("rect", (.48, .30, .52, .34))])])),
]

# ---------------- Máquinas V2: insectos mecánicos ----------------
legs = lambda ys, x0, x1, w: [("line", [(x0, y), (x1, y - .08), (x1 + (x1 - x0) * .35, y + .06)], w) for y in ys]
maq2 = [
    ("Hormiga", "trazador", spec(44, MAQ, [
        P(GUN, legs((.40, .52, .64), .42, .18, .045) + [("line", [(.44, .14), (.36, .02)], .04)], mirror=True, h=.3),
        P(GUN2, [("ell", (.34, .60, .66, .94))]),
        P(GUN2, [("ell", (.38, .36, .62, .62))]),
        P(GUN, [("ell", (.36, .08, .64, .36))], h=1.1),
    ], [("#9cff3a", [("rect", (.38, .18, .44, .24))], True), ("#4a8a1a", [("rect", (.47, .66, .53, .88))]),
        ("#e8ffc0", [("rect", (.48, .44, .52, .54))])])),
    ("Araña", "enlazador", spec(52, MAQ, [
        P(GUN, [("line", [(.40, .44), (.14, .26), (.06, .44)], .045), ("line", [(.38, .52), (.10, .50), (.04, .66)], .045),
                ("line", [(.40, .60), (.14, .72), (.10, .90)], .045), ("line", [(.44, .66), (.28, .86), (.30, .98)], .045)], mirror=True, h=.3),
        P(GUN2, [("ell", (.30, .40, .70, .86))]),
        P(GUN, [("ell", (.36, .16, .64, .46))], h=1.1),
        P(GUN, [("rect", (.47, .02, .53, .20))], h=.4),
    ], [("#9cff3a", [("rect", (.40, .26, .45, .31)), ("rect", (.55, .26, .60, .31)), ("rect", (.44, .34, .48, .38)), ("rect", (.52, .34, .56, .38)), ("rect", (.47, .02, .53, .06))]),
        ("#4a8a1a", [("poly", [(.5, .52), (.58, .64), (.5, .76), (.42, .64)])])])),
    ("Mantis", "barredor", spec(56, MAQ, [
        P(GUN, legs((.62, .74), .44, .24, .04), mirror=True, h=.3),
        P(GUN2, [("poly", [(.40, .26), (.10, .30), (.04, .08), (.14, .20), (.40, .20)])], mirror=True, h=.6, round=.1),
        P(GUN2, [("poly", sym([(.5, .30), (.42, .40), (.40, .70), (.44, .96), (.5, .98)]))]),
        P(GUN, [("poly", sym([(.5, .06), (.34, .16), (.40, .30), (.5, .32)]))], h=1.1),
    ], [("#0a120a", [("ell", (.42, .12, .58, .26))]), ("#9cff3a", [("ell", (.45, .15, .55, .23))]),
        ("#e8ffc0", [("rect", (.12, .10, .14, .12)), ("rect", (.86, .10, .88, .12))]), ("#4a8a1a", [("rect", (.48, .44, .52, .86))])])),
    ("Escarabajo", "nuevo (propuesta)", spec(40, MAQ, [
        P(GUN, legs((.40, .58, .76), .40, .16, .05), mirror=True, h=.3),
        P(GUN2, [("ell", (.22, .24, .78, .94))]),
        P(GUN, [("ell", (.34, .06, .66, .30))], h=.8),
    ], [("#9cff3a", [("rect", (.485, .30, .515, .90))]), ("#e8ffc0", [("rect", (.40, .14, .46, .20)), ("rect", (.54, .14, .60, .20))]),
        ("#4a8a1a", [("rect", (.30, .50, .36, .56)), ("rect", (.64, .50, .70, .56))])])),
]

# ---------------- Máquinas V3: satélites rebeldes ----------------
grid = lambda x0, y0, x1, y1, nx, ny: [("rect", (x0 + (x1 - x0) * i / nx - .006, y0, x0 + (x1 - x0) * i / nx + .006, y1)) for i in range(1, nx)] + \
                                       [("rect", (x0, y0 + (y1 - y0) * j / ny - .006, x1, y0 + (y1 - y0) * j / ny + .006)) for j in range(1, ny)]
maq3 = [
    ("Satélite flecha", "trazador", spec(52, MAQ, [
        P(GUN2, [("rect", (.04, .44, .36, .68))], mirror=True, h=.3, round=.05),
        P(GUN, [("rect", (.36, .54, .64, .58))], h=.3),
        P(GUN, [("poly", sym([(.5, .06), (.38, .30), (.38, .86), (.5, .92)]))]),
    ], [(DARKG, grid(.04, .44, .36, .68, 4, 2), True), ("#9cff3a", [("rect", (.46, .22, .54, .30))]), ("#4a8a1a", [("rect", (.42, .88, .58, .92))]),
        ("#9cff3a", [("rect", (.20, .44, .22, .46))], True)])),
    ("Antena parabólica", "enlazador", spec(52, MAQ, [
        P(GUN, [("rect", (.40, .62, .60, .92))], h=.6),
        P(GUN2, [ep(.5, .42, .40, .26)], h=.6, round=.35),
        CUT([ep(.5, .30, .32, .14)]),
        P(GUN, [("rect", (.47, .10, .53, .42))], h=.4),
    ], [("#9cff3a", [("ell", (.44, .06, .56, .16))]), ("#e8ffc0", [("rect", (.48, .08, .52, .12))]), ("#4a8a1a", [("rect", (.44, .72, .56, .76))])])),
    ("Viga láser", "barredor", spec(60, MAQ, [
        P(GUN2, [("rect", (.02, .30, .16, .70))], mirror=True, h=.3),
        P(GUN, [("rect", (.14, .44, .86, .56))], h=.5),
        P(GUN2, [("poly", [(.36, .34), (.64, .34), (.72, .50), (.64, .66), (.36, .66), (.28, .50)])]),
    ], [(DARKG, [("line", [(.16, .55), (.22, .45), (.28, .55)], .012), ("line", [(.72, .55), (.78, .45), (.84, .55)], .012)] + grid(.02, .30, .16, .70, 2, 4), True),
        ("#0a120a", [("ell", (.42, .40, .58, .60))]), ("#9cff3a", [("ell", (.45, .43, .55, .57))]), ("#e8ffc0", [("rect", (.48, .46, .52, .50))])])),
    ("Cubesat", "nuevo (propuesta)", spec(40, MAQ, [
        P(GUN, [("line", [(.30, .30), (.06, .06)], .04), ("line", [(.30, .70), (.04, .84)], .04)], mirror=True, h=.3),
        P(GUN2, [("rect", (.26, .26, .74, .74))], round=.1),
    ], [(DARKG, grid(.26, .26, .74, .74, 3, 3)), ("#9cff3a", [("rect", (.44, .44, .56, .56)), ("rect", (.04, .04, .10, .10))], True)])),
]

# ---------------- Titanes V2: gólems antiguos ----------------
crack = lambda pts: ("line", pts, .025)
tit2 = [
    ("Gólem imán", "imán", spec(64, TIT, [
        P(STONE, [("ell", (.10, .06, .34, .30)), ("ell", (.14, .28, .34, .56))], mirror=True, h=.9, round=.3),
        P(STONE, [("poly", sym([(.5, .30), (.30, .40), (.24, .70), (.34, .92), (.5, .96)]))]),
        P(STONE, [("ell", (.40, .78, .60, .98))], h=.7),
    ], [(LAVA, [("ell", (.38, .48, .62, .72))]), (LAVA2, [("ell", (.45, .55, .55, .65))]),
        (LAVA, [crack([(.18, .14), (.24, .20), (.22, .26)]), crack([(.30, .62), (.36, .70)])], True),
        ("#2a1010", [("ell", (.42, .50, .58, .70))]), (LAVA2, [("ell", (.47, .57, .53, .63))])])),
    ("Ídolo", "torreta de abanico", spec(60, TIT, [
        P(STONE, [("rect", (.47, .04, .53, .30)), ("line", [(.40, .36), (.18, .10)], .06), ("line", [(.60, .36), (.82, .10)], .06),
                  ("line", [(.34, .44), (.06, .30)], .06), ("line", [(.66, .44), (.94, .30)], .06)], h=.4),
        P(STONE, [("poly", sym([(.5, .24), (.26, .30), (.18, .60), (.30, .92), (.5, .96)]))], round=.12),
    ], [("#1a1010", [("poly", [(.32, .46), (.46, .50), (.32, .56)]), ("poly", [(.68, .46), (.54, .50), (.68, .56)]), ("rect", (.36, .72, .64, .80))]),
        (LAVA, [("poly", [(.34, .48), (.42, .50), (.34, .54)]), ("poly", [(.66, .48), (.58, .50), (.66, .54)]), ("rect", (.40, .74, .60, .78))]),
        (LAVA2, [("rect", (.47, .05, .53, .08))]), (LAVA, [crack([(.5, .30), (.47, .38), (.52, .44)])])])),
    ("Gólem escudo", "guardián", spec(64, TIT, [
        P(STONE, [("ell", (.10, .44, .34, .70)), ("ell", (.34, .62, .66, .96))], mirror=True, h=.8, round=.3),
        P(STONE, [("ell", (.40, .40, .60, .58))], h=.9),
        P(TPLATE, [("poly", [(.12, .08), (.88, .08), (.92, .34), (.5, .42), (.08, .34)])], h=.7, round=.1),
    ], [(LAVA, [crack([(.30, .12), (.36, .22), (.32, .32)]), crack([(.66, .14), (.62, .24), (.70, .30)]), crack([(.5, .70), (.46, .80), (.52, .90)])]),
        (LAVA2, [("rect", (.46, .46, .54, .52))]), ("#3a2a20", [("rect", (.46, .16, .54, .30))])])),
    ("Cuerno", "nuevo (propuesta)", spec(56, TIT, [
        P(STONE, [("ell", (.22, .40, .78, .96))]),
        P(STONE, [("poly", sym([(.5, .02), (.40, .20), (.26, .46), (.5, .52)]))], h=.9, round=.1, bright=.08),
    ], [(LAVA, [crack([(.5, .10), (.47, .24), (.52, .36), (.48, .48)]), crack([(.36, .60), (.42, .72), (.38, .84)]), crack([(.66, .58), (.60, .70)])]),
        (LAVA2, [("rect", (.47, .80, .53, .86))])])),
]

# ---------------- Titanes V3: acorazados industriales ----------------
riv = lambda pts: [("rect", (x - .012, y - .012, x + .012, y + .012)) for x, y in pts]
tit3 = [
    ("Grúa magnética", "imán", spec(64, TIT, [
        P(TSTEEL, [("line", [(.36, .54), (.30, .26)], .05), ("line", [(.64, .54), (.70, .26)], .05)], h=.4),
        P(TORANGE, [ep(.5, .20, .28, .16)], round=.3),
        P(TPLATE, [("rect", (.28, .50, .72, .94))], h=.8, round=.1),
        P(TSTEEL, [("rect", (.36, .60, .46, .74)), ("rect", (.54, .60, .64, .74))], h=.6),
    ], [("#2a1a10", [ep(.5, .20, .18, .09)]), (LAVA2, [ep(.5, .20, .10, .05)]), ("#120c08", [("rect", (.37, .60, .45, .63)), ("rect", (.55, .60, .63, .63))]),
        ("#2a1a10", riv([(.31, .54), (.69, .54), (.31, .90), (.69, .90)]))])),
    ("Zigurat", "torreta de abanico", spec(60, TIT, [
        P(TSTEEL, [("rect", (.47, .04, .53, .30)), ("line", [(.40, .30), (.20, .08)], .06), ("line", [(.60, .30), (.80, .08)], .06),
                   ("line", [(.32, .36), (.06, .24)], .06), ("line", [(.68, .36), (.94, .24)], .06)], h=.4),
        P(TPLATE, [("rect", (.12, .30, .88, .94))], h=.6, round=.06),
        P(TSTEEL, [("rect", (.22, .40, .78, .86))], h=.8, round=.06),
        P(TORANGE, [("rect", (.34, .50, .66, .76))], h=1.0, round=.08),
    ], [(LAVA2, [("rect", (.46, .58, .54, .66))]), ("#2a1a10", riv([(.16, .34), (.84, .34), (.16, .90), (.84, .90), (.26, .44), (.74, .44), (.26, .82), (.74, .82)]))])),
    ("Acorazado", "guardián", spec(64, TIT, [
        P(TSTEEL, [("poly", sym([(.5, .04), (.34, .16), (.28, .50), (.30, .92), (.5, .96)]))]),
        P(TORANGE, [("rect", (.26, .40, .34, .62)), ("rect", (.66, .40, .74, .62))], h=.6),
        P(TPLATE, [("ell", (.38, .18, .62, .38)), ("ell", (.38, .56, .62, .76))], h=.9),
        P(TSTEEL, [("rect", (.47, .06, .53, .26)), ("rect", (.47, .44, .53, .64))], h=.5, lift=.3),
        P(TPLATE, [("rect", (.40, .80, .48, .90)), ("rect", (.52, .80, .60, .90))], h=.6),
    ], [("#120c08", [("rect", (.41, .80, .47, .83)), ("rect", (.53, .80, .59, .83))]), ("#5a5048", [("ell", (.40, .70, .46, .76)), ("ell", (.55, .66, .61, .72))]),
        (LAVA, [("rect", (.36, .93, .64, .96))])])),
    ("Taladro", "nuevo (propuesta)", spec(56, TIT, [
        P(TPLATE, [("rect", (.24, .46, .76, .92))], round=.08),
        P(TORANGE, [("poly", [(.5, .02), (.70, .46), (.30, .46)])], h=.9, round=.1),
    ], [("#86300a", [("line", [(.34, .40), (.62, .30)], .03), ("line", [(.40, .26), (.58, .18)], .03), ("line", [(.45, .14), (.54, .10)], .025)]),
        ("#2a1a10", riv([(.30, .52), (.70, .52), (.30, .86), (.70, .86)])), ("#120c08", [("rect", (.38, .58, .62, .66))]),
        (LAVA, [("rect", (.36, .90, .46, .96)), ("rect", (.54, .90, .64, .96))])])),
]

_base = {t[0]: t for t in THEMES}


def variant(key, title, idea, sprites):
    t = _base[key]
    return (t[0], title, t[2], idea, t[4], t[5], t[6], t[7], sprites)


ROUNDS = {
    "nebulosa": [
        variant("neb", "Nebulosa · V1", "La anterior: manchas de gas.", _base["neb"][8]),
        variant("neb", "Nebulosa · V2 Medusas", "Medusas de plasma: campana, cintas que cuelgan y órganos que brillan.", neb2),
        variant("neb", "Nebulosa · V3 Astros vivos", "Astros con vida: anillos, cometas, agujero negro y cristales en una nube.", neb3),
    ],
    "maquinas": [
        variant("maq", "Máquinas · V1", "La anterior: módulos geométricos.", _base["maq"][8]),
        variant("maq", "Máquinas · V2 Insectos", "Insectos mecánicos: patas, segmentos y ojos lima.", maq2),
        variant("maq", "Máquinas · V3 Satélites", "Satélites rebeldes: paneles solares, antenas y vigas.", maq3),
    ],
    "titanes": [
        variant("tit", "Titanes · V1", "La anterior: bloques de acero y placas.", _base["tit"][8]),
        variant("tit", "Titanes · V2 Gólems", "Gólems antiguos de piedra con grietas de lava.", tit2),
        variant("tit", "Titanes · V3 Acorazados", "Acorazados industriales: torres, chimeneas y remaches.", tit3),
    ],
}
