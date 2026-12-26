class_name EchoSkin
extends RefCounted
## The player ship's own sprite, recoloured as an echo of itself.
##     var art: PixelShipArt = EchoSkin.get_art(&"gunship", 34.0, data.edge_color, EchoSkin.Look.HOLOGRAM)

## GOLD: the ship cast in gold. SHADOW: a dark hull with only its lights on.
## HOLOGRAM: a red recording with missing lines (Juan chose it, 2026-12-23).
enum Look { GOLD, SHADOW, HOLOGRAM }

const GOLD_RAMP: Array[Color] = [Color("#2a1408"), Color("#5e2f0e"), Color("#a35f16"), Color("#dc9a2a"), Color("#ffd35e"), Color("#fff6cf")]
const SHADOW_RAMP: Array[Color] = [Color("#07050c"), Color("#0d0a16"), Color("#171224"), Color("#2a2038"), Color("#ff9d2e"), Color("#fff0b8")]
const HOLOGRAM_RAMP: Array[Color] = [Color("#3a0a1c"), Color("#701432"), Color("#b0254a"), Color("#e8486a"), Color("#ff8f9c"), Color("#ffe6e6")]
const RAMPS: Array[Array] = [GOLD_RAMP, SHADOW_RAMP, HOLOGRAM_RAMP]

static var _cache: Dictionary = {}


static func get_art(ship_design: StringName, radius: float, edge: Color, look: Look = Look.HOLOGRAM) -> PixelShipArt:
	var key: String = "%s|%d|%s|%d" % [ship_design, roundi(radius * 10.0), edge.to_html(), look]
	var art: PixelShipArt = _cache.get(key)
	if art == null:
		var scale: float = 1.0
		var image: Image
		if PixelShipArt.has_ship_sprite(ship_design):
			image = PixelShipArt.load_ship_image(ship_design, edge)
			scale = radius / float(ShipDesigns.get_shape(ship_design)["radius"])
		else:
			var texels: int = PixelArt.texels(PixelDesigns.world_size(ship_design, radius))
			image = BakedSprites.get_image(ship_design, texels,
					PixelBaker.bake.bind(PixelDesigns.get_design(ship_design), texels, 0.0))
			image = PixelBaker.add_ring(image, edge)
		image = image.duplicate() as Image  # the source is shared
		_recolor(image, look, edge)
		art = PixelShipArt.from_image(image, scale)
		_cache[key] = art
	return art


static func _recolor(image: Image, look: Look, edge: Color) -> void:
	image.convert(Image.FORMAT_RGBA8)
	var ramp: Array = RAMPS[look]
	var ring: Color = Color8(edge.r8, edge.g8, edge.b8)
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			if pixel.a <= 0.0 or pixel.is_equal_approx(ring):
				continue
			var light: float = pow(pixel.get_luminance(), 0.75)
			var color: Color = ramp[clampi(int(light * ramp.size()), 0, ramp.size() - 1)]
			var alpha: float = pixel.a
			if look == Look.HOLOGRAM and x % 4 == 0:
				alpha *= 0.35
			image.set_pixel(x, y, Color(color, alpha))
