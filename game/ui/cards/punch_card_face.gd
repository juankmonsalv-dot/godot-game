class_name PunchCardFace
extends Control
## Draws a card as a neon punch card used by the ship's computer: clipped top
## left corner, column ticks along the top, a strip of punched holes (a pattern
## unique to each card) and round "use" holes that get punched as the card is
## used. Labels sit on top (CardView). Redraws only when something changes.

## Size of the clipped corner, in pixels.
const CUT: float = 20.0
const HOLE_SIZE := Vector2(4.0, 8.0)
const HOLE_STEP: float = 8.0
const STRIP_ROWS: int = 2
const USE_HOLE_RADIUS: float = 5.0

## Edge color (the card type's color). Empty slot = dim gray.
var edge_color: Color = Color(0.3, 0.3, 0.3):
	set(value):
		edge_color = value
		queue_redraw()
var hovered: bool = false:
	set(value):
		hovered = value
		queue_redraw()
## Empty reader slot: only a dashed outline, no holes.
var empty: bool = true:
	set(value):
		empty = value
		queue_redraw()
## 0..1: static over the card (solar storm). Tweened by CardView.
var interference: float = 0.0:
	set(value):
		interference = value
		queue_redraw()
## Uses: round holes on the bottom right, only drawn when max_uses > 1.
var max_uses: int = 1:
	set(value):
		max_uses = value
		queue_redraw()
var uses_left: int = 1:
	set(value):
		uses_left = value
		queue_redraw()
## 0..1 burst on the hole just punched (index = uses_left). Tweened by CardView.
var punch_burst: float = 0.0:
	set(value):
		punch_burst = value
		queue_redraw()

var _pattern: PackedByteArray = PackedByteArray()
var _shape: PackedVector2Array = PackedVector2Array()
var _seed_text: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_rebuild_shape)
	_rebuild_shape()


## The hole pattern comes from the card id, so each card always looks the same.
func set_pattern_seed(seed_text: String) -> void:
	_seed_text = seed_text
	_build_pattern()


func _build_pattern() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_seed_text)
	var columns: int = _strip_columns()
	_pattern.resize(columns * STRIP_ROWS)
	for i: int in _pattern.size():
		_pattern[i] = 1 if rng.randf() < 0.32 else 0
	queue_redraw()


## Card outline as a closed polygon (also used by CardFx for overlays).
static func card_shape(rect_size: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(CUT, 0.0), Vector2(rect_size.x, 0.0), rect_size,
		Vector2(0.0, rect_size.y), Vector2(0.0, CUT), Vector2(CUT, 0.0),
	])


## Center of the use hole `index` (0 = leftmost), local coordinates.
func get_use_hole_center(index: int) -> Vector2:
	var right: float = size.x - 14.0
	var y: float = size.y - 14.0
	return Vector2(right - float(max_uses - 1 - index) * (USE_HOLE_RADIUS * 2.0 + 5.0), y)


func _draw() -> void:
	if _shape.size() < 3:
		return
	var palette: NeonPalette = NeonPalette.current()
	var edge: Color = edge_color.lightened(0.35) if hovered else edge_color
	if empty:
		_draw_empty_slot(palette)
		return
	# Soft glow under the edge, dark card body, bright edge.
	draw_polyline(_shape, Color(edge, 0.18 if not hovered else 0.32), 7.0)
	draw_colored_polygon(_shape.slice(0, _shape.size() - 1), Color(0.04, 0.06, 0.13, 0.96))
	draw_polyline(_shape, edge, 2.0)
	# Column ticks printed along the top, like the numbered columns of a punch card.
	var tick_color := Color(edge, 0.22)
	var x: float = CUT + 6.0
	while x < size.x - 6.0:
		draw_rect(Rect2(x - 0.5, 3.0, 1.0, 3.0), tick_color)  # rectangles are drawn together, lines are not
		x += HOLE_STEP
	_draw_strip(edge)
	_draw_uses(palette, edge)
	if interference > 0.0:
		_draw_interference(palette)


func _draw_empty_slot(palette: NeonPalette) -> void:
	# The reader waiting for a card: dashed dim outline and a faint slot line.
	var dim := Color(palette.text_dim, 0.35)
	for i: int in _shape.size() - 1:
		draw_dashed_line(_shape[i], _shape[i + 1], dim, 2.0, 8.0)
	var mid: float = size.y * 0.5
	draw_line(Vector2(size.x * 0.25, mid), Vector2(size.x * 0.75, mid), Color(dim, 0.25), 3.0)


func _draw_strip(edge: Color) -> void:
	var columns: int = _strip_columns()
	if _pattern.size() != columns * STRIP_ROWS:
		return
	var top: float = size.y - 10.0 - float(STRIP_ROWS) * (HOLE_SIZE.y + 3.0)
	var lit := Color(edge, 0.9)
	var unlit := Color(edge, 0.1)
	for row: int in STRIP_ROWS:
		for column: int in columns:
			var punched: bool = _pattern[row * columns + column] == 1
			var pos := Vector2(10.0 + float(column) * HOLE_STEP, top + float(row) * (HOLE_SIZE.y + 3.0))
			draw_rect(Rect2(pos, HOLE_SIZE), lit if punched else unlit)


func _draw_uses(palette: NeonPalette, edge: Color) -> void:
	if max_uses <= 1:
		return
	for i: int in max_uses:
		var center: Vector2 = get_use_hole_center(i)
		if i < uses_left:
			# Still to use: solid bright hole.
			draw_circle(center, USE_HOLE_RADIUS, edge.lightened(0.2))
		else:
			# Already punched: dark hole with a thin rim.
			draw_circle(center, USE_HOLE_RADIUS, palette.background)
			draw_arc(center, USE_HOLE_RADIUS, 0.0, TAU, 16, Color(edge, 0.45), 1.0)
	if punch_burst > 0.0 and uses_left >= 0 and uses_left < max_uses:
		var center: Vector2 = get_use_hole_center(uses_left)
		var radius: float = USE_HOLE_RADIUS + 12.0 * (1.0 - punch_burst)
		draw_arc(center, radius, 0.0, TAU, 20, Color(palette.text, punch_burst), 2.0)


func _draw_interference(palette: NeonPalette) -> void:
	# A few horizontal static bars; positions move with the tweened value.
	var color := Color(palette.danger, 0.35 * interference)
	for i: int in 6:
		var y: float = fposmod(float(i) * 37.0 + interference * 211.0, size.y)
		draw_rect(Rect2(0.0, y, size.x, 2.0 + float(i % 3)), color)


func _strip_columns() -> int:
	# Leave room on the right for the use holes.
	var width: float = maxf(size.x, 200.0) - 20.0 - 70.0
	return maxi(1, int(width / HOLE_STEP))


func _rebuild_shape() -> void:
	_shape = card_shape(size)
	if _pattern.size() != _strip_columns() * STRIP_ROWS:
		_build_pattern()
	queue_redraw()
