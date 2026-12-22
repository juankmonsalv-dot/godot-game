"""Exporta los sprites de balizas especiales y orbes de Recolección.

Uso (desde la raíz del repo): python3 tools/beacon_orb_sprites/export_sprites.py
Escribe game/assets/textures/beacons/ y orbs/ con el contorno ya puesto (1 píxel = PixelArt.TEXEL).
"""
import os

from PIL import Image

from designs import BEACONS, ORBS

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "game", "assets", "textures")
BEACON_TEXELS = 144
ORB_TEXELS = 48

for folder, designs, texels in (("beacons", BEACONS, BEACON_TEXELS), ("orbs", ORBS, ORB_TEXELS)):
    for name, draw in designs.items():
        Image.fromarray(draw(texels)).save(os.path.join(OUT, folder, name + ".png"))
