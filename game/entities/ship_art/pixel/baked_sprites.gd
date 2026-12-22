class_name BakedSprites
extends RefCounted
## Sprites of PixelBaker already baked to PNG (assets/textures/baked/), so nothing is baked pixel
## by pixel during a run: a big bake takes from 0.1 to 3 seconds. The PNGs have the dark outline
## and no ring (the ring depends on the side or variant and is cheap: PixelBaker.add_ring).
## A sprite with no PNG is baked when it is needed, as before.
##
## After changing a design in PixelDesigns or ShipDesigns, write the PNGs again:
##     godot --headless --path game -s res://tests/visual/baked_sprites_test.gd -- --write
## The same test without --write fails when a PNG is missing or no longer matches its design.

const DIR: String = "res://assets/textures/baked"

## The test turns it on: ignore the PNGs, bake everything and keep it in `recorded`.
static var recording: bool = false
## File name (no extension) -> Image, filled while recording.
static var recorded: Dictionary = {}

static var _images: Dictionary = {}


## The sprite `key` at `texels`: from its PNG, or from `bake` (a Callable returning an Image).
## Shared: never change the image that comes back.
static func get_image(key: String, texels: int, bake: Callable) -> Image:
	var name: String = file_name(key, texels)
	var image: Image = _images.get(name)
	if image != null:
		return image
	var path: String = "%s/%s.png" % [DIR, name]
	if not recording and ResourceLoader.exists(path):
		image = (load(path) as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
	else:
		image = bake.call()
		if recording:
			recorded[name] = image
	_images[name] = image
	return image


static func file_name(key: String, texels: int) -> String:
	return "%s_%d" % [key.replace("|", "_"), texels]


static func clear_cache() -> void:
	_images.clear()
