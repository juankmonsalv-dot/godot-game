"""Exporta los sprites de enemigos que eligió Juan (catálogo de temáticas, 2026-12-20).

Uso (desde la raíz del repo):
    python3 tools/enemy_sprites/export_enemy_sprites.py [id ...]   (sin ids: todos)

Escribe game/assets/textures/enemies/<enemy_id>[_<theme>].png:
- Sin anillo: el juego pone el anillo con el color de la temática (o el aura del afijo).
- Mirando a +x (el generador dibuja la nave mirando hacia arriba).
- Al mismo tamaño en pantalla que el sprite vectorial que reemplaza (OLD_EXTENT, en texeles),
  así el hitbox no cambia y el enemigo no se ve más grande ni más chico.
"""
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from engine import render  # noqa: E402
from themes import THEMES, P, GAS, GAS2, CRYS  # noqa: E402
import themes_v3  # noqa: E402
from themes_v3 import taper, spec  # noqa: E402
import themes_v4  # noqa: E402
import themes_v5  # noqa: E402
import themes_v6  # noqa: E402
from themes_v4 import NEBD, PNK, PWH  # noqa: E402

OUT = os.path.join(HERE, "..", "..", "game", "assets", "textures", "enemies")

# Fantasma mejorado sin ojos (r5-fan, fan5.py).
FANTASMA = spec(56, NEBD, [
    P(GAS2, [taper(.40, .70, .30, .98, .05, .01), taper(.58, .72, .70, .96, .045, .01)], h=.4, alpha=200, nobevel=True),
    P(GAS, [("poly", [(.5, .04), (.74, .16), (.82, .42), (.76, .66), (.66, .92), (.56, .76), (.48, .96), (.40, .76),
                      (.28, .88), (.20, .62), (.18, .36), (.28, .14)])], round=.3),
    P(GAS2, [("poly", [(.5, .12), (.68, .22), (.72, .44), (.62, .62), (.5, .68), (.38, .62), (.28, .44), (.32, .22)])],
      h=.6, round=.35, lift=.2),
    P(CRYS, [("poly", [(.5, .22), (.60, .42), (.5, .60), (.40, .42)])], h=.5, lift=.4, round=.1),
], [(PNK, [("poly", [(.5, .30), (.56, .42), (.5, .54), (.44, .42)])]),
    (PWH, [("poly", [(.5, .36), (.53, .42), (.5, .48), (.47, .42)])]),
    ("#d896ee", [("line", [(.36, .24), (.30, .40)], .015), ("line", [(.66, .30), (.70, .46)], .015)])])

# Elección de Juan: archivo -> id de sprite del catálogo.
PICKS = {
    "scrapper": "r1-pir-0", "bomber": "r1-pir-1", "mine_layer": "r1-pir-2", "sniper_pirates": "r1-pir-3",
    "dead_turret": "r1-der-0", "turret": "r1-der-1", "spiral_turret": "r1-der-2", "missile_pod": "r1-der-3",
    "sniper": "r1-ord-2", "shieldbearer": "r1-ord-3", "bulwark": "r4-baluarte_arca",
    "blinker": "r1-cul-0",
    "jammer": "r4-int_a", "phaser": "r4-prisma", "siphon": "r4-suc", "wraith": "r5-fan",
    "tracer": "r3a-maq-0", "linker": "r3a-maq-1", "sweeper": "r3a-maq-2",
    "magnet": "r1-tit-0", "warden": "r1-tit-2", "scatter_turret": "r3a-tit-1",
    # Enemigos nuevos de Orden, Culto y Nebulosa (issue 183).
    "centurion": "r1-ord-0", "veiled": "r1-cul-1", "acolyte": "r4-acolito", "monolith": "r4-monolito",
    "ringed_star": "r3b-neb-0", "anemone": "r3a-neb-1", "living_hole": "r3b-neb-1",
    "plasma_sail": "r3a-neb-2", "comet": "r3b-neb-2", "geode": "r3b-neb-3",
    # Enemigos nuevos de Máquinas rebeldes (issue 182).
    "arrow_satellite": "r3b-maq-0", "dish_antenna": "r3b-maq-1", "rotor_drone": "r3a-maq-3",
    "node_station": "r3b-maq-3", "laser_spar": "r3b-maq-2",
    # Enemigos nuevos de Titanes (lote de 23, 2026-12-20).
    "ironclad": "r3a-tit-0", "ark": "r3b-tit-0", "manta": "r3b-tit-1", "battering_ram": "r3a-tit-3",
    "wallbreaker": "r4-ariete1", "javelin": "r3b-tit-3", "driller": "r4-taladro", "dreadnought": "r3a-tit-2",
    "dreadnought_turret": "r1-tit-3",
    # Ronda 5: Piratas, Criaturas, Derrelictos y Orden (issue 211).
    "boarder": "r6-boarder_a", "broadsider": "r6-broadsider_a", "powder_keg": "r6-powder_keg_b",
    "spore_larva": "r6-spore_larva_a", "urchin": "r6-urchin_b", "salvager": "r6-salvager_b", "assembler": "r6-salvager_a",
    "cargo_pod": "r6-cargo_pod_b", "alarm_buoy": "r6-alarm_buoy_a", "patroller": "r6-patroller_a",
    "inquisitor": "r6-inquisitor_a", "custodian": "r6-inquisitor_b",
    # Facciones nuevas: Mineros, Circo, Relojeros, Eclipse y La Señal (issue 242).
    **{name: "r7-" + name for name in themes_v6.NEW},
}

# Lado mayor del sprite vectorial anterior sin su anillo (texeles), por enemigo.
OLD_EXTENT = {
    "scrapper": 61, "bomber": 71, "mine_layer": 63, "sniper": 80, "sniper_pirates": 80,
    "dead_turret": 79, "turret": 72, "spiral_turret": 100, "missile_pod": 84,
    "shieldbearer": 63, "bulwark": 82, "blinker": 55,
    "jammer": 68, "phaser": 71, "siphon": 63, "wraith": 63,
    "tracer": 48, "linker": 74, "sweeper": 83,
    "magnet": 73, "warden": 94, "scatter_turret": 97,
    # Nuevos: no reemplazan a nadie, tamaño ~4,5 × radio.
    "centurion": 72, "veiled": 60, "acolyte": 68, "monolith": 90, "ringed_star": 78, "anemone": 76,
    "living_hole": 82, "plasma_sail": 68, "comet": 56, "geode": 82,
    # Nuevos (sin sprite viejo): unas 4,8 veces el radio de colisión.
    "arrow_satellite": 72, "dish_antenna": 96, "rotor_drone": 53, "node_station": 140, "laser_spar": 100,
    # Nuevos (sin sprite anterior): ~4,4 texeles por unidad de radio.
    "ironclad": 97, "ark": 97, "manta": 106, "battering_ram": 88,
    "wallbreaker": 97, "javelin": 79, "driller": 79, "dreadnought": 132,
    "dreadnought_turret": 48,
    # Ronda 5 (issue 211): ~4,4 texeles por unidad de radio.
    "boarder": 72, "broadsider": 98, "powder_keg": 62, "spore_larva": 72, "urchin": 80, "salvager": 72,
    "assembler": 72, "cargo_pod": 110, "alarm_buoy": 68, "patroller": 56, "inquisitor": 84, "custodian": 88,
    # Facciones nuevas (issue 242): ~4,4 texeles por unidad de radio.
    "rock_hauler": 70, "blaster": 79, "quarry_digger": 119, "mine_cart": 88, "balloon": 62, "juggler": 79,
    "big_top": 119, "stunt_cannon": 97, "acrobat": 48, "second_hand": 66, "pendulum": 88, "great_dial": 123,
    "hourglass": 88, "page_disc": 62, "herald": 92, "umbra": 119, "duelist": 75, "echo": 66, "glitcher": 79,
    "repeater": 110, "mirror_feed": 79,
}


def catalog() -> dict:
    out = {}
    for t in THEMES:
        for i, sprite in enumerate(t[8]):
            out[f"r1-{t[0]}-{i}"] = sprite[2]
    for rows in themes_v3.ROUNDS.values():
        for j, t in enumerate(rows):
            for i, sprite in enumerate(t[8]):
                out[f"r3{'ab'[j]}-{t[0]}-{i}"] = sprite[2]
    for key, sprite in themes_v4.NEW.items():
        out[f"r4-{key}"] = sprite[2]
    for key, sprite in themes_v5.NEW.items():
        out[f"r6-{key}"] = sprite
    for key, sprite in themes_v6.NEW.items():
        out[f"r7-{key}"] = sprite
    out["r5-fan"] = FANTASMA
    return out


def extent(arr: np.ndarray) -> int:
    ys, xs = np.nonzero(arr[..., 3] > 0)
    return max(xs.max() - xs.min(), ys.max() - ys.min()) + 1


def bake(sprite: dict, target: int) -> np.ndarray:
    """Renders the sprite with no ring, at the canvas size whose content is closest to `target`."""
    s = dict(sprite)
    s["ring"] = None
    base = s["n"]
    s["n"] = base
    ratio = extent(render(s)) / base
    best = None
    for n in range(max(8, int(target / ratio) - 3), int(target / ratio) + 4):
        s["n"] = n
        arr = render(s)
        diff = abs(extent(arr) - target)
        if best is None or diff < best[0]:
            best = (diff, arr)
    post = sprite.get("post")
    return post(best[1]) if post else best[1]


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    sprites = catalog()
    wanted = sys.argv[1:]
    for name, sid in PICKS.items():
        if wanted and name not in wanted:
            continue
        arr = bake(sprites[sid], OLD_EXTENT[name])
        # Facing up -> facing +x (clockwise quarter turn).
        Image.fromarray(arr, "RGBA").rotate(-90, expand=True).save(os.path.join(OUT, name + ".png"))
        print(f"{name:16s} {sid:18s} {arr.shape[0]}px")


if __name__ == "__main__":
    main()
