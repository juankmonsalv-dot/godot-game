class_name CardDeckPile
extends Control
## The two card trays next to the hand: the deck (cards left to draw) and the
## discard tray (used cards waiting to be shuffled back). Drawn as small
## stacks of punch cards with their count. Pulses when a count changes and
## sweeps the discard tray into the deck when it is reshuffled.

const TRAY_SIZE := Vector2(54.0, 34.0)
const GAP: float = 16.0

var draw_count: int = 0
var discard_count: int = 0

var _draw_pulse: float = 0.0:
	set(value):
		_draw_pulse = value
		queue_redraw()
var _discard_pulse: float = 0.0:
	set(value):
		_discard_pulse = value
		queue_redraw()
## 0..1 while the discard tray is shuffled back into the deck.
var _shuffle: float = 0.0:
	set(value):
		_shuffle = value
		queue_redraw()
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(TRAY_SIZE.x * 2.0 + GAP, TRAY_SIZE.y + 30.0)
	_font = ThemeDB.fallback_font


func set_counts(new_draw: int, new_discard: int) -> void:
	if new_draw == draw_count and new_discard == discard_count:
		return
	var reshuffled: bool = new_discard < discard_count and new_draw > draw_count
	if new_draw != draw_count:
		create_tween().tween_property(self, "_draw_pulse", 0.0, 0.35).from(1.0)
	if new_discard > discard_count:
		create_tween().tween_property(self, "_discard_pulse", 0.0, 0.35).from(1.0)
	draw_count = new_draw
	discard_count = new_discard
	if reshuffled:
		create_tween().tween_property(self, "_shuffle", 0.0, 0.5).from(1.0)
	queue_redraw()


## Where a discarded card flies to (global position, center of the tray).
func get_discard_point() -> Vector2:
	return global_position + _tray_rect(1).get_center()


func get_draw_point() -> Vector2:
	return global_position + _tray_rect(0).get_center()


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	_draw_tray(0, draw_count, "MAZO", palette.primary, _draw_pulse, palette)
	_draw_tray(1, discard_count, "DESCARTE", palette.secondary, _discard_pulse, palette)
	if _shuffle > 0.0:
		# A card silhouette sliding from the discard tray to the deck.
		var from: Vector2 = _tray_rect(1).position
		var to: Vector2 = _tray_rect(0).position
		var pos: Vector2 = to.lerp(from, _shuffle) + Vector2(0.0, -10.0 * sin(PI * _shuffle))
		_draw_card_outline(Rect2(pos, TRAY_SIZE), Color(palette.text, _shuffle))


func _draw_tray(index: int, count: int, label: String, color: Color, pulse: float,
		palette: NeonPalette) -> void:
	var rect: Rect2 = _tray_rect(index)
	var edge: Color = color.lerp(palette.text, pulse * 0.6)
	# A few stacked outlines behind, one per card up to 3.
	for i: int in range(mini(count, 3) - 1, 0, -1):
		_draw_card_outline(Rect2(rect.position + Vector2(3.0, -3.0) * float(i), rect.size), Color(edge, 0.3))
	if count > 0:
		_draw_card_outline(rect, edge, true)
	else:
		_draw_card_outline(rect, Color(palette.text_dim, 0.3))
	var number: String = str(count)
	var font_size: int = 18 + int(6.0 * pulse)
	var number_size: Vector2 = _font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var number_pos := rect.get_center() + Vector2(-number_size.x * 0.5, font_size * 0.35)
	draw_string_outline(_font, number_pos, number, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, palette.background)
	draw_string(_font, number_pos, number, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, palette.text)
	var label_size: Vector2 = _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
	draw_string(_font, Vector2(rect.get_center().x - label_size.x * 0.5, rect.end.y + 16.0), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(palette.text_dim, 0.9))


func _draw_card_outline(rect: Rect2, color: Color, filled: bool = false) -> void:
	var cut: float = 7.0
	var points := PackedVector2Array([
		rect.position + Vector2(cut, 0.0), Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y), rect.position + Vector2(0.0, cut),
		rect.position + Vector2(cut, 0.0),
	])
	if filled:
		draw_colored_polygon(points.slice(0, 5), Color(0.04, 0.06, 0.13, 0.95))
	draw_polyline(points, color, 1.5)


func _tray_rect(index: int) -> Rect2:
	return Rect2(Vector2(float(index) * (TRAY_SIZE.x + GAP), 8.0), TRAY_SIZE)
