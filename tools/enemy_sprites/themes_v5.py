"""Ronda 5 (2026-12-22): 12 enemigos nuevos, dos opciones de sprite cada uno (A y B).

Sin ojos ni bocas (pedido de Juan). Huecos cubiertos: Piratas, Criaturas y Derrelictos primero.
"""
import math

from themes import (BELLY, BRASS, CHITIN, FLESH, GOLD, HULK, IRON, P, CUT, RUST, RUSTD, SAIL, STEELB, VEIL, VGOLD, VOID,
                    WHITE, WOOD)
from themes_v3 import spec, taper
from engine import sym

PIR = dict(outline_color="#120804", ring="#ff9a2e", bevel=True, dither=.5)
CRI = dict(outline_color="#12040e", ring="#c6e832", bevel=True, dither=.6)
DER = dict(outline_color="#08090b", ring="#e83a3a", bevel=True, dither=.6)
ORD = dict(outline_color="#0a1022", ring="#7aa8ff", bevel=True, dither=.4)
CUL = dict(outline_color="#000000", ring="#b05cff", bevel=True, dither=.5)

FIRE, FIRE2 = "#ff9a2e", "#ffe070"
ACID, ACID2 = "#d4f040", "#fbffd0"
RED, RED2 = "#ff3a30", "#ffd8c8"
BLUE, GOLDL = "#9cc8ff", "#ffe070"
VIO, VIO2 = "#b05cff", "#e8d8ff"


def polar(cx, cy, r, deg):
    a = math.radians(deg)
    return (cx + r * math.cos(a), cy + r * math.sin(a))


def disc(cx, cy, r):
    return ("ell", (cx - r, cy - r, cx + r, cy + r))


def ngon(cx, cy, r, k, rot=0.0):
    return ("poly", [polar(cx, cy, r, rot + 360.0 * i / k) for i in range(k)])


def spike(cx, cy, r0, r1, deg, w):
    x0, y0 = polar(cx, cy, r0, deg)
    x1, y1 = polar(cx, cy, r1, deg)
    return taper(x0, y0, x1, y1, w, .004)


def dots(points, r=.012):
    return [disc(x, y, r) for x, y in points]


def planks(xs, y0, y1, w=.010):
    return [("line", [(x, y0), (x, y1)], w) for x in xs]


# ================= PIRATAS =================
# Abordador: garfio en la proa.
boarder_a = spec(72, PIR, [
    P(SAIL, [("poly", [(.40, .40), (.10, .58), (.06, .80), (.22, .74), (.38, .78)])], mirror=True, h=.4, round=.3),
    P(IRON, [("line", [(.40, .44), (.10, .60)], .022), ("line", [(.40, .60), (.09, .76)], .018)], mirror=True, h=.3),
    P(WOOD, [("poly", sym([(.5, .28), (.40, .36), (.34, .54), (.36, .82), (.42, .94), (.5, .96)]))]),
    P(WOOD, [("poly", sym([(.5, .40), (.44, .46), (.41, .60), (.43, .84), (.5, .88)]))], h=.5, lift=.2, bright=.14),
    P(BRASS, [disc(.5, .60, .075)], h=.6, lift=.4),
    P(IRON, [disc(.5, .60, .045)], h=.4, lift=.6),
    P(IRON, [("rect", (.475, .16, .525, .42))], h=.6, lift=.3),
    P(BRASS, [("poly", [(.5, .02), (.545, .16), (.5, .20), (.455, .16)]),
              ("poly", [(.46, .17), (.30, .19), (.235, .04), (.29, .13), (.46, .11)]),
              ("poly", [(.54, .17), (.70, .19), (.765, .04), (.71, .13), (.54, .11)])], h=.7, lift=.5, round=.1),
], [("#1a0c06", planks([.42, .47, .53, .58], .68, .84, .008)),
    ("#1a1214", dots([(.39, .56), (.61, .56), (.38, .68), (.62, .68), (.39, .80), (.61, .80)])),
    (FIRE, [("rect", (.43, .92, .47, .97)), ("rect", (.53, .92, .57, .97))]), (FIRE2, [disc(.5, .60, .014)])])

boarder_b = spec(72, PIR, [
    P(IRON, [("line", [(.30, .52), (.16, .34), (.18, .16)], .05)], mirror=True, h=.6),
    P(BRASS, [("poly", [(.11, .20), (.13, .05), (.26, .01), (.33, .09), (.23, .09), (.20, .20)])], mirror=True, h=.7, lift=.3, round=.1),
    P(RUST, [("rect", (.18, .60, .30, .86))], mirror=True, h=.7, round=.1),
    P(WOOD, [("poly", sym([(.5, .30), (.32, .42), (.26, .60), (.28, .84), (.38, .94), (.5, .95)]))]),
    P(IRON, [("poly", sym([(.5, .24), (.34, .36), (.32, .46), (.5, .40)]))], h=.6, lift=.3, round=.1),
    P(SAIL, [("poly", sym([(.5, .50), (.38, .54), (.36, .76), (.5, .80)]))], h=.4, lift=.3),
    P(RUST, [("rect", (.42, .60, .58, .68))], h=.4, lift=.4),
], [("#1a1214", [("line", [(.44, .58), (.56, .72)], .022), ("line", [(.56, .58), (.44, .72)], .022)]),
    ("#1a0c06", planks([.33, .67], .50, .86, .010)), (BRASS[4], dots([(.40, .40), (.5, .35), (.60, .40), (.16, .34), (.84, .34)])),
    (FIRE, [("rect", (.20, .84, .28, .89)), ("rect", (.72, .84, .80, .89)), ("rect", (.42, .92, .58, .97))]),
    (FIRE2, [("rect", (.46, .93, .54, .96))])])

# Cañonero: cañones por las dos bandas.
broadsider_a = spec(84, PIR, [
    P(IRON, [("rect", (.10, y, .34, y + .05)) for y in (.32, .44, .56, .68)], mirror=True, h=.7),
    P(BRASS, [("rect", (.08, y - .008, .12, y + .058)) for y in (.32, .44, .56, .68)], mirror=True, h=.6, lift=.2),
    P(WOOD, [("poly", sym([(.5, .04), (.40, .14), (.30, .32), (.28, .74), (.34, .92), (.5, .95)]))]),
    P(WOOD, [("poly", sym([(.5, .14), (.43, .22), (.38, .36), (.37, .72), (.41, .86), (.5, .88)]))], h=.4, lift=.2, bright=.16),
    P(RUST, [("rect", (.36, .78, .64, .90))], h=.6, lift=.4, round=.1),
    P(SAIL, [("poly", [(.22, .28), (.78, .28), (.73, .37), (.27, .37)]), ("poly", [(.19, .52), (.81, .52), (.76, .63), (.24, .63)])],
      h=.45, lift=.5, round=.3),
    P(IRON, [("rect", (.488, .10, .512, .76))], h=.3, lift=.7),
], [("#1a0c06", planks([.42, .46, .54, .58], .40, .50, .008)), ("#1a1214", [("poly", [(.42, .54), (.58, .54), (.5, .62)])]),
    ("#f2ead8", [("line", [(.46, .555), (.54, .595)], .010), ("line", [(.54, .555), (.46, .595)], .010)]),
    (FIRE2, [("rect", (.40, .82, .44, .86)), ("rect", (.48, .82, .52, .86)), ("rect", (.56, .82, .60, .86))]),
    (FIRE, [("rect", (.40, .93, .60, .97))])])

broadsider_b = spec(84, PIR, [
    P(RUST, [("poly", [(.34, .24), (.12, .36), (.10, .74), (.34, .84)])], mirror=True, h=.7, round=.1),
    P(IRON, [("rect", (.02, y, .20, y + .075)) for y in (.40, .53, .66)], mirror=True, h=.9, lift=.2),
    P(BRASS, [("rect", (.155, y - .008, .185, y + .083)) for y in (.40, .53, .66)], mirror=True, h=.4, lift=.6),
    P(WOOD, [("poly", sym([(.5, .06), (.38, .22), (.32, .40), (.32, .80), (.40, .94), (.5, .95)]))]),
    P(IRON, [("poly", sym([(.5, .03), (.40, .16), (.38, .26), (.5, .20)]))], h=.7, lift=.3, round=.1),
    P(BRASS, [("rect", (.36, .34, .64, .38)), ("rect", (.36, .78, .64, .82))], h=.4, lift=.3),
    P(RUST, [("rect", (.40, .44, .60, .72))], h=.6, lift=.4, round=.1),
    P(IRON, [("rect", (.44, .48, .56, .68))], h=.3, lift=.5),
], [("#1a1214", dots([(.16, .36), (.28, .30), (.28, .78), (.84, .36), (.72, .30), (.72, .78)])),
    ("#0a0504", [disc(.025, y + .037, .014) for y in (.40, .53, .66)] + [disc(.975, y + .037, .014) for y in (.40, .53, .66)]),
    (FIRE, [("rect", (.46, y, .54, y + .022)) for y in (.50, .56, .62)]), (BRASS[5], dots([(.38, .36), (.62, .36), (.38, .80), (.62, .80)], .009)),
    (FIRE, [("rect", (.36, .92, .44, .97)), ("rect", (.56, .92, .64, .97))]), (FIRE2, [("rect", (.385, .93, .415, .96)), ("rect", (.585, .93, .615, .96))])])

# Polvorin: barril con mecha.
powder_keg_a = spec(56, PIR, [
    P(IRON, [("rect", (.10, .44, .26, .52)), ("rect", (.10, .64, .26, .72))], mirror=True, h=.5),
    P(RUST, [("ell", (.04, .38, .18, .80))], mirror=True, h=.8),
    P(WOOD, [("poly", sym([(.5, .16), (.32, .18), (.22, .36), (.20, .56), (.24, .78), (.33, .92), (.5, .93)]))], round=.3),
    P(IRON, [("poly", sym([(.5, .28), (.26, .28), (.23, .36), (.5, .36)])), ("poly", sym([(.5, .72), (.23, .72), (.26, .80), (.5, .80)]))],
      h=.4, lift=.4),
    P(BRASS, [("rect", (.44, .08, .56, .20))], h=.7, lift=.3),
], [("#1a0c06", planks([.33, .42, .58, .67], .39, .70, .012)), ("#1a1214", [("poly", [(.5, .42), (.61, .64), (.39, .64)])]),
    (FIRE, [("poly", [(.5, .47), (.565, .62), (.435, .62)])]), ("#1a1214", [("rect", (.49, .51, .51, .57)), ("rect", (.49, .585, .51, .605))]),
    ("#c8b089", [("line", [(.5, .10), (.56, .05), (.63, .06)], .022)]), (FIRE, [disc(.66, .06, .040)]), (FIRE2, [disc(.66, .06, .020)]),
    (BRASS[4], dots([(.30, .32), (.40, .32), (.60, .32), (.70, .32), (.30, .76), (.40, .76), (.60, .76), (.70, .76)], .011))])

powder_keg_b = spec(60, PIR, [
    P(WOOD, [("poly", sym([(.5, .06), (.40, .16), (.34, .40), (.34, .84), (.42, .94), (.5, .95)]))]),
    P(IRON, [("rect", (.10, .30, .90, .34)), ("rect", (.10, .62, .90, .66))], h=.4),
    P(RUST, [("ell", (.06, .20, .32, .46)), ("ell", (.06, .52, .32, .78))], mirror=True, h=1.0, round=.35),
    P(RUST, [("ell", (.36, .34, .64, .62))], h=1.0, lift=.2, round=.35),
    P(BRASS, [("rect", (.17, .20, .21, .46)), ("rect", (.17, .52, .21, .78))], mirror=True, h=.2, lift=.9),
    P(BRASS, [("rect", (.36, .46, .64, .50))], h=.2, lift=1.2),
], [("#e6d6b0", [("line", [(.5, .48), (.42, .56), (.5, .68), (.45, .78)], .018)]), (FIRE, [disc(.45, .80, .035)]), (FIRE2, [disc(.45, .80, .017)]),
    ("#1a1214", dots([(.5, .14), (.44, .22), (.56, .22)])), (FIRE, [("rect", (.44, .92, .56, .97))]),
    (FIRE2, dots([(.12, .27), (.12, .59), (.74, .27), (.74, .59), (.42, .41)], .014))])

# ================= CRIATURAS =================
# Larva espora: sacos de esporas a punto de reventar.
spore_larva_a = spec(64, CRI, [
    P(CHITIN, [taper(.34, y, .10, y + .07, .035, .008) for y in (.36, .52, .68)], mirror=True, h=.4),
    P(FLESH, [("ell", (.36, .74, .64, .97))]),
    P(FLESH, [("ell", (.29, .52, .71, .84))], lift=.1),
    P(FLESH, [("ell", (.25, .30, .75, .64))], lift=.2),
    P(CHITIN, [("poly", sym([(.5, .06), (.38, .12), (.30, .26), (.34, .40), (.5, .44)]))], h=.8, lift=.5, round=.2),
    P(BELLY, [("ell", (.22, .40, .44, .62)), ("ell", (.30, .64, .47, .81))], mirror=True, h=.9, lift=.6, round=.35),
    P(BELLY, [("ell", (.40, .52, .60, .72))], h=.9, lift=.9, round=.35),
], [(ACID, dots([(.33, .51), (.67, .51), (.385, .725), (.615, .725)], .030) + [disc(.5, .62, .034)]),
    (ACID2, dots([(.32, .495), (.66, .495), (.375, .712), (.605, .712), (.49, .605)], .012)),
    ("#a874b8", [("line", [(.5, .10), (.5, .38)], .012), ("line", [(.42, .16), (.40, .32)], .010), ("line", [(.58, .16), (.60, .32)], .010)])])

spore_larva_b = spec(64, CRI, [
    P(FLESH, [taper(.44 + i * .04, .62, .30 + i * .13, .97 - .05 * abs(i - 1.5), .030, .008) for i in range(4)], h=.4),
    P(CHITIN, [("poly", sym([(.5, .44), (.40, .50), (.38, .72), (.5, .80)]))], h=.6),
    P(FLESH, [("poly", sym([(.5, .05), (.28, .10), (.10, .28), (.05, .48), (.16, .56), (.30, .52), (.40, .60), (.5, .56)]))], h=1.1, lift=.3, round=.35),
    P(BELLY, [("ell", (.14, .30, .34, .48)), ("ell", (.30, .12, .46, .26))], mirror=True, h=.8, lift=1.0, round=.35),
    P(BELLY, [("ell", (.39, .28, .61, .48))], h=.9, lift=1.1, round=.35),
], [(ACID, dots([(.24, .39), (.76, .39), (.38, .19), (.62, .19)], .028) + [disc(.5, .38, .036)]),
    (ACID2, dots([(.23, .375), (.75, .375), (.37, .18), (.61, .18), (.49, .365)], .012)),
    ("#f07cb8", dots([(.18, .24), (.82, .24), (.10, .46), (.90, .46), (.5, .11)], .014)),
    (ACID, dots([(.30, .97), (.69, .97), (.46, .92), (.56, .92)], .014))])

# Erizo: puas en todas las direcciones.
urchin_a = spec(72, CRI, [
    P(CHITIN, [spike(.5, .5, .20, .49 if i % 2 == 0 else .38, i * 22.5 + 11, .045) for i in range(16)], h=.6),
    P(FLESH, [disc(.5, .5, .27)], h=1.2, round=.3),
    P(CHITIN, [spike(.5, .5, .10, .30, i * 45 + 34, .050) for i in range(8)], h=.6, lift=1.0),
    P(BELLY, [ngon(.5, .5, .11, 8, 22.5)], h=.8, lift=1.4),
], [(ACID, [disc(.5, .5, .055)]), (ACID2, [disc(.485, .485, .022)]),
    (ACID, [disc(*polar(.5, .5, .475 if i % 2 == 0 else .365, i * 22.5 + 11), .012) for i in range(16)]),
    ("#f07cb8", [disc(*polar(.5, .5, .20, i * 45 + 11), .016) for i in range(8)])])

urchin_b = spec(72, CRI, [
    P(CHITIN, [("poly", [polar(.5, .5, .24, a - 13), polar(.5, .5, .44, a - 9), polar(.5, .5, .49, a + 8), polar(.5, .5, .24, a + 13)])
               for a in range(-90, 270, 45)], h=.7, round=.1),
    P(CHITIN, [ngon(.5, .5, .33, 8, 0)], h=1.0, round=.25),
    P(FLESH, [("poly", [polar(.5, .5, .10, a), polar(.5, .5, .28, a - 15), polar(.5, .5, .28, a + 15)]) for a in range(-90, 270, 60)], h=.6, lift=.9),
    P(BELLY, [ngon(.5, .5, .10, 6, 0)], h=.9, lift=1.3),
], [(ACID, [disc(.5, .5, .045)]), (ACID2, [disc(.49, .49, .018)]),
    (ACID, [("line", [polar(.5, .5, .17, a), polar(.5, .5, .30, a)], .014) for a in range(-60, 300, 60)]),
    ("#a874b8", [("line", [polar(.5, .5, .32, a), polar(.5, .5, .43, a)], .010) for a in range(-90, 270, 45)])])


# Cienpies: cabeza y segmento por separado.
def pede_body(extra, lights):
    return spec(48, CRI, [
        P(FLESH, [taper(.28, y, .03, y + d, .05, .012) for y, d in ((.36, -.12), (.62, .14))], mirror=True, h=.5),
        P(FLESH, [("ell", (.20, .16, .80, .86))], h=.8),
    ] + extra, lights)


centipede_a = pede_body([
    P(CHITIN, [("poly", [(.40, .22), (.24, .04), (.36, .02), (.48, .18)])], mirror=True, h=.6, round=.1),
    P(CHITIN, [("poly", sym([(.5, .12), (.30, .18), (.18, .40), (.26, .60), (.5, .66)]))], h=.9, lift=.4, round=.2),
    P(CHITIN, [("poly", sym([(.5, .56), (.30, .60), (.28, .76), (.5, .82)]))], h=.6, lift=.2),
], [(ACID, [("line", [(.36, .28), (.28, .46)], .030)], True), ("#a874b8", [("line", [(.5, .18), (.5, .60)], .022)]),
    (ACID2, dots([(.30, .42), (.70, .42)], .014))])
centipede_seg_a = pede_body([
    P(CHITIN, [("poly", sym([(.5, .14), (.28, .20), (.20, .48), (.5, .54)]))], h=.8, lift=.4, round=.2),
    P(CHITIN, [("poly", sym([(.5, .50), (.22, .52), (.28, .78), (.5, .84)]))], h=.7, lift=.2, round=.2),
], [("#a874b8", [("line", [(.5, .20), (.5, .48)], .022)]), (ACID, [("line", [(.30, .28), (.26, .46)], .030), ("line", [(.30, .58), (.34, .74)], .026)], True)])

centipede_b = spec(48, CRI, [
    P(BELLY, [taper(.30, .46, .02, .30, .055, .012), taper(.30, .60, .03, .76, .055, .012)], mirror=True, h=.5),
    P(CHITIN, [("poly", sym([(.5, .02), (.40, .20), (.22, .28), (.12, .52), (.24, .74), (.40, .88), (.5, .90)]))], h=1.0, round=.2),
    P(FLESH, [("poly", sym([(.5, .24), (.36, .36), (.30, .54), (.40, .74), (.5, .78)]))], h=.7, lift=.5),
    P(BELLY, [("poly", [(.5, .36), (.60, .54), (.5, .70), (.40, .54)])], h=.6, lift=.8),
], [(ACID, [("poly", [(.5, .45), (.55, .54), (.5, .62), (.45, .54)])]), (ACID, [("line", [(.24, .40), (.20, .54), (.28, .68)], .022)], True),
    ("#f07cb8", dots([(.5, .12), (.40, .32), (.60, .32)], .020))])
centipede_seg_b = spec(48, CRI, [
    P(BELLY, [taper(.30, .40, .02, .26, .055, .012), taper(.30, .62, .02, .78, .055, .012)], mirror=True, h=.5),
    P(CHITIN, [("poly", sym([(.5, .10), (.26, .18), (.12, .50), (.26, .82), (.5, .90)]))], h=1.0, round=.2),
    P(FLESH, [ngon(.5, .5, .24, 6, 30)], h=.7, lift=.5),
], [(ACID, [disc(.5, .5, .070)]), (ACID2, [disc(.48, .48, .028)]), (ACID, [("line", [(.24, .34), (.20, .50), (.24, .66)], .022)], True)])

# ================= DERRELICTOS =================
# Reanimador: dron con brazos soldadores.
salvager_a = spec(64, DER, [
    P(HULK, [("line", [(.34, .44), (.12, .34), (.16, .12)], .05)], h=.6),
    P(HULK, [("line", [(.66, .44), (.90, .38), (.80, .16)], .05)], h=.6),
    P(RUSTD, [("poly", [(.10, .16), (.08, .03), (.14, .09), (.20, .09), (.25, .02), (.23, .16)])], h=.6, lift=.3, round=.1),
    P(RUSTD, [("poly", [(.75, .20), (.77, .06), (.83, .06), (.86, .20)])], h=.6, lift=.3, round=.1),
    P(HULK, [("poly", [(.30, .34), (.62, .28), (.76, .42), (.74, .76), (.60, .90), (.36, .88), (.24, .70)])], bright=.06),
    P(RUSTD, [("poly", [(.30, .36), (.46, .33), (.44, .56), (.27, .60)]), ("rect", (.56, .66, .73, .78))], h=.4, lift=.4),
    P(HULK, [disc(.53, .54, .13)], h=.8, lift=.6, bright=.14),
], [("#08090b", [disc(.53, .54, .075)]), (RED, [ngon(.53, .54, .050, 6)]), (RED2, [disc(.53, .54, .020)]),
    ("#868c90", dots([(.32, .40), (.42, .38), (.31, .54), (.60, .70), (.69, .74), (.36, .82), (.56, .84)], .011)),
    ("#ffd0a0", [disc(.80, .05, .024)]), ("#08090b", [("line", [(.34, .66), (.40, .72), (.37, .80)], .014)]),
    (RED, [("rect", (.38, .88, .44, .92)), ("rect", (.52, .88, .58, .92))])])

salvager_b = spec(64, DER, [
    P(HULK, [taper(*polar(.5, .52, .18, a), *polar(.5, .52, .46, a), .045, .022) for a in (-125, -55, 15, 90, 165)], h=.6),
    P(RUSTD, [ngon(*polar(.5, .52, .44, a), .055, 4, a) for a in (-125, -55, 15, 90, 165)], h=.7, lift=.2),
    P(HULK, [ngon(.5, .52, .27, 7, -90)], h=.9, bright=.06, round=.15),
    P(RUSTD, [("poly", [polar(.5, .52, .25, -90), polar(.5, .52, .25, -38), (.5, .52)]),
              ("poly", [polar(.5, .52, .25, 116), polar(.5, .52, .25, 167), (.5, .52)])], h=.4, lift=.5),
    P(HULK, [("rect", (.46, .32, .54, .72)), ("rect", (.30, .48, .70, .56))], h=.5, lift=.8, bright=.18),
], [(RED, [("rect", (.475, .40, .525, .64)), ("rect", (.38, .495, .62, .545))]), (RED2, [("rect", (.485, .505, .515, .535))]),
    ("#868c90", [disc(*polar(.5, .52, .22, a), .011) for a in range(-64, 296, 51)]),
    ("#ffd0a0", [disc(*polar(.5, .52, .475, a), .015) for a in (-125, -55)])])

# Contenedor a la deriva.
cargo_pod_a = spec(72, DER, [
    P(HULK, [("rect", (.20, .06, .80, .94))], h=.6, round=.06, bright=.04),
    P(RUSTD, [("rect", (.25, .12, .75, .46))], h=.4, lift=.3, round=.08),
    P(HULK, [("rect", (.25, .54, .75, .88))], h=.4, lift=.3, round=.08, bright=-.06),
    P(HULK, [("rect", (x, .14, x + .035, .44)) for x in (.30, .40, .50, .60, .68)] + [("rect", (x, .56, x + .035, .86)) for x in (.30, .40, .50, .60, .68)],
      h=.4, lift=.5, bright=.10),
    P(HULK, [("rect", (.14, .04, .28, .14)), ("rect", (.14, .86, .28, .96))], mirror=True, h=.7, lift=.6, round=.1, bright=.12),
    CUT([("poly", [(.84, .44), (.66, .56), (.72, .64), (.62, .70), (.84, .78)])]),
], [("#08090b", [("poly", [(.80, .50), (.70, .57), (.75, .64), (.67, .70), (.80, .74)])]),
    ("#d0a020", [("poly", [(x, .475), (x + .05, .475), (x + .02, .525), (x - .03, .525)]) for x in (.26, .36, .46, .56)]),
    (RED, [("rect", (.18, .08, .22, .10)), ("rect", (.78, .08, .82, .10)), ("rect", (.18, .90, .22, .92))]),
    ("#ffd0a0", dots([(.70, .62), (.73, .69)], .012))])

cargo_pod_b = spec(72, DER, [
    P(HULK, [("ell", (.24, .02, .76, .30)), ("ell", (.24, .70, .76, .98))], h=.8, round=.3),
    P(HULK, [("rect", (.24, .16, .76, .84))], h=1.0, round=.3, bright=.04),
    P(RUSTD, [("poly", [(.24, .30), (.52, .28), (.60, .42), (.46, .56), (.24, .54)])], h=.9, lift=.2, round=.3),
    P(HULK, [("rect", (.20, .20, .80, .26)), ("rect", (.20, .60, .80, .66)), ("rect", (.20, .76, .80, .81))], h=.5, lift=.9, bright=.14),
    P(HULK, [("rect", (.10, .34, .22, .46)), ("rect", (.78, .48, .90, .58))], h=.6, bright=-.04),
], [("#08090b", [("line", [(.62, .30), (.56, .38), (.66, .46), (.60, .56)], .016)]),
    ("#d0a020", [("poly", [(x, .685), (x + .05, .685), (x + .03, .74), (x - .02, .74)]) for x in (.28, .38, .48, .58, .67)]),
    (RED, [disc(.5, .12, .034)]), (RED2, [disc(.49, .11, .014)]), (RED, [("rect", (.12, .39, .18, .41)), ("rect", (.82, .52, .88, .54))]),
    ("#868c90", dots([(.24, .23), (.36, .23), (.5, .23), (.64, .23), (.76, .23), (.24, .63), (.36, .63), (.5, .63), (.64, .63), (.76, .63)], .010))])

# Boya de alarma.
alarm_buoy_a = spec(60, DER, [
    P(HULK, [("line", [(.5, .56), polar(.5, .56, .40, a)], .035) for a in (30, 150)], h=.5),
    P(HULK, [("rect", (.475, .10, .525, .50))], h=.6),
    P(RUSTD, [disc(*polar(.5, .56, .39, a), .075) for a in (30, 150)], h=.9),
    P(HULK, [("poly", [(.36, .16), (.64, .16), (.58, .24), (.42, .24)])], h=.5, lift=.2, bright=.10),
    P(HULK, [ngon(.5, .58, .25, 8, 22.5)], h=1.0, round=.2),
    P(RUSTD, [("poly", [polar(.5, .58, .23, a), polar(.5, .58, .23, a + 45), polar(.5, .58, .13, a + 45), polar(.5, .58, .13, a)]) for a in (22.5, 157.5, 247.5)], h=.4, lift=.5),
    P(HULK, [disc(.5, .58, .13)], h=.6, lift=.7, bright=.12),
], [(RED, [disc(.5, .58, .085)]), (RED2, [disc(.485, .565, .034)]), (RED, [disc(.5, .07, .036)]), (RED2, [disc(.5, .065, .014)]),
    (RED, dots([polar(.5, .56, .39, 30), polar(.5, .56, .39, 150)], .024)),
    ("#d0a020", [("line", [polar(.5, .58, .205, a), polar(.5, .58, .165, a)], .020) for a in range(0, 360, 30)])])

alarm_buoy_b = spec(60, DER, [
    P(HULK, [("poly", sym([(.5, .50), (.40, .54), (.12, .92), (.24, .95), (.5, .72)]))], h=.5),
    P(HULK, [("poly", sym([(.5, .34), (.30, .38), (.26, .60), (.36, .72), (.5, .74)]))], h=.8),
    P(RUSTD, [("poly", [(.28, .20), (.04, .08), (.04, .40), (.28, .32)])], mirror=True, h=.8, round=.2),
    P(HULK, [("rect", (.26, .18, .74, .34))], h=.7, lift=.2, bright=.10),
    P(HULK, [("rect", (.40, .08, .60, .20))], h=.5, lift=.3),
    P(RUSTD, [("rect", (.36, .46, .64, .58))], h=.4, lift=.5),
], [(RED, [("poly", sym([(.5, .01), (.42, .03), (.41, .09), (.5, .09)]))]), (RED2, [("rect", (.45, .035, .49, .06))]),
    ("#08090b", [("ell", (.04, .12, .09, .36))], True), (RED, [("line", [(.13, .17), (.13, .31)], .014), ("line", [(.19, .19), (.19, .29)], .014)], True),
    (RED, [("rect", (.40, .49, .60, .515)), ("rect", (.40, .535, .54, .555))]), ("#d0a020", [("line", [(.34, .28), (.40, .24)], .022), ("line", [(.46, .28), (.52, .24)], .022), ("line", [(.58, .28), (.64, .24)], .022)]),
    ("#868c90", dots([(.32, .42), (.68, .42), (.34, .64), (.66, .64)], .012))])

# ================= ORDEN =================
# Patrulla: caza de ala que vuela y dispara en trio.
patroller_a = spec(56, ORD, [
    P(STEELB, [("poly", [(.42, .40), (.06, .74), (.04, .90), (.20, .82), (.42, .78)])], mirror=True, h=.6, round=.1),
    P(WHITE, [("poly", [(.42, .34), (.12, .66), (.20, .70), (.42, .60)])], mirror=True, h=.5, lift=.3, round=.1),
    P(WHITE, [("poly", sym([(.5, .02), (.43, .18), (.38, .46), (.40, .80), (.45, .90), (.5, .90)]))], h=1.0),
    P(STEELB, [("poly", sym([(.5, .24), (.455, .34), (.45, .50), (.5, .56)]))], h=.6, lift=.6),
    P(GOLD, [("poly", sym([(.5, .60), (.42, .66), (.5, .74)]))], h=.5, lift=.6),
    P(GOLD, [("rect", (.045, .60, .075, .80))], mirror=True, h=.5),
], [(BLUE, [("rect", (.485, .30, .515, .44))]), (GOLDL, [("line", [(.18, .66), (.36, .54)], .012)], True),
    (BLUE, [("rect", (.42, .88, .48, .95)), ("rect", (.52, .88, .58, .95))]), ("#ffffff", [("rect", (.44, .89, .46, .93)), ("rect", (.54, .89, .56, .93))])])

patroller_b = spec(56, ORD, [
    P(WHITE, [("poly", [(.40, .50), (.22, .40), (.10, .08), (.05, .30), (.08, .66), (.24, .84), (.40, .74)])], mirror=True, h=.8, round=.15),
    P(STEELB, [("poly", [(.24, .46), (.12, .26), (.12, .60), (.24, .72)])], mirror=True, h=.4, lift=.4),
    P(STEELB, [("poly", sym([(.5, .28), (.38, .42), (.36, .74), (.44, .92), (.5, .94)]))], h=.9),
    P(WHITE, [("poly", sym([(.5, .34), (.43, .46), (.42, .64), (.5, .70)]))], h=.6, lift=.5),
    P(GOLD, [ngon(.5, .54, .065, 4, 0)], h=.6, lift=.9),
], [(BLUE, [ngon(.5, .54, .032, 4, 0)]), (GOLDL, [("line", [(.10, .14), (.075, .34)], .016)], True),
    (BLUE, [("line", [(.16, .42), (.16, .60)], .018)], True), (BLUE, [("rect", (.44, .90, .56, .96))]), ("#ffffff", [("rect", (.47, .91, .53, .94))])])

# Inquisidor: proyecta zonas prohibidas.
inquisitor_a = spec(76, ORD, [
    P(STEELB, [("poly", [(.38, .30), (.10, .16), (.04, .36), (.14, .58), (.38, .62)])], mirror=True, h=.6, round=.1),
    P(WHITE, [("poly", [(.38, .26), (.14, .12), (.10, .20), (.36, .38)]), ("poly", [(.38, .56), (.16, .52), (.20, .66), (.38, .68)])], mirror=True, h=.6, lift=.3, round=.1),
    P(WHITE, [("poly", sym([(.5, .04), (.38, .16), (.34, .40), (.36, .74), (.43, .95), (.5, .97)]))], h=1.0),
    P(STEELB, [("poly", sym([(.5, .60), (.42, .64), (.44, .88), (.5, .92)]))], h=.5, lift=.4),
    P(GOLD, [ngon(.5, .40, .155, 8, 22.5)], h=.7, lift=.6),
    P(STEELB, [ngon(.5, .40, .105, 8, 22.5)], h=.4, lift=.7),
], [(BLUE, [("line", [(.5, .32), (.5, .48)], .022), ("line", [(.42, .40), (.58, .40)], .022)]), ("#ffffff", [disc(.5, .40, .020)]),
    (GOLDL, [("line", [(.5, .08), (.5, .20)], .014), ("line", [(.16, .30), (.30, .36)], .014), ("line", [(.84, .30), (.70, .36)], .014)]),
    (BLUE, [("rect", (.08, .34, .11, .42))], True), (GOLDL, [("line", [(.46, .70), (.5, .74), (.54, .70)], .012), ("line", [(.46, .77), (.5, .81), (.54, .77)], .012)]),
    (BLUE, [("rect", (.46, .94, .54, .98))])])

inquisitor_b = spec(76, ORD, [
    P(GOLD, [("ell", (.06, .12, .94, .92))], h=.5, round=.05),
    CUT([("ell", (.13, .19, .87, .85))]),
    P(STEELB, [("poly", [(.40, .46), (.08, .44), (.08, .60), (.40, .58)])], mirror=True, h=.5),
    P(WHITE, [("poly", sym([(.5, .01), (.45, .16), (.38, .30), (.36, .56), (.42, .80), (.47, .99), (.5, .99)]))], h=1.0),
    P(STEELB, [("poly", sym([(.5, .22), (.44, .32), (.43, .56), (.5, .66)]))], h=.6, lift=.5),
    P(WHITE, [ngon(.10, .52, .075, 4, 0)], mirror=True, h=.8, lift=.3),
    P(GOLD, [ngon(.5, .46, .06, 4, 0)], h=.5, lift=.9),
], [(BLUE, [("line", [(.5, .28), (.5, .38)], .020), ("line", [(.5, .54), (.5, .62)], .020)]), ("#ffffff", [ngon(.5, .46, .028, 4, 0)]),
    (BLUE, [ngon(.10, .52, .035, 4, 0)], True), (GOLDL, [("line", [(.18, .52), (.36, .52)], .012)], True),
    ("#ffffff", [("line", [polar(.5, .52, .40, a), polar(.5, .52, .37, a)], .014) for a in (-60, -120, 60, 120, 35, 145, -35, -145)]),
    (GOLDL, [("line", [(.5, .06), (.5, .16)], .012), ("line", [(.5, .78), (.5, .92)], .012)])])

# ================= CULTO =================
# Gemelos: dos mitades unidas por un rito.
twin_a = spec(60, CUL, [
    P(VGOLD, [("poly", [(.46, .03), (.78, .12), (.95, .40), (.88, .72), (.62, .95), (.80, .66), (.82, .42), (.68, .22)])], h=.7, round=.12),
    P(VOID, [("poly", [(.44, .06), (.64, .22), (.76, .44), (.74, .66), (.56, .92), (.34, .80), (.22, .54), (.28, .26)])], h=1.0, round=.2, bright=.22),
    P(VEIL, [("poly", [(.44, .18), (.58, .32), (.64, .48), (.60, .66), (.48, .78), (.38, .62), (.36, .36)])], h=.7, lift=.4),
    P(VGOLD, [("poly", [(.40, .40), (.60, .52), (.60, .58), (.40, .46)]), ("poly", [(.40, .54), (.60, .66), (.58, .71), (.40, .60)])], h=.5, lift=.8),
], [
    (VIO, [("line", [(.46, .24), (.49, .34)], .014), ("line", [(.50, .66), (.48, .74)], .014), ("line", [(.86, .34), (.88, .50)], .014), ("line", [(.27, .40), (.27, .56)], .014)]),
    ("#ffcc30", dots([(.60, .13), (.78, .24), (.76, .80)], .013))])

twin_b = spec(60, CUL, [
    P(VOID, [("poly", [(.42, .40), (.12, .10), (.20, .38), (.06, .52), (.24, .56), (.20, .86), (.42, .66)])], mirror=True, h=.7, bright=.24, round=.12),
    P(VGOLD, [("poly", [(.40, .42), (.12, .10), (.14, .20), (.36, .46)]), ("poly", [(.40, .64), (.20, .86), (.24, .72), (.36, .60)])], mirror=True, h=.4, lift=.2),
    P(VEIL, [("poly", [(.5, .06), (.64, .36), (.62, .62), (.5, .96), (.38, .62), (.36, .36)])], h=1.0, round=.2, bright=.08),
    P(VOID, [("poly", [(.5, .24), (.58, .44), (.5, .72), (.42, .44)])], h=.5, lift=.6, bright=.10),
], [(VIO, [("poly", [(.5, .36), (.545, .47), (.5, .60), (.455, .47)])]), (VIO2, [("poly", [(.5, .43), (.52, .47), (.5, .53), (.48, .47)])]),
    ("#ffcc30", [("line", [(.5, .11), (.5, .20)], .014), ("line", [(.5, .78), (.5, .88)], .014)]),
    (VIO, [("line", [(.24, .46), (.34, .52)], .014), ("line", [(.26, .62), (.34, .60)], .014)], True)])



def fit(sprite: dict, k: float = .94) -> dict:
    """Shrinks the drawing inside a proportionally bigger canvas, so outlines never touch the border."""
    def pt(v):
        return .5 + (v - .5) * k

    def shape(sh):
        if sh[0] in ("ell", "rect"):
            return (sh[0], tuple(pt(v) for v in sh[1]))
        moved = [(pt(x), pt(y)) for x, y in sh[1]]
        return ("poly", moved) if sh[0] == "poly" else ("line", moved, sh[2] * k)

    out = dict(sprite, n=int(round(sprite["n"] / k / 2)) * 2)
    out["parts"] = [dict(p, shapes=[shape(s) for s in p["shapes"]]) for p in sprite["parts"]]
    out["lights"] = [(li[0], [shape(s) for s in li[1]]) + tuple(li[2:]) for li in sprite["lights"]]
    return out


NEW = {
    "boarder_a": boarder_a, "boarder_b": boarder_b, "broadsider_a": broadsider_a, "broadsider_b": broadsider_b,
    "powder_keg_a": powder_keg_a, "powder_keg_b": powder_keg_b,
    "spore_larva_a": spore_larva_a, "spore_larva_b": spore_larva_b, "urchin_a": urchin_a, "urchin_b": urchin_b,
    "centipede_a": centipede_a, "centipede_seg_a": centipede_seg_a, "centipede_b": centipede_b, "centipede_seg_b": centipede_seg_b,
    "salvager_a": salvager_a, "salvager_b": salvager_b, "cargo_pod_a": cargo_pod_a, "cargo_pod_b": cargo_pod_b,
    "alarm_buoy_a": alarm_buoy_a, "alarm_buoy_b": alarm_buoy_b,
    "patroller_a": patroller_a, "patroller_b": patroller_b, "inquisitor_a": inquisitor_a, "inquisitor_b": inquisitor_b,
    "twin_a": twin_a, "twin_b": twin_b,
}
NEW = {key: fit(sprite) for key, sprite in NEW.items()}
