"""Exports the floor event sprites Juan picked (issue #209) to game/assets/textures/events/.
Run from the repository root: python3 tools/event_sprites/export_event_sprites.py
1 texel = PixelArt.TEXEL. Pieces that turn (heads, cannons) keep their pivot at the canvas centre."""
import math
import os
import random

from event_kit import (BONE, FLESH, GOLD, GREEN, HOLE, IRON, MAGENTA, ORANGE, RED, STEEL, VIOLET, box, build,
                       circle, line, mirror_x, mirror_y, ngon, part, poly, radial)

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "assets", "textures", "events")
TRAIN_SCALE = 1.4
VAULT_SCALE = 1.15
RELAY_SCALE = 1.1
RING_SCALE = 1.6
FRIGATE_SCALE = 1.9
AMBER = "#ffb050"
OFF_RING = "#8a9098"


def seams_of(shapes):
    return [s[1] for s in shapes]


# ---- Tren de carga (faces +x)

def locomotive():
    c = 85
    hull = poly((10, 60), (22, 54), (120, 54), (146, 66), (160, 80), (160, 90), (146, 104), (120, 116), (22, 116), (10, 110))
    parts = [
        part(IRON, mirror_y([box(20, 50, 110, 12, 3)], c), .5),
        part(STEEL, [hull]),
        part(ORANGE, mirror_y([poly((96, 56), (120, 56), (146, 68), (156, 80), (140, 78), (118, 70), (96, 70))], c), .6),
        part(IRON, [box(18, 66, 34, 38, 4)], .8),
        part(STEEL, [box(56, 68, 38, 34, 6)]),
        part(IRON, mirror_y([circle(35, 76, 6)], c), .6),
        part(HOLE, mirror_y([circle(35, 76, 3)], c), .1),
        part(STEEL, [box(64, 74, 18, 22, 4)]),
        part(IRON, [box(80, 81, 40, 3), box(80, 87, 40, 3)], .6),
        part(IRON, mirror_y([box(2, 62, 12, 12, 2)], c), .7),
    ]
    seams = [[(x, 54), (x, 116)] for x in (30, 56, 96, 110)]
    seams += [[(x, y), (x, y + 9)] for x in range(26, 130, 8) for y in (51, 110)]
    lights = [("#ffe9a8", mirror_y([box(149, 76, 5, 4)], c), 4), ("#ffd890", [box(126, 78, 8, 14)], 2),
              ("#ff7a20", mirror_y([box(0, 65, 4, 6)], c), 4), ("#ff4030", [box(71, 84, 4, 3)], 2)]
    return build(170, parts, seams, [(x, y) for x in range(24, 96, 6) for y in (57, 112)], lights,
                 [("#ffc030", mirror_y([box(98, 57, 20, 5)], c), 4, 1)], ring=AMBER, scale=TRAIN_SCALE)


def wagon(kind):
    parts = [part(IRON, [box(4, 36, 100, 38, 3)], .4), part(IRON, [box(0, 51, 110, 8)], .4)]
    if kind == "tank":
        parts += [part(GOLD, [box(12, 34, 84, 42, 14)], 1.6, .2), part(IRON, [box(26, 33, 4, 44), box(78, 33, 4, 44)], .8),
                  part(STEEL, [circle(54, 55, 8)], 1.5), part(HOLE, [circle(54, 55, 3)], .2)]
        return build(110, parts, [[(42, 35), (42, 75)], [(66, 35), (66, 75)]],
                     [(x, y) for x in (28, 80) for y in range(36, 76, 5)], [("#ff5030", [box(53, 54, 3, 3)], 3)],
                     [("#201008", [box(44, 38, 20, 6), box(44, 67, 20, 6)], 4, 1)], ring=AMBER, scale=TRAIN_SCALE)
    if kind == "container":
        parts += [part(RED, [box(8, 32, 45, 46, 2)]), part(GREEN, [box(57, 32, 45, 46, 2)])]
        ribs = list(range(13, 52, 5)) + list(range(62, 101, 5))
        return build(110, parts, [[(x, 34), (x, 76)] for x in ribs], [(x, y) for x in (9, 51, 58, 100) for y in (34, 55, 75)],
                     [("#ffd890", [box(104, 45, 2, 4), box(104, 62, 2, 4)], 2)], [("#f4ead0", [box(16, 50, 14, 10)], 2, 0)],
                     wear=.12, ring=AMBER, scale=TRAIN_SCALE)
    parts += [part(STEEL, [box(8, 31, 94, 48, 8)]), part(IRON, [box(20, 40, 70, 30, 4)], .9),
              part(ORANGE, [ngon(55, 55, 12, 6)]), part(STEEL, [circle(55, 55, 6)])]
    return build(110, parts, [[(36, 41), (36, 69)], [(74, 41), (74, 69)], [(20, 55), (42, 55)], [(68, 55), (90, 55)]],
                 [(x, y) for x in range(18, 96, 7) for y in (34, 75)], [("#ffd070", [circle(55, 55, 2)], 4)],
                 [("#ffc030", [box(24, 43, 8, 24), box(78, 43, 8, 24)], 4, 1)], ring=AMBER, scale=TRAIN_SCALE)


# ---- Bóveda sellada

def vault(open_locks):
    c = 75
    parts = [
        part(IRON, radial([box(68, 5, 14, 26, 3)], c, c, 3), .8),
        part(STEEL, [ngon(c, c, 62, 6)]), part(IRON, [ngon(c, c, 51, 6)], .8), part(GOLD, [circle(c, c, 40)]),
        part(STEEL, [circle(c, c, 35)], 1.2, .04), part(IRON, [circle(c, c, 24)], .8),
        part(GOLD, radial([box(73, 54, 4, 21), circle(c, 53, 4)], c, c, 5)),
        part(GOLD, [circle(c, c, 9)], 1.5), part(STEEL, [circle(c, c, 4)]),
    ]
    seams = seams_of(radial([line([(c + 36, c), (c + 50, c)], 1)], c, c, 12, .26))
    seams += seams_of(radial([line([(c, 42), (c, 50)], 1)], c, c, 16))
    rivets = [(c + 37.5 * math.cos(i * math.pi / 12), c + 37.5 * math.sin(i * math.pi / 12)) for i in range(24)]
    rivets += [(c + 56 * math.cos(i * math.pi / 3 + .1 * j), c + 53 * math.sin(i * math.pi / 3 + .1 * j))
               for i in range(6) for j in (-3, -1, 1, 3)]
    locks = radial([box(71, 11, 8, 7)], c, c, 3)
    lights = [("#58e07a" if i < open_locks else "#ff4838", [locks[i]], 4) for i in range(3)]
    return build(150, parts, seams, rivets, lights, [("#e8b030", radial([box(66, 20, 18, 8)], c, c, 3), 4, 1)],
                 ring="#ffd870", scale=VAULT_SCALE)


# ---- Torretas abandonadas (the head faces up)

def turret_base(on):
    c = 60
    parts = [part(IRON, radial([poly((54, 60), (56, 110), (64, 110), (66, 60)), box(51, 102, 18, 12, 3)], c, c, 3), .6),
             part(STEEL, [ngon(c, c, 34, 8, math.pi / 8)]), part(IRON, [circle(c, c, 27)], .8)]
    lights = [("#6cf0a0", radial([box(57, 104, 6, 3)], c, c, 3), 3)] if on else []
    rivets = [(c + 30 * math.cos(i * math.pi / 4 + .2), c + 30 * math.sin(i * math.pi / 4 + .2)) for i in range(8)]
    return build(120, parts, [], rivets, lights, [("#e0c040", radial([box(52, 103, 16, 9)], c, c, 3), 3, 1)],
                 wear=.05 if on else .25, ring="#6cf0a0" if on else OFF_RING)


def turret_head(on):
    c = 60
    shell = poly((40, 38), (80, 38), (86, 54), (80, 80), (68, 86), (52, 86), (40, 80), (34, 54))
    parts = [part(IRON, mirror_x([box(43, 8, 9, 40, 2)], c), .9),
             part(STEEL, mirror_x([box(41, 6, 13, 8, 2), box(41, 26, 13, 12, 2)], c)),
             part(GREEN if on else IRON, [shell], 1.4), part(STEEL, [box(50, 48, 20, 26, 5)], 1.2)]
    lamps = mirror_x([box(45, 16, 5, 3), box(45, 20, 5, 3)], c) + [box(56, 54, 8, 12)]
    lights = [("#6cf0a0", lamps, 4)] if on else [("#3a2a28", lamps)]
    seams = [[(60, 38), (60, 48)], [(36, 56), (50, 56)], [(70, 56), (84, 56)], [(60, 74), (60, 86)]]
    return build(120, parts, seams, [(44, 44), (76, 44), (44, 76), (76, 76)], lights,
                 wear=.05 if on else .25, ring="#6cf0a0" if on else OFF_RING)


# ---- Bombardeo orbital

def relay(on):
    c = 70
    parts = [
        part(IRON, [box(40, 112, 60, 14, 5)], .7), part(STEEL, [poly((50, 114), (58, 30), (82, 30), (90, 114))]),
        part(IRON, [poly((62, 106), (66, 40), (74, 40), (78, 106))], .6),
        part(IRON, [box(46, 84, 48, 8, 3), box(50, 58, 40, 8, 3)], 1.2),
        part(VIOLET, [poly((70, 4), (82, 24), (70, 44), (58, 24))], 1.6, .1),
        part(GOLD, mirror_x([poly((38, 22), (50, 10), (48, 22), (54, 36), (42, 34))], c)),
        part(GOLD, mirror_x([box(48, 85, 5, 6), box(52, 59, 5, 6)], c)),
    ]
    slots = [box(68, 68, 4, 14), box(68, 96, 4, 10), box(68, 48, 4, 8)]
    lights = [("#2c2038", slots)]
    if on:
        lights = [("#c08aff", slots, 4), ("#f0e0ff", [poly((70, 14), (75, 24), (70, 34), (65, 24))], 7)]
    seams = [[(54, 72), (62, 72)], [(78, 72), (86, 72)], [(52, 98), (62, 98)], [(78, 98), (88, 98)], [(70, 6), (70, 42)]]
    return build(140, parts, seams, [(x, y) for x in (46, 56, 84, 94) for y in (117, 121)], lights, wear=.08,
                 ring="#c08aff" if on else OFF_RING, scale=RELAY_SCALE)


# ---- Nidos

def nest():
    roots = [line([(80, 84), (80 + 74 * math.cos(a), 84 + 66 * math.sin(a))], 5) for a in [i * .7 + .2 for i in range(9)]]
    parts = [part(FLESH, roots, .5), part(FLESH, [circle(80, 86, 50, 42)], .8, .12)]
    lights, seams = [], []
    for x, y, rx, ry in [(50, 66, 17, 20), (108, 62, 19, 22), (42, 98, 16, 18), (116, 102, 17, 20), (80, 112, 18, 18), (80, 74, 25, 30)]:
        parts += [part(FLESH, [circle(x, y + 3, rx + 3, ry + 1)], .6), part(GOLD, [circle(x, y, rx, ry)], 2, .3)]
        lights.append(("#fff0b0", [circle(x + rx * .1, y + ry * .2, rx * .32, ry * .34)], 7))
        seams += [[(x - rx * .8, y - ry * .3), (x - rx * .4, y - ry * .1), (x - rx * .5, y + ry * .5)],
                  [(x + rx * .8, y - ry * .4), (x + rx * .5, y), (x + rx * .7, y + ry * .4)],
                  [(x, y - ry * .9), (x + 2, y - ry * .5), (x - 3, y - ry * .25)]]
    return build(160, parts, seams, lights=lights, ring="#ff9a5a", soft=True, wear=.08)


# ---- Carrera de aros

def ring():
    c = 90
    claw = poly((62, 34), (70, 12), (82, 6), (98, 6), (110, 12), (118, 34), (108, 26), (90, 22), (72, 26))
    gem = poly((90, 30), (102, 14), (98, 6), (82, 6), (78, 14))
    parts = [part(BONE, radial([claw], c, c, 4), 1.2, .06), part(MAGENTA, radial([gem], c, c, 4), 1.3)]
    lights = [("#ff5aa0", radial([line([(116, 38), (124, 44), (134, 54), (142, 64)], 2)], c, c, 4), 5),
              ("#ffe0f0", radial([box(88, 12, 4, 8)], c, c, 4), 4)]
    seams = seams_of(radial([line([(74, 14), (78, 26)], 1), line([(106, 14), (102, 26)], 1)], c, c, 4))
    return build(180, parts, seams, lights=lights, ring="#ff7ab0", scale=RING_SCALE)


# ---- Asalto a la fragata (the hull faces -x, its cannons are separate and face +x)

def frigate_hull():
    c = 210
    parts = [
        part(IRON, mirror_y([box(320, 176, 56, 16, 4)], c), .8),
        part(BONE, mirror_y([poly((150, 190), (230, 116), (300, 104), (340, 112), (300, 150), (310, 196))], c), 1, .04),
        part(GOLD, mirror_y([poly((226, 126), (296, 110), (300, 116), (236, 136))], c), .8),
        part(BONE, [poly((8, 210), (90, 190), (200, 180), (330, 184), (366, 196), (366, 224), (330, 236), (200, 240), (90, 230))], 1.6, .06),
        part(GOLD, [box(110, 204, 200, 12, 4)]), part(BONE, [ngon(280, c, 32, 8, .39)], 1.6),
        part(IRON, [ngon(280, c, 20, 8, .39)]), part(GOLD, [circle(280, c, 9)], 1.6),
    ]
    engines = [(368, 184), (368, 210), (368, 236)]
    parts.append(part(IRON, [box(x - 6, y - 8, 16, 16, 3) for x, y in engines]))
    parts.append(part(IRON, [ngon(x, y, 17, 8, .39) for x, y in [(206, 152), (206, 268), (270, 140), (270, 280)]]))
    rnd = random.Random(2)
    seams = []
    for _ in range(90):
        x, y, w, h = rnd.randrange(50, 350), rnd.randrange(110, 205), rnd.randrange(5, 22), rnd.randrange(3, 10)
        for edge, sign in ((y, 1), (2 * c - y, -1)):
            seams.append([(x, edge), (x + w, edge), (x + w, edge + sign * h)])
    windows = [box(x, y, 1.5, 1.5) for x in range(120, 246, 4) for y in (199, 220) if rnd.random() < .75]
    lights = [("#ffd050", [box(x + 9, y - 5, 5, 10) for x, y in engines], 9),
              ("#fff0d0", [box(x + 9, y - 2, 4, 4) for x, y in engines]), ("#ffe0a0", windows, 1)]
    rivets = [(rnd.randrange(40, 360), rnd.randrange(110, 310)) for _ in range(420)]
    return build(420, parts, seams, rivets, lights, wear=.07, ring="#ffd870", scale=FRIGATE_SCALE)


def frigate_cannon():
    c = 32
    parts = [part(IRON, [box(c, c - 6, 27, 4), box(c, c + 2, 27, 4)], 1.2), part(STEEL, [box(c + 20, c - 7, 7, 6), box(c + 20, c + 1, 7, 6)], 1.2),
             part(IRON, [ngon(c, c, 15, 8, .39)]), part(GOLD, [circle(c, c, 11)], 1.5)]
    return build(64, parts, [[(c - 10, c), (c - 4, c)]], [], [("#ff5a3a", [circle(c, c, 3)], 4)], ring="#ff7a5a", scale=1.3)


# ---- Robo del núcleo (the thief faces +x and hooks with the claws behind it)

def energy_core():
    c = 80
    parts = [
        part(IRON, radial([box(74, 6, 12, 30, 3)], c, c, 6), .7),
        part(STEEL, [ngon(c, c, 58, 12)], .9), part(IRON, [ngon(c, c, 48, 12)], .6),
        part(GOLD, radial([poly((66, 20), (94, 20), (90, 32), (70, 32))], c, c, 6), 1.2),
        part(STEEL, [circle(c, c, 38)], 1.3), part(HOLE, [circle(c, c, 31)], .1),
        part(GREEN, [circle(c, c, 25)], 2.2, .3),
        part(GOLD, radial([box(78, 44, 4, 16)], c, c, 3, .52), 1.3),
    ]
    lights = [("#5affcc", radial([box(77, 9, 6, 12)], c, c, 6), 5), ("#c8fff0", [circle(c - 6, c - 7, 8, 7)], 12),
              ("#5affcc", radial([box(79, 37, 2, 7)], c, c, 12), 3)]
    rivets = [(c + 53 * math.cos(i * math.pi / 9), c + 53 * math.sin(i * math.pi / 9)) for i in range(18)]
    return build(160, parts, seams_of(radial([line([(c + 40, c), (c + 47, c)], 1)], c, c, 18, .1)), rivets, lights,
                 ring="#5affcc", wear=.06)


def thief():
    c = 45
    parts = [
        part(IRON, mirror_y([line([(34, 34), (18, 24), (6, 32)], 6), poly((2, 28), (12, 28), (10, 40), (4, 38))], c), .9),
        part(STEEL, mirror_y([circle(18, 24, 5)], c), 1.4),
        part(VIOLET, mirror_y([poly((26, 30), (50, 12), (64, 14), (52, 34))], c), 1),
        part(IRON, [poly((26, 34), (60, 30), (84, 45), (60, 60), (26, 56))], 1.4),
        part(VIOLET, [poly((40, 38), (62, 36), (78, 45), (62, 54), (40, 52))], 1.6, .1),
        part(GOLD, [box(28, 39, 8, 12, 2)], 1.2),
    ]
    lights = [("#ff5ad0", [poly((58, 41), (70, 45), (58, 49))], 5), ("#ffb0f0", mirror_y([box(52, 15, 8, 2)], c), 4)]
    return build(90, parts, [[(48, 31), (48, 59)], [(34, 45), (56, 45)]], [(x, y) for x in (30, 44) for y in (35, 54)],
                 lights, ring="#ff5ad0")


def main():
    os.makedirs(OUT, exist_ok=True)
    cropped = {"locomotive": locomotive(), "wagon_container": wagon("container"), "wagon_tank": wagon("tank"),
               "wagon_armored": wagon("armored"), "relay_off": relay(False), "relay_on": relay(True), "nest": nest()}
    centred = {"turret_base_off": turret_base(False), "turret_base_on": turret_base(True),
               "turret_head_off": turret_head(False), "turret_head_on": turret_head(True), "race_ring": ring(),
               "frigate_hull": frigate_hull(), "frigate_cannon": frigate_cannon(),
               "energy_core": energy_core(), "core_thief": thief()}
    centred.update({"vault_%d" % i: vault(i) for i in range(4)})
    for name, im in list(cropped.items()) + list(centred.items()):
        if name in cropped:
            im = im.crop(im.getbbox())
        im.save(os.path.join(OUT, name + ".png"))
        print("%-18s %dx%d" % ((name,) + im.size))


if __name__ == "__main__":
    main()
