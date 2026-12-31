class_name SignalCounter
extends Control
## HUD counter of the signal fragments: three slots under the minimap and what
## to do next. Hidden until the first fragment is found, and gone once the rift
## opens.

const COLOR := Color(1.0, 0.48, 0.85)
const SLOT: float = 26.0
const WIDTH: float = 300.0
## Height the event panel leaves free while the counter shows.
const ROOM: float = 44.0

var _signal: SecretSignal
var _hint := Label.new()
var _pulse: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -WIDTH - 16.0
	offset_right = -16.0
	offset_top = 194.0
	offset_bottom = 244.0
	visible = false


func bind(secret: SecretSignal) -> void:
	_signal = secret
	theme = NeonUi.hud_theme()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.position = Vector2(0.0, SLOT + 2.0)
	_hint.size = Vector2(WIDTH, 22.0)
	_hint.add_theme_font_size_override(&"font_size", 16)
	_hint.add_theme_constant_override(&"outline_size", 5)
	_hint.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_hint.add_theme_color_override(&"font_color", COLOR.lightened(0.45))
	add_child(_hint)
	secret.fragment_found.connect(_refresh.unbind(1))
	secret.rift_opened.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_hint.text = _signal.get_hint()
	visible = _hint.text != ""
	set_process(visible)
	_pulse = 1.0
	queue_redraw()


func _process(delta: float) -> void:
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta)
		queue_redraw()


func _draw() -> void:
	for i: int in SecretSignal.TOTAL:
		var center := Vector2(WIDTH - SLOT * (float(SecretSignal.TOTAL - i) - 0.5), SLOT * 0.5)
		var found: bool = i < _signal.fragments
		var shard := PackedVector2Array([center + Vector2(0.0, -10.0), center + Vector2(7.0, -1.0),
				center + Vector2(1.0, 10.0), center + Vector2(-6.0, 2.0)])
		if found:
			draw_colored_polygon(shard, COLOR.lightened(0.6 * _pulse if i == _signal.fragments - 1 else 0.0))
		shard.append(shard[0])
		draw_polyline(shard, Color.WHITE if found else Color(COLOR, 0.45), 2.0)
