class_name CardFx
extends Control
## Effects drawn over a punch card: a flash, the reader's scan line when the
## card is used, an expanding ring when it becomes ready, and the cooldown veil
## with its recharge bar. Every value is tweened by CardView; the node redraws
## only while a value changes.

var flash: float = 0.0:
	set(value):
		flash = value
		queue_redraw()
var flash_color: Color = Color.WHITE
## Scan line position 0..1 across the card; negative = hidden.
var scan: float = -1.0:
	set(value):
		scan = value
		queue_redraw()
var scan_color: Color = Color.WHITE
## Ring 0..1 growing out of the card; 0 or 1 = hidden.
var ring: float = 0.0:
	set(value):
		ring = value
		queue_redraw()
var ring_color: Color = Color.WHITE
## Cooldown left 0..1 (0 = no veil) and the seconds shown on it.
var cooldown: float = 0.0:
	set(value):
		# Exact compare: the last frame of a cooldown can leave ~1e-6, and
		# is_equal_approx(0, 1e-6) is true, so the veil never cleared.
		if value == cooldown:
			return
		cooldown = value
		queue_redraw()
var cooldown_seconds: float = 0.0
var accent: Color = Color.WHITE

var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = NeonUi.PIXEL_FONT
	resized.connect(queue_redraw)


func _draw() -> void:
	var shape: PackedVector2Array = PunchCardFace.card_shape(size)
	var fill: PackedVector2Array = shape.slice(0, shape.size() - 1)
	if cooldown > 0.0:
		_draw_cooldown(fill)
	if flash > 0.0:
		draw_colored_polygon(fill, Color(flash_color, 0.55 * flash))
	if scan >= 0.0 and scan <= 1.0:
		var x: float = scan * size.x
		# Trail behind the line, then the bright line itself.
		var trail: float = minf(40.0, x)
		draw_rect(Rect2(x - trail, 2.0, trail, size.y - 4.0), Color(scan_color, 0.18))
		draw_line(Vector2(x, 0.0), Vector2(x, size.y), scan_color, 3.0)
	if ring > 0.0 and ring < 1.0:
		var grow: float = 18.0 * ring
		var outer: PackedVector2Array = PunchCardFace.card_shape(size + Vector2(grow, grow) * 2.0)
		for i: int in outer.size():
			outer[i] -= Vector2(grow, grow)
		draw_polyline(outer, Color(ring_color, 1.0 - ring), 2.5)


func _draw_cooldown(fill: PackedVector2Array) -> void:
	var palette: NeonPalette = NeonPalette.current()
	draw_colored_polygon(fill, Color(palette.background, 0.85))
	# Recharge bar along the bottom: fills up as the cooldown runs out.
	var bar := Rect2(8.0, size.y - 6.0, size.x - 16.0, 3.0)
	draw_rect(bar, Color(accent, 0.2))
	bar.size.x *= 1.0 - cooldown
	draw_rect(bar, accent)
	var text: String = "%.1f s" % cooldown_seconds
	var font_size: int = 30
	var text_size: Vector2 = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := Vector2((size.x - text_size.x) * 0.5, size.y * 0.5 + font_size * 0.35)
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, palette.background)
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, accent)
	var label: String = "RECARGANDO"
	var label_size: Vector2 = _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	draw_string(_font, Vector2((size.x - label_size.x) * 0.5, pos.y - font_size - 2.0), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(accent, 0.8))
