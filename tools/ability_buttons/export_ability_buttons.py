"""Botones táctiles de la habilidad, uno por nave, como mandos de su cabina (Juan, 2026-12-26).

Uso: python3 tools/ability_buttons/export_ability_buttons.py [lámina.png]   (numpy y Pillow)
Escribe game/assets/textures/ability_buttons/<id de la habilidad>.png: tres cuadros de 80x80 en fila
(encendido, pulsado, apagado). Los usa AbilityButton (game/ui/touch_controls/ability_button.gd).
"""
import math
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(ROOT, "tools", "enemy_sprites"))
from engine import hexc, render, sym  # noqa: E402

OUT = os.path.join(ROOT, "game", "assets", "textures", "ability_buttons")
SIZE = 80
C = .5

STEEL = ["#141826", "#2a3148", "#46506e", "#6c7a9c", "#a2b0cc", "#eaf2ff"]
DARK = ["#0c0e18", "#141826", "#1e2436", "#2a3148", "#3a4460", "#5a6688"]
BRONZE = ["#1c1008", "#40260e", "#6e4418", "#a06a28", "#d09a4a", "#ffe0a0"]
GUNMETAL = ["#10141a", "#20282e", "#364248", "#546468", "#80949a", "#c8dcdc"]
NIGHT = ["#0a0612", "#1c1028", "#321c44", "#4e2e66", "#7a4e96", "#c8a0e0"]
GOLD = ["#241404", "#5a3608", "#966212", "#d09a26", "#f6cf5c", "#fff4c0"]
IVORY = ["#1a1830", "#343458", "#5c5e8c", "#8e92c0", "#c4c8ea", "#ffffff"]

GREEN = ["#06241c", "#0c4a36", "#148458", "#26c080", "#66ffb2", "#e0fff0"]
ORANGE = ["#241006", "#56280a", "#94480e", "#d0761a", "#ffae44", "#ffe9b4"]
PINK = ["#2a0618", "#5e0c30", "#a0164e", "#e0326e", "#ff6e9c", "#ffe0ea"]
VIOLET = ["#160e34", "#302066", "#543ea4", "#7e68dc", "#b09cff", "#f0eaff"]
LIME = ["#12220c", "#254a18", "#418028", "#6cb83c", "#a8e868", "#ecffc8"]
HAZARD = ["#241c04", "#584408", "#94760e", "#d4ae1c", "#ffe04c", "#fffbd0"]
BLUE = ["#080e30", "#122062", "#2038a4", "#3a5ce4", "#7a98ff", "#e0e8ff"]
RED = ["#24060a", "#560e14", "#981c1e", "#dc3c2a", "#ff7a4a", "#ffe0b0"]
MAGENTA = ["#1e0628", "#440c5a", "#741a94", "#a834d0", "#dc74ff", "#fae0ff"]


def poly(*points): return ("poly", list(points))
def ell(r, x=C, y=C, ry=None): return ("ell", (x - r, y - (ry or r), x + r, y + (ry or r)))
def rect(*box): return ("rect", box)
def line(points, width): return ("line", points, width)


def polar(radius, degrees, x=C, y=C):
    angle = math.radians(degrees)
    return (x + radius * math.cos(angle), y + radius * math.sin(angle))


def ngon(sides, radius, start=-90, x=C, y=C):
    return poly(*[polar(radius, start + 360 * i / sides, x, y) for i in range(sides)])


def arc(radius, start, end, width, x=C, y=C):
    steps = max(4, int(abs(end - start) / 10))
    return line([polar(radius, start + (end - start) * i / steps, x, y) for i in range(steps + 1)], width)


def star(count, inner, outer, spread, start=-90, taper=.6):
    """Dientes o aletas alrededor del centro."""
    shapes = []
    for i in range(count):
        a = start + 360 * i / count
        shapes.append(poly(polar(inner, a - spread), polar(outer, a - spread * taper),
                           polar(outer, a + spread * taper), polar(inner, a + spread)))
    return shapes


def part(ramp, shapes, mirror=False, **extra):
    return dict(ramp=ramp, shapes=shapes, mirror=mirror, **extra)


def drop(shape, dy):
    kind = shape[0]
    if kind == "ell":
        x0, y0, x1, y1 = shape[1]
        return ("ell", (x0, y0 + dy, x1, y1 + dy))
    if kind == "rect":
        x0, y0, x1, y1 = shape[1]
        return ("rect", (x0, y0 + dy, x1, y1 + dy))
    moved = [(x, y + dy) for x, y in shape[1]]
    return (kind, moved) + tuple(shape[2:])


# Por habilidad: housing (piezas del marco), well (hueco), cap (tapa), color, icon (grabado de la
# tapa), leds (luces del marco) y, si hace falta, paint (franjas fijas) y facets (caras de la tapa).
BUTTONS = {
    # Caza: marco de flecha con alerones; galones de impulso.
    "dash": dict(
        housing=[part(STEEL, [poly((.20, .30), (.03, .52), (.03, .74), (.22, .72))], True, h=.6),
                 part(STEEL, [poly(*sym([(.5, .03), (.24, .13), (.10, .40), (.12, .74), (.30, .94), (.5, .97)]))], h=1)],
        well=[poly(*sym([(.5, .12), (.28, .20), (.17, .42), (.18, .70), (.33, .87), (.5, .89)]))],
        cap=[poly(*sym([(.5, .16), (.31, .23), (.21, .43), (.22, .66), (.35, .81), (.5, .83)]))], color=GREEN,
        icon=[poly(*sym([(.5, .25 + d), (.33, .40 + d), (.33, .50 + d), (.5, .35 + d)])) for d in (0, .15, .30)],
        leds=[rect(.055, .56, .085, .69), rect(.915, .56, .945, .69)]),
    # Tanque: placa blindada con remaches y franjas; onda alrededor de un núcleo.
    "shockwave": dict(
        housing=[part(BRONZE, [poly((.14, .04), (.86, .04), (.96, .14), (.96, .86), (.86, .96), (.14, .96), (.04, .86), (.04, .14))], h=1),
                 part(STEEL, [ell(.045, x, y) for x in (.14, .86) for y in (.14, .86)], h=1, lift=.2)],
        paint=[("#1c1008", [poly((x, .045), (x + .05, .045), (x + .01, .095), (x - .04, .095)) for x in (.30, .40, .50, .60, .70)])],
        well=[ngon(8, .415, 22.5)], cap=[ngon(8, .355, 22.5, y=.49)], color=ORANGE,
        icon=[ell(.075, y=.49), arc(.155, 0, 360, .036, y=.49), arc(.245, -60, 60, .036, y=.49), arc(.245, 120, 240, .036, y=.49)],
        leds=[rect(.055, .44, .08, .56), rect(.92, .44, .945, .56)]),
    # Láser: anillo de lentes; rayo.
    "overcharge": dict(
        housing=[part(DARK, star(6, .36, .485, 11, -60), h=.7), part(STEEL, [ell(.43)], h=1)],
        well=[ell(.375)], cap=[ell(.325, y=.485)], color=PINK,
        icon=[poly((.56, .23), (.36, .52), (.48, .52), (.43, .75), (.65, .43), (.52, .43))],
        leds=[ell(.024, *polar(.455, a)) for a in (-60, 0, 60, 120, 180, 240)]),
    # Cristal: cuatro garras que sujetan una gema tallada; rayo que se parte.
    "phase": dict(
        housing=[part(IVORY, [poly(*sym([(.5, .01), (.40, .15), (.40, .26)])), poly(*sym([(.5, .99), (.40, .85), (.40, .74)])),
                              poly((.01, .5), (.15, .40), (.26, .40), (.26, .60), (.15, .60)), poly((.99, .5), (.85, .40), (.74, .40), (.74, .60), (.85, .60))], h=1),
                 part(DARK, [ngon(8, .43, 22.5)], h=.7)],
        well=[ngon(8, .385, 22.5)], cap=[ngon(8, .35, 22.5, y=.485)], color=VIOLET,
        facets=[(1, [poly(polar(.35, a, y=.485), polar(.35, a + 45, y=.485), polar(.225, a + 45, y=.485), polar(.225, a, y=.485)) for a in (-157.5, -112.5)]),
                (-1, [poly(polar(.35, a, y=.485), polar(.35, a + 45, y=.485), polar(.225, a + 45, y=.485), polar(.225, a, y=.485)) for a in (-22.5, 22.5, 67.5)])],
        icon=[line([(.29, .57), (.45, .49)], .035), line([(.55, .45), (.70, .36)], .03), line([(.56, .49), (.72, .48)], .03), line([(.55, .53), (.70, .60)], .03),
              line([(.5, .34), (.39, .60), (.61, .60), (.5, .34)], .034)],
        leds=[ell(.022, .5, .09), ell(.022, .5, .91), ell(.022, .09, .5), ell(.022, .91, .5)]),
    # Enjambre: panal; tres drones en picada.
    "dive": dict(
        housing=[part(GUNMETAL, [ngon(6, .155, 0, *polar(.335, a)) for a in range(30, 390, 60)], h=.7),
                 part(GUNMETAL, [ngon(6, .425, 0)], h=1)],
        well=[ngon(6, .385, 0)], cap=[ngon(6, .345, 0, y=.485)], color=LIME,
        icon=[poly((x, y + .17), (x - .085, y - .02), (x, y + .04), (x + .085, y - .02)) for x, y in ((.5, .50), (.36, .31), (.64, .31))],
        leds=[ell(.028, *polar(.435, a)) for a in range(30, 390, 60)]),
    # Taladro: corona dentada de excavadora; broca.
    "charge": dict(
        housing=[part(STEEL, star(12, .38, .49, 10, -75), h=.8), part(HAZARD, [ell(.425)], h=1)],
        paint=[("#241c04", [poly(polar(.385, a), polar(.42, a), polar(.42, a + 15), polar(.385, a + 15)) for a in range(0, 360, 30)])],
        well=[ell(.375)], cap=[ell(.325, y=.485)], color=HAZARD,
        icon=[poly((.37, .26), (.63, .26), (.63, .32), (.37, .32)), poly((.385, .355), (.615, .355), (.59, .43), (.41, .47)),
              poly((.42, .505), (.58, .465), (.555, .54), (.445, .58)), poly((.455, .615), (.545, .575), (.5, .74))],
        icon_ink=True, leds=[]),
    # Fantasma: dos hojas en media luna; la nave y su señuelo.
    "decoy_jump": dict(
        housing=[part(NIGHT, [poly((.46, .02), (.18, .10), (.02, .36), (.03, .66), (.20, .90), (.34, .99), (.24, .74), (.24, .30))], True, h=1),
                 part(DARK, [ell(.40)], h=.7)],
        well=[ell(.365)], cap=[ell(.325, y=.485)], color=BLUE,
        icon=[poly((.60, .26), (.47, .62), (.60, .54), (.73, .62))],
        ghost=[line([(.38, .36), (.27, .66), (.38, .59), (.46, .64)], .028), line([(.38, .36), (.43, .49)], .028)],
        leds=[line([(.075, .40), (.075, .60)], .022), line([(.925, .40), (.925, .60)], .022)]),
    # Reactor: aletas de enfriamiento; trébol de radiación.
    "purge": dict(
        housing=[part(DARK, [rect(.02, y, .98, y + .065) for y in (.20, .32, .44, .56, .68)], h=.7),
                 part(STEEL, [ell(.44)], h=1)],
        well=[ell(.385)], cap=[ell(.335, y=.485)], color=RED,
        icon=[ell(.055, y=.485)] + [poly(polar(.09, a - 30, y=.485), *[polar(.255, a + d, y=.485) for d in (-30, -15, 0, 15, 30)], polar(.09, a + 30, y=.485)) for a in (-90, 30, 150)],
        leds=[rect(x, y + .015, x + .03, y + .05) for y in (.32, .44, .56) for x in (.03, .94)]),
    # Cultista: rosetón de catedral con remates de oro; ojo en una gota de sangre.
    "blood_pact": dict(
        housing=[part(GOLD, [poly(*sym([(.5, .0), (.44, .12), (.44, .20)])), poly((.10, .26), (.05, .10), (.20, .20)), poly((.03, .74), (.0, .92), (.16, .86))], True, h=.8),
                 part(NIGHT, [poly(*sym([(.5, .05), (.28, .15), (.09, .34), (.05, .62), (.12, .92), (.5, .97)]))], h=1),
                 part(GOLD, [poly(*sym([(.5, .10), (.31, .19), (.15, .36), (.11, .62), (.17, .88), (.5, .92)]))], h=.6)],
        well=[poly(*sym([(.5, .135), (.33, .22), (.185, .38), (.145, .62), (.20, .85), (.5, .885)]))],
        cap=[poly(*sym([(.5, .17), (.35, .245), (.225, .39), (.185, .61), (.23, .79), (.5, .825)]))], color=MAGENTA,
        icon=[poly(*sym([(.5, .24), (.40, .43), (.345, .55), (.35, .65), (.41, .725), (.5, .75)]))],
        pupil=[poly((.39, .58), (.5, .50), (.61, .58), (.5, .66))], iris=[ell(.035, y=.58)],
        leds=[ell(.022, .085, .80), ell(.022, .915, .80)]),
}


def dim(color, amount=.36, gray=.35):
    r, g, b = hexc(color)
    mean = (r + g + b) / 3
    return "#%02x%02x%02x" % tuple(int((c * (1 - gray) + mean * gray) * amount) for c in (r, g, b))


def frame(spec, state):
    lit = state != "off"
    dy = .035 if state == "pressed" else 0
    ramp = spec["color"] if lit else [dim(c) for c in spec["color"]]
    glow = ramp[5] if lit else dim(spec["color"][4], .55)
    ink = ramp[0]
    cap = [drop(s, dy) for s in spec["cap"]]
    parts = list(spec["housing"])
    parts.append(part(["#05060c", "#0a0c16", "#10131f", "#161a2a", "#1e2436", "#2a3148"], spec["well"], h=.2))
    parts.append(part([ramp[0], ramp[0], ramp[1], ramp[1], ramp[2], ramp[2]], [drop(s, .05) for s in spec["cap"]], h=.4))
    parts.append(part(ramp, cap, h=.8, round=.07, bright=.0 if state == "pressed" else -.06))
    lights = list(spec.get("paint", []))
    for step, shapes in spec.get("facets", []):
        lights.append((ramp[4] if step > 0 else ramp[2], [drop(s, dy) for s in shapes]))
    icon = [drop(s, dy) for s in spec["icon"]]
    lights.append((ink, [drop(s, .02) for s in icon]))
    if "ghost" in spec:
        lights.append((ramp[4] if lit else glow, [drop(s, dy) for s in spec["ghost"]]))
    lights.append((ink if spec.get("icon_ink") and lit else glow, icon))
    if "pupil" in spec:
        lights += [(ink, [drop(s, dy) for s in spec["pupil"]]), ("#ffcf5c" if lit else glow, [drop(s, dy) for s in spec["iris"]])]
    if spec["leds"]:
        lights.append((spec["color"][4] if lit else "#1e2436", spec["leds"]))
    return render(dict(n=SIZE, parts=parts, lights=lights, bevel=True, dither=.3))


def strip(name):
    return Image.fromarray(np.concatenate([frame(BUTTONS[name], s) for s in ("on", "pressed", "off")], axis=1), "RGBA")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    strips = {name: strip(name) for name in BUTTONS}
    for name, image in strips.items():
        image.save(os.path.join(OUT, name + ".png"))
    if len(sys.argv) > 1:
        zoom = 2
        sheet = Image.new("RGB", (3 * (SIZE * 3 + 16) * zoom, 3 * (SIZE + 12) * zoom), "#0a0d1a")
        for i, image in enumerate(strips.values()):
            big = image.resize((image.width * zoom, image.height * zoom), Image.NEAREST)
            sheet.paste(big, ((i % 3 * (SIZE * 3 + 16) + 8) * zoom, (i // 3 * (SIZE + 12) + 6) * zoom), big)
        sheet.save(sys.argv[1])
