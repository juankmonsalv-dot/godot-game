class_name MirrorSkin
extends RefCounted
## Turns any player ship sprite into broken mirror glass, so Doble Espejo always
## looks like the ship you fly. Baked once per ship and size.
##     var art: PixelShipArt = MirrorSkin.get_art(&"gunship", 34.0, data.edge_color)

const RAMP: Array[Color] = [Color("#1a1430"), Color("#38305e"), Color("#625a90"), Color("#9088bc"), Color("#c2bce0"), Color("#f6f2ff")]
const CRACK := Color("#0c0818")
const SHARDS: int = 24
## Texels from the border between two shards that are drawn as a crack.
const CRACK_WIDTH: float = 1.7

static var _cache: Dictionary = {}


static func get_art(ship_design: StringName, radius: float, edge: Color) -> PixelShipArt:
	var key: String = "%s|%d|%s" % [ship_design, roundi(radius * 10.0), edge.to_html()]
	var art: PixelShipArt = _cache.get(key)
	if art == null:
		var texels: int = PixelArt.texels(PixelDesigns.world_size(ship_design, radius))
		var image: Image = BakedSprites.get_image("mirror|" + ship_design, texels, _bake.bind(ship_design, texels))
		image = PixelBaker.add_ring(PixelBaker.add_ring(image, CRACK), edge)
		art = PixelShipArt.from_image(image)
		_cache[key] = art
	return art


static func _bake(ship_design: StringName, texels: int) -> Image:
	var image: Image = PixelBaker.bake(PixelDesigns.get_design(ship_design), texels, 0.0)
	_shatter(image)
	return image


static func _shatter(image: Image) -> void:
	image.convert(Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var size: Vector2i = image.get_size()
	var seeds := PackedVector2Array()
	var tones := PackedFloat32Array()
	for i: int in SHARDS:
		seeds.append(Vector2(rng.randf() * size.x, rng.randf() * size.y))
		tones.append(rng.randf_range(-0.28, 0.34))
	for y: int in size.y:
		for x: int in size.x:
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a < 0.5:
				continue
			var at := Vector2(x, y)
			var first: float = INF
			var second: float = INF
			var shard: int = 0
			for i: int in SHARDS:
				var distance: float = at.distance_squared_to(seeds[i])
				if distance < first:
					second = first
					first = distance
					shard = i
				elif distance < second:
					second = distance
			if sqrt(second) - sqrt(first) < CRACK_WIDTH:
				image.set_pixel(x, y, CRACK)
			elif tones[shard] > 0.1 and (x + y) % 42 < 3:
				image.set_pixel(x, y, Color.WHITE)
			else:
				var light: float = pixel.get_luminance() * 0.7 + 0.12 + tones[shard]
				image.set_pixel(x, y, RAMP[clampi(int(light * RAMP.size()), 0, RAMP.size() - 1)])
