extends RefCounted
## Pixel art pieces and stage looks for PixelBackdrop: star tiles, dust, rocks and the station.
## Rocks and the station are baked with PixelBaker, so they get the ships' light and outline.

const ROCK_BLUE := ["#0c0e1c", "#1a2036", "#2a3452", "#3e4c70", "#5e7096", "#9aaccc"]
const ROCK_WRECK := ["#120c18", "#24182c", "#3a2840", "#56405a", "#7a6280", "#b8a2c0"]
const ROCK_EMBER := ["#140604", "#2e0c06", "#4e1a0a", "#7a2e10", "#b85418", "#ffa040"]


## Colours and pieces of each stage (1-3). Colours are sRGB.
static func stage_look(stage: int) -> Dictionary:
	match stage:
		2:
			return {
				"space_color": Color("#0a0414"), "cold_dark": Color("#1c0a2e"), "cold_light": Color("#3a1450"),
				"warm_dark": Color("#280a2a"), "warm_light": Color("#4a1248"), "hot": Color("#a8327e"),
				"density_bias": 0.08, "cloud_scale": 200.0,
				"body": {"kind": 0, "canvas": 140.0, "radius": 44.0, "ring": 0.0, "anchor": Vector2(0.16, 0.22),
						"dark": Color("#14081e"), "mid": Color("#4a2a6e"), "light": Color("#b28ae6"),
						"band": Color("#6a3a8a"), "rim": Color("#ff6fd8")},
				"station": 132, "station_anchor": Vector2(0.78, 0.34),
				"rock": ROCK_WRECK, "rock_count": 9, "dust": Color(1.0, 0.6, 0.9, 0.55),
			}
		3:
			return {
				"space_color": Color("#120604"), "cold_dark": Color("#2a0a08"), "cold_light": Color("#4a160c"),
				"warm_dark": Color("#3a1206"), "warm_light": Color("#6e2a0a"), "hot": Color("#ff8a2a"),
				"density_bias": 0.05, "cloud_scale": 240.0,
				"body": {"kind": 1, "canvas": 520.0, "radius": 150.0, "ring": 0.0, "anchor": Vector2(0.95, 0.06),
						"dark": Color("#3a0e04"), "mid": Color("#c8501a"), "light": Color("#ffc870"),
						"band": Color("#ffb040"), "rim": Color("#ff9a2a")},
				"rock": ROCK_EMBER, "rock_count": 12, "dust": Color(1.0, 0.7, 0.4, 0.6),
			}
	return {
		"space_color": Color("#05061a"), "cold_dark": Color("#0a1030"), "cold_light": Color("#142456"),
		"warm_dark": Color("#0c1a3a"), "warm_light": Color("#1a3a6a"), "hot": Color("#3aa0d8"),
		"density_bias": 0.0, "cloud_scale": 260.0,
		"body": {"kind": 0, "canvas": 420.0, "radius": 96.0, "ring": 1.95, "anchor": Vector2(0.74, 0.3),
				"dark": Color("#081430"), "mid": Color("#2e6aa8"), "light": Color("#bfeaff"),
				"band": Color("#4a8ac8"), "rim": Color("#5ff6ff")},
		"rock": ROCK_BLUE, "rock_count": 14, "dust": Color(0.7, 0.85, 1.0, 0.5),
	}


## The stage's scenery as seen from another arena of the same stage (each
## portal jump moves one `sector` further): the big body moves to another
## corner (the middle stays clear for the ship), grows or shrinks and shifts
## its hue a little, the station crosses over, the nebula changes tint and
## density and other rocks drift by. Sector 0 = stage_look().
static func sector_look(stage: int, sector: int) -> Dictionary:
	var look: Dictionary = stage_look(stage)
	if sector <= 0:
		return look
	var rng := RandomNumberGenerator.new()
	rng.seed = stage * 1000 + sector
	# Each jump shows another kind of body from the stage's list, in a shuffled order.
	var pool: Array[Dictionary] = stage_bodies(stage)
	var order := RandomNumberGenerator.new()
	order.seed = stage * 77 + (sector - 1) / pool.size()
	var picks: Array[int] = []
	for i: int in pool.size():
		picks.insert(order.randi_range(0, picks.size()), i)
	var body: Dictionary = pool[picks[(sector - 1) % pool.size()]]
	look.body = body
	var corners: Array[Vector2] = [Vector2(0.22, 0.27), Vector2(0.8, 0.75), Vector2(0.2, 0.74), Vector2(0.76, 0.28)]
	if body.get("huge", false):  # only its edge shows, from a screen corner
		corners = [Vector2(0.05, 0.07), Vector2(0.94, 0.94), Vector2(0.06, 0.93), Vector2(0.95, 0.06)]
	var corner: Vector2 = corners[(sector - 1) % corners.size()]
	body.anchor = corner
	var grow: float = rng.randf_range(0.75, 1.2)
	body.radius = float(body.radius) * grow
	body.canvas = float(body.canvas) * grow
	var hue: float = rng.randf_range(-0.07, 0.07)
	for key: String in ["dark", "mid", "light", "band", "rim"]:
		body[key] = _shift_hue(body[key], hue)
	if int(body.kind) == 0 and body.get("ring_chance", 0.0) > 0.0:
		body.ring = 1.95 if rng.randf() < float(body.ring_chance) else 0.0
	body.erase("ring_chance")
	body.erase("huge")
	if look.has("station"):
		look.station_anchor = Vector2(1.0 - corner.x, clampf(corner.y + 0.1, 0.2, 0.7))
	for key: String in ["cold_dark", "cold_light", "warm_dark", "warm_light", "hot"]:
		look[key] = _shift_hue(look[key], hue * 0.6)
	look.density_bias = float(look.density_bias) + rng.randf_range(-0.04, 0.06)
	look.cloud_scale = float(look.cloud_scale) * rng.randf_range(0.85, 1.2)
	look.rock_seed = sector
	return look


## The big bodies a stage can show in its other sectors (kind as in body.gdshader:
## 0 planet · 1 star · 2 black hole · 3 supernova remnant · 4 rocky moon). Shader values
## plus "huge" (sits in a corner, only its edge shows) and "ring_chance" (planets).
static func stage_bodies(stage: int) -> Array[Dictionary]:
	var black_hole := {"kind": 2, "canvas": 380.0, "radius": 55.0, "ring": 0.0,
			"dark": Color("#000000"), "mid": Color("#3a5ad8"), "light": Color("#e8f6ff"),
			"band": Color("#1a2470"), "rim": Color("#7ad8ff")}
	var supernova := {"kind": 3, "canvas": 360.0, "radius": 140.0, "ring": 0.0,
			"dark": Color("#06040e"), "mid": Color("#5a2a8a"), "light": Color("#fff0c8"),
			"band": Color("#2a1650"), "rim": Color("#ff7ab8")}
	var moon := {"kind": 4, "canvas": 160.0, "radius": 62.0, "ring": 0.0, "cracks": 0.0,
			"dark": Color("#141a2a"), "mid": Color("#5a6478"), "light": Color("#c8d2e0"),
			"band": Color("#3a4254"), "rim": Color("#9aa8c0")}
	var small_sun := {"kind": 1, "canvas": 150.0, "radius": 34.0, "ring": 0.0,
			"dark": Color("#1a2a5a"), "mid": Color("#8ab8ff"), "light": Color("#ffffff"),
			"band": Color("#c8e0ff"), "rim": Color("#7ab0ff")}
	match stage:
		2:
			supernova.mid = Color("#a8327e")
			supernova.rim = Color("#5ff6ff")
			black_hole.mid = Color("#c83aa8")
			black_hole.rim = Color("#ff8ae0")
			black_hole.band = Color("#4a1048")
			return [black_hole, supernova, moon, small_sun,
					{"kind": 0, "canvas": 300.0, "radius": 70.0, "ring": 0.0, "ring_chance": 0.5,
					"dark": Color("#0a1a1e"), "mid": Color("#2a7a7a"), "light": Color("#9af0e0"),
					"band": Color("#1a5a6a"), "rim": Color("#5ff6ff")}]
		3:
			supernova.mid = Color("#c8501a")
			supernova.rim = Color("#ffd040")
			supernova.band = Color("#5a1a0a")
			black_hole.mid = Color("#d86a1a")
			black_hole.rim = Color("#ffc860")
			black_hole.band = Color("#5a1a06")
			small_sun.mid = Color("#ff6a3a")
			small_sun.rim = Color("#ff4a2a")
			small_sun.dark = Color("#3a0a06")
			return [black_hole, supernova, small_sun,
					{"kind": 4, "canvas": 200.0, "radius": 80.0, "ring": 0.0, "cracks": 1.0,
					"dark": Color("#140806"), "mid": Color("#3a1c14"), "light": Color("#6a3a28"),
					"band": Color("#2a120a"), "rim": Color("#ff7a2a")},
					{"kind": 1, "canvas": 520.0, "radius": 150.0, "ring": 0.0, "huge": true,
					"dark": Color("#3a0e04"), "mid": Color("#c8501a"), "light": Color("#ffc870"),
					"band": Color("#ffb040"), "rim": Color("#ff9a2a")}]
	return [black_hole, supernova, moon, small_sun,
			{"kind": 0, "canvas": 420.0, "radius": 96.0, "ring": 1.95, "ring_chance": 0.6,
			"dark": Color("#081430"), "mid": Color("#2e6aa8"), "light": Color("#bfeaff"),
			"band": Color("#4a8ac8"), "rim": Color("#5ff6ff")}]


static func _shift_hue(color: Color, amount: float) -> Color:
	var shifted := Color(color)
	shifted.h = fposmod(color.h + amount, 1.0)
	return shifted


## The stars of a repeating tile: texel -> colour.
static func stars(size: Vector2i, count: int, seed_value: int, bright: bool) -> Dictionary:
	var texels: Dictionary = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tints: Array[Color] = [Color("#ffffff"), Color("#bcc8ff"), Color("#ffc8f0"), Color("#9cfbff")]
	for i: int in count:
		var at := Vector2i(rng.randi_range(2, size.x - 3), rng.randi_range(2, size.y - 3))
		var tint: Color = tints[rng.randi_range(0, tints.size() - 1)]
		if not bright:
			texels[at] = tint.darkened(rng.randf_range(0.35, 0.7))
			continue
		texels[at] = tint
		if rng.randf() < 0.25:  # small cross-shaped star
			var dim := tint.darkened(0.55)
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				texels[at + d] = dim
	return texels


## Specks of dust close to the camera (white; the stage tints them with modulate).
static func dust(size: Vector2i, count: int, seed_value: int) -> Dictionary:
	var texels: Dictionary = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i: int in count:
		var at := Vector2i(rng.randi_range(1, size.x - 3), rng.randi_range(1, size.y - 3))
		texels[at] = Color(1.0, 1.0, 1.0, rng.randf_range(0.4, 0.9))
		if rng.randf() < 0.3:
			texels[at + Vector2i.RIGHT] = Color(1.0, 1.0, 1.0, 0.35)
	return texels


## A star tile as a mesh of one square per texel, repeated `copies` times. A full-screen picture
## of stars is nearly all transparent and still costs every pixel of the screen; the squares
## only cost the texels that show. `texel_size` keeps them a whole pixel when painted smaller.
static func texel_mesh(texels: Dictionary, tile: Vector2i, copies: Vector2i, texel_size: float = 1.0) -> ArrayMesh:
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for x: int in copies.x:
		for y: int in copies.y:
			for texel: Vector2i in texels:
				var at := Vector2(texel + tile * Vector2i(x, y))
				var first: int = vertices.size()
				vertices.append_array([at, at + Vector2(texel_size, 0.0), at + Vector2.ONE * texel_size, at + Vector2(0.0, texel_size)])
				var color: Color = texels[texel]
				colors.append_array([color, color, color, color])
				indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh


## A lumpy rock, `size` pixels across.
static func rock(ramp: Array, size: int, seed_value: int) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var points := PackedVector2Array()
	var corners: int = rng.randi_range(8, 11)
	for i: int in corners:
		var angle: float = TAU * i / corners + rng.randf_range(-0.2, 0.2)
		points.append(Vector2(0.5, 0.5) + Vector2.from_angle(angle) * rng.randf_range(0.34, 0.48))
	var craters: Array = []
	for i: int in rng.randi_range(1, 3):
		var at := Vector2(rng.randf_range(0.3, 0.6), rng.randf_range(0.3, 0.6))
		var r: float = rng.randf_range(0.06, 0.12)
		craters.append(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0))
	var colors := PackedColorArray(ramp.map(func(h: String) -> Color: return Color(h)))
	var design: Dictionary = {
		"parts": [{"ramp": colors, "k": 1.0, "polys": [points], "ellipses": [], "lift": 0.0}],
		"paints": [{"ellipses": craters, "darken": true}],
		"rim": colors[colors.size() - 1],
	}
	return PixelBaker.bake(design, size, -PI * 0.5)


## An old ring station seen from above: hull ring, hub, spokes and solar panels.
static func station(size: int) -> Image:
	var steel := PackedColorArray(["#101018", "#24263a", "#3c4260", "#5e6a8e", "#9aa8c8", "#e6ecff"].map(func(h: String) -> Color: return Color(h)))
	var panel := PackedColorArray(["#0a1030", "#14205a", "#203a8a", "#3058b8", "#5a86e0", "#a8c8ff"].map(func(h: String) -> Color: return Color(h)))
	var hub := PackedColorArray(["#2a0626", "#5e0e52", "#9a1e83", "#d63fb8", "#ff8fe6", "#ffe4fa"].map(func(h: String) -> Color: return Color(h)))
	var spokes: Array = []
	for i: int in 4:
		var a: float = TAU * i / 4.0 + PI * 0.25
		var d := Vector2.from_angle(a)
		var side: Vector2 = d.orthogonal() * 0.025
		spokes.append(PackedVector2Array([Vector2(0.5, 0.5) + side, Vector2(0.5, 0.5) + d * 0.36 + side,
				Vector2(0.5, 0.5) + d * 0.36 - side, Vector2(0.5, 0.5) - side]))
	var design: Dictionary = {
		"parts": [
			{"ramp": panel, "k": 0.3, "polys": [_rect(0.0, 0.44, 0.22, 0.56), _rect(0.78, 0.44, 1.0, 0.56)], "ellipses": [], "lift": 0.0},
			{"ramp": steel, "k": 0.7, "polys": spokes, "ellipses": [], "lift": 0.0},
			{"ramp": steel, "k": 1.0, "polys": [], "ellipses": [Rect2(0.18, 0.18, 0.64, 0.64)], "lift": 0.0},
			{"ramp": hub, "k": 1.2, "polys": [], "ellipses": [Rect2(0.38, 0.38, 0.24, 0.24)], "lift": 0.4},
		],
		"paints": [
			{"ellipses": [Rect2(0.26, 0.26, 0.48, 0.48)], "part": 2, "color": Color("#07071a")},
			{"polys": [_rect(0.06, 0.44, 0.075, 0.56), _rect(0.14, 0.44, 0.155, 0.56), _rect(0.845, 0.44, 0.86, 0.56),
					_rect(0.925, 0.44, 0.94, 0.56)], "part": 0, "darken": true},
		],
		"lights": [{"pos": Vector2(0.5, 0.19), "color": Color("#ffe65c")}, {"pos": Vector2(0.5, 0.81), "color": Color("#ff4fd8")},
				{"pos": Vector2(0.19, 0.5), "color": Color("#5ff6ff")}, {"pos": Vector2(0.81, 0.5), "color": Color("#5ff6ff")}],
		"rim": Color("#ff8fe6"),
		"contrast": 0.8,
	}
	return BakedSprites.get_image("backdrop_station", size, PixelBaker.bake.bind(design, size, -PI * 0.5))


static func _rect(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])
