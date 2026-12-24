class_name RoutePortal
extends Node2D
## Jump portal at the end of a floor: fly into it to go to its place. Shows
## the place's icon and name when it is known (beacon captured, star map,
## quest), "?" otherwise. A quest step makes it glow white with the quest text.
## Plain drawing, no physics: it checks the ship's distance each frame.
##
## It sits ON the arena wall like a door to another map (Juan picked the
## "hyperspace tunnel with a steel collar", 2026-12-15): a flat oval hole in
## the wall, a tunnel of light rings receding to a bright core with star
## streaks flying out, a steel collar with lamps, and light spilling into the
## arena as a soft gradient. `inward` points from the wall into the arena.
##
## Layers (children, all drawn in a "wall frame": wall along x, arena at +y):
##   _base    light spill + dark hole            (static, redrawn on appear)
##   _tunnel  rings, streaks, core, rim glow     (additive, every frame)
##   _frame   steel collar, lamps, quest ring    (lamps pulse, every frame)
##   _mark    destination icon or "?"            (not rotated)

signal entered(portal: RoutePortal)

const UNKNOWN_COLOR := Color(0.6, 0.65, 0.85)
## Quest mark: a white ring and caption on top of the place's own color.
const QUEST_COLOR := Color(1.0, 1.0, 1.0)
## Seconds after opening before it can be entered (no accidental jumps).
const ARM_DELAY: float = 0.8
## How flat the gate is across the wall (1 = round).
const FLATTEN: float = 0.45
## Where the tunnel bends to as it goes deeper.
## The way into the secret stage.
const RIFT_COLOR := Color(1.0, 0.35, 0.8)
const DEEP_COLOR := Color(0.55, 0.25, 1.0)
const STEEL := Color(0.36, 0.4, 0.52)
const RINGS: int = 8
const STREAKS: int = 30
## Points on each oval: enough to look round at this size.
const SEGMENTS: int = 40

## Half-width of the gate along the wall; the ship enters within this distance.
@export var radius: float = 64.0
## From the wall into the arena (set before adding it to the tree).
@export var inward: Vector2 = Vector2.DOWN

var node: MapNode
var target: Node2D
var revealed: bool = false
var is_armed: bool = false
## False while the ship is still inside the gate since it opened: it must
## leave the gate once before it can jump (it never forces a jump).
var is_clear: bool = false
## Only the gate, no caption or mark and never entered: the exit of the
## tunnel when the ship arrives in the next arena (RouteDirector travel).
var decorative: bool = false
## Starts fully open instead of growing (the gate the ship is diving into).
var start_open: bool = false

var _time: float = 0.0
var _appear: float = 0.0
var _used: bool = false
var _label: Label
var _base: Node2D
var _tunnel: Node2D
var _frame: Node2D
var _mark: Node2D
## Per streak: angle, phase, speed, width.
var _streaks: PackedVector4Array = PackedVector4Array()
## The steel collar never changes: its triangles are built on the first draw.
var _collar_points := PackedVector2Array()
var _collar_colors := PackedColorArray()
var _collar_indices := PackedInt32Array()

## Geometry shared by every portal: points per circle size and triangle lists.
static var _units: Dictionary = {}
static var _disc_indices: Dictionary = {}
static var _band_indices := PackedInt32Array()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	for i: int in STREAKS:
		_streaks.append(Vector4(rng.randf() * TAU, rng.randf(), rng.randf_range(0.35, 0.8),
				rng.randf_range(0.6, 1.3)))
	var wall_angle: float = inward.angle() - PI * 0.5
	_base = _add_layer(wall_angle, _draw_base)
	_tunnel = _add_layer(wall_angle, _draw_tunnel)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_tunnel.material = additive
	# Additive light blooms under the glow: keep the tunnel from washing out.
	_tunnel.modulate = Color(0.7, 0.7, 0.7)
	_frame = _add_layer(wall_angle, _draw_frame)
	_mark = _add_layer(0.0, _draw_mark)
	if start_open:
		_appear = 1.0
		for layer: Node2D in [_base, _tunnel, _frame, _mark]:
			layer.scale = Vector2.ONE
	if decorative:
		return
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 18)
	_label.add_theme_constant_override(&"outline_size", 5)
	_label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_label.size = Vector2(320.0, 48.0)
	# The caption sits inside the arena, in front of the collar.
	var front: Vector2 = inward * (radius * FLATTEN * 1.4 + 16.0)
	if absf(inward.x) > 0.5:
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if inward.x > 0.0 else HORIZONTAL_ALIGNMENT_RIGHT
		_label.position = front + Vector2(0.0 if inward.x > 0.0 else -320.0, -24.0)
	else:
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.position = front + Vector2(-160.0, 0.0 if inward.y > 0.0 else -48.0)
	add_child(_label)
	refresh()


## Updates the caption and colours (call after revealing the node).
func refresh() -> void:
	if _label == null:
		return
	var text: String = node.get_display_name() if revealed and node != null else "Desconocido"
	if node != null and node.quest_tag != &"" and node.quest_text != "":
		text = node.quest_text if node.quest_tag == RunMap.ENTRY_TAG else "%s\n%s" % [text, node.quest_text]
	_label.text = text
	_label.modulate = QUEST_COLOR if _is_quest() else _color()
	_base.queue_redraw()
	_mark.queue_redraw()


func get_color() -> Color:
	return _color()


func _process(delta: float) -> void:
	_time += delta
	if _appear < 1.0:
		_appear = minf(1.0, _appear + delta * 2.0)
		for layer: Node2D in [_base, _tunnel, _frame, _mark]:
			layer.scale = Vector2.ONE * _ease(_appear)
	is_armed = _time >= ARM_DELAY
	if not _used and not decorative and is_instance_valid(target):
		var inside: bool = target.global_position.distance_to(global_position) <= radius
		if not inside:
			is_clear = true
		elif is_armed and is_clear:
			_used = true
			entered.emit(self)
	if _is_on_screen():
		_tunnel.queue_redraw()
		_frame.queue_redraw()


## The gates sit on the arena walls, far from the ship most of the time: a hidden one keeps
## its last drawing (redrawing it every frame costs script time even off screen).
func _is_on_screen() -> bool:
	if not is_visible_in_tree():
		return false
	var at: Transform2D = get_global_transform_with_canvas()
	return get_viewport_rect().grow(radius * 1.5 * at.get_scale().x).has_point(at.origin)


func _add_layer(angle: float, painter: Callable) -> Node2D:
	var layer := Node2D.new()
	layer.rotation = angle
	layer.scale = Vector2.ZERO
	layer.draw.connect(painter.bind(layer))
	add_child(layer)
	return layer


func _ease(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


func _is_quest() -> bool:
	return node != null and node.quest_tag != &""


func _color() -> Color:
	if node != null and node.quest_tag == RunMap.ENTRY_TAG:
		return RIFT_COLOR
	if revealed and node != null:
		return MapView.TYPE_COLORS.get(node.type, UNKNOWN_COLOR)
	return UNKNOWN_COLOR


## An oval in the wall frame: `rx` along the wall, flattened across it.
static func _oval(center: Vector2, rx: float, from: float = 0.0, to: float = TAU,
		count: int = SEGMENTS) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in count + 1:
		var a: float = lerpf(from, to, float(i) / count)
		points.append(center + Vector2(cos(a) * rx, sin(a) * rx * FLATTEN))
	return points


## Points of the unit circle (`count` + 1, the last closes it), built once per size.
static func _unit(count: int) -> PackedVector2Array:
	if not _units.has(count):
		var points := PackedVector2Array()
		for i: int in count + 1:
			points.append(Vector2.from_angle(TAU * float(i) / count))
		_units[count] = points
	return _units[count]


static func _flat(center: Vector2, rx: float) -> Transform2D:
	return Transform2D(Vector2(rx, 0.0), Vector2(0.0, rx * FLATTEN), center)


## A filled oval in one draw call, without the triangulation of draw_colored_polygon.
static func _disc(canvas: CanvasItem, center: Vector2, rx: float, color: Color, count: int) -> void:
	if not _disc_indices.has(count):
		var fan := PackedInt32Array()
		for i: int in range(1, count - 1):
			fan.append_array([0, i, i + 1])
		_disc_indices[count] = fan
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _disc_indices[count],
			_flat(center, rx) * _unit(count), PackedColorArray([color]))


## A ring between an outer oval and one `width` smaller, fading between colours (one draw call).
static func _band(canvas: CanvasItem, center: Vector2, rx: float, width: float,
		outer_color: Color, inner_color: Color) -> void:
	if _band_indices.is_empty():
		var row: int = SEGMENTS + 1
		for i: int in SEGMENTS:
			_band_indices.append_array([i, i + 1, row + i + 1, i, row + i + 1, row + i])
	var points: PackedVector2Array = _flat(center, rx) * _unit(SEGMENTS)
	points.append_array(_flat(center, maxf(0.0, rx - width)) * _unit(SEGMENTS))
	var colors := PackedColorArray()
	colors.resize(SEGMENTS + 1)
	colors.fill(outer_color)
	var inner_colors := PackedColorArray()
	inner_colors.resize(SEGMENTS + 1)
	inner_colors.fill(inner_color)
	colors.append_array(inner_colors)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _band_indices, points, colors)


## Depth f (0 = rim, 1 = core): rings shrink and recede into the wall.
func _depth_center(f: float) -> Vector2:
	return Vector2(0.0, -radius * FLATTEN * 0.45 * f)


func _depth_size(f: float) -> float:
	return radius * (pow(1.0 - f, 1.7) * 0.95 + 0.05)


func _draw_base(canvas: Node2D) -> void:
	var color: Color = _color()
	# Light spilling into the arena: fades with depth and toward the sides.
	var cols: int = 12
	var rows: int = 10
	var depth: float = radius * 2.4
	for j: int in rows:
		for i: int in cols:
			var quad := PackedVector2Array()
			var colors := PackedColorArray()
			for corner: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var u: float = float(corner.x) / cols * 2.0 - 1.0
				var v: float = float(corner.y) / rows
				quad.append(Vector2(u * lerpf(radius * 0.9, radius * 2.3, v), v * depth))
				var alpha: float = 0.38 * pow(1.0 - v, 2.4) * pow(1.0 - u * u, 1.5)
				colors.append(Color(color.lerp(DEEP_COLOR, v), alpha))
			canvas.draw_polygon(quad, colors)
	# The hole in the wall.
	canvas.draw_colored_polygon(_oval(Vector2.ZERO, radius * 1.02), Color(0.0, 0.0, 0.02))


func _draw_tunnel(canvas: Node2D) -> void:
	var color: Color = _color()
	# Smooth depth: stacked ovals from the rim colour to deep violet.
	var steps: int = 20
	for k: int in steps:
		var f: float = float(k) / steps
		var shade: Color = color.lerp(DEEP_COLOR, f).darkened(0.55 - 0.35 * f)
		_disc(canvas, _depth_center(f), _depth_size(f), Color(shade, 0.18), 32)
	# Rings of light flowing out of the tunnel toward the ship.
	var flow: float = fmod(_time * 0.35, 1.0)
	for k: int in RINGS:
		var f: float = 1.0 - fmod(float(k) / RINGS + flow, 1.0)
		var tint: Color = color.lerp(DEEP_COLOR, f)
		var fade: float = minf(1.0, (1.0 - f) * 6.0) * (0.55 * (1.0 - f) + 0.12)
		_band(canvas, _depth_center(f), _depth_size(f), 3.0 * (1.0 - f) + 1.0, Color(tint, fade), Color(tint, 0.0))
	# Star streaks: born at the core, rushing out, thin tail behind.
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for streak: Vector4 in _streaks:
		var head: float = 1.0 - fmod(streak.y + _time * streak.z, 1.0)
		var tail: float = minf(1.0, head + 0.22)
		var dir := Vector2(cos(streak.x), sin(streak.x) * FLATTEN)
		var p0: Vector2 = _depth_center(tail) + dir * _depth_size(tail)
		var p1: Vector2 = _depth_center(head) + dir * _depth_size(head)
		var side: Vector2 = (p1 - p0).orthogonal().normalized() * streak.w
		var alpha: float = minf(1.0, (1.0 - head) * 5.0) * minf(1.0, head * 6.0)
		var star := Color(0.9, 0.95, 1.0, 0.9 * alpha)
		points.append_array([p0, p1 + side, p1 - side])
		colors.append_array([Color(star, 0.0), star, star])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),
			PackedInt32Array(range(points.size())), points, colors)
	# Bright core deep in the wall.
	var core: Vector2 = _depth_center(1.0)
	for k: int in 8:
		var f: float = float(k) / 7.0
		var size: float = radius * 0.14 * (1.0 - f) + 1.0
		_disc(canvas, core, size, Color(Color.WHITE.lerp(color, 1.0 - f), 0.12 + 0.1 * f), 20)
	# Rim glow, stronger once it can be entered.
	var glow: float = 1.0 if is_armed else 0.55
	_band(canvas, Vector2.ZERO, radius + 8.0, 8.0, Color(color, 0.0), Color(color, 0.35 * glow))
	_band(canvas, Vector2.ZERO, radius, 8.0, Color(color, 0.5 * glow), Color(color, 0.0))
	canvas.draw_polyline(_oval(Vector2.ZERO, radius + 1.0), Color(color.lightened(0.6), 0.9 * glow), 2.0, true)


func _draw_frame(canvas: Node2D) -> void:
	var color: Color = _color()
	var outer: PackedVector2Array = _oval(Vector2.ZERO, radius * 1.22)
	var inner: PackedVector2Array = _oval(Vector2.ZERO, radius * 1.03)
	# Steel collar, lit from the upper left.
	if _collar_points.is_empty():
		for i: int in SEGMENTS:
			var shade: float = 0.5 + 0.5 * sin(TAU * float(i) / SEGMENTS + 0.9)
			var steel: Color = STEEL.darkened(0.45).lerp(STEEL.lightened(0.25), shade)
			var first: int = i * 4
			_collar_points.append_array([outer[i], outer[i + 1], inner[i + 1], inner[i]])
			_collar_colors.append_array([steel, steel, steel, steel])
			_collar_indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _collar_indices,
			_collar_points, _collar_colors)
	canvas.draw_polyline(outer, STEEL.lightened(0.4), 1.5, true)
	canvas.draw_polyline(inner, STEEL.darkened(0.6), 2.0, true)
	# Plate seams and lamps; the lamps pulse in a wave around the collar.
	var lamp: Color = QUEST_COLOR if _is_quest() else color
	for k: int in 12:
		var a: float = TAU * float(k) / 12.0
		var dir := Vector2(cos(a), sin(a) * FLATTEN)
		canvas.draw_line(dir * radius * 1.04, dir * radius * 1.21, STEEL.darkened(0.5), 1.5)
		if k % 2 == 0:
			var p: Vector2 = Vector2(cos(a + 0.26), sin(a + 0.26) * FLATTEN) * radius * 1.125
			var pulse: float = 0.6 + 0.4 * sin(_time * 4.0 - float(k))
			canvas.draw_circle(p, 5.0, Color(lamp, 0.25 * pulse))
			canvas.draw_circle(p, 2.3, Color(lamp.lightened(0.7), pulse))
	if _is_quest():
		var ring: float = radius * 1.3 + 3.0 * sin(_time * 4.0)
		canvas.draw_polyline(_oval(Vector2.ZERO, ring), Color(QUEST_COLOR, 0.7), 2.0, true)


func _draw_mark(canvas: Node2D) -> void:
	if decorative:
		return
	var color: Color = _color()
	var palette: NeonPalette = NeonPalette.current()
	var at: Vector2 = inward * radius * FLATTEN * 0.15
	if revealed and node != null:
		MapView.draw_icon(canvas, node.type, at, radius * 0.22, palette.glow(color.lightened(0.3)))
	else:
		var font: Font = ThemeDB.fallback_font
		var size: int = maxi(8, int(radius * 0.45))
		var width: float = font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
		canvas.draw_string(font, at + Vector2(-width * 0.5, font.get_ascent(size) * 0.38), "?",
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, palette.glow(color.lightened(0.3)))
