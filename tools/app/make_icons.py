#!/usr/bin/env python3
"""Draws the app icons (game/assets/icon/) from a playable ship sprite. Needs Pillow.

    python3 tools/app/make_icons.py

icon.png       full-bleed square: window icon, web and Android launcher (old launchers)
foreground.png ship alone on transparent, inside the safe zone of Android adaptive icons
background.png the backdrop alone, for adaptive icons
"""
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SHIP = ROOT / "game/assets/textures/ships/revenant.png"
OUT = ROOT / "game/assets/icon"
GRID = 108  # art pixels per side; every output is an integer multiple
SCALE = 4


def backdrop() -> Image.Image:
    image = Image.new("RGBA", (GRID, GRID), (10, 12, 34, 255))
    glow = Image.new("RGBA", (GRID, GRID))
    draw = ImageDraw.Draw(glow)
    draw.ellipse((14, 20, 94, 100), fill=(38, 96, 160, 150))
    draw.ellipse((34, 58, 98, 122), fill=(190, 40, 160, 130))
    image.alpha_composite(glow.filter(ImageFilter.GaussianBlur(14)))
    stars = random.Random(7)
    for _ in range(46):
        shade = stars.choice([(142, 234, 255, 255), (255, 255, 255, 255), (90, 110, 170, 255)])
        image.putpixel((stars.randrange(GRID), stars.randrange(GRID)), shade)
    return image


def ship(size: int) -> Image.Image:
    """The sprite faces +x in the game; the icon shows it pointing up, with its engine lit."""
    sprite = Image.open(SHIP).convert("RGBA").transpose(Image.Transpose.ROTATE_90)
    sprite = sprite.crop(sprite.getbbox())
    factor = size / max(sprite.size)
    sprite = sprite.resize((round(sprite.width * factor), round(sprite.height * factor)), Image.Resampling.NEAREST)
    layer = Image.new("RGBA", (GRID, GRID))
    left, top = (GRID - sprite.width) // 2, (GRID - sprite.height) // 2 - 4
    flame = Image.new("RGBA", (GRID, GRID))
    draw = ImageDraw.Draw(flame)
    base, middle = top + sprite.height - 5, GRID // 2
    draw.polygon([(middle - 6, base), (middle + 5, base), (middle, base + 20)], fill=(255, 64, 217, 255))
    draw.polygon([(middle - 3, base), (middle + 2, base), (middle, base + 13)], fill=(255, 235, 255, 255))
    layer.alpha_composite(flame.filter(ImageFilter.GaussianBlur(4)))
    layer.alpha_composite(flame)
    layer.alpha_composite(sprite, (left, top))
    return layer


def save(image: Image.Image, name: str) -> None:
    side = GRID * SCALE
    image.resize((side, side), Image.Resampling.NEAREST).save(OUT / name, optimize=True)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    sky = backdrop()
    save(sky, "background.png")
    save(ship(54), "foreground.png")
    full = sky.copy()
    full.alpha_composite(ship(76))
    save(full, "icon.png")


if __name__ == "__main__":
    main()
