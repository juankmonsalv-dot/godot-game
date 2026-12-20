"""Ronda 4: notas de Juan sobre el catálogo."""
import math, copy
from engine import sym
from themes import (P, CUT, GAS, GAS2, CRYS, VOID, VGOLD, VEIL, TSTEEL, TORANGE, TPLATE, WHITE, STEELB, GOLD, THEMES)
from themes_v2 import ep, riv
from themes_v3 import ring_half, taper, spec, NEB, TIT, OR, OR2, ORD
import themes_v3

NEBD = dict(NEB, bevel=True)
CUL = dict(outline_color="#000000", ring="#b05cff", bevel=True, dither=.5)
VLT, VGL, VWH = "#b05cff", "#ffcc30", "#e8d8ff"
PNK, PWH = "#ff7ad0", "#fff0fa"


def spiral(cx, cy, r0, r1, a0, turns, w0, w1, k=6):
    out = []
    for i in range(k):
        t0, t1 = i / k, (i + 1) / k
        ra, rb = r0 + (r1 - r0) * t0, r0 + (r1 - r0) * t1
        aa, ab = a0 + turns * t0 * 2 * math.pi, a0 + turns * t1 * 2 * math.pi
        out.append(taper(cx + ra * math.cos(aa), cy + ra * math.sin(aa), cx + rb * math.cos(ab), cy + rb * math.sin(ab),
                         w0 + (w1 - w0) * t0, w0 + (w1 - w0) * t1))
    return out


# ---------- Nebulosa sin grano ----------
suc = ("Succionador", "succionador", spec(60, NEBD, [
    P(GAS, spiral(.5, .5, .14, .48, 0, .55, .07, .015) + spiral(.5, .5, .14, .48, math.pi, .55, .07, .015), h=.5, nobevel=True),
    P(GAS, [ring_half(.5, .5, .34, .34, 0, .11, True), ring_half(.5, .5, .34, .34, 0, .11, False)], round=.4),
    P(GAS2, [ring_half(.5, .5, .30, .30, 0, .04, True), ring_half(.5, .5, .30, .30, 0, .04, False)], h=.4, lift=.3),
    P(CRYS, [("ell", (.36, .36, .64, .64))], h=.4),
], [("#180a26", [("ell", (.39, .39, .61, .61))]), (PNK, [("ell", (.43, .43, .57, .57))]), (PWH, [("ell", (.47, .46, .53, .52))]),
    (PWH, [("rect", (.48, .17, .52, .21)), ("rect", (.79, .48, .83, .52)), ("rect", (.48, .79, .52, .83)), ("rect", (.17, .48, .21, .52))]),
    ("#ffa8dc", [("rect", (.70, .26, .73, .29)), ("rect", (.27, .71, .30, .74))])]))

fan = ("Fantasma", "fantasma", spec(56, NEBD, [
    P(GAS, [("poly", [(.5, .06), (.78, .20), (.84, .50), (.76, .74), (.66, .96), (.56, .80), (.46, .98), (.38, .78), (.24, .90), (.18, .60), (.20, .26)])], round=.3),
    P(GAS2, [("poly", [(.5, .12), (.72, .24), (.76, .48), (.64, .66), (.5, .70), (.36, .66), (.26, .48), (.28, .24)])], h=.6, round=.35, lift=.2),
    P(GAS, [("poly", [(.30, .58), (.06, .52), (.10, .44), (.28, .48)])], mirror=True, h=.5),
], [("#180a26", [("poly", [(.32, .34), (.46, .38), (.44, .48), (.32, .46)]), ("poly", [(.68, .34), (.54, .38), (.56, .48), (.68, .46)])]),
    (PWH, [("rect", (.36, .38, .41, .43)), ("rect", (.59, .38, .64, .43))]),
    ("#180a26", [("ell", (.44, .54, .56, .62))]), (PNK, [("ell", (.46, .56, .54, .60))]),
    ("#d896ee", [("line", [(.44, .74), (.46, .86)], .02), ("line", [(.62, .72), (.64, .84)], .02)])]))

prisma = ("Prisma", "espectro", spec(56, dict(NEBD, dither=0), [
    P(CRYS, [("poly", [(.12, .30), (.22, .46), (.12, .64), (.04, .46)]), ("poly", [(.88, .30), (.96, .46), (.88, .64), (.78, .46)])], h=.6, round=.06),
    P(["#2a1a5a", "#3a2a7a", "#4a3a9a", "#5a4aba", "#6a5ad0", "#7a6ae0"], [("poly", [(.5, .04), (.72, .40), (.5, .96)])], round=.04, nobevel=True),
    P(["#3a3a9a", "#5a5ac0", "#7a7ad8", "#9a96ee", "#c0b8ff", "#e8e2ff"], [("poly", [(.5, .04), (.28, .40), (.5, .96)])], round=.04, nobevel=True, bright=.15),
    P(GAS2, [("poly", [(.5, .04), (.72, .40), (.5, .46), (.28, .40)])], h=.4, round=.04, nobevel=True, bright=.2),
], [(PWH, [("poly", [(.5, .30), (.56, .44), (.5, .58), (.44, .44)])]), (PNK, [("poly", [(.5, .36), (.53, .44), (.5, .52), (.47, .44)])]),
    ("#ffffff", [("line", [(.36, .30), (.46, .14)], .015)]), ("#1a0a2e", [("line", [(.5, .46), (.5, .92)], .012)])]))

mcaja = ("Medusa caja", "espectro", spec(58, NEBD, [
    P(CRYS, [taper(.22, .58, .14, .96, .03, .012), taper(.36, .60, .34, .94, .025, .01)], mirror=True, h=.4, alpha=200, nobevel=True),
    P(CRYS, [("poly", [(.26, .10), (.74, .10), (.86, .22), (.88, .60), (.12, .60), (.14, .22)])], round=.2, alpha=230),
    P(GAS2, [("poly", [(.5, .18), (.66, .34), (.5, .52), (.34, .34)])], h=.7, lift=.3, round=.2),
], [(PWH, [("ell", (.45, .29, .55, .39))]), ("#d8d2ff", [("rect", (.14, .58, .86, .62))]),
    ("#ffa8dc", [("ell", (.20, .40, .26, .46)), ("ell", (.74, .40, .80, .46)), ("ell", (.20, .24, .25, .29)), ("ell", (.75, .24, .80, .29))]),
    ("#ffffff", [("line", [(.30, .16), (.44, .14)], .015)])]))

# ---------- Interferidores nuevos ----------
int_a = ("Ojo de estática", "interferidor", spec(58, NEBD, [
    P(GAS2, [taper(.5 + .20 * math.cos(a), .5 + .20 * math.sin(a), .5 + .46 * math.cos(a), .5 + .46 * math.sin(a), .03, .005)
             for a in [k * math.pi / 6 for k in range(12)]], h=.3, nobevel=True),
    P(GAS, [("ell", (.22, .22, .78, .78))], round=.4),
    P(["#f0e0f0", "#f6e8f6", "#faf0fa", "#fff4fc", "#fff8fe", "#ffffff"], [("ell", (.32, .36, .68, .64))], h=.5, lift=.3),
], [("#7c3cb0", [("ell", (.40, .40, .60, .60))]), ("#180a26", [("ell", (.45, .43, .55, .57))]), (PNK, [("rect", (.47, .45, .50, .48))]),
    ("#34145a", [("poly", [(.30, .34), (.70, .34), (.66, .40), (.34, .40)])])]))
int_b = ("Nube eléctrica", "interferidor", spec(60, NEBD, [
    P(GAS, [("ell", (.10, .30, .46, .62)), ("ell", (.30, .18, .70, .56)), ("ell", (.54, .30, .90, .62)), ("ell", (.24, .42, .76, .72))], round=.35),
    P(GAS2, [("ell", (.34, .24, .62, .46)), ("ell", (.16, .36, .36, .54))], h=.5, lift=.3),
], [("#fff6a0", [("line", [(.40, .66), (.46, .78), (.40, .84), (.48, .96)], .03), ("line", [(.64, .64), (.60, .76), (.66, .86)], .025)]),
    (PWH, [("line", [(.40, .66), (.46, .78), (.40, .84), (.48, .96)], .012)]),
    ("#180a26", [("ell", (.38, .44, .46, .52)), ("ell", (.54, .44, .62, .52))]), (PWH, [("rect", (.40, .46, .43, .49)), ("rect", (.56, .46, .59, .49))])]))
int_c = ("Faro de interferencia", "interferidor", spec(58, NEBD, [
    P(GAS2, [ring_half(.5, .5, .46, .46, 0, .035, True), ring_half(.5, .5, .46, .46, 0, .035, False)], h=.3, alpha=190, nobevel=True),
    P(GAS, [("poly", [(.5, .06), (.62, .40), (.94, .5), (.62, .60), (.5, .94), (.38, .60), (.06, .5), (.38, .40)])], round=.15),
    P(GAS2, [("ell", (.32, .32, .68, .68))], h=.8, lift=.3),
], [(PWH, [("ell", (.42, .42, .58, .58))]), (PNK, [("ell", (.46, .46, .54, .54))]),
    ("#ffa8dc", [("rect", (.48, .12, .52, .18)), ("rect", (.82, .48, .88, .52)), ("rect", (.48, .82, .52, .88)), ("rect", (.12, .48, .18, .52))])]))

# ---------- Baluarte = Arca escudo con paleta de Orden ----------
def recolor(sp, ramps, colors, base):
    s = copy.deepcopy(sp)
    s.update(base)
    for p in s["parts"]:
        if p.get("ramp"):
            p["ramp"] = ramps.get(tuple(p["ramp"]), p["ramp"])
    s["lights"] = [tuple([colors.get(l[0], l[0])] + list(l[1:])) for l in s["lights"]]
    return s


arca = [x for x in themes_v3.tit_b if x[0] == "Arca escudo"][0]
ORD_BASE = dict(outline_color="#0a1022", ring="#7aa8ff")
baluarte_arca = ("Arca escudo (Orden)", "baluarte", recolor(arca[2], {tuple(TSTEEL): WHITE, tuple(TPLATE): STEELB, tuple(TORANGE): GOLD},
                                                            {OR: "#9cc8ff", OR2: "#ffe070", "#2a1a10": "#36466a"}, ORD_BASE))

# ---------- Más detalle ----------
acolito = ("Acólito", "nuevo", spec(56, CUL, [
    P(VOID, [("poly", [(.40, .30), (.04, .12), (.10, .30), (.20, .56), (.40, .64)])], mirror=True, bright=.2, round=.1),
    P(VEIL, [("poly", [(.38, .36), (.16, .30), (.24, .50), (.38, .56)])], mirror=True, h=.5, lift=.2),
    P(VGOLD, [("poly", [(.40, .30), (.04, .12), (.10, .20), (.40, .34)])], mirror=True, h=.3),
    P(VEIL, [("poly", sym([(.5, .02), (.40, .20), (.36, .70), (.42, .90), (.5, .98)]))]),
    P(VOID, [("poly", sym([(.5, .12), (.44, .24), (.44, .40), (.5, .44)]))], h=.5, lift=.3, bright=-.1),
], [(VGL, [("poly", [(.5, .48), (.58, .62), (.42, .62)])]), (VWH, [("rect", (.48, .54, .52, .58))]),
    (VLT, [("rect", (.47, .28, .49, .32)), ("rect", (.51, .28, .53, .32))]), (VLT, [("rect", (.45, .90, .55, .96))]),
    (VLT, [("line", [(.22, .38), (.30, .46)], .012)], True), (VGL, [("rect", (.47, .72, .53, .74)), ("rect", (.47, .78, .53, .80))])]))

monolito = ("Monolito rúnico", "nuevo", spec(60, CUL, [
    P(VGOLD, [("ell", (.08, .38, .22, .52)), ("ell", (.78, .56, .92, .70))], h=.8),
    P(VOID, [("poly", [(.34, .06), (.66, .06), (.74, .86), (.26, .86)])], h=.7, round=.08, bright=.15),
    P(VEIL, [("poly", [(.40, .12), (.60, .12), (.64, .80), (.36, .80)])], h=.4, lift=.2, bright=-.05),
    P(VGOLD, [("poly", [(.24, .84), (.76, .84), (.80, .96), (.20, .96)]), ("poly", [(.32, .02), (.68, .02), (.66, .08), (.34, .08)])], h=.5),
], [(VLT, [("rect", (.46, .18, .54, .20)), ("rect", (.49, .14, .51, .28)), ("rect", (.42, .36, .58, .38)), ("rect", (.42, .36, .44, .48)),
           ("rect", (.56, .42, .58, .54)), ("rect", (.44, .60, .56, .62)), ("rect", (.49, .60, .51, .74))]),
    (VWH, [("rect", (.49, .20, .51, .22)), ("rect", (.43, .37, .45, .39))]), (VWH, [("ell", (.12, .42, .18, .48)), ("ell", (.82, .60, .88, .66))]),
    ("#000000", [("rect", (.30, .88, .34, .92)), ("rect", (.48, .88, .52, .92)), ("rect", (.66, .88, .70, .92))])]))

ariete1 = ("Ariete (ronda 1)", "nuevo", spec(60, TIT, [
    P(TPLATE, [("rect", (.18, .60, .30, .90))], mirror=True, h=.7, round=.1),
    P(TSTEEL, [("poly", sym([(.5, .20), (.30, .28), (.26, .80), (.36, .94), (.5, .94)]))]),
    P(TPLATE, [("poly", sym([(.5, .40), (.38, .44), (.38, .80), (.5, .84)]))], h=.8, lift=.3),
    P(TORANGE, [("poly", sym([(.5, .02), (.12, .14), (.08, .30), (.36, .26), (.5, .24)]))], h=.8, round=.1),
], [(ORD, [("line", [(.16, .22), (.40, .12)], .014), ("line", [(.84, .22), (.60, .12)], .014), ("line", [(.5, .06), (.5, .22)], .014)]),
    ("#2a1a10", riv([(.20, .17), (.34, .12), (.30, .40), (.30, .56), (.40, .48), (.40, .76)]), True),
    (OR2, [("rect", (.47, .50, .53, .72))]), ("#120c08", [("rect", (.44, .46, .56, .48))]),
    (OR, [("rect", (.20, .88, .28, .93)), ("rect", (.72, .88, .80, .93)), ("rect", (.42, .92, .58, .97))])]))

taladro = ("Taladro", "nuevo", spec(60, TIT, [
    P(TPLATE, [("rect", (.12, .56, .26, .88))], mirror=True, h=.7, round=.1),
    P(TSTEEL, [("rect", (.24, .44, .76, .92))], round=.08),
    P(TPLATE, [("rect", (.32, .52, .68, .70))], h=.7, lift=.3),
    P(TORANGE, [("poly", [(.5, .02), (.72, .46), (.28, .46)])], h=.9, round=.1),
    P(TSTEEL, [("rect", (.26, .42, .74, .48))], h=.6, lift=.4),
], [(ORD, [("line", [(.34, .40), (.62, .30)], .03), ("line", [(.40, .26), (.58, .18)], .03), ("line", [(.45, .14), (.54, .10)], .025)]),
    (OR2, [("line", [(.38, .38), (.56, .31)], .01), ("line", [(.43, .24), (.54, .19)], .01)]),
    ("#2a1a10", riv([(.28, .52), (.72, .52), (.28, .88), (.72, .88), (.16, .60), (.84, .60), (.16, .84), (.84, .84)])),
    ("#120c08", [("rect", (.36, .74, .64, .76)), ("rect", (.36, .80, .64, .82))]), (OR2, [("rect", (.46, .58, .54, .64))]),
    (OR, [("rect", (.30, .90, .42, .96)), ("rect", (.58, .90, .70, .96))])]))

NEW = {"suc": suc, "fan": fan, "prisma": prisma, "mcaja": mcaja, "int_a": int_a, "int_b": int_b, "int_c": int_c,
       "baluarte_arca": baluarte_arca, "acolito": acolito, "monolito": monolito, "ariete1": ariete1, "taladro": taladro}
