extends Node2D
## One ship drawn in one of the candidate art styles. Test-only: it does not
## move or fight; ship_styles.gd places, rotates and swaps them.

enum Style { LEGACY, NEON, PIXEL, LOW_POLY, SILHOUETTE }

const Shapes := preload("res://entities/ship_art/ship_designs.gd")

## Same numbers as NeonPalette (glow_energy) and NeonGlow on the visual branch.
const GLOW_ENERGY: float = 1.8
const RIM_SECONDARY: Color = Color(1.0, 0.25, 0.85)
## World light for the lit styles: from the top left, above the arena.
const LIGHT: Vector3 = Vector3(-0.45, -0.6, 0.66)
## Screen pixels per art pixel in the pixel style.
const PIXEL_SIZE: float = 2.0
## The pixel style turns in steps, like pre-drawn rotation frames.
const PIXEL_DIRECTIONS: int = 16

static var _pixel_cache: Dictionary = {}
## CPU time spent inside _draw, for the --bench mode of ship_styles.gd.
static var draw_usec: int = 0
static var draw_calls: int = 0
static var _glow_texture: Texture2D

var shape_id: StringName = &"chaser"
var style: Style = Style.NEON
var color: Color = Color(1.0, 0.35, 0.3)
var radius: float = 12.0

var _drawn_rotation: float = INF


## Colour and radius default to the design's real game values.
func setup(new_shape: StringName, new_color: Color = Color.TRANSPARENT, new_radius: float = 0.0) -> void:
	shape_id = new_shape
	var shape: Dictionary = Shapes.get_shape(new_shape)
	color = shape["color"] if new_color.a == 0.0 else new_color
	radius = shape["radius"] if new_radius <= 0.0 else new_radius
	queue_redraw()


func set_style(new_style: Style) -> void:
	style = new_style
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if style == Style.PIXEL else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	_drawn_rotation = INF
	queue_redraw()


func _process(_delta: float) -> void:
	# Lit styles depend on the angle to the world light; the pixel style on
	# the rotation frame. The others never need a redraw while turning.
	if style == Style.LEGACY or style == Style.NEON:
		return
	var angle: float = global_rotation
	var step: float = TAU / float(PIXEL_DIRECTIONS) if style == Style.PIXEL else 0.03
	if absf(angle_difference(angle, _drawn_rotation)) >= step * 0.5:
		queue_redraw()


func _draw() -> void:
	var start: int = Time.get_ticks_usec()
	_drawn_rotation = global_rotation
	_draw_style()
	draw_usec += Time.get_ticks_usec() - start
	draw_calls += 1


func _draw_style() -> void:
	match style:
		Style.LEGACY:
			_draw_legacy()
		Style.NEON:
			_draw_neon()
		Style.PIXEL:
			_draw_pixel()
		Style.LOW_POLY:
			_draw_low_poly()
		Style.SILHOUETTE:
			_draw_silhouette()


static func glow(c: Color, energy: float = GLOW_ENERGY) -> Color:
	return Color(c.r * energy, c.g * energy, c.b * energy, c.a)


# --- Today's look: flat placeholder polygons ---------------------------------

func _draw_legacy() -> void:
	var shape: Dictionary = Shapes.get_shape(shape_id)
	var r: float = radius
	match shape["legacy_extra"]:
		"fortress":
			for part: PackedVector2Array in shape["parts"]:
				draw_colored_polygon(Shapes.scaled(part, r), color.darkened(0.2))
	draw_colored_polygon(Shapes.scaled(shape["legacy"], r), color)
	match shape["look"]:
		Shapes.Look.TURRET:
			var barrel: float = r * (2.2 if shape["legacy_extra"] == "long_barrel" else 1.4)
			draw_rect(Rect2(Vector2(0.0, -r * 0.18), Vector2(barrel, r * 0.36)), color)
			draw_circle(Vector2.ZERO, r * 0.35, color.darkened(0.5))
		Shapes.Look.BOMB:
			draw_circle(Vector2.ZERO, r * 0.45, Color(1.0, 0.55, 0.2))
		Shapes.Look.MINE:
			draw_circle(Vector2.ZERO, r * 0.4, color.lightened(0.4))
		Shapes.Look.CARRIER:
			if shape["legacy_extra"] == "fortress":
				draw_circle(Vector2.ZERO, r * 0.3, color.darkened(0.45))
			else:
				draw_rect(Rect2(Vector2(-r * 0.5, -r * 0.3), Vector2(r, r * 0.6)), color.darkened(0.6))
		Shapes.Look.MEDIC:
			draw_circle(Vector2.ZERO, r * 0.25, Color.WHITE)
		Shapes.Look.LINKER:
			draw_circle(Vector2.ZERO, r * 0.35, color.darkened(0.5))
		Shapes.Look.PHASER:
			draw_polyline(Shapes.closed(Shapes.scaled(shape["legacy"], r)), Color(color, 0.9), 2.0)
		Shapes.Look.BULWARK:
			var guard: float = deg_to_rad(shape["shield"])
			draw_arc(Vector2.ZERO, r * 1.4, -guard, guard, 16, Color(0.5, 0.9, 1.0, 0.9), 3.0)
		Shapes.Look.POD:
			draw_rect(Rect2(Vector2(-r * 0.6, -r * 0.6), Vector2(r * 1.4, r * 0.4)), color.darkened(0.5))
			draw_rect(Rect2(Vector2(-r * 0.6, r * 0.2), Vector2(r * 1.4, r * 0.4)), color.darkened(0.5))
		Shapes.Look.MISSILE:
			draw_circle(Vector2(-r * 0.9, 0.0), r * 0.35, Color(1.0, 0.9, 0.5))
		Shapes.Look.MAGNET:
			draw_circle(Vector2.ZERO, r * 0.55, Color(0.05, 0.02, 0.1))


# --- A: neon vector — dark fill, glowing outlines ------------------------------

func _draw_neon() -> void:
	var shape: Dictionary = Shapes.get_shape(shape_id)
	var width: float = clampf(radius * 0.11, 1.5, 4.0)
	var solids: Array[PackedVector2Array] = Shapes.solids(shape_id, radius)
	for poly: PackedVector2Array in solids:
		draw_colored_polygon(poly, Color(color.darkened(0.88), 0.92))
	for poly: PackedVector2Array in solids:
		var loop: PackedVector2Array = Shapes.closed(poly)
		draw_polyline(loop, Color(color, 0.18), width * 3.0)
		draw_polyline(loop, glow(color), width)
	for line: PackedVector2Array in shape["panels"]:
		draw_polyline(Shapes.scaled(line, radius), glow(color, 1.1), width * 0.5)
	_draw_cores_and_engines(shape, 2.4)
	_draw_shield(shape, glow(Color(0.5, 0.9, 1.0), 1.6), width)


# --- B: pixel art with glow ----------------------------------------------------

func _draw_pixel() -> void:
	var sprites: Array = _pixel_sprites()
	var base: Texture2D = sprites[0]
	var emissive: Texture2D = sprites[1]
	# Snap to a rotation frame: undo the node's own rotation, then turn by the
	# nearest step.
	var step: float = TAU / float(PIXEL_DIRECTIONS)
	var snapped_angle: float = roundf(global_rotation / step) * step
	var halo: float = radius * 2.6
	draw_texture_rect(_get_glow_texture(), Rect2(Vector2(-halo, -halo), Vector2(halo, halo) * 2.0), false, Color(color, 0.35))
	draw_set_transform(Vector2.ZERO, snapped_angle - global_rotation, Vector2.ONE * PIXEL_SIZE)
	var origin: Vector2 = -Vector2(base.get_size()) * 0.5
	draw_texture(base, origin)
	draw_texture(emissive, origin, glow(Color.WHITE, GLOW_ENERGY))
	draw_set_transform(Vector2.ZERO)
	var shape: Dictionary = Shapes.get_shape(shape_id)
	if shape["shield"] > 0.0:
		_draw_shield(shape, glow(Color(0.5, 0.9, 1.0), 1.6), PIXEL_SIZE * 1.5)


## [base, emissive] textures, built once per shape, colour and size.
func _pixel_sprites() -> Array:
	var key: String = "%s|%s|%d" % [shape_id, color.to_html(), int(radius)]
	if _pixel_cache.has(key):
		return _pixel_cache[key]
	var shape: Dictionary = Shapes.get_shape(shape_id)
	var solids: Array[PackedVector2Array] = Shapes.solids(shape_id, radius / PIXEL_SIZE)
	var extent: float = 0.0
	for poly: PackedVector2Array in solids:
		for p: Vector2 in poly:
			extent = maxf(extent, p.length())
	var size: int = int(ceil(extent)) * 2 + 4
	var half: float = float(size) * 0.5
	var inside := PackedByteArray()
	inside.resize(size * size)
	for y: int in size:
		for x: int in size:
			var p := Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half)
			for poly: PackedVector2Array in solids:
				if Geometry2D.is_point_in_polygon(p, poly):
					inside[y * size + x] = 1
					break
	var base := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var emissive := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var art_radius: float = radius / PIXEL_SIZE
	var dark: Color = color.darkened(0.45)
	var mid: Color = color.darkened(0.1)
	for y: int in size:
		for x: int in size:
			if inside[y * size + x] == 0:
				continue
			var edge: bool = false
			for offset: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = x + offset.x
				var ny: int = y + offset.y
				if nx < 0 or ny < 0 or nx >= size or ny >= size or inside[ny * size + nx] == 0:
					edge = true
			var p := Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half)
			if edge:
				emissive.set_pixel(x, y, color)
				continue
			# Baked top-left light with a checker dither between the bands.
			var lit: float = (-p.x * 0.3 - p.y) / maxf(art_radius, 1.0)
			var c: Color = dark
			if lit > 0.35 or (lit > 0.05 and (x + y) % 2 == 0):
				c = mid
			for line: PackedVector2Array in shape["panels"]:
				var pts: PackedVector2Array = Shapes.scaled(line, art_radius)
				for i: int in pts.size() - 1:
					if p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])) < 0.6:
						c = color.darkened(0.75)
			base.set_pixel(x, y, c)
	for core: Array in shape["cores"] + _engine_cores(shape):
		var center: Vector2 = core[0] * art_radius
		var r: float = maxf(core[1] * art_radius, 0.8)
		for y: int in size:
			for x: int in size:
				var p := Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half)
				if p.distance_to(center) <= r:
					emissive.set_pixel(x, y, Color.WHITE if p.distance_to(center) < r * 0.5 else color.lightened(0.4))
	var sprites: Array = [ImageTexture.create_from_image(base), ImageTexture.create_from_image(emissive)]
	_pixel_cache[key] = sprites
	return sprites


func _engine_cores(shape: Dictionary) -> Array:
	var result: Array = []
	for engine: Vector2 in shape["engines"]:
		result.append([engine, 0.12])
	return result


static func _get_glow_texture() -> Texture2D:
	if _glow_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 64
		texture.height = 64
		_glow_texture = texture
	return _glow_texture


# --- C: low-poly 3D, lit facets ----------------------------------------------

func _draw_low_poly() -> void:
	var shape: Dictionary = Shapes.get_shape(shape_id)
	var light_2d := Vector2(LIGHT.x, LIGHT.y).rotated(-global_rotation)
	var light := Vector3(light_2d.x, light_2d.y, LIGHT.z).normalized()
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for poly: PackedVector2Array in Shapes.solids(shape_id, radius):
		_add_facets(poly, light, points, colors, indices)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)
	for poly: PackedVector2Array in Shapes.solids(shape_id, radius):
		draw_polyline(Shapes.closed(poly), Color(color.lightened(0.3), 0.45), 1.0)
	_draw_cores_and_engines(shape, 1.8, 0.6)
	_draw_shield(shape, glow(Color(0.5, 0.9, 1.0), 1.4), 2.5)


## Low-poly solid: the outline is cut into triangles and each one is raised
## into a small pyramid, so every face catches the light differently.
func _add_facets(poly: PackedVector2Array, light: Vector3, points: PackedVector2Array,
		colors: PackedColorArray, indices: PackedInt32Array) -> void:
	var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
	for t: int in range(0, triangles.size(), 3):
		var a := Vector3(poly[triangles[t]].x, poly[triangles[t]].y, 0.0)
		var b := Vector3(poly[triangles[t + 1]].x, poly[triangles[t + 1]].y, 0.0)
		var c := Vector3(poly[triangles[t + 2]].x, poly[triangles[t + 2]].y, 0.0)
		var area: float = absf((b - a).cross(c - a).z) * 0.5
		var peak: Vector3 = (a + b + c) / 3.0
		peak.z = sqrt(area) * 0.75
		_add_triangle(a, b, peak, light, points, colors, indices)
		_add_triangle(b, c, peak, light, points, colors, indices)
		_add_triangle(c, a, peak, light, points, colors, indices)


func _add_triangle(a: Vector3, b: Vector3, c: Vector3, light: Vector3, points: PackedVector2Array,
		colors: PackedColorArray, indices: PackedInt32Array) -> void:
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	if normal.z < 0.0:
		normal = -normal  # Every facet faces the camera (up, +z here).
	# Screen y points down, so a surface tilted towards -y faces "north".
	var diffuse: float = maxf(normal.dot(light), 0.0)
	var shade: float = 0.4 + 0.85 * diffuse
	var facet: Color = color * shade
	facet = facet.lerp(Color.WHITE, pow(diffuse, 12.0) * 0.5)
	facet.a = 1.0
	var start: int = points.size()
	points.append(Vector2(a.x, a.y))
	points.append(Vector2(b.x, b.y))
	points.append(Vector2(c.x, c.y))
	colors.append(facet)
	colors.append(facet)
	colors.append(facet)
	indices.append(start)
	indices.append(start + 1)
	indices.append(start + 2)


# --- D: solid silhouette with rim light ---------------------------------------

func _draw_silhouette() -> void:
	var shape: Dictionary = Shapes.get_shape(shape_id)
	var key := Vector2(LIGHT.x, LIGHT.y).normalized()
	var solids: Array[PackedVector2Array] = Shapes.solids(shape_id, radius)
	var base_width: float = clampf(radius * 0.09, 1.2, 3.5)
	for poly: PackedVector2Array in solids:
		draw_colored_polygon(poly, Color(0.04, 0.05, 0.09).lerp(color, 0.13))
	for poly: PackedVector2Array in solids:
		draw_polyline(Shapes.closed(poly), Color(color, 0.3), 1.0)
		var clockwise: bool = Geometry2D.is_polygon_clockwise(poly)
		for i: int in poly.size():
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % poly.size()]
			var outward: Vector2 = (b - a).orthogonal().normalized()
			if not clockwise:
				outward = -outward
			# Normals live in the ship's frame; the lights are fixed in the world.
			var world_normal: Vector2 = outward.rotated(global_rotation)
			var main: float = maxf(world_normal.dot(-key), 0.0)
			var back: float = maxf(world_normal.dot(key), 0.0)
			if main > 0.05:
				draw_line(a, b, glow(color, 1.0 + 1.4 * main), base_width * (0.6 + main))
			if back > 0.3:
				draw_line(a, b, glow(RIM_SECONDARY, 0.6 + 0.8 * back), base_width * 0.6)
	_draw_cores_and_engines(shape, 1.9, 0.75)
	_draw_shield(shape, glow(Color(0.5, 0.9, 1.0), 1.4), base_width)


# --- Shared bits -------------------------------------------------------------

func _draw_cores_and_engines(shape: Dictionary, energy: float, size_scale: float = 1.0) -> void:
	for core: Array in shape["cores"]:
		var center: Vector2 = core[0] * radius
		var size: float = maxf(core[1] * radius * size_scale, 1.5)
		draw_circle(center, size, glow(color, energy))
		draw_circle(center, size * 0.5, glow(Color.WHITE, energy * 0.8))
	for engine: Vector2 in shape["engines"]:
		var at: Vector2 = engine * radius
		var flame: float = radius * 0.55
		draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -radius * 0.1), at + Vector2(-flame, 0.0),
				at + Vector2(0.0, radius * 0.1)]), glow(Color(1.0, 0.75, 0.35), energy * 0.8))


func _draw_shield(shape: Dictionary, shield_color: Color, width: float) -> void:
	var degrees: float = shape["shield"]
	if degrees <= 0.0:
		return
	var guard: float = deg_to_rad(degrees)
	draw_arc(Vector2.ZERO, radius * 1.4, -guard, guard, 16, shield_color, width)
