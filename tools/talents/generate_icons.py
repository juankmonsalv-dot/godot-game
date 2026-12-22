#!/usr/bin/env python3
"""Paints the talent icons (64x64 pixel art) into
game/assets/textures/talents/<icon>.png. Original art, no external sources.
Run from the repository root:  python3 tools/talents/generate_icons.py [ids...]
Needs numpy, scipy and Pillow. New talent = new function `icon_<name>`."""

from __future__ import annotations

import math
import os
import sys

from pixel_icon import Icon

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "textures", "talents")
H, A, L = "green", "red", "blue"


# ------------------------------------------------------------------- hull

def icon_hull_1():
    i = Icon(H).shield("steel", 32, 32, 1.25).shield("green", 32, 32, 0.92)
    return i.line("white", 2.5, 22, 24, 30, 30, 26, 36, 36, 44, lit=True)

def icon_hull_2():
    i = Icon(H, (32, 14))
    for x in (20, 44):
        i.flame(x, 34, 1.15)
        i.poly("steel", [x - 5, 12, x + 5, 12, x + 8, 34, x - 8, 34], bevel=4).rect("dark", x - 7, 26, 14, 3, bevel=1)
    return i

def icon_hull_stabilizers():
    i = Icon(H).ring("steel", 32, 32, 27, 4).ring("green", 32, 32, 19, 3, lit=True)
    i.rect("steel", 5, 30, 54, 4, bevel=2).ship("white", 32, 31, 1.0)
    return i.poly("gold", [32, 2, 36, 9, 28, 9], bevel=2)

def icon_hull_evasive():
    i = Icon(H)
    i.line("green", 4, 6, 14, 24, 32, 6, 50, lit=True).line("green", 4, 17, 14, 35, 32, 17, 50, lit=True)
    return i.ship("white", 43, 32, 1.25, 90).disc("red", 47, 6, 4, lit=True).disc("red", 57, 58, 4, lit=True)

def icon_hull_jets():
    i = Icon(H)
    i.flame(16, 40, 1.1, 24).flame(48, 40, 1.1, -24)
    i.poly("steel", [9, 24, 20, 26, 21, 42, 8, 38], bevel=4).poly("steel", [55, 24, 44, 26, 43, 42, 56, 38], bevel=4)
    i.poly("green", [32, 3, 41, 15, 45, 34, 38, 44, 26, 44, 19, 34, 23, 15], bevel=7).rect("dark", 22, 34, 20, 3, bevel=1)
    return i.disc("blue", 32, 20, 5, lit=True, ry=7)

def icon_hull_frame():
    i = Icon(H)
    i.line("steel", 6, 10, 10, 54, 54).line("steel", 6, 54, 10, 10, 54)
    i.poly("steel", [6, 6, 58, 6, 58, 13, 6, 13]).poly("steel", [6, 51, 58, 51, 58, 58, 6, 58])
    i.disc("green", 32, 32, 10, bevel=4, lit=True)
    for x in (11, 53):
        for y in (10, 54):
            i.disc("gold", x, y, 3)
    return i

def icon_hull_plating():
    i = Icon(H)
    for k, (x, y) in enumerate([(20, 8), (13, 21), (6, 34)]):
        i.poly("steel" if k != 1 else "green", [x, y, x + 32, y, x + 38, y + 10, x + 32, y + 20, x, y + 20, x + 6, y + 10], bevel=4)
        i.disc("gold", x + 11, y + 10, 2).disc("gold", x + 30, y + 10, 2)
    return i

def icon_hull_chassis():
    i = Icon(H, (32, 32)).ship("green", 32, 32, 1.6)
    return i.line("white", 2, 8, 12, 8, 30).line("white", 2, 56, 12, 56, 30).line("white", 2, 14, 6, 14, 18).line("white", 2, 50, 6, 50, 18)

def icon_hull_rebound():
    i = Icon(H, (32, 32))
    i.ring("green", 32, 32, 28, 4, lit=True).ring("green", 32, 32, 20, 3, lit=True)
    i.ship("steel", 32, 32, 0.8)
    return i.star("orange", 47, 17, 10, 4, 7, lit=True)

def icon_hull_adrenaline():
    i = Icon(H)
    i.poly("red", [32, 54, 9, 31, 8, 19, 15, 11, 25, 11, 32, 18, 39, 11, 49, 11, 56, 19, 55, 31], bevel=9)
    return i.line("white", 3, 4, 33, 20, 33, 26, 20, 33, 46, 39, 28, 43, 33, 60, 33, lit=True)

def icon_hull_momentum():
    i = Icon(H, (22, 40))
    i.line("green", 4, 2, 60, 18, 44, lit=True).line("green", 3, 2, 44, 13, 33, lit=True).line("green", 3, 18, 62, 30, 51, lit=True)
    i.ship("steel", 27, 36, 1.25, 45)
    return i.bullet(45, 10, 17, 6, 45).bullet(55, 21, 17, 6, 45)

def icon_hull_weld():
    i = Icon(H)
    i.poly("steel", [4, 36, 28, 30, 34, 60, 4, 60], bevel=4).poly("green", [28, 30, 60, 38, 60, 60, 34, 60], bevel=4)
    i.line("gold", 3, 28, 30, 31, 45, 34, 60, lit=True)
    i.turn(35, 28, 30).rect("dark", 24, -6, 9, 22).poly("steel", [25, 16, 32, 16, 30, 26, 27, 26], bevel=2).turn()
    return i.star("white", 28, 31, 11, 4, 8, lit=True)


# ---------------------------------------------------------------- arsenal

def icon_arsenal_1():
    i = Icon(A).bullet(16, 36, 34, 9).bullet(46, 36, 34, 9)
    return i.bullet(31, 31, 52, 15)

def icon_arsenal_2():
    i = Icon(A)
    i.disc("steel", 32, 32, 27, bevel=5).disc("dark", 32, 32, 20, bevel=3)
    for a in range(6):
        i.turn(a * 60).disc("gold", 32, 18, 5.5, bevel=3).disc("orange", 32, 18, 2)
    return i.turn().disc("steel", 32, 32, 5)

def icon_arsenal_barrel():
    i = Icon(A).turn(-45)
    i.rect("steel", 4, 26, 46, 12, bevel=6).rect("dark", 14, 23, 5, 18).rect("dark", 26, 23, 5, 18)
    i.rect("steel", 48, 23, 8, 18, bevel=4)
    return i.poly("orange", [58, 26, 70, 32, 58, 38], bevel=3, lit=True)

def icon_arsenal_sights():
    i = Icon(A).ring("steel", 32, 32, 26, 5).ring("red", 32, 32, 15, 2.5, lit=True)
    for a in range(4):
        i.turn(a * 90).rect("steel", 30, 2, 4, 15, bevel=2)
    return i.turn().disc("orange", 32, 32, 4, lit=True)

def icon_arsenal_rounds():
    i = Icon(A)
    i.disc("dark", 34, 34, 23, bevel=16).disc("steel", 34, 34, 17, bevel=14)
    i.rect("gold", 11, 31, 46, 6, bevel=3)
    return i.poly("orange", [2, 8, 16, 14, 11, 19], bevel=2, lit=True).poly("orange", [8, 2, 22, 11, 16, 14], bevel=2, lit=True)

def icon_arsenal_overcharge():
    i = Icon(A, (32, 32)).ring("steel", 32, 32, 27, 5)
    for a in (45, 135, 225, 315):
        i.turn(a).rect("dark", 29, 3, 6, 8)
    return i.turn().bolt("orange", 32, 32, 1.3)

def icon_arsenal_piercing():
    i = Icon(A)
    i.poly("steel", [24, 4, 32, 4, 32, 60, 24, 60], bevel=3).poly("steel", [42, 4, 50, 4, 50, 60, 42, 60], bevel=3)
    i.star("orange", 28, 32, 11, 6, 9, lit=True).star("orange", 46, 32, 11, 6, 9, lit=True)
    return i.poly("gold", [2, 28, 44, 28, 62, 32, 44, 36, 2, 36], bevel=4)

def icon_arsenal_feed():
    i = Icon(A)
    for k in range(5):
        i.bullet(9 + k * 11.5, 34 - k * 3, 34, 8, 14)
    return i.line("steel", 5, 2, 46, 62, 30).line("dark", 2, 2, 40, 62, 24)

def icon_arsenal_hunter():
    i = Icon(A)
    i.poly("violet", [32, 8, 44, 14, 50, 28, 46, 40, 40, 44, 39, 54, 25, 54, 24, 44, 18, 40, 14, 28, 20, 14], bevel=8)
    i.poly("violet", [18, 16, 6, 4, 9, 22], bevel=3).poly("violet", [46, 16, 58, 4, 55, 22], bevel=3)
    i.disc("red", 25, 29, 4.5, lit=True).disc("red", 39, 29, 4.5, lit=True)
    i.rect("dark", 28, 44, 2, 9, bevel=1).rect("dark", 34, 44, 2, 9, bevel=1)
    return i.ring("orange", 32, 31, 28, 2.5, 200, 250, lit=True).ring("orange", 32, 31, 28, 2.5, 290, 340, lit=True).ring("orange", 32, 31, 28, 2.5, 20, 70, lit=True).ring("orange", 32, 31, 28, 2.5, 110, 160, lit=True)

def icon_arsenal_volatile():
    i = Icon(A, (32, 34))
    i.star("red", 32, 34, 29, 15, 11, lit=True).star("orange", 32, 34, 21, 11, 9, lit=True).star("gold", 32, 34, 12, 6, 8, lit=True)
    return i.poly("steel", [5, 10, 14, 6, 13, 15], bevel=2).poly("steel", [52, 8, 60, 13, 51, 17], bevel=2).poly("steel", [50, 54, 58, 50, 58, 59], bevel=2)

def icon_arsenal_ram():
    i = Icon(A)
    i.poly("steel", [22, 14, 40, 14, 40, 50, 22, 50], bevel=6).rect("dark", 4, 27, 20, 10, bevel=4).rect("gold", 24, 18, 3, 28, bevel=1)
    for r in (12, 19, 26):
        i.ring("orange", 34, 32, r + 6, 3, -38, 38, lit=True)
    return i

def icon_arsenal_vanguard():
    i = Icon(A)
    i.ship("dark", 14, 20, 0.7, 180, "red").ship("dark", 32, 14, 0.7, 180, "red").ship("dark", 50, 20, 0.7, 180, "red")
    i.line("orange", 3, 32, 42, 32, 24, lit=True).line("orange", 2, 20, 46, 15, 30, lit=True).line("orange", 2, 44, 46, 49, 30, lit=True)
    return i.ship("steel", 32, 50, 0.95)


# -------------------------------------------------------------- logistics

def icon_logistics_1():
    i = Icon(L)
    i.line("steel", 4, 2, 32, 22, 32).line("steel", 4, 42, 32, 62, 32)
    i.rect("steel", 18, 10, 8, 44, bevel=3).rect("steel", 38, 10, 8, 44, bevel=3)
    return i.line("blue", 3, 27, 16, 35, 24, 29, 32, 36, 40, 30, 48, lit=True)

def icon_logistics_2():
    i = Icon("gold")
    for y in (54, 47, 40):
        i.disc("gold", 21, y, 15, bevel=3, ry=6)
    for y in (54, 48):
        i.disc("gold", 46, y, 13, bevel=3, ry=5)
    return i.coin(38, 22, 16)

def icon_logistics_cycle():
    return Icon(L).arrows("blue", 32, 32, 27, 6).disc("steel", 32, 32, 13, bevel=4).line("white", 2.5, 32, 24, 32, 32, 38, 35)

def icon_logistics_cells():
    return Icon(L).cell(14, 36, 14, 38, 0.5).cell(50, 36, 14, 38, 0.75).cell(32, 34, 17, 48, 1.0)

def icon_logistics_contracts():
    i = Icon(L)
    i.poly("white", [13, 6, 45, 6, 51, 13, 51, 56, 13, 56], bevel=2)
    for y in (16, 23, 30, 37):
        i.rect("blue", 19, y, 24 if y != 37 else 13, 2.5, bevel=1)
    return i.star("red", 44, 47, 12, 9, 12).coin(44, 47, 7)

def icon_logistics_core():
    i = Icon(L).gear("steel", 32, 32, 29, 10, 0.5)
    return i.disc("blue", 32, 32, 12, lit=True).ring("gold", 32, 32, 16, 2)

def icon_logistics_overdrive():
    i = Icon(L, (32, 32)).cell(32, 34, 28, 48, 1.0, "gold")
    return i.bolt("white", 32, 35, 1.05)

def icon_logistics_kit():
    i = Icon(L)
    i.ring("steel", 32, 18, 11, 4, 180, 360).rect("blue", 7, 19, 50, 36, bevel=5).rect("dark", 7, 34, 50, 3, bevel=1)
    i.rect("steel", 13, 31, 7, 9, bevel=2).rect("steel", 44, 31, 7, 9, bevel=2)
    return i.rect("white", 29, 26, 6, 22, bevel=2).rect("white", 21, 34, 22, 6, bevel=2)

def icon_logistics_scrap():
    i = Icon(L)
    i.gear("steel", 21, 42, 17, 8).gear("gold", 45, 46, 12, 7)
    i.turn(-30, 40, 20).ring("red", 40, 19, 15, 7, 180, 360).rect("red", 25, 19, 7, 8).rect("red", 48, 19, 7, 8)
    return i.rect("white", 25, 27, 7, 5, bevel=1).rect("white", 48, 27, 7, 5, bevel=1)

def icon_logistics_recycle():
    i = Icon(L).arrows("green", 32, 32, 28, 5)
    return i.cell(32, 33, 17, 28, 0.9)

def icon_logistics_trade():
    i = Icon("gold")
    i.poly("blue", [6, 26, 30, 4, 58, 4, 58, 32, 34, 58], bevel=5).disc("dark", 49, 13, 4, bevel=1)
    return i.turn(-42).disc("gold", 25, 24, 4, bevel=2).disc("gold", 38, 38, 4, bevel=2).line("white", 3, 38, 22, 25, 40)

def icon_logistics_hotstart():
    i = Icon("orange", (32, 32))
    i.disc("steel", 32, 32, 27, bevel=5).disc("dark", 32, 32, 21, bevel=2)
    i.ring("orange", 32, 32, 15, 4, -55, 235, lit=True).rect("gold", 29, 12, 6, 19, bevel=3, lit=True)
    return i


# --------------------------------------------------------------- capstones

def icon_fighter_hull_3():
    i = Icon(H, (44, 20))
    i.ship("dark", 14, 50, 0.9, 45, "green").ship("violet", 25, 39, 1.1, 45, "green")
    return i.ship("white", 41, 23, 1.45, 45, "green")

def icon_fighter_hull_4():
    i = Icon(H)
    i.poly("green", [2, 62, 24, 30, 34, 40], bevel=6, lit=True).poly("white", [10, 54, 27, 32, 32, 37], bevel=4, lit=True)
    return i.disc("blue", 38, 26, 17, lit=True).ship("steel", 39, 25, 1.1, 45, "gold")

def icon_fighter_arsenal_3():
    i = Icon(A)
    for k, (x, y) in enumerate([(14, 40), (30, 26), (46, 40)]):
        i.poly("gold" if k == 1 else "steel", [x, y - 24, x + 4, y - 4, x + 2.5, y + 20, x - 2.5, y + 20, x - 4, y - 4], bevel=4, lit=k == 1)
    return i

def icon_fighter_arsenal_4():
    i = Icon(A)
    for x in (18, 46):
        i.star("orange", x, 11, 12, 5, 8, lit=True)
        i.rect("steel", x - 6, 16, 12, 34, bevel=6).rect("dark", x - 7, 26, 14, 4, bevel=2).rect("gold", x - 8, 46, 16, 10, bevel=3)
    return i.rect("dark", 24, 48, 16, 6, bevel=2)

def icon_fighter_logistics_3():
    i = Icon(L)
    i.flame(32, 30, 1.6, 0, "blue", "white")
    return i.poly("steel", [20, 4, 44, 4, 49, 30, 15, 30], bevel=6).rect("dark", 17, 18, 30, 4, bevel=2).rect("orange", 19, 11, 26, 3, bevel=1)

def icon_fighter_logistics_4():
    i = Icon(L)
    i.turn(-16).rect("violet", 11, 13, 24, 36, bevel=3).turn(12).rect("blue", 27, 13, 25, 37, bevel=3).rect("white", 30, 17, 19, 12, bevel=2)
    return i.turn().bolt("gold", 38, 40, 1.15)

def icon_tank_hull_3():
    i = Icon(H).shield("dark", 32, 32, 1.5).shield("steel", 32, 32, 1.28, 7)
    i.rect("gold", 29, 10, 6, 44, bevel=3).rect("gold", 13, 24, 38, 6, bevel=3)
    return i.disc("orange", 32, 27, 6)

def icon_tank_hull_4():
    i = Icon(H).ship("orange", 32, 44, 1.15)
    i.ring("blue", 32, 46, 38, 5, 205, 335, lit=True).ring("white", 32, 46, 31, 2, 215, 325, lit=True)
    return i.star("gold", 32, 9, 8, 3, 6, lit=True)

def icon_tank_arsenal_3():
    i = Icon(A, (32, 32)).disc("dark", 32, 32, 13, bevel=8)
    for a in range(8):
        i.turn(a * 45 + 10).poly("orange" if a % 2 else "gold", [28, 14, 32, 1, 36, 14, 32, 18], bevel=3, lit=a % 2 == 1)
    return i.turn().star("gold", 32, 32, 9, 4, 8, lit=True)

def icon_tank_arsenal_4():
    i = Icon(A).turn(45)
    i.poly("orange", [22, 26, 22, 14, 27, 4, 32, -2, 37, 4, 42, 14, 42, 26], bevel=9).rect("steel", 20, 26, 24, 30, bevel=10)
    return i.rect("gold", 19, 30, 26, 4, bevel=2).rect("dark", 19, 48, 26, 4, bevel=2)

def icon_tank_logistics_3():
    i = Icon(L, (32, 32))
    for r, m in ((30, "blue"), (22, "blue"), (14, "white")):
        i.ring(m, 32, 32, r, 3.5, lit=True)
    return i.disc("orange", 32, 32, 6, lit=True)

def icon_tank_logistics_4():
    i = Icon(L, (32, 40))
    i.poly("steel", [12, 4, 52, 4, 56, 22, 8, 22], bevel=5).rect("dark", 27, -4, 10, 10)
    i.star("orange", 32, 38, 27, 12, 10, lit=True).star("white", 32, 38, 14, 6, 8, lit=True)
    return i.line("dark", 3, 4, 56, 16, 50, 24, 58).line("dark", 3, 60, 56, 48, 50, 40, 58)

def icon_laser_hull_3():
    i = Icon(H)
    for k in range(5):
        i.rect("steel", 7 + k * 11, 6, 6, 40, bevel=3)
    i.rect("dark", 4, 42, 56, 14, bevel=4)
    return i.line("orange", 4, 8, 49, 56, 49, lit=True)

def icon_laser_hull_4():
    i = Icon(H, (32, 32)).ring("orange", 32, 32, 29, 5, lit=True)
    i.shield("steel", 32, 32, 1.05)
    return i.flame(32, 42, 1.15, 180)

def icon_laser_arsenal_3():
    i = Icon(A)
    i.line("pink", 8, -2, 62, 22, 36, 40, 44, 66, 4, bevel=4, lit=True).line("white", 2.5, -2, 62, 22, 36, 40, 44, 66, 4, lit=True)
    i.star("steel", 22, 36, 13, 9, 8).star("steel", 41, 44, 13, 9, 8)
    return i.disc("pink", 22, 36, 5, lit=True).disc("pink", 41, 44, 5, lit=True)

def icon_laser_arsenal_4():
    i = Icon(A)
    i.poly("pink", [2, 8, 30, 27, 30, 37, 2, 56], bevel=3, lit=True)
    i.disc("blue", 30, 32, 8, bevel=5, lit=True, ry=26)
    return i.poly("white", [36, 29, 64, 30, 64, 34, 36, 35], bevel=2, lit=True).star("pink", 57, 32, 9, 3, 6, lit=True)

def icon_laser_logistics_3():
    i = Icon(L).cell(20, 35, 20, 44, 1.0, "pink").cell(45, 35, 20, 44, 1.0, "pink")
    return i.rect("steel", 26, 29, 13, 8, bevel=3)

def icon_laser_logistics_4():
    i = Icon(L)
    i.poly("steel", [12, 4, 52, 4, 52, 10, 12, 10]).poly("steel", [12, 54, 52, 54, 52, 60, 12, 60])
    i.poly("dark", [17, 10, 47, 10, 35, 32, 47, 54, 17, 54, 29, 32], bevel=2)
    return i.poly("pink", [22, 16, 42, 16, 32, 31], bevel=4, lit=True).poly("pink", [20, 53, 32, 38, 44, 53], bevel=4, lit=True).line("white", 1.5, 32, 30, 32, 42, lit=True)

def icon_crystal_hull_3():
    i = Icon(H, (32, 32))
    i.poly("violet", [32, 4, 56, 18, 56, 46, 32, 60, 8, 46, 8, 18], bevel=5, lit=True)
    i.poly("blue", [32, 16, 46, 24, 46, 40, 32, 48, 18, 40, 18, 24], bevel=5, lit=True)
    return i.line("white", 1.5, 32, 4, 32, 16).line("white", 1.5, 56, 18, 46, 24).line("white", 1.5, 8, 18, 18, 24).poly("white", [22, 26, 32, 20, 28, 34], bevel=2)

def icon_crystal_hull_4():
    i = Icon(H)
    i.crystal("green", 16, 42, 0.85, -28).crystal("green", 48, 42, 0.85, 28).crystal("violet", 32, 32, 1.35)
    return i.poly("steel", [6, 54, 58, 54, 52, 62, 12, 62], bevel=3)

def icon_crystal_arsenal_3():
    i = Icon(A).line("white", 3, 2, 40, 28, 34, lit=True)
    i.line("red", 3.5, 36, 32, 62, 12, lit=True).line("gold", 3.5, 36, 34, 62, 32, lit=True).line("blue", 3.5, 36, 36, 62, 52, lit=True)
    return i.poly("violet", [32, 10, 52, 50, 12, 50], bevel=8, lit=True).poly("white", [31, 16, 18, 46, 24, 44], bevel=2)

def icon_crystal_arsenal_4():
    i = Icon(A, (32, 32))
    i.poly("blue", [12, 18, 22, 7, 42, 7, 52, 18, 32, 58], bevel=5, lit=True)
    i.poly("white", [22, 18, 42, 18, 32, 50], bevel=5, lit=True).line("violet", 1.5, 12, 18, 52, 18).line("violet", 1.5, 22, 18, 27, 8).line("violet", 1.5, 42, 18, 37, 8)
    return i.star("gold", 50, 47, 11, 3, 4, lit=True)

def icon_crystal_logistics_3():
    i = Icon(L).crystal("violet", 13, 34, 0.9).crystal("violet", 27, 33, 1.1)
    return i.crystal("blue", 46, 32, 1.4)

def icon_crystal_logistics_4():
    i = Icon(L, (32, 32))
    for r in (29, 21):
        i.ring("violet", 32, 32, r, 3, -60, 60, lit=True).ring("violet", 32, 32, r, 3, 120, 240, lit=True)
    return i.turn(8).rect("blue", 21, 14, 22, 36, bevel=3).turn().crystal("white", 32, 32, 0.7)


# --- pieces of the later ships ----------------------------------------------

def drone(i, cx, cy, s, degrees=0.0, body="green"):
    """A wasp drone of the Enjambre, pointing up at 0 degrees."""
    i.turn(degrees, cx, cy)
    i.poly("white", [cx - 2 * s, cy - 2 * s, cx - 14 * s, cy - 9 * s, cx - 13 * s, cy + 1 * s, cx - 2 * s, cy + 4 * s], bevel=2)
    i.poly("white", [cx + 2 * s, cy - 2 * s, cx + 14 * s, cy - 9 * s, cx + 13 * s, cy + 1 * s, cx + 2 * s, cy + 4 * s], bevel=2)
    i.poly("dark", [cx - 2 * s, cy + 9 * s, cx + 2 * s, cy + 9 * s, cx, cy + 17 * s], bevel=1)
    i.disc(body, cx, cy + 3 * s, 5.5 * s, ry=9 * s).rect("dark", cx - 5 * s, cy + 2 * s, 10 * s, 2.4 * s, bevel=1)
    i.rect("dark", cx - 4.4 * s, cy + 7 * s, 8.8 * s, 2 * s, bevel=1)
    return i.disc(body, cx, cy - 8 * s, 4.5 * s).disc("red", cx, cy - 9 * s, 2 * s, lit=True).turn()

def drill_bit(i, cx, cy, s, degrees=0.0, material="gold"):
    """Points up at 0 degrees; (cx, cy) is the base of the cone."""
    i.turn(degrees, cx, cy).rect("dark", cx - 10 * s, cy, 20 * s, 9 * s, bevel=3)
    i.rect("steel", cx - 13 * s, cy - 3 * s, 26 * s, 6 * s, bevel=3)
    i.poly(material, [cx - 11 * s, cy - 3 * s, cx + 11 * s, cy - 3 * s, cx, cy - 34 * s], bevel=8 * s)
    for k, w in ((9, 9.0), (17, 6.2), (25, 3.4)):
        i.line("dark", 2.0 * s, cx - w * s, cy - (k - 3) * s, cx + w * s, cy - (k + 2) * s)
    return i.turn()

def ghost(i, cx, cy, s, material="blue", lit=True):
    """Hooded spectre with a ragged tail."""
    i.poly(material, [cx, cy - 20 * s, cx + 10 * s, cy - 15 * s, cx + 14 * s, cy - 2 * s, cx + 15 * s, cy + 18 * s,
                      cx + 9 * s, cy + 12 * s, cx + 5 * s, cy + 20 * s, cx, cy + 13 * s, cx - 5 * s, cy + 20 * s,
                      cx - 9 * s, cy + 12 * s, cx - 15 * s, cy + 18 * s, cx - 14 * s, cy - 2 * s, cx - 10 * s, cy - 15 * s],
           bevel=6 * s, lit=lit)
    i.disc("dark", cx, cy - 5 * s, 8.5 * s, ry=7.5 * s)
    return i.disc("white", cx - 3.6 * s, cy - 5 * s, 2 * s, lit=True).disc("white", cx + 3.6 * s, cy - 5 * s, 2 * s, lit=True)

def blade(i, cx, cy, s, degrees=0.0, material="blue"):
    """Curved spectral blade, tip up at 0 degrees."""
    i.turn(degrees, cx, cy)
    i.poly(material, [cx + 3 * s, cy - 26 * s, cx + 9 * s, cy - 8 * s, cx + 7 * s, cy + 14 * s, cx, cy + 22 * s,
                      cx - 5 * s, cy + 12 * s, cx - 4 * s, cy - 8 * s], bevel=4 * s, lit=True)
    i.poly("white", [cx + 3 * s, cy - 21 * s, cx + 6 * s, cy - 6 * s, cx + 4 * s, cy + 12 * s, cx + 1.5 * s, cy - 6 * s], bevel=2, lit=True)
    return i.turn()

def drop(i, cx, cy, s, material="red"):
    i.poly(material, [cx, cy - 15 * s, cx + 6 * s, cy - 4 * s, cx + 9 * s, cy + 4 * s, cx + 6 * s, cy + 11 * s, cx, cy + 14 * s,
                      cx - 6 * s, cy + 11 * s, cx - 9 * s, cy + 4 * s, cx - 6 * s, cy - 4 * s], bevel=6 * s, lit=True)
    return i.disc("white", cx - 3.5 * s, cy + 4 * s, 1.8 * s, ry=3 * s)

def lance(i, cx, cy, s, degrees=0.0, head="violet"):
    i.turn(degrees, cx, cy).rect("gold", cx - 1.8 * s, cy - 12 * s, 3.6 * s, 44 * s, bevel=2)
    i.poly("steel", [cx - 9 * s, cy - 12 * s, cx - 3 * s, cy - 15 * s, cx + 3 * s, cy - 15 * s, cx + 9 * s, cy - 12 * s, cx + 3 * s, cy - 9 * s, cx - 3 * s, cy - 9 * s])
    return i.poly(head, [cx, cy - 34 * s, cx + 6 * s, cy - 21 * s, cx + 3 * s, cy - 13 * s, cx - 3 * s, cy - 13 * s, cx - 6 * s, cy - 21 * s], bevel=4, lit=True).turn()


# --- Enjambre ---------------------------------------------------------------

def icon_swarm_hull_3():
    i = Icon(H, (32, 32)).shield("steel", 32, 33, 1.0).shield("green", 32, 33, 0.72, lit=True)
    drone(i, 32, 32, 0.95)
    drone(i, 11, 14, 0.6, -40, "gold")
    return drone(i, 53, 14, 0.6, 40, "gold")

def icon_swarm_hull_4():
    i = Icon(H)
    for cx, cy, m in ((19, 17, "orange"), (45, 17, "gold"), (32, 38, "gold"), (6, 38, "orange"), (58, 38, "orange")):
        pts = [v for k in range(6) for v in (cx + 13 * math.cos(math.radians(60 * k + 30)), cy + 13 * math.sin(math.radians(60 * k + 30)))]
        i.poly(m, pts, bevel=4, lit=m == "gold")
    i.poly("gold", [25, 40, 39, 40, 36, 52, 34, 61, 30, 61, 28, 52], bevel=4, lit=True)
    return i.rect("white", 29, 27, 6, 20, bevel=2, lit=True).rect("white", 22, 34, 20, 6, bevel=2, lit=True)

def icon_swarm_arsenal_3():
    i = Icon(A)
    i.poly("steel", [36, 14, 47, 8, 54, 20, 49, 44, 40, 56, 30, 50], bevel=5).disc("dark", 41, 31, 7, ry=9)
    i.line("green", 3, 2, 60, 24, 45, lit=True)
    i.poly("green", [20, 40, 58, 8, 29, 50], bevel=4, lit=True)
    return i.poly("white", [26, 41, 54, 13, 30, 46], bevel=2, lit=True).star("gold", 54, 11, 9, 3, 4, lit=True)

def icon_swarm_arsenal_4():
    i = Icon(A, (32, 32)).ring("dark", 32, 32, 24, 2)
    for cx, cy, a in ((32, 11, 0), (11, 34, -90), (53, 34, 90)):
        drone(i, cx, cy, 0.72, a)
    return drone(i, 32, 48, 0.95, 0, "gold")

def icon_swarm_logistics_3():
    i = Icon(L)
    for k, w in ((0, 6), (1, 5), (2, 4)):
        i.line("green", w, 4 + k * 12, 2, 18 + k * 12, 30 - k * 5, lit=True)
    drone(i, 24, 40, 1.0, 150)
    i.disc("steel", 47, 46, 13).disc("white", 47, 46, 10, bevel=2)
    return i.line("dark", 2.4, 47, 38, 47, 46, 53, 49)

def icon_swarm_logistics_4():
    i = Icon(L, (32, 50)).star("orange", 32, 50, 24, 10, 9, lit=True).star("gold", 32, 50, 13, 6, 8, lit=True)
    i.line("green", 4, 12, -2, 18, 14, lit=True).line("green", 4, 52, -2, 46, 14, lit=True)
    drone(i, 13, 22, 0.8, 160)
    drone(i, 51, 22, 0.8, 200)
    return drone(i, 32, 26, 1.15, 180, "gold")


# --- Taladro ----------------------------------------------------------------

def icon_drill_hull_3():
    i = Icon(H)
    i.poly("gold", [8, 10, 56, 10, 60, 32, 50, 56, 14, 56, 4, 32], bevel=6)
    for k in range(3):
        i.poly("dark", [12 + k * 15, 24, 20 + k * 15, 24, 13 + k * 15, 40, 5 + k * 15, 40], bevel=1)
    i.rect("steel", 4, 40, 56, 5).rect("steel", 6, 18, 52, 5)
    for x, y in ((13, 14), (51, 14), (17, 51), (47, 51)):
        i.disc("steel", x, y, 3)
    return i

def icon_drill_hull_4():
    i = Icon(H, (32, 32)).ring("steel", 32, 32, 29, 6, bevel=3).disc("dark", 32, 32, 23)
    for a in range(0, 360, 45):
        i.turn(a).rect("orange", 30, 2, 4, 6).turn()
    i.gear("gold", 32, 32, 21, 10, 0.0).disc("steel", 32, 32, 12)
    for a in (0, 120, 240):
        i.turn(a).poly("dark", [32, 32, 29, 14, 35, 14], bevel=1).turn()
    return i.disc("orange", 32, 32, 5, lit=True)

def icon_drill_arsenal_3():
    i = Icon(A, (32, 58))
    for a, m in ((-37, "orange"), (-22, "gold"), (-7, "gold"), (8, "gold"), (23, "gold"), (38, "orange")):
        i.turn(a, 32, 62).poly(m, [32, 4, 36, 18, 32, 27, 28, 18], bevel=3, lit=True).turn()
    return i.poly("steel", [20, 64, 22, 44, 42, 44, 44, 64], bevel=5).rect("dark", 19, 40, 26, 6)

def icon_drill_arsenal_4():
    i = Icon(A).poly("steel", [0, 22, 14, 24, 14, 40, 0, 42], bevel=4)
    for y, x in ((14, 40), (32, 52), (50, 40)):
        i.line("orange", 2.5, 14, 32, x - 14, y, lit=True)
        i.poly("gold", [x + 11, y, x - 3, y - 5, x - 12, y, x - 3, y + 5], bevel=3, lit=True)
    return i

def icon_drill_logistics_3():
    i = Icon(L, (44, 18)).poly("steel", [30, 0, 64, 0, 64, 34, 54, 27, 50, 18, 38, 13], bevel=5)
    i.line("orange", 2, 48, 16, 55, 11, 56, 4, lit=True).line("orange", 2, 48, 16, 58, 18, 62, 25, lit=True)
    drill_bit(i, 21, 45, 1.2, 43)
    return i.poly("steel", [26, 8, 32, 10, 28, 16], bevel=2).poly("steel", [52, 36, 58, 40, 51, 44], bevel=2)

def icon_drill_logistics_4():
    i = Icon(L, (32, 32)).arrows("blue", 32, 32, 30, 4.5)
    return drill_bit(i, 32, 41, 0.9)


# --- Fantasma ---------------------------------------------------------------

def icon_ghost_hull_3():
    i = Icon(H, (32, 32)).ring("green", 32, 32, 30, 3, lit=True).ring("steel", 32, 32, 25, 2)
    for a in range(0, 360, 90):
        i.turn(a).rect("green", 30.5, 0, 3, 11, lit=True).turn()
    return ghost(i, 32, 33, 0.92)

def icon_ghost_hull_4():
    i = Icon(H)
    i.line("red", 4, 2, 14, 22, 24, lit=True).line("red", 4, 42, 38, 62, 50, lit=True)
    ghost(i, 32, 32, 1.35, "violet")
    return i.star("white", 54, 12, 7, 2, 4, lit=True).star("white", 10, 50, 6, 2, 4, lit=True)

def icon_ghost_arsenal_3():
    i = Icon(A, (32, 32))
    blade(i, 21, 32, 1.1, -14)
    return blade(i, 43, 32, 1.1, 14)

def icon_ghost_arsenal_4():
    i = Icon(A)
    i.ring("violet", 26, 40, 24, 3, 90, 275, lit=True).ring("violet", 26, 40, 16, 2, 90, 260, lit=True)
    blade(i, 34, 22, 0.95, 75)
    i.ring("red", 52, 46, 10, 2.5, lit=True)
    return i.disc("red", 52, 46, 3, lit=True)

def icon_ghost_logistics_3():
    i = Icon(L)
    for k, m in ((0, "dark"), (1, "blue")):
        i.ship(m, 14 + k * 13, 48 - k * 11, 0.75, 45)
    i.ship("white", 44, 20, 1.15, 45, "violet")
    return i.line("blue", 2, 4, 36, 16, 24, lit=True).line("blue", 2, 26, 60, 40, 46, lit=True)

def icon_ghost_logistics_4():
    i = Icon(L, (32, 34)).star("violet", 32, 34, 31, 17, 11, lit=True).star("pink", 32, 34, 23, 14, 9, lit=True)
    return ghost(i, 32, 33, 0.85, "white")


# --- Reactor ----------------------------------------------------------------

def icon_reactor_hull_3():
    i = Icon(H, (32, 32)).shield("orange", 32, 32, 1.35, lit=True).shield("dark", 32, 32, 1.08).shield("steel", 32, 32, 0.92)
    return i.flame(32, 41, 1.05, 180)

def icon_reactor_hull_4():
    i = Icon(H)
    i.rect("steel", 4, 40, 56, 14, bevel=6).rect("dark", 10, 37, 5, 20).rect("dark", 49, 37, 5, 20)
    i.rect("steel", 27, 24, 10, 18, bevel=4).ring("red", 32, 19, 16, 5, bevel=3)
    i.rect("red", 30, 5, 4, 28).rect("red", 18, 17, 28, 4).disc("gold", 32, 19, 5)
    return i.disc("white", 6, 28, 5).disc("white", 13, 21, 4).disc("white", 57, 28, 5).disc("white", 51, 32, 4)

def icon_reactor_arsenal_3():
    i = Icon(A)
    i.rect("steel", 38, 4, 7, 56).line("gold", 2.5, 2, 24, 18, 28, lit=True).line("gold", 2.5, 2, 44, 18, 38, lit=True)
    i.flame(34, 33, 1.7, 90)
    i.poly("red", [30, 26, 46, 27, 58, 33, 46, 39, 30, 40], bevel=5, lit=True)
    return i.poly("white", [36, 30, 46, 30, 54, 33, 44, 34], bevel=2, lit=True)

def icon_reactor_arsenal_4():
    i = Icon(A, (32, 40)).ring("steel", 32, 42, 30, 8, 180, 360, bevel=3)
    for a0, a1, m in ((184, 235, "gold"), (240, 295, "orange"), (300, 356, "red")):
        i.ring(m, 32, 42, 28, 5, a0, a1, lit=True)
    i.turn(62, 32, 42).poly("white", [30, 42, 32, 16, 34, 42], bevel=2, lit=True).turn()
    i.disc("dark", 32, 42, 6).disc("red", 32, 42, 3, lit=True)
    return i.rect("steel", 8, 50, 48, 10, bevel=3).rect("red", 12, 53, 34, 4, lit=True)

def icon_reactor_logistics_3():
    i = Icon(L, (32, 32)).star("red", 32, 32, 31, 20, 14, lit=True).star("orange", 32, 32, 24, 14, 10, lit=True)
    i.disc("dark", 32, 32, 12).disc("gold", 32, 32, 9, lit=True)
    return i.star("white", 32, 32, 8, 3, 4, lit=True)

def icon_reactor_logistics_4():
    i = Icon(L)
    i.rect("orange", 26, 4, 12, 56, bevel=5, lit=True)
    for k in range(5):
        i.rect("steel", 7, 8 + k * 11, 50, 5, bevel=2)
    i.line("blue", 2.5, 3, 16, 3, 2, lit=True).line("blue", 2.5, 61, 16, 61, 2, lit=True)
    return i.star("blue", 52, 50, 11, 3, 6, lit=True).star("white", 52, 50, 5, 2, 6, lit=True)


# --- Cultista ---------------------------------------------------------------

def icon_cultist_hull_3():
    i = Icon(H, (32, 32))
    for a in (45, -45):
        i.turn(a).rect("white", 29, 6, 6, 52, bevel=3)
        for y in (6, 58):
            i.disc("white", 29, y, 4).disc("white", 35, y, 4)
        i.turn()
    i.disc("white", 32, 28, 15, bevel=9).rect("white", 25, 38, 14, 10, bevel=3)
    i.disc("violet", 26, 29, 4.2, lit=True).disc("violet", 38, 29, 4.2, lit=True).poly("dark", [32, 33, 35, 39, 29, 39], bevel=1)
    return i.line("dark", 1.3, 30, 42, 30, 48).line("dark", 1.3, 34, 42, 34, 48)

def icon_cultist_hull_4():
    i = Icon(H, (32, 20))
    i.poly("gold", [12, 22, 52, 22, 48, 38, 38, 45, 26, 45, 16, 38], bevel=7).rect("gold", 29, 44, 6, 10)
    i.poly("gold", [18, 60, 22, 53, 42, 53, 46, 60], bevel=3).disc("red", 32, 22, 20, bevel=3, lit=True, ry=4.5)
    i.disc("violet", 32, 34, 4, lit=True)
    return drop(i, 32, 9, 0.6)

def icon_cultist_arsenal_3():
    i = Icon(A, (32, 32))
    lance(i, 25, 35, 0.95, -20)
    return lance(i, 39, 35, 0.95, 20)

def icon_cultist_arsenal_4():
    i = Icon(A)
    i.poly("violet", [16, 60, 12, 36, 14, 18, 20, 18, 22, 30, 23, 8, 29, 8, 30, 28, 32, 5, 38, 5, 38, 28, 41, 10, 46, 11,
                      45, 36, 52, 28, 57, 32, 44, 60], bevel=5)
    i.disc("dark", 32, 42, 8, ry=9)
    return drop(i, 32, 42, 0.62).star("red", 32, 42, 16, 2, 4, lit=True)

def icon_cultist_logistics_3():
    i = Icon(L, (32, 34)).disc("gold", 32, 34, 25, bevel=4).disc("dark", 32, 34, 20)
    i.star("red", 32, 34, 19, 7.5, 5, lit=True).ring("violet", 32, 34, 20, 2, lit=True)
    return i.rect("steel", 28, 2, 8, 9)

def icon_cultist_logistics_4():
    i = Icon(L, (32, 24))
    i.poly("dark", [2, 20, 32, 25, 62, 20, 62, 56, 32, 61, 2, 56], bevel=4)
    i.poly("white", [5, 16, 18, 14, 32, 20, 32, 56, 18, 50, 5, 52], bevel=4).poly("white", [59, 16, 46, 14, 32, 20, 32, 56, 46, 50, 59, 52], bevel=4)
    for y in (24, 31, 38):
        i.line("dark", 1.5, 10, y, 26, y + 3)
    i.star("violet", 46, 34, 10, 4, 5, lit=True)
    return i.arrows("violet", 32, 12, 11, 3)


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    wanted = sys.argv[1:]
    for name, paint in sorted(globals().items()):
        if name.startswith("icon_") and (not wanted or name[5:] in wanted):
            paint().render().save(os.path.join(OUT, name[5:] + ".png"))


if __name__ == "__main__":
    main()
