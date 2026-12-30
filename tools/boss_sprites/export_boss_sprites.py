"""Exporta los sprites de los jefes a game/assets/textures/bosses/.

Uso (desde la raíz del repo):  python3 tools/boss_sprites/export_boss_sprites.py [archivo ...]

LOOK elige la versión de cada jefe (a, b o c en designs.py); los de temática (issue 308) están en designs_themes.py. Doble Espejo no tiene PNG: el juego
rompe en cristales la nave que lleva el jugador (MirrorSkin).
Sin anillo: lo pone el juego (BossSprites). Corsario, ancla y cinta miran a +x; el resto, de frente.
1 texel = 0,5 px del mundo (PixelArt.TEXEL).
"""
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import designs  # noqa: E402
import designs_themes as themes  # noqa: E402
import engine  # noqa: E402

LOOK = {"corsair": "a", "oracle": "b", "forge": "a"}
OUT = os.path.join(HERE, "..", "..", "game", "assets", "textures", "bosses")
# Supermuestreo 4 en vez de 6: a este tamaño el resultado es igual y tarda la tercera parte.
engine.mask.__defaults__ = (4,)
engine.down.__defaults__ = (4,)
engine.S = 4


def forge_body(n):
    return designs.forge_a(n, hammer=False) if LOOK["forge"] == "a" else designs.DESIGNS["forge_" + LOOK["forge"]](n)


def ghost(design, size, rows=5):
    """Silueta magenta con líneas de barrido: lo que Fuente Desconocida copia de otro jefe."""
    def drawn(n):
        out = engine.render(design(n)).copy()
        light = out[..., :3].mean(axis=2, keepdims=True) / 255
        tone = np.array([60, 6, 62]) + (np.array([255, 150, 250]) - np.array([60, 6, 62])) * np.clip(light * 1.5, 0, 1)
        out[..., :3] = np.where((np.arange(n)[:, None, None] % rows) == 0, tone * .45, tone).astype(np.uint8)
        return out
    return drawn, size


# archivo -> (diseño, lienzo, mira a +x)
SPRITES = {
    "corsair": (designs.DESIGNS["corsair_" + LOOK["corsair"]], 320, True),
    "corsair_anchor": (designs.corsair_anchor, 320, True),
    "oracle": (designs.DESIGNS["oracle_" + LOOK["oracle"]], 280, False),
    "oracle_mirror": (designs.oracle_mirror, 128, False),
    "forge": (forge_body, 340, False),
    "forge_hammer": (designs.forge_hammer, 340, False),
    "forge_belt": (designs.forge_belt, 120, True),
    "singular": (designs.singular_core, 176, False),
    "singular_outer": (designs.singular_outer, 592, False),
    "singular_inner": (designs.singular_inner, 416, False),
    "dredger": (themes.dredger_b, 330, False),
    "borer": (themes.borer_c, 320, False),
    "ringmaster": (themes.ringmaster_g, 340, False),
    "medusa": (themes.medusa_b, 330, False),
    "midnight": (themes.midnight_d, 330, False),
    "orbital": (themes.orbital_head, 150, True),
    "orbital_steel": (lambda n: themes.orbital_gear(n, 0), 112, False),
    "orbital_bronze": (lambda n: themes.orbital_gear(n, 1), 112, False),
    "king": (themes.king_c, 330, False),
    "source": (themes.source_c, 320, False),
    "source_antenna": (themes.source_antenna, 120, False),
    "source_ghost_hammer": (*ghost(designs.forge_hammer, 340), False),
    "source_ghost_anchor": (*ghost(designs.corsair_anchor, 320), True),
    "source_ghost_litany": (*ghost(designs.DESIGNS["oracle_b"], 150), False),
    "source_ghost_blades": (*ghost(themes.source_blades, 150), False),
}
# Piezas que se recortan a su dibujo (el cuerpo no: su centro es el del jefe).
CROPPED = ("corsair_anchor", "forge_hammer", "source_ghost_hammer", "source_ghost_anchor")


def export(name):
    design, size, sideways = SPRITES[name]
    drawn = design(size)
    # Algún diseño ya viene compuesto (Fuente Desconocida).
    image = Image.fromarray(engine.render(drawn) if isinstance(drawn, dict) else drawn, "RGBA")
    if name in CROPPED:
        image = image.crop(image.getbbox())
    if sideways:
        image = image.rotate(90, expand=True)
    image.save(os.path.join(OUT, name + ".png"))
    return f"{name:16s} {image.width}x{image.height}"


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    with Pool(4) as pool:
        for line in pool.imap_unordered(export, sys.argv[1:] or list(SPRITES), chunksize=1):
            print(line)
