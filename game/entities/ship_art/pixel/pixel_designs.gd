class_name PixelDesigns
extends RefCounted
## Pixel art designs for every ship (see PixelBaker for the format and the recipe).
##
## The player's ship is hand-made (the one Juan approved in the pixel_hd test room: light blue
## and a slightly darker blue, never near-black). Every other ship is converted from its
## ShipDesigns shape, so new enemies get a pixel look for free:
##   hull -> main part with a hue-shifted ramp of the ship's colour
##   parts -> darker metal parts in the same hue · panels -> dark panel lines
##   cores -> raised glass domes · engines -> hot nozzle pixels
## Designs use unit coordinates (0..1) with the nose pointing UP; ShipDesigns faces +x.

## Panel line thickness, in units of the sprite.
const PANEL_WIDTH: float = 0.03
## Free space around the shape so the outline and rim fit.
const MARGIN: float = 1.04

static var _cache: Dictionary = {}


## Design for a ShipDesigns id. Its "span" is the sprite's width in radius units: the sprite
## covers span × radius world units.
static func get_design(id: StringName) -> Dictionary:
	var design: Dictionary = _cache.get(id, {})
	if design.is_empty():
		design = player() if id == &"player" else from_ship_design(id)
		_cache[id] = design
	return design


## Sprite width in world units for a ship of this design and radius.
## The player's ship (radius 14) is PixelArt.PLAYER_SIZE texels.
static func world_size(id: StringName, radius: float) -> float:
	return float(get_design(id).span) * radius


## Hand-made player ship (pixel_hd test room, approved by Juan).
static func player() -> Dictionary:
	var hull := _ramp(["#2a5fae", "#3574c4", "#4189d8", "#55a2ea", "#84c6ff", "#d4f0ff"])
	var wing := _ramp(["#2e4a8e", "#3a5ca6", "#4870bc", "#5a88d2", "#86aee6", "#d6e8ff"])
	var pod := _ramp(["#4a2e6a", "#5e3a80", "#764c98", "#8e62b0", "#c07acc", "#f0c8f4"])
	var glass := _ramp(["#04202a", "#0a4a5a", "#12808e", "#2ed0d8", "#9cfbff", "#ffffff"])
	return {
		"parts": [
			_part(wing, 0.35, [
				_poly([0.40, 0.40, 0.06, 0.72, 0.08, 0.80, 0.40, 0.70]),
				_poly([0.60, 0.40, 0.94, 0.72, 0.92, 0.80, 0.60, 0.70]),
			]),
			_part(pod, 0.8, [], [Rect2(0.16, 0.52, 0.12, 0.34), Rect2(0.72, 0.52, 0.12, 0.34)]),
			_part(hull, 1.0, [_poly([0.5, 0.04, 0.6, 0.30, 0.62, 0.70, 0.56, 0.88, 0.44, 0.88, 0.38, 0.70, 0.40, 0.30])]),
			_part(glass, 1.2, [], [Rect2(0.455, 0.26, 0.09, 0.2)], 0.3),
		],
		"paints": [
			{"polys": [_poly([0.49, 0.48, 0.51, 0.48, 0.51, 0.86, 0.49, 0.86])], "part": 2, "darken": true},
			{"polys": [_poly([0.0, 0.62, 0.30, 0.62, 0.30, 0.69, 0.0, 0.69]),
					_poly([0.70, 0.62, 1.0, 0.62, 1.0, 0.69, 0.70, 0.69])], "part": 0, "color": Color("#ff4fd8")},
			{"polys": [_poly([0.40, 0.74, 0.43, 0.74, 0.43, 0.82, 0.40, 0.82]),
					_poly([0.57, 0.74, 0.60, 0.74, 0.60, 0.82, 0.57, 0.82])], "part": 2, "darken": true},
		],
		"lights": [{"pos": Vector2(0.13, 0.73), "color": Color("#ffe65c")}, {"pos": Vector2(0.87, 0.73), "color": Color("#ffe65c")}],
		"engines": [Vector2(0.22, 0.87), Vector2(0.78, 0.87), Vector2(0.5, 0.89)],
		"rim": Color("#5ff6ff"),
		"contrast": 0.5,
		"span": PixelArt.PLAYER_SIZE * PixelArt.TEXEL / 14.0,  # 64 texels at radius 14
	}


## Builds a pixel design from a ShipDesigns shape.
static func from_ship_design(id: StringName) -> Dictionary:
	var shape: Dictionary = ShipDesigns.get_shape(id)
	var color: Color = shape["color"]
	var solids: Array[PackedVector2Array] = ShipDesigns.solids(id, 1.0)
	var extent: float = 0.0
	for poly: PackedVector2Array in solids:
		for p: Vector2 in poly:
			extent = maxf(extent, maxf(absf(p.x), absf(p.y)))
	for core: Array in shape["cores"]:
		var at: Vector2 = core[0]
		extent = maxf(extent, maxf(absf(at.x), absf(at.y)) + float(core[1]))
	extent *= MARGIN
	var to_unit := func(p: Vector2) -> Vector2: return Vector2(0.5 + p.y / (2.0 * extent), 0.5 - p.x / (2.0 * extent))

	var hull_ramp: PackedColorArray = ramp_for(color, 1.0)
	var metal_ramp: PackedColorArray = ramp_for(color, 0.45, 0.78)
	var parts: Array = [_part(hull_ramp, 1.0, [_map(solids[0], to_unit)])]
	for i: int in range(1, solids.size()):
		parts.append(_part(metal_ramp, 0.75, [_map(solids[i], to_unit)]))
	var core_rects: Array = []
	for core: Array in shape["cores"]:
		var r: float = maxf(float(core[1]) / (2.0 * extent), 0.035)
		var at: Vector2 = to_unit.call(core[0])
		core_rects.append(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0))
	var glass: PackedColorArray = ramp_for(color.lerp(Color.WHITE, 0.35), 1.0, 1.15)
	if not core_rects.is_empty():
		parts.append(_part(glass, 1.2, [], core_rects, 0.3))

	var panel_polys: Array = []
	for line: PackedVector2Array in shape["panels"]:
		for j: int in line.size() - 1:
			panel_polys.append(_segment(to_unit.call(line[j]), to_unit.call(line[j + 1]), PANEL_WIDTH))
	var engines: Array = []
	for engine: Vector2 in shape["engines"]:
		engines.append(to_unit.call(engine + Vector2(0.05, 0.0)))
	return {
		"parts": parts,
		"paints": [{"polys": panel_polys, "darken": true}] if not panel_polys.is_empty() else [],
		"engines": engines,
		"rim": color.lightened(0.35),
		"span": 2.0 * extent,
	}


## Six colours from dark to light around `color`, hue-shifted the hi-bit way: shadows lean to
## blue/purple, highlights to warm white. `saturation` and `brightness` scale the whole ramp.
static func ramp_for(color: Color, saturation: float = 1.0, brightness: float = 1.0) -> PackedColorArray:
	var ramp := PackedColorArray()
	var levels: Array[float] = [0.22, 0.36, 0.52, 0.68, 0.84, 0.97]
	for i: int in levels.size():
		var t: float = float(i) / float(levels.size() - 1)
		var hue: float = color.h
		if t < 0.5:
			hue = _hue_toward(hue, 0.70, (0.5 - t) * 0.16)
		else:
			hue = _hue_toward(hue, 0.13, (t - 0.5) * 0.10)
		var sat: float = clampf(color.s * saturation * (1.0 - maxf(0.0, t - 0.7) * 1.6) + (0.5 - t) * 0.1, 0.0, 1.0)
		ramp.append(Color.from_hsv(wrapf(hue, 0.0, 1.0), sat, clampf(levels[i] * brightness, 0.0, 1.0)))
	return ramp


static func _hue_toward(hue: float, target: float, amount: float) -> float:
	var diff: float = wrapf(target - hue, -0.5, 0.5)
	return hue + clampf(diff, -absf(amount), absf(amount))


static func _map(points: PackedVector2Array, to_unit: Callable) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p: Vector2 in points:
		result.append(to_unit.call(p))
	return result


static func _segment(a: Vector2, b: Vector2, width: float) -> PackedVector2Array:
	var side: Vector2 = (b - a).orthogonal().normalized() * width * 0.5
	return PackedVector2Array([a + side, b + side, b - side, a - side])


static func _ramp(hexes: Array) -> PackedColorArray:
	return PackedColorArray(hexes.map(func(h: String) -> Color: return Color(h)))


static func _part(ramp: PackedColorArray, k: float, polys: Array, ellipses: Array = [], lift: float = 0.0) -> Dictionary:
	return {"ramp": ramp, "k": k, "polys": polys, "ellipses": ellipses, "lift": lift}


static func _poly(xy: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in range(0, xy.size(), 2):
		points.append(Vector2(xy[i], xy[i + 1]))
	return points
