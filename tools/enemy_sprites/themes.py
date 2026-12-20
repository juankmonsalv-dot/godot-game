"""Definición de las 8 temáticas: paleta, sprites, bala, icono y explosión."""
from engine import sym

# ---------- rampas ----------
WOOD = ["#2a1408", "#4a2412", "#6e3a1a", "#93562a", "#b87a3e", "#dba062"]
RUST = ["#2a0f0a", "#4d1c12", "#7a2e18", "#a8461f", "#cf6a2c", "#f09a4a"]
SAIL = ["#3a2a1c", "#6b5338", "#9c8260", "#c8b089", "#e6d6b0", "#fff3d6"]
IRON = ["#141018", "#262028", "#3c3438", "#5a4e4c", "#7e6e66", "#a8968a"]
BRASS = ["#3a2406", "#6a420c", "#9a6a14", "#c8961e", "#ecc244", "#fff08a"]

FLESH = ["#2a0a24", "#4c1240", "#741c5c", "#a02a78", "#cc4a94", "#f07cb8"]
BELLY = ["#1e2a08", "#3a4a0e", "#5e7414", "#88a01c", "#b4c834", "#e4f070"]
CHITIN = ["#140a1c", "#281434", "#3e2050", "#5a3070", "#7c4a92", "#a874b8"]

HULK = ["#101216", "#1e2228", "#30353c", "#474d54", "#626970", "#868c90"]
HULK2 = ["#16120e", "#2a241e", "#3e362e", "#564c40", "#72665a", "#968a7c"]
RUSTD = ["#1c0c08", "#36160e", "#552414", "#74361c", "#8e4a28", "#a86438"]

WHITE = ["#1a2238", "#36466a", "#6278a0", "#9aaccc", "#d2dcee", "#f6f9ff"]
STEELB = ["#0a1430", "#132656", "#1e3c84", "#2c58b4", "#4a7ede", "#86aef6"]
GOLD = ["#3a2606", "#6a4a0c", "#a07414", "#d0a424", "#f0cc4c", "#fff29a"]

GAS = ["#1a0a2e", "#34145a", "#562488", "#7c3cb0", "#a85ed0", "#d896ee"]
GAS2 = ["#2a0a26", "#561248", "#8a2070", "#bc3c94", "#e66ab8", "#ffa8dc"]
CRYS = ["#0e1030", "#20246a", "#3a40a8", "#6466d4", "#9a96ee", "#d8d2ff"]

VOID = ["#06040a", "#100a18", "#1c1028", "#2c183e", "#422458", "#5e3478"]
VGOLD = ["#2a1a04", "#523408", "#86560e", "#b88218", "#e0b030", "#fde27a"]
VEIL = ["#0c0612", "#1e0e2c", "#341848", "#4e2468", "#6c348a", "#9050b0"]

GUN = ["#0c0e10", "#181c20", "#262c32", "#363e46", "#4a545e", "#66727c"]
GUN2 = ["#101410", "#1c221c", "#2a322a", "#3a443a", "#4e5a4e", "#6a786a"]

TSTEEL = ["#100c0a", "#221a16", "#362a22", "#4c3c30", "#665240", "#866c54"]
TORANGE = ["#2c0e02", "#541c04", "#86300a", "#bc4a10", "#e8701c", "#ffa040"]
TPLATE = ["#1a1612", "#2e2822", "#463e34", "#625648", "#82745e", "#a8987c"]


def P(ramp, shapes, mirror=False, **kw):
    d = {"ramp": ramp, "shapes": shapes, "mirror": mirror}
    d.update(kw)
    return d


def CUT(shapes, mirror=False):
    return {"cut": True, "shapes": shapes, "mirror": mirror, "ramp": []}


# ================= PIRATAS =================
pir = []
# Balandra (Chatarrero)
pir.append(("Balandra", "chatarrero", {
    "n": 52, "outline_color": "#120804", "ring": "#ff9a2e",
    "parts": [
        P(WOOD, [("poly", sym([(.5, .14), (.41, .26), (.36, .50), (.37, .78), (.42, .90), (.5, .93)]))]),
        P(WOOD, [("poly", sym([(.5, .24), (.45, .34), (.42, .55), (.44, .78), (.5, .82)]))], h=.5, bright=.12),
        P(SAIL, [("poly", [(.47, .30), (.14, .66), (.47, .70)])], h=.35, round=.3),
        P(SAIL, [("poly", [(.53, .22), (.92, .72), (.53, .76)])], h=.4, round=.3),
        P(IRON, [("rect", (.485, .18, .515, .82))], h=.3),
    ],
    "lights": [("#1a1214", [("rect", (.515, .14, .62, .21))]), ("#f2ead8", [("rect", (.55, .16, .58, .19))]),
               ("#ffb040", [("rect", (.47, .87, .53, .91))]),
               ("#8a5a30", [("rect", (.70, .50, .78, .56))])],
}))
# Brulote (Bombardero)
pir.append(("Brulote", "bombardero", {
    "n": 44, "outline_color": "#120804", "ring": "#ff9a2e",
    "parts": [
        P(WOOD, [("ell", (.20, .22, .80, .86))]),
        P(IRON, [("poly", sym([(.5, .04), (.44, .22), (.40, .28)]))], h=.6),
        P(RUST, [("ell", (.28, .30, .50, .52)), ("ell", (.50, .30, .72, .52)), ("ell", (.38, .52, .62, .76))], h=.8, round=.3),
        P(BRASS, [("rect", (.28, .40, .50, .43)), ("rect", (.50, .40, .72, .43)), ("rect", (.38, .63, .62, .66))], h=.2),
    ],
    "lights": [("#ffe070", [("rect", (.48, .48, .52, .53))]), ("#ff7a1a", [("rect", (.46, .46, .54, .48))]),
               ("#ffb040", [("rect", (.30, .82, .36, .86)), ("rect", (.64, .82, .70, .86))])],
}))
# Galeón minero (Sembrador de minas)
pir.append(("Galeón minero", "sembrador de minas", {
    "n": 60, "outline_color": "#120804", "ring": "#ff9a2e",
    "parts": [
        P(IRON, [("rect", (.16, .40, .30, .44)), ("rect", (.16, .54, .30, .58)), ("rect", (.18, .68, .30, .72))], mirror=True, h=.4),
        P(WOOD, [("poly", sym([(.5, .05), (.38, .16), (.28, .40), (.28, .80), (.34, .93), (.5, .95)]))]),
        P(WOOD, [("rect", (.34, .74, .66, .92))], h=.7, bright=.1),
        P(SAIL, [("poly", [(.18, .26), (.82, .26), (.78, .36), (.22, .36)])], h=.4, round=.3),
        P(SAIL, [("poly", [(.14, .48), (.86, .48), (.82, .60), (.18, .60)])], h=.4, round=.3),
        P(IRON, [("rect", (.488, .14, .512, .70))], h=.3),
    ],
    "lights": [("#1a1214", [("rect", (.40, .50, .60, .58))]), ("#f2ead8", [("ell", (.46, .51, .54, .57))]),
               ("#ffb040", [("rect", (.40, .80, .44, .84)), ("rect", (.56, .80, .60, .84))]),
               ("#ff5a2a", [("ell", (.45, .90, .55, .97))])],
}))
# Corsario (Francotirador)
pir.append(("Corsario", "francotirador", {
    "n": 56, "outline_color": "#120804", "ring": "#ff9a2e",
    "parts": [
        P(IRON, [("rect", (.47, .02, .53, .30))], h=.6),
        P(WOOD, [("poly", sym([(.5, .16), (.43, .30), (.40, .62), (.42, .88), (.5, .92)]))]),
        P(SAIL, [("poly", [(.52, .30), (.88, .44), (.80, .74), (.52, .70)])], h=.45, round=.3),
        P(SAIL, [("poly", [(.48, .36), (.20, .50), (.26, .68), (.48, .66)])], h=.45, round=.3),
        P(IRON, [("rect", (.488, .28, .512, .78))], h=.3),
    ],
    "lights": [("#1a1214", [("rect", (.58, .45, .76, .60))]), ("#f2ead8", [("ell", (.63, .47, .71, .54)), ("rect", (.62, .55, .72, .57))]),
               ("#ffe070", [("rect", (.48, .03, .52, .06))])],
}))

# ================= CRIATURAS =================
cri = []
cri.append(("Enjambre", "enjambre", {
    "n": 32, "outline_color": "#12040e", "ring": "#c6e832",
    "parts": [
        P(BELLY, [("ell", (.06, .38, .46, .66))], mirror=True, h=.3, round=.3),
        P(FLESH, [("ell", (.30, .34, .70, .90))]),
        P(CHITIN, [("ell", (.32, .12, .68, .44))], h=.9),
        P(CHITIN, [("line", [(.40, .16), (.34, .04)], .06)], mirror=True, h=.3),
    ],
    "lights": [("#f8ff80", [("rect", (.38, .24, .45, .31))], True), ("#c8e030", [("rect", (.47, .60, .53, .82))])],
}))
cri.append(("Sanguijuela", "sanguijuela", {
    "n": 56, "outline_color": "#12040e", "ring": "#c6e832",
    "parts": [
        P(FLESH, [("ell", (.40, .76, .60, .96))]),
        P(FLESH, [("ell", (.36, .62, .64, .84))]),
        P(FLESH, [("ell", (.32, .46, .68, .70))]),
        P(FLESH, [("ell", (.29, .30, .71, .56))]),
        P(CHITIN, [("ell", (.28, .10, .72, .40))], h=1.1),
        P(BELLY, [("ell", (.42, .40, .58, .92))], h=.2, bright=-.05),
    ],
    "lights": [("#f6e8d8", [("ell", (.38, .14, .62, .34))]), ("#3a0820", [("ell", (.43, .18, .57, .30))]),
               ("#f8ff80", [("rect", (.31, .34, .35, .38))], True)],
}))
cri.append(("Cría", "cría de sanguijuela", {
    "n": 28, "outline_color": "#12040e", "ring": "#c6e832",
    "parts": [
        P(FLESH, [("line", [(.5, .6), (.56, .76), (.48, .92)], .12)], h=.4),
        P(FLESH, [("ell", (.24, .16, .76, .68))]),
    ],
    "lights": [("#f8ff80", [("ell", (.36, .26, .64, .52))]), ("#1a0410", [("ell", (.45, .32, .56, .48))])],
}))
cri.append(("Sanguijuela madre", "jefa (vista previa)", {
    "n": 76, "outline_color": "#12040e", "ring": "#c6e832",
    "parts": [
        P(FLESH, [("line", [(.30, .60), (.14, .74), (.18, .92)], .07), ("line", [(.36, .70), (.30, .90)], .06)], mirror=True, h=.4),
        P(FLESH, [("ell", (.22, .30, .78, .86))]),
        P(BELLY, [("ell", (.16, .50, .34, .70)), ("ell", (.66, .50, .84, .70))], h=.7, round=.4),
        P(CHITIN, [("ell", (.26, .08, .74, .44))], h=1.1),
    ],
    "lights": [("#f6e8d8", [("ell", (.38, .12, .62, .30))]), ("#3a0820", [("ell", (.43, .15, .57, .26))]),
               ("#f8ff80", [("ell", (.30, .30, .37, .37)), ("ell", (.40, .36, .45, .41))], True),
               ("#1a0410", [("rect", (.32, .32, .35, .35))], True),
               ("#e4f070", [("ell", (.22, .56, .27, .61)), ("ell", (.73, .56, .78, .61))])],
}))

# ================= DERRELICTOS =================
der = []
der.append(("Torreta muerta", "torreta muerta", {
    "n": 48, "outline_color": "#060708", "ring": "#e83a3a",
    "parts": [
        P(HULK, [("poly", [(.30, .10), (.70, .10), (.90, .30), (.90, .70), (.70, .90), (.30, .90), (.10, .70), (.10, .30)])], h=.6),
        P(RUSTD, [("ell", (.14, .58, .40, .86)), ("ell", (.66, .16, .84, .34))], h=.3, round=.4),
        CUT([("poly", [(.62, .90), (.78, .70), (.94, .76), (.86, .96)])]),
        P(HULK2, [("ell", (.28, .28, .72, .72))], h=1.0),
        P(HULK, [("rect", (.36, .02, .42, .34)), ("rect", (.47, .00, .53, .34)), ("rect", (.58, .08, .64, .34))], h=.5),
    ],
    "lights": [("#ff3030", [("rect", (.46, .46, .54, .54))]), ("#ffd0a0", [("rect", (.80, .66, .83, .69)), ("rect", (.74, .72, .76, .74))]),
               ("#0a0a0c", [("rect", (.58, .02, .64, .08))])],
}))
der.append(("Torreta", "torreta", {
    "n": 40, "outline_color": "#060708", "ring": "#e83a3a",
    "parts": [
        P(HULK2, [("rect", (.16, .30, .84, .90))], h=.5, round=.1),
        P(HULK, [("line", [(.16, .30), (.84, .90)], .05), ("line", [(.84, .30), (.16, .90)], .05)], h=.2),
        CUT([("poly", [(.16, .70), (.30, .80), (.20, .92), (.12, .92)])]),
        P(HULK, [("ell", (.28, .34, .72, .78))], h=1.1),
        P(IRON, [("rect", (.45, .04, .55, .44))], h=.5),
        CUT([("poly", [(.56, .40), (.72, .42), (.64, .54)])]),
    ],
    "lights": [("#ff3030", [("rect", (.36, .50, .42, .56))]), ("#5a1010", [("rect", (.58, .60, .64, .66))])],
}))
der.append(("Torreta espiral", "torreta espiral", {
    "n": 56, "outline_color": "#060708", "ring": "#e83a3a",
    "parts": [
        P(HULK, [("rect", (.44, .04, .56, .96)), ("rect", (.04, .44, .96, .56))], h=.5),
        CUT([("rect", (.03, .40, .22, .60)), ("poly", [(.40, .85), (.60, .90), (.60, 1.0), (.40, 1.0)])]),
        P(HULK2, [("ell", (.24, .24, .76, .76))], h=.8),
        P(RUSTD, [("ell", (.30, .30, .52, .50))], h=.4, round=.4),
        P(HULK, [("ell", (.36, .36, .64, .64))], h=1.1),
    ],
    "lights": [("#ff3030", [("rect", (.47, .06, .53, .10)), ("rect", (.90, .47, .94, .53))]),
               ("#ff6a50", [("ell", (.45, .45, .55, .55))]), ("#ffd0a0", [("rect", (.22, .46, .24, .48)), ("rect", (.25, .52, .27, .54))])],
}))
der.append(("Lanzamisiles", "lanzamisiles", {
    "n": 48, "outline_color": "#060708", "ring": "#e83a3a",
    "parts": [
        P(HULK2, [("rect", (.18, .16, .82, .84))], h=.8, round=.08),
        P(RUSTD, [("poly", [(.60, .60), (.82, .56), (.82, .84), (.56, .84)])], h=.3),
        P(HULK, [("poly", [(.82, .30), (.96, .40), (.90, .62), (.80, .52)])], h=.4),
    ],
    "lights": [("#0a0a0c", [("ell", (.26, .24, .40, .38)), ("ell", (.44, .24, .58, .38)), ("ell", (.26, .44, .40, .58)), ("ell", (.44, .44, .58, .58))]),
               ("#ff3030", [("ell", (.30, .28, .36, .34))]), ("#7a2020", [("ell", (.48, .48, .54, .54))]),
               ("#ffd0a0", [("rect", (.80, .52, .82, .54))])],
}))

# ================= ORDEN GALÁCTICO =================
ord_ = []
ord_.append(("Guardián", "guardián", {
    "n": 48, "outline_color": "#0a1022", "ring": "#7aa8ff",
    "parts": [
        P(STEELB, [("poly", [(.20, .50), (.06, .80), (.20, .86), (.32, .72)])], mirror=True, h=.4),
        P(WHITE, [("poly", sym([(.5, .06), (.24, .16), (.20, .48), (.30, .74), (.5, .94)]))]),
        P(STEELB, [("poly", sym([(.5, .14), (.32, .22), (.30, .46), (.5, .56)]))], h=.6, lift=.2),
    ],
    "lights": [("#ffe070", [("poly", [(.5, .24), (.54, .34), (.64, .34), (.56, .40), (.59, .50), (.5, .44), (.41, .50), (.44, .40), (.36, .34), (.46, .34)])]),
               ("#9cc8ff", [("rect", (.42, .88, .46, .94)), ("rect", (.54, .88, .58, .94))])],
}))
ord_.append(("Baluarte", "baluarte", {
    "n": 60, "outline_color": "#0a1022", "ring": "#7aa8ff",
    "parts": [
        P(WHITE, [("poly", sym([(.5, .40), (.34, .46), (.32, .80), (.40, .92), (.5, .92)]))], h=.8),
        P(STEELB, [("poly", [(.04, .44), (.14, .22), (.32, .10), (.5, .06), (.68, .10), (.86, .22), (.96, .44), (.84, .42), (.72, .26), (.5, .20), (.28, .26), (.16, .42)])], h=.7, round=.25),
        P(WHITE, [("poly", [(.10, .40), (.18, .26), (.32, .16), (.5, .12), (.68, .16), (.82, .26), (.90, .40), (.84, .38), (.72, .24), (.5, .18), (.28, .24), (.16, .38)])], h=.4, bright=.1),
    ],
    "lights": [("#ffe070", [("ell", (.45, .58, .55, .68))]), ("#9cc8ff", [("rect", (.40, .88, .44, .94)), ("rect", (.56, .88, .60, .94))]),
               ("#c8dcff", [("rect", (.48, .13, .52, .17))])],
}))
ord_.append(("Francotirador", "francotirador", {
    "n": 56, "outline_color": "#0a1022", "ring": "#7aa8ff",
    "parts": [
        P(STEELB, [("poly", [(.44, .62), (.24, .86), (.30, .90), (.46, .80)])], mirror=True, h=.4),
        P(WHITE, [("poly", sym([(.5, .02), (.46, .30), (.42, .70), (.44, .92), (.5, .94)]))]),
        P(STEELB, [("rect", (.47, .40, .53, .74))], h=.4, lift=.2),
    ],
    "lights": [("#ffe070", [("rect", (.47, .32, .53, .37))]), ("#9cc8ff", [("rect", (.47, .90, .53, .95))])],
}))
ord_.append(("Escudero", "escudero", {
    "n": 48, "outline_color": "#0a1022", "ring": "#7aa8ff",
    "parts": [
        P(WHITE, [("ell", (.08, .30, .34, .70))], mirror=True, h=.9),
        P(STEELB, [("rect", (.30, .44, .70, .56))], h=.4),
        P(WHITE, [("poly", sym([(.5, .14), (.38, .26), (.36, .74), (.5, .86)]))]),
    ],
    "lights": [("#9cc8ff", [("ell", (.15, .42, .27, .58))], True), ("#ffe070", [("rect", (.47, .40, .53, .60))]),
               ("#5a8aee", [("rect", (.20, .26, .22, .28)), ("rect", (.20, .72, .22, .74))], True)],
}))

# ================= NEBULOSA =================
neb = []
neb.append(("Interferidor", "interferidor", {
    "n": 48, "outline": False, "soft": True, "ring": "#ff7ad0", "ring_dither": True,
    "parts": [
        P(GAS, [("line", [(.30, .50), (.26, .70), (.32, .92)], .05), ("line", [(.42, .52), (.40, .80)], .05)], mirror=True, h=.4),
        P(GAS, [("ell", (.14, .10, .86, .62))], round=.3),
        P(GAS2, [("ell", (.30, .22, .70, .52))], h=.6, round=.4, lift=.3),
    ],
    "lights": [("#fff0fa", [("ell", (.44, .30, .56, .42))]), ("#ffa8dc", [("rect", (.22, .30, .25, .33)), ("rect", (.74, .20, .77, .23)), ("rect", (.70, .44, .72, .46))])],
}))
neb.append(("Succionador", "succionador", {
    "n": 48, "outline": False, "soft": True, "ring": "#ff7ad0", "ring_dither": True,
    "parts": [
        P(GAS, [("ell", (.06, .06, .94, .94))], round=.25),
        CUT([("ell", (.32, .32, .68, .68))]),
        P(GAS2, [("line", [(.5, .16), (.78, .30), (.80, .56)], .07), ("line", [(.5, .84), (.22, .70), (.20, .44)], .07)], h=.6),
    ],
    "lights": [("#fff0fa", [("ell", (.44, .44, .56, .56))]), ("#ffa8dc", [("ell", (.40, .40, .60, .60))]), ("#fff0fa", [("ell", (.46, .46, .54, .54))])],
}))
neb.append(("Fantasma", "fantasma", {
    "n": 44, "outline": False, "soft": True, "ring": "#ff7ad0", "ring_dither": True,
    "parts": [
        P(GAS, [("poly", [(.5, .08), (.76, .24), (.80, .56), (.70, .80), (.60, .96), (.52, .78), (.40, .94), (.34, .74), (.22, .84), (.22, .50), (.26, .22)])], round=.3),
        P(GAS2, [("ell", (.30, .18, .70, .54))], h=.6, round=.4, lift=.2),
    ],
    "lights": [("#fff0fa", [("ell", (.34, .30, .44, .40)), ("ell", (.56, .30, .66, .40))])],
}))
neb.append(("Prisma (Espectro)", "espectro, versión Nebulosa", {
    "n": 44, "outline": False, "soft": False, "ring": "#ff7ad0", "ring_dither": True,
    "parts": [
        P(CRYS, [("poly", [(.5, .04), (.72, .40), (.5, .96), (.28, .40)])], round=.08),
        P(GAS2, [("poly", [(.5, .04), (.72, .40), (.5, .50)])], h=.5, bright=.15, round=.08),
        P(CRYS, [("poly", [(.16, .30), (.26, .46), (.16, .62), (.08, .46)]), ("poly", [(.84, .30), (.92, .46), (.84, .62), (.74, .46)])], h=.5, round=.08),
    ],
    "lights": [("#fff0fa", [("rect", (.47, .38, .53, .44))])],
}))

# ================= CULTO DEL VACÍO =================
cul = []
cul.append(("Parpadeador", "parpadeador", {
    "n": 48, "outline_color": "#000000", "ring": "#b05cff",
    "parts": [
        P(VOID, [("poly", [(.5, .02), (.60, .40), (.98, .5), (.60, .60), (.5, .98), (.40, .60), (.02, .5), (.40, .40)])], round=.1, bright=.15),
        P(VGOLD, [("poly", [(.5, .02), (.54, .40), (.5, .46)]), ("poly", [(.02, .5), (.40, .46), (.46, .5)])], h=.3, bright=.1),
        P(VEIL, [("ell", (.34, .34, .66, .66))], h=.8),
    ],
    "lights": [("#e8d8ff", [("ell", (.40, .44, .60, .56))]), ("#ffcc30", [("ell", (.46, .44, .54, .56))]), ("#000000", [("rect", (.485, .45, .515, .55))])],
}))
cul.append(("Velado (Espectro)", "espectro", {
    "n": 48, "outline_color": "#000000", "ring": "#b05cff",
    "parts": [
        P(VEIL, [("poly", [(.5, .04), (.74, .30), (.86, .80), (.72, .70), (.62, .94), (.5, .80), (.38, .94), (.28, .70), (.14, .80), (.26, .30)])], round=.15),
        P(VOID, [("ell", (.34, .20, .66, .50))], h=.3, bright=-.2),
        P(VGOLD, [("rect", (.48, .54, .52, .82))], h=.2),
    ],
    "lights": [("#c890ff", [("rect", (.40, .32, .45, .36)), ("rect", (.55, .32, .60, .36))]),
               ("#ffcc30", [("rect", (.44, .60, .56, .62)), ("rect", (.44, .70, .56, .72))])],
}))
cul.append(("Acólito", "nuevo (propuesta)", {
    "n": 48, "outline_color": "#000000", "ring": "#b05cff",
    "parts": [
        P(VOID, [("poly", [(.40, .30), (.06, .14), (.18, .54), (.40, .62)])], mirror=True, bright=.2, round=.1),
        P(VGOLD, [("poly", [(.40, .30), (.06, .14), (.12, .30)])], mirror=True, h=.3),
        P(VEIL, [("poly", sym([(.5, .04), (.40, .24), (.38, .70), (.5, .96)]))]),
    ],
    "lights": [("#ffcc30", [("poly", [(.5, .40), (.58, .54), (.42, .54)])]), ("#c890ff", [("rect", (.47, .48, .53, .52))]),
               ("#b05cff", [("rect", (.46, .86, .54, .92))])],
}))
cul.append(("Monolito rúnico", "nuevo (propuesta)", {
    "n": 52, "outline_color": "#000000", "ring": "#b05cff",
    "parts": [
        P(VOID, [("poly", [(.34, .04), (.66, .04), (.72, .90), (.28, .90)])], h=.7, round=.08, bright=.15),
        P(VGOLD, [("rect", (.30, .86, .70, .96))], h=.4),
    ],
    "lights": [("#b05cff", [("rect", (.46, .14, .54, .16)), ("rect", (.49, .10, .51, .24)), ("rect", (.42, .34, .58, .36)), ("rect", (.42, .34, .44, .46)),
                            ("rect", (.56, .40, .58, .52)), ("rect", (.44, .58, .56, .60)), ("rect", (.49, .58, .51, .72))]),
               ("#e8d8ff", [("rect", (.49, .16, .51, .18))]),
               ("#ffcc30", [("ell", (.14, .40, .22, .48)), ("ell", (.78, .52, .86, .60))])],
}))

# ================= MÁQUINAS =================
maq = []
maq.append(("Trazador", "trazador", {
    "n": 40, "outline_color": "#020403", "ring": "#9cff3a",
    "parts": [
        P(GUN, [("poly", [(.5, .04), (.92, .60), (.70, .60), (.5, .40), (.30, .60), (.08, .60)])], round=.1),
        P(GUN2, [("poly", [(.5, .44), (.66, .56), (.66, .80), (.5, .92), (.34, .80), (.34, .56)])], h=.9, round=.15),
    ],
    "lights": [("#9cff3a", [("line", [(.5, .12), (.20, .54)], .03), ("line", [(.5, .12), (.80, .54)], .03)]),
               ("#e8ffc0", [("rect", (.46, .62, .54, .74))]), ("#4a8a1a", [("rect", (.38, .86, .62, .90))])],
}))
maq.append(("Enlazador", "enlazador", {
    "n": 44, "outline_color": "#020403", "ring": "#9cff3a",
    "parts": [
        P(GUN, [("rect", (.46, .02, .54, .30)), ("line", [(.5, .5), (.10, .80)], .08), ("line", [(.5, .5), (.90, .80)], .08)], h=.4),
        P(GUN2, [("poly", [(.5, .22), (.74, .36), (.74, .64), (.5, .78), (.26, .64), (.26, .36)])], round=.12),
    ],
    "lights": [("#9cff3a", [("ell", (.40, .40, .60, .60)), ("rect", (.47, .02, .53, .06)), ("rect", (.08, .78, .14, .84)), ("rect", (.86, .78, .92, .84))]),
               ("#e8ffc0", [("ell", (.46, .46, .54, .54))])],
}))
maq.append(("Barredor", "barredor", {
    "n": 56, "outline_color": "#020403", "ring": "#9cff3a",
    "parts": [
        P(GUN, [("rect", (.04, .40, .96, .58))], h=.6, round=.1),
        P(GUN2, [("rect", (.06, .34, .16, .64)), ("rect", (.84, .34, .94, .64))], h=.8, round=.1),
        P(GUN2, [("ell", (.30, .22, .70, .74))]),
    ],
    "lights": [("#0a120a", [("ell", (.38, .30, .62, .54))]), ("#9cff3a", [("ell", (.42, .34, .58, .50))]), ("#e8ffc0", [("ell", (.47, .38, .53, .44))]),
               ("#4a8a1a", [("rect", (.20, .47, .28, .50)), ("rect", (.72, .47, .80, .50))])],
}))
maq.append(("Dron cubo", "nuevo (propuesta)", {
    "n": 36, "outline_color": "#020403", "ring": "#9cff3a",
    "parts": [
        P(GUN, [("ell", (.02, .02, .30, .30)), ("ell", (.70, .02, .98, .30)), ("ell", (.02, .70, .30, .98)), ("ell", (.70, .70, .98, .98))], h=.3),
        P(GUN2, [("rect", (.22, .22, .78, .78))], round=.1),
    ],
    "lights": [("#9cff3a", [("rect", (.40, .40, .60, .60))]), ("#e8ffc0", [("rect", (.46, .46, .54, .54))]),
               ("#4a8a1a", [("rect", (.26, .26, .32, .32)), ("rect", (.68, .68, .74, .74))])],
}))

# ================= TITANES =================
tit = []
tit.append(("Imán", "imán", {
    "n": 60, "outline_color": "#0a0604", "ring": "#ff8a1e",
    "parts": [
        P(TSTEEL, [("line", [(.24, .88), (.24, .40), (.36, .18), (.5, .14), (.64, .18), (.76, .40), (.76, .88)], .20)], round=.2),
        P(TORANGE, [("rect", (.12, .74, .36, .94)), ("rect", (.64, .74, .88, .94))], h=.8, round=.15),
    ],
    "lights": [("#ffd070", [("rect", (.16, .90, .32, .93)), ("rect", (.68, .90, .84, .93))]),
               ("#2a1a10", [("rect", (.17, .79, .19, .81)), ("rect", (.29, .79, .31, .81)), ("rect", (.69, .79, .71, .81)), ("rect", (.81, .79, .83, .81)),
                            ("rect", (.20, .45, .22, .47)), ("rect", (.78, .45, .80, .47)), ("rect", (.49, .20, .51, .22))])],
}))
tit.append(("Torreta de abanico", "torreta de abanico", {
    "n": 56, "outline_color": "#0a0604", "ring": "#ff8a1e",
    "parts": [
        P(TSTEEL, [("rect", (.47, .06, .53, .36)), ("line", [(.42, .40), (.20, .12)], .06), ("line", [(.58, .40), (.80, .12)], .06),
                   ("line", [(.38, .46), (.08, .30)], .06), ("line", [(.62, .46), (.92, .30)], .06)], h=.4),
        P(TPLATE, [("poly", [(.30, .30), (.70, .30), (.88, .60), (.70, .90), (.30, .90), (.12, .60)])], round=.12),
        P(TORANGE, [("poly", [(.38, .40), (.62, .40), (.72, .60), (.62, .80), (.38, .80), (.28, .60)])], h=.8, round=.15),
    ],
    "lights": [("#2a1a10", [("rect", (.32, .34, .34, .36)), ("rect", (.66, .34, .68, .36)), ("rect", (.32, .84, .34, .86)), ("rect", (.66, .84, .68, .86)),
                            ("rect", (.16, .59, .18, .61)), ("rect", (.82, .59, .84, .61))]),
               ("#ffd070", [("rect", (.46, .56, .54, .64))])],
}))
tit.append(("Coloso (Guardián)", "guardián, versión Titanes", {
    "n": 60, "outline_color": "#0a0604", "ring": "#ff8a1e",
    "parts": [
        P(TSTEEL, [("rect", (.20, .10, .80, .88))], round=.1),
        P(TORANGE, [("rect", (.14, .16, .34, .48)), ("rect", (.14, .52, .34, .84))], mirror=True, h=.7, round=.12),
        P(TPLATE, [("rect", (.38, .06, .62, .40))], h=.8, round=.12),
    ],
    "lights": [("#2a1a10", [("rect", (.17, .19, .19, .21)), ("rect", (.29, .19, .31, .21)), ("rect", (.17, .43, .19, .45)), ("rect", (.29, .43, .31, .45)),
                            ("rect", (.17, .55, .19, .57)), ("rect", (.29, .79, .31, .81))], True),
               ("#ffd070", [("rect", (.44, .14, .56, .18))]), ("#ff8a1e", [("rect", (.36, .88, .44, .94)), ("rect", (.56, .88, .64, .94))])],
}))
tit.append(("Ariete", "nuevo (propuesta)", {
    "n": 56, "outline_color": "#0a0604", "ring": "#ff8a1e",
    "parts": [
        P(TSTEEL, [("poly", sym([(.5, .20), (.30, .30), (.26, .80), (.36, .94), (.5, .94)]))]),
        P(TORANGE, [("poly", sym([(.5, .02), (.14, .14), (.10, .30), (.36, .26), (.5, .24)]))], h=.8, round=.1),
    ],
    "lights": [("#2a1a10", [("rect", (.20, .17, .22, .19)), ("rect", (.34, .12, .36, .14)), ("rect", (.30, .50, .32, .52)), ("rect", (.30, .70, .32, .72))], True),
               ("#ffd070", [("rect", (.46, .40, .54, .70))]), ("#ff8a1e", [("rect", (.40, .92, .60, .96))])],
}))

# ---------- balas e iconos ----------
BULLETS = {
    "pir": ["....oo....", "..oOOOOo..", ".oOOddOOo.", ".OOddddOO.", "oOdddddOOo", "oOddddOOOo", ".OOddOOOO.", ".oOOOOOOo.", "..oOOOOo..", "....oo...."],
    "cri": ["...gg.....", "..gGGg....", ".gGWGGg...", ".gGGGGGg..", "gGGGGGGg..", ".gGGGGGg..", "..gGGGg.g.", "...gg..gG.", ".......gg.", "......g..."],
    "der": ["...rr...", "..rRRr..", "..rWWr..", "..rWWr..", "..rWWr..", "..rRRr..", "..rRRr..", "...rr...", "...r....", "....r..."],
    "ord": ["...b...", "..bWb..", "..bWb..", "..bWb..", ".bWWWb.", ".bWWWb.", "..bWb..", "..bWb..", "..bWb..", "...b...", "...b...", "...b..."],
    "neb": ["..p..p...", "....pp.p.", ".pPPPPp..", "pPPWWPPp.", ".PPWWWPP.", "pPPWWPPp.", ".pPPPPp.p", "p..pp....", "....p..p."],
    "cul": ["....v....", "...vVv...", "..vVKVv..", "vvVKKKVvv", "..vVKVv..", "...vVv...", "....v...."],
    "maq": ["....l....", "...lLl...", "..lLWLl..", ".lLWWWLl.", "..lLWLl..", "...lLl...", "....l...."],
    "tit": [".tttt.", "tTTTTt", "tTWWTt", "tTWWTt", "tTTTTt", "tTTTTt", "tTTTTt", ".tTTt.", "..tt..", "..t...", "...t.."],
}
BULLET_COLORS = {
    "pir": {"o": "#c8501a", "O": "#ff9a2e", "d": "#3a1a0a"},
    "cri": {"g": "#7a9a10", "G": "#d4f040", "W": "#fbffd0"},
    "der": {"r": "#a01818", "R": "#ff3a30", "W": "#ffd8c8"},
    "ord": {"b": "#3c6ad8", "W": "#ffffff"},
    "neb": {"p": "#c03a90", "P": "#ff7ad0", "W": "#fff0fa"},
    "cul": {"v": "#6a24b0", "V": "#b05cff", "K": "#08040e"},
    "maq": {"l": "#4a9a10", "L": "#9cff3a", "W": "#f0ffd8"},
    "tit": {"t": "#a04a10", "T": "#ff8a1e", "W": "#ffe0a0"},
}
ICONS = {
    "pir": ["..WWWWW..", ".WWWWWWW.", ".WKKWKKW.", ".WKKWKKW.", ".WWW.WWW.", "..WWWWW..", "..W.W.W..", "W.......W", ".W.....W.", "..W...W..", "...W.W...", "..W...W..", ".W.....W.", "W.......W"],
    "cri": ["...GGGGG...", ".GGWWWWWGG.", "GGWWWKWWWGG", "GWWWKKKWWWG", "GGWWWKWWWGG", ".GGWWWWWGG.", "...GGGGG..."],
    "der": ["....R....", "...RKR...", "...RKR...", "..RKKKR..", "..RKRKR..", ".RKKRKKR.", ".RKKKKKR.", "RKKKRKKKR", "RRRRRRRRR"],
    "ord": ["....Y....", "...YYY...", "YYYYYYYYY", ".YYYYYYY.", "..YYYYY..", ".YYY.YYY.", ".YY...YY.", "B.......B", "BB.....BB", ".BBBBBBB."],
    "neb": ["..PPPP...", ".P....P..", "P..PP..P.", "P.P..P.P.", "P.P.WP.P.", "P..PP..P.", ".P....P..", "..PPPP.P."],
    "cul": ["....Y....", "...Y.Y...", "...Y.Y...", "..Y...Y..", "..YVVVY..", ".YVWKWVY.", ".Y.VVV.Y.", "Y.......Y", "YYYYYYYYY"],
    "maq": ["..L.L.L..", ".LLLLLLL.", "LLL...LLL", ".L..W..L.", "LL.WWW.LL", ".L..W..L.", "LLL...LLL", ".LLLLLLL.", "..L.L.L.."],
    "tit": [".T.T.T.T.", "TTTTTTTTT", "TKTTTTTKT", "TTTTTTTTT", "TTTKKKTTT", "TTTTTTTTT", "TKTTTTTKT", ".TTTTTTT.", "..TTTTT.."],
}
ICON_COLORS = {
    "pir": {"W": "#f2ead8", "K": "#1a1214"},
    "cri": {"G": "#cc4a94", "W": "#f8ff80", "K": "#1a0410"},
    "der": {"R": "#ff3a30", "K": "#2a2d30"},
    "ord": {"Y": "#ffe070", "B": "#4a7ede"},
    "neb": {"P": "#ff7ad0", "W": "#fff0fa"},
    "cul": {"Y": "#ffcc30", "V": "#b05cff", "W": "#e8d8ff", "K": "#000000"},
    "maq": {"L": "#9cff3a", "W": "#f0ffd8"},
    "tit": {"T": "#ff8a1e", "K": "#2a1a10"},
}

THEMES = [
    # key, nombre, etapa, idea, swatches, explosión(tipo, colores), texto de explosión, sprites
    ("pir", "Piratas", 1, "Barcos de saqueo: casco de madera y óxido, velas solares, cañones de banda.",
     ["#4a2412", "#93562a", "#dba062", "#e6d6b0", "#c8961e", "#ff9a2e", "#1a1214"],
     ("plank", ["#6e3a1a", "#b87a3e", "#ff9a2e", "#ffe070"]), "Astillas de madera + fogonazo naranja", "Balas de cañón naranjas", pir),
    ("cri", "Criaturas", 1, "Carne magenta, vientre ácido, ojos amarillos. Sin metal ni líneas rectas.",
     ["#4c1240", "#a02a78", "#f07cb8", "#5a3070", "#88a01c", "#e4f070", "#f8ff80"],
     ("blob", ["#a02a78", "#cc4a94", "#b4c834", "#f8ff80"]), "Salpicadura de baba y vísceras", "Escupitajo ácido", cri),
    ("der", "Derrelictos", 1, "Chatarra gris apagada, óxido, trozos que faltan y luces rojas de alarma.",
     ["#1e2228", "#474d54", "#868c90", "#564c40", "#74361c", "#ff3030", "#ffd0a0"],
     ("spark", ["#474d54", "#868c90", "#ff3a30", "#ffd0a0"]), "Chispas y fragmentos de chapa", "Rayo rojo corto", der),
    ("ord", "Orden galáctico", 2, "Flota militar: blanco y azul acero, simetría perfecta, emblema dorado.",
     ["#36466a", "#9aaccc", "#f6f9ff", "#1e3c84", "#4a7ede", "#ffe070", "#9cc8ff"],
     ("shard", ["#d2dcee", "#4a7ede", "#ffe070", "#ffffff"]), "Esquirlas blancas, anillo limpio", "Lanza blanca de borde azul", ord_),
    ("neb", "Nebulosa", 2, "Gas violeta y rosa translúcido, bordes que se deshacen, núcleos brillantes.",
     ["#34145a", "#7c3cb0", "#d896ee", "#8a2070", "#e66ab8", "#ffa8dc", "#fff0fa"],
     ("puff", ["#7c3cb0", "#e66ab8", "#ffa8dc", "#fff0fa"]), "Nube de gas que se disipa", "Orbe rosa difuso", neb),
    ("cul", "Culto del vacío", 2, "Negro casi puro con filo dorado, runas violetas y un ojo vigilante.",
     ["#06040a", "#1c1028", "#422458", "#6c348a", "#b88218", "#fde27a", "#b05cff"],
     ("rune", ["#422458", "#b05cff", "#ffcc30", "#e8d8ff"]), "Implosión con runas", "Orbe violeta de núcleo negro", cul),
    ("maq", "Máquinas rebeldes", 3, "Gris metal frío, módulos hexagonales y circuitos verde lima.",
     ["#181c20", "#363e46", "#66727c", "#2a322a", "#4a8a1a", "#9cff3a", "#e8ffc0"],
     ("bolt", ["#363e46", "#66727c", "#9cff3a", "#e8ffc0"]), "Tornillos, píxeles y cortocircuito", "Rombo verde lima", maq),
    ("tit", "Titanes antiguos", 3, "Acero viejo y placas naranjas, remaches. Grandes, cuadrados y lentos.",
     ["#221a16", "#4c3c30", "#866c54", "#86300a", "#e8701c", "#ffa040", "#ffd070"],
     ("plate", ["#4c3c30", "#866c54", "#e8701c", "#ffd070"]), "Placas pesadas que salen volando", "Obús naranja pesado", tit),
]
