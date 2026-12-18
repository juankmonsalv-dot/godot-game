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


# --- Boss parts (hand-drawn neon in the past; drawn as sprites now) -----------------------------
# Local coordinates are in radius units facing +x; `span` is the sprite width in radius units.

## Mother leech body: a fat oval with two ribs and a glassy nucleus near the mouth.
static func leech_body(color: Color) -> Dictionary:
	var span: float = 2.5
	var map := func(p: Vector2) -> Vector2: return Vector2(0.5 + p.y / span, 0.5 - p.x / span)
	var ribs: Array = []
	for x: float in [0.15, -0.42]:
		var top: Vector2 = map.call(Vector2(x + 0.12, -0.7))
		var mid: Vector2 = map.call(Vector2(x, 0.0))
		var bottom: Vector2 = map.call(Vector2(x + 0.12, 0.7))
		ribs.append(_segment(top, mid, 0.035))
		ribs.append(_segment(mid, bottom, 0.035))
	var nucleus: Vector2 = map.call(Vector2(0.45, 0.0))
	var n: float = 0.26 / span
	return {
		"parts": [
			_part(ramp_for(color, 0.9), 1.0, [], [Rect2(0.5 - 0.85 / span, 0.5 - 1.15 / span, 1.7 / span, 2.3 / span)]),
			_part(ramp_for(color.lerp(Color.WHITE, 0.45), 1.0, 1.15), 1.2, [], [Rect2(nucleus - Vector2(n, n), Vector2(n, n) * 2.0)], 0.3),
		],
		"paints": [{"polys": ribs, "part": 0, "darken": true}],
		"rim": color.lightened(0.4),
		"span": span,
	}


## One round tail segment of the leech.
static func leech_tail(color: Color) -> Dictionary:
	return {
		"parts": [
			_part(ramp_for(color, 0.8, 0.9), 1.0, [], [Rect2(0.06, 0.06, 0.88, 0.88)]),
			_part(ramp_for(color.lerp(Color.WHITE, 0.45), 1.0, 1.15), 1.2, [], [Rect2(0.4, 0.4, 0.2, 0.2)], 0.2),
		],
		"rim": color.lightened(0.4),
		"span": 2.2,
	}


## Fortress turret (or core) base: an armoured hexagon with a panel ring and a glass heart.
static func turret_base(color: Color, is_core: bool) -> Dictionary:
	var span: float = 2.2
	var map := func(p: Vector2) -> Vector2: return Vector2(0.5 + p.y / span, 0.5 - p.x / span)
	var hexagon := PackedVector2Array()
	var panel: Array = []
	for i: int in 6:
		hexagon.append(map.call(Vector2.from_angle(TAU * i / 6.0)))
		var a: Vector2 = map.call(Vector2.from_angle(TAU * i / 6.0) * 0.62)
		var b: Vector2 = map.call(Vector2.from_angle(TAU * (i + 1) / 6.0) * 0.62)
		panel.append(_segment(a, b, 0.03))
	var heart: float = (0.38 if is_core else 0.3) / span
	return {
		"parts": [
			_part(ramp_for(color, 0.75), 1.0, [hexagon]),
			_part(ramp_for(color.lerp(Color.WHITE, 0.4), 1.0, 1.15), 1.2, [], [Rect2(0.5 - heart, 0.5 - heart, heart * 2.0, heart * 2.0)], 0.35),
		],
		"paints": [{"polys": panel, "part": 0, "darken": true}],
		"rim": color.lightened(0.4),
		"span": span,
	}


## Fortress barrel: a metal tube from 0.3 radius to `length` (both in radius units).
static func turret_barrel(color: Color, length: float, width: float) -> Dictionary:
	var span: float = length * 2.0 + 0.2
	var map := func(p: Vector2) -> Vector2: return Vector2(0.5 + p.y / span, 0.5 - p.x / span)
	var tube := PackedVector2Array([map.call(Vector2(0.3, -width * 0.5)), map.call(Vector2(length, -width * 0.5)),
			map.call(Vector2(length, width * 0.5)), map.call(Vector2(0.3, width * 0.5))])
	var muzzle := PackedVector2Array([map.call(Vector2(length - 0.12, -width * 0.5)), map.call(Vector2(length, -width * 0.5)),
			map.call(Vector2(length, width * 0.5)), map.call(Vector2(length - 0.12, width * 0.5))])
	return {
		"parts": [_part(ramp_for(color, 0.35, 0.85), 0.6, [tube])],
		"paints": [{"polys": [muzzle], "part": 0, "color": color.lightened(0.3)}],
		"rim": color.lightened(0.3),
		"span": span,
	}


# --- Bullets (sprites tinted above 1 so they still bloom) ----------------------------------------

## The player's bolt: a long diamond with a hot white core. Span in world units (local shape of the
## old neon bolt: nose at +9, tail at -14, 3 wide).
static func player_bolt(color: Color) -> Dictionary:
	var span: float = 30.0
	var map := func(p: Vector2) -> Vector2: return Vector2(0.5 + p.y / span, 0.5 - p.x / span)
	# A thin needle (issue #121: the player's shots are cool and slim, enemy shots warm and round).
	var body := PackedVector2Array([map.call(Vector2(11.0, 0.0)), map.call(Vector2(4.0, -2.2)),
			map.call(Vector2(-14.0, 0.0)), map.call(Vector2(4.0, 2.2))])
	var core := PackedVector2Array([map.call(Vector2(9.0, 0.0)), map.call(Vector2(4.0, -1.0)),
			map.call(Vector2(-8.0, 0.0)), map.call(Vector2(4.0, 1.0))])
	return {
		"parts": [_part(ramp_for(color, 1.0, 1.2), 0.6, [body])],
		"paints": [{"polys": [core], "color": Color.WHITE}],
		"rim": color.lightened(0.6),
		"span": span,
	}


## An enemy orb, `radius` world units: a warm ball with a white-hot middle (bigger than its
## hitbox so it reads well; the edge ring comes from PixelArt.edges).
static func enemy_orb(color: Color) -> Dictionary:
	return {
		"parts": [_part(ramp_for(color, 1.0, 1.25), 1.0, [], [Rect2(0.1, 0.1, 0.8, 0.8)])],
		"paints": [{"ellipses": [Rect2(0.3, 0.3, 0.4, 0.4)], "color": Color("#fff4d8")}],
		"rim": color.lightened(0.5),
		"span": 2.8,
	}


## A simple ship from a hull polygon (radius units, facing +x), extra metal parts and glass cores
## ([position, size] in radius units). Used by event ships (fugitive, merchant, distress).
static func simple_ship(hull: PackedVector2Array, color: Color, cores: Array = [], parts: Array = []) -> Dictionary:
	var extent: float = 0.0
	for poly: PackedVector2Array in [hull] + parts:
		for p: Vector2 in poly:
			extent = maxf(extent, maxf(absf(p.x), absf(p.y)))
	extent *= MARGIN
	var to_unit := func(p: Vector2) -> Vector2: return Vector2(0.5 + p.y / (2.0 * extent), 0.5 - p.x / (2.0 * extent))
	var result: Array = []
	for poly: PackedVector2Array in parts:
		result.append(_part(ramp_for(color, 0.45, 0.78), 0.75, [_map(poly, to_unit)]))
	result.append(_part(ramp_for(color), 1.0, [_map(hull, to_unit)]))
	var glass: Array = []
	for core: Array in cores:
		var at: Vector2 = to_unit.call(core[0])
		var r: float = float(core[1]) / (2.0 * extent)
		glass.append(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0))
	if not glass.is_empty():
		result.append(_part(ramp_for(color.lerp(Color.WHITE, 0.4), 1.0, 1.15), 1.2, [], glass, 0.3))
	return {"parts": result, "rim": color.lightened(0.35), "span": 2.0 * extent}


# --- World props ---------------------------------------------------------------------------------

const STEEL := ["#101018", "#24263a", "#3c4260", "#5e6a8e", "#9aa8c8", "#e6ecff"]


## A chunk of scrap: a bent golden plate with a bolt hole. Span in world units.
static func scrap_chunk(color: Color) -> Dictionary:
	return {
		"parts": [_part(ramp_for(color, 0.9, 1.1), 0.8, [_poly([0.5, 0.08, 0.9, 0.38, 0.78, 0.86, 0.3, 0.92, 0.1, 0.5])])],
		"paints": [{"ellipses": [Rect2(0.42, 0.42, 0.16, 0.16)], "color": Color("#2a1400")},
				{"polys": [_segment(Vector2(0.24, 0.62), Vector2(0.62, 0.8), 0.06)], "darken": true}],
		"rim": color.lightened(0.5),
		"span": 12.0,
	}


## Route beacon seen from above: an octagonal pad with four fins and a lamp in the middle.
static func beacon_pad() -> Dictionary:
	var octagon := PackedVector2Array()
	for i: int in 8:
		octagon.append(Vector2(0.5, 0.5) + Vector2.from_angle(TAU * (i + 0.5) / 8.0) * 0.3)
	var fins: Array = []
	for i: int in 4:
		var d := Vector2.from_angle(TAU * i / 4.0 + PI * 0.25)
		fins.append(_segment(Vector2(0.5, 0.5) + d * 0.26, Vector2(0.5, 0.5) + d * 0.47, 0.08))
	return {
		"parts": [
			_part(_ramp(STEEL), 0.6, fins),
			_part(_ramp(STEEL), 1.0, [octagon]),
			_part(_ramp(["#04202a", "#0a4a5a", "#12808e", "#2ed0d8", "#9cfbff", "#ffffff"]), 1.2, [], [Rect2(0.4, 0.4, 0.2, 0.2)], 0.35),
		],
		"paints": [{"polys": [_segment(Vector2(0.27, 0.5), Vector2(0.37, 0.5), 0.03), _segment(Vector2(0.63, 0.5), Vector2(0.73, 0.5), 0.03)],
				"part": 1, "darken": true}],
		"lights": [{"pos": Vector2(0.5, 0.22), "color": Color("#ffe65c")}, {"pos": Vector2(0.5, 0.78), "color": Color("#ffe65c")}],
		"rim": Color("#5ff6ff"),
		"span": 84.0,
	}


## Portal gate: a ring of dark metal with glowing studs; the middle stays empty for the swirl.
static func portal_ring() -> Dictionary:
	var studs: Array = []
	for i: int in 8:
		var at: Vector2 = Vector2(0.5, 0.5) + Vector2.from_angle(TAU * i / 8.0) * 0.43
		studs.append(Rect2(at - Vector2(0.025, 0.025), Vector2(0.05, 0.05)))
	return {
		"parts": [_part(_ramp(STEEL), 1.0, [], [Rect2(0.04, 0.04, 0.92, 0.92)])],
		"paints": [{"ellipses": [Rect2(0.13, 0.13, 0.74, 0.74)], "color": Color(0, 0, 0, 0)},
				{"ellipses": studs, "color": Color("#9cfbff")}],
		"rim": Color("#9aa8c8"),
		"contrast": 0.55,
		"span": 2.1,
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
