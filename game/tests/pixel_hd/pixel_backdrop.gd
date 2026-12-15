extends RefCounted
## Pixel art backdrop pieces for the test room (issue #67): stars, a planet and asteroids.
## Everything is drawn at the internal resolution (1 texel = 1 game pixel), lit from the top-left
## like the ships. The nebula is a shader (nebula.gdshader).

const BAYER: Array[float] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const PLANET := ["#0b0820", "#1d1446", "#33206e", "#4a3296", "#6a52c0", "#9a86e6", "#d4c8ff"]
const PLANET_BANDS := ["#140c30", "#2a1a5a", "#45308a", "#6046ae", "#8466d4", "#b49cf0", "#eadcff"]
const ATMOSPHERE := Color("#ff6fd8")
const ROCK := ["#0c0a14", "#1c1828", "#2e2a40", "#464058", "#686078", "#a098b0"]


## A tile of stars (transparent background), meant to repeat.
static func stars(size: Vector2i, count: int, seed_value: int, bright: bool) -> Image:
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tints: Array[Color] = [Color("#ffffff"), Color("#bcc8ff"), Color("#ffc8f0"), Color("#9cfbff")]
	for i: int in count:
		var at := Vector2i(rng.randi_range(2, size.x - 3), rng.randi_range(2, size.y - 3))
		var tint: Color = tints[rng.randi_range(0, tints.size() - 1)]
		if not bright:
			image.set_pixelv(at, tint.darkened(rng.randf_range(0.35, 0.7)))
			continue
		image.set_pixelv(at, tint)
		if rng.randf() < 0.25:  # small cross-shaped star
			var dim := tint.darkened(0.55)
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				image.set_pixelv(at + d, dim)
	return image


## A banded gas planet with a neon atmosphere rim.
static func planet(radius: int) -> Image:
	var size: int = radius * 2 + 8
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.05
	var light := Vector3(-0.6, -0.55, 0.58).normalized()
	var centre := Vector2(size, size) * 0.5
	var body: PackedColorArray = PackedColorArray(PLANET.map(func(h: String) -> Color: return Color(h)))
	var bands: PackedColorArray = PackedColorArray(PLANET_BANDS.map(func(h: String) -> Color: return Color(h)))
	for y: int in size:
		for x: int in size:
			var offset := (Vector2(x, y) + Vector2(0.5, 0.5) - centre) / radius
			var d: float = offset.length()
			if d > 1.08:
				continue
			if d > 1.0:  # thin glowing atmosphere, brighter on the lit side
				var side: float = clampf(-offset.normalized().dot(Vector2(light.x, light.y).normalized()) * 0.5 + 0.5, 0.0, 1.0)
				if side + (BAYER[(y % 4) * 4 + x % 4] / 16.0 - 0.5) * 0.6 > 0.55:
					image.set_pixel(x, y, ATMOSPHERE)
				continue
			var normal := Vector3(offset.x, offset.y, sqrt(maxf(0.0, 1.0 - d * d)))
			var lit: float = clampf(normal.dot(light) * 0.9 + 0.12, 0.0, 1.0)
			# Bands follow the latitude, bent by noise.
			var band: float = sin((offset.y + noise.get_noise_2d(x, y) * 0.18) * 11.0)
			var ramp: PackedColorArray = bands if band > 0.35 else body
			var v: float = lit * (ramp.size() - 1) + (BAYER[(y % 4) * 4 + x % 4] / 16.0 - 0.5) * 0.8
			image.set_pixel(x, y, ramp[clampi(roundi(v), 0, ramp.size() - 1)])
	return image


## A lumpy rock as a design for pixel_baker.gd (so it gets the same light and outline).
static func asteroid_design(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var points := PackedVector2Array()
	var corners: int = rng.randi_range(8, 11)
	for i: int in corners:
		var angle: float = TAU * i / corners + rng.randf_range(-0.2, 0.2)
		var r: float = rng.randf_range(0.34, 0.48)
		points.append(Vector2(0.5, 0.5) + Vector2.from_angle(angle) * r)
	var craters: Array = []
	for i: int in rng.randi_range(1, 3):
		var at := Vector2(rng.randf_range(0.3, 0.6), rng.randf_range(0.3, 0.6))
		var r: float = rng.randf_range(0.06, 0.12)
		craters.append(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0))
	return {
		"parts": [{"ramp": PackedColorArray(ROCK.map(func(h: String) -> Color: return Color(h))), "k": 1.0, "polys": [points], "ellipses": [], "lift": 0.0}],
		"paints": [{"ellipses": craters, "darken": true}],
		"rim": Color("#5a6cff"),
	}
