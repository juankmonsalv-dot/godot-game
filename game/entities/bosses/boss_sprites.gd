class_name BossSprites
extends RefCounted
## Boss sprites: PNGs in assets/textures/bosses/, made by
## tools/boss_sprites/export_boss_sprites.py, 1 texel = PixelArt.TEXEL. The ring is added here.
##     var art: PixelShipArt = BossSprites.get_art(&"corsair", data.edge_color)
##     art.draw_at(self, Vector2.ZERO, heading)   # inside _draw(); nearest filtering

const DIR: String = "res://assets/textures/bosses"

static var _cache: Dictionary = {}


static func has_sprite(id: StringName) -> bool:
	return ResourceLoader.exists("%s/%s.png" % [DIR, id])


## Null when there is no such sprite.
static func get_art(id: StringName, edge: Color) -> PixelShipArt:
	var key: String = "%s|%s" % [id, edge.to_html()]
	var art: PixelShipArt = _cache.get(key)
	if art == null and has_sprite(id):
		var image: Image = (load("%s/%s.png" % [DIR, id]) as Texture2D).get_image()
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		art = PixelShipArt.from_image(PixelBaker.add_ring(image, edge))
		_cache[key] = art
	return art


## White flash after a hit, brighter while charging an attack.
static func tint(flashing: bool, charging: bool = false) -> Color:
	if flashing:
		return Color(1.8, 1.8, 1.8)
	return Color(1.4, 1.4, 1.4) if charging else Color.WHITE
