class_name PropSprites
extends RefCounted
## Hand-made sprites of the special beacons, the harvest orbs and what items put on the ship or
## in the arena ("item_props"): PNGs with their outline already on, made by
## tools/beacon_orb_sprites/ and tools/item_sprites/. 1 pixel = PixelArt.TEXEL.
##     var art: PixelShipArt = PropSprites.get_art("beacons", &"drifter")

static var _cache: Dictionary = {}


static func get_art(folder: String, id: StringName) -> PixelShipArt:
	var path: String = "res://assets/textures/%s/%s.png" % [folder, id]
	var art: PixelShipArt = _cache.get(path)
	if art == null:
		var image: Image = (load(path) as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		art = PixelShipArt.from_image(image)
		_cache[path] = art
	return art
