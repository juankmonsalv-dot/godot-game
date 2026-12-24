"""Ronda 6 (2026-12-24): el cuarto enemigo de cada facción nueva propuesta.

Cada sprite es una función (m, s, c): casco principal, casco secundario y color de disparo de la facción,
para poder pintarlo con el aspecto A o B. Sin ojos ni bocas.
"""
import math

from themes import P, CUT
from themes_v3 import spec, taper
from themes_v5 import disc, dots, ngon, polar, spike
from engine import sym


def base(ring, outline="#07060c", **kw):
    return dict(outline_color=outline, ring=ring, bevel=True, dither=.5, **kw)


def box(x0, y0, x1, y1):
    return ("rect", (x0, y0, x1, y1))


def mine_cart(m, s, c):
    """Vagoneta: cuña quitapiedras delante, tolva con mineral y cuatro ruedas."""
    return spec(74, base(c), [
        P(s, [box(.13, .32, .27, .47), box(.13, .68, .27, .83)], mirror=True, h=.8, round=.1),
        P(s, [box(.24, .36, .76, .42), box(.24, .73, .76, .79)], h=.4),
        P(m, [("poly", sym([(.5, .24), (.27, .27), (.23, .36), (.25, .86), (.32, .92), (.5, .92)]))], h=.8, round=.1),
        P(s, [("poly", sym([(.5, .36), (.34, .37), (.33, .80), (.5, .81)]))], h=.2, lift=.3),
        P(m, [ngon(.43, .50, .085, 6, 10), ngon(.57, .56, .095, 6, 40), ngon(.44, .68, .095, 6, 25), ngon(.58, .72, .07, 6, 0)],
          h=.7, lift=.5, bright=.1),
        P(s, [("poly", [(.5, .04), (.16, .24), (.20, .31), (.5, .22), (.80, .31), (.84, .24)])], h=.8, lift=.5, round=.1),
    ], [(s[0], [("poly", [(x, .84), (x + .05, .84), (x + .02, .90), (x - .03, .90)]) for x in (.31, .41, .51, .61)]),
        (s[5], dots([(.20, .395), (.80, .395), (.20, .755), (.80, .755)], .016)),
        (c, [box(.485, .11, .515, .18)]), ("#ffffff", dots([(.40, .47), (.55, .53)], .013))])


def stunt_cannon(m, s, c):
    """Cañón de feria: tubo a rayas sobre dos ruedas con radios."""
    wheel = []
    for k in range(4):
        a, b = polar(.20, .66, .13, 45 * k), polar(.20, .66, .13, 45 * k + 180)
        wheel.append(("line", [a, b], .022))
    return spec(84, base(c), [
        P(s, [("poly", sym([(.5, .56), (.30, .58), (.24, .92), (.34, .95), (.5, .90)]))], h=.6, round=.1),
        P(s, [disc(.20, .66, .175)], mirror=True, h=.6, lift=.1),
        P(m, [disc(.20, .66, .125)], mirror=True, h=.2, lift=.4),
        P(s, wheel, mirror=True, h=.4, lift=.5),
        P(m, [("poly", sym([(.5, .14), (.20, .14), (.27, .32), (.33, .50), (.33, .76), (.5, .80)]))], h=1.0, lift=.4, round=.2),
        P(s, [("poly", [(x0, .16), (x0 + .075, .16), (x1 + .045, .74), (x1, .74)]) for x0, x1 in ((.285, .375), (.4625, .4775), (.64, .58))],
          h=.7, lift=.8, round=.2),
        P(s, [("ell", (.15, .05, .85, .25))], h=.6, lift=.9),
    ], [("#12060a", [("ell", (.21, .085, .79, .215))]), (c, dots([(.20, .66), (.80, .66)], .035)),
        ("#fff2a0", dots([(.36, .86), (.43, .875), (.57, .875), (.64, .86)], .015)),
        (c, [box(.33, .76, .67, .79)])])


def hourglass(m, s, c):
    """Reloj de arena: dos bulbos entre tapas de latón y columnas."""
    return spec(78, base(c), [
        P(s, [box(.20, .14, .255, .86)], mirror=True, h=.8, round=.1),
        P(m, [("poly", sym([(.5, .14), (.30, .15), (.28, .28), (.34, .40), (.46, .50), (.34, .60), (.28, .72), (.30, .85), (.5, .86)]))],
          h=.9, round=.25),
        P(s, [("poly", sym([(.5, .05), (.18, .06), (.14, .11), (.18, .17), (.5, .18)])),
              ("poly", sym([(.5, .82), (.18, .83), (.14, .89), (.18, .94), (.5, .95)]))], h=.8, lift=.4, round=.1),
        P(s, [("ell", (.40, .46, .60, .54))], h=.6, lift=.5),
    ], [(s[3], [("poly", sym([(.5, .30), (.355, .30), (.38, .38), (.485, .46)])), ("poly", sym([(.5, .66), (.42, .72), (.34, .80), (.5, .80)]))]),
        (s[5], [("poly", sym([(.5, .30), (.36, .30), (.365, .32), (.5, .32)])), box(.49, .54, .51, .68)]),
        ("#ffffff", [("line", [(.335, .21), (.335, .27)], .018), ("line", [(.335, .69), (.335, .74)], .018)]),
        (s[5], dots([(.20, .115), (.80, .115), (.20, .885), (.80, .885)], .018))])


def puffball(m, s, c):
    """Bejín: bola hinchada con costuras y un poro delante."""
    seams = []
    for d in (-60, -30, 0, 30, 60):
        a = math.radians(d)
        seams.append(("line", [(.5 + .10 * math.sin(a), .24), (.5 + .36 * math.sin(a), .52), (.5 + .14 * math.sin(a), .80)], .014))
    return spec(80, base(c), [
        P(s, [spike(.5, .60, .28, .47, d, .035) for d in (40, 65, 90, 115, 140)], h=.5),
        P(s, [("ell", (.14, .60, .86, .86))], h=.5),
        P(m, [("ell", (.13, .17, .87, .81))], h=1.5, lift=.2, round=.4),
        P(m, [("ell", (.06, .54, .26, .74)), ("ell", (.70, .62, .86, .78))], h=.9, lift=.5, round=.4),
        P(s, [("ell", (.34, .10, .66, .25))], h=.7, lift=1.2),
    ], [(m[1], seams), (s[0], [("ell", (.39, .145, .61, .195))]), (c, [("line", [(.42, .17), (.58, .17)], .012)]),
        (c, dots([(.30, .36), (.70, .36), (.24, .52), (.76, .52), (.40, .62), (.60, .62), (.5, .42), (.16, .62), (.78, .69)], .022))])


def duelist(m, s, c):
    """Duelista: dos medias lunas afiladas alrededor de un disco negro."""
    return spec(86, base(c, "#000000"), [
        P(s, [disc(.5, .52, .40)], h=.5, round=.1),
        CUT([disc(.5, .60, .345), box(.44, .0, .56, .4)]),
        P(s, [taper(.5, .40, .5, .02, .035, .004)], h=.8),
        P(m, [taper(.40, .56, .16, .94, .07, .004), taper(.60, .56, .84, .94, .07, .004)], h=.6, round=.1),
        P(m, [disc(.5, .56, .165)], h=1.0, lift=.4, round=.3),
        P(s, [("poly", [(.5, .40), (.545, .50), (.5, .53), (.455, .50)])], h=.5, lift=1.2),
    ], [("#ffffff", [("line", [polar(.5, .56, .165, d) for d in range(195, 346, 15)], .016)]),
        ("#ffffff", [("line", [(.5, .06), (.5, .34)], .012)]), (s[4], [("line", [(.36, .66), (.21, .89)], .012), ("line", [(.64, .66), (.79, .89)], .012)])])


def mirror_feed(m, s, c):
    """Reflejo: dos mitades de nave desplazadas, como una imagen mal sincronizada."""
    left = [(.48, .10), (.34, .30), (.30, .50), (.10, .68), (.10, .80), (.32, .76), (.38, .88), (.48, .88)]
    right = [(1 - x, y + .07) for x, y in left]
    bars = [box(.02, .55, .16, .585), box(.84, .46, .98, .495), box(.80, .92, .93, .95), box(.12, .22, .25, .25)]
    return spec(82, base(c), [
        P(m, [("poly", left)], h=.9, round=.15),
        P(s, [("poly", right)], h=.9, round=.15),
        P(s, [("poly", [(.45, .34), (.39, .46), (.39, .62), (.45, .62)])], h=.4, lift=.5),
        P(m, [("poly", [(.55, .41), (.61, .53), (.61, .69), (.55, .69)])], h=.4, lift=.5),
        P(m, bars[:2], h=.3), P(s, bars[2:], h=.3),
        CUT([box(.0, .435, .42, .455), box(.56, .765, 1, .785)]),
    ], [("#ffffff", [box(.485, .14, .515, .90)]), (c, [box(.40, .50, .45, .52), box(.55, .57, .60, .59), box(.16, .70, .30, .715), box(.70, .775, .84, .79)]),
        (s[5], [box(.62, .36, .66, .38), box(.34, .80, .44, .82)])])


NEW = {"miners": mine_cart, "carnival": stunt_cannon, "clockmakers": hourglass, "mycelium": puffball,
       "eclipse": duelist, "signal": mirror_feed}
