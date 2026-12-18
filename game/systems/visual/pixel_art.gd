class_name PixelArt
extends RefCounted
## Scale of the pixel art look (Juan, 2026-12-15: "64 px con píxel fino").
##
## The player's ship is a 64-texel sprite. One texel is half a world unit and the run camera
## shows 960×540 world units, so at 1080p one texel is exactly one screen pixel (two at 4K).
## Ships turn freely at full resolution (mode 4 of the pixel_hd test room); glow, bullets and
## sparks stay HDR effects on top. The backdrop is drawn at half resolution (pixel_backdrop.gd).

## World units per sprite texel.
const TEXEL: float = 0.5
## Run camera zoom: the 1600×900 base viewport shows 960×540 world units.
const CAMERA_ZOOM: float = 1600.0 / 960.0
## Texels of the player's ship.
const PLAYER_SIZE: int = 64
## Backdrop pixels are this many screen pixels at 1080p (×2 like the test room).
const BACKDROP_PIXEL: int = 2


## Sprite size in texels for something `world_size` units across.
static func texels(world_size: float) -> int:
	return maxi(8, ceili(world_size / TEXEL))


## Edge of every sprite that is not backdrop (issue #121, readability over the dark space):
## DARK = only the old dark outline; LIGHT = the outline in the side's colour;
## DOUBLE = dark outline plus an outer ring in the side's colour (default).
enum EdgeStyle { DARK, LIGHT, DOUBLE }

## Cool edge for the player's side (ship, its bullets are cool too).
const PLAYER_EDGE := Color("#8eeaff")
## Warm edge for enemies and bosses (their bullets are warm too).
const ENEMY_EDGE := Color("#ff5d4a")
## Pale edge for neutral pieces (route props, event ships, scrap).
const NEUTRAL_EDGE := Color("#c9cde0")

## Baked sprites read this; change it before baking (PixelShipArt.clear_cache() after).
static var edge_style: EdgeStyle = EdgeStyle.DOUBLE


## [outline, halo] colours to pass to PixelBaker.bake for a sprite of side colour `side`.
## `mark` (variant aura) wins over the side colour. Transparent `side` = old dark outline only.
static func edges(side: Color, mark: Color = Color.TRANSPARENT) -> Array[Color]:
	var none := Color.TRANSPARENT
	var colour: Color = mark if mark.a > 0.0 else side
	if colour.a == 0.0 or edge_style == EdgeStyle.DARK:
		return [mark, none]
	if edge_style == EdgeStyle.LIGHT:
		return [colour, none]
	return [none, colour]
