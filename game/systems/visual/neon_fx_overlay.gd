class_name NeonFxOverlay
extends CanvasLayer
## Screen-space part of NeonFx, above the world and below the HUD (same layer
## as the HUD, earlier in the tree): damage numbers (no bloom, so they stay
## readable), the red flash when the ship is hurt and a pulsing edge when it
## is low on health. Numbers live in arrays and one node draws them.

const NUMBER_LIFE: float = 0.7
const MERGE_TIME: float = 0.18
const MAX_NUMBERS: int = 40
const FONT_SIZE: int = 20
const RISE_SPEED: float = 60.0
## Critical numbers are bigger, end in "!" and carry a four-point spark.
const CRIT_SCALE: float = 1.55

var _canvas := _NumberCanvas.new()
var _vignette := TextureRect.new()
var _damage_flash: float = 0.0
var _low_health: bool = false
var _low_time: float = 0.0

# Numbers: world position, amount, age, color, source instance id.
var _pos := PackedVector2Array()
var _amount := PackedFloat32Array()
var _age := PackedFloat32Array()
var _color := PackedColorArray()
var _source := PackedInt64Array()
var _critical := PackedByteArray()


func _ready() -> void:
	layer = 1
	_canvas.overlay = self
	add_child(_canvas)
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.texture = _make_vignette()
	_vignette.modulate = Color(NeonPalette.current().danger, 0.0)
	add_child(_vignette)


func add_number(source: Node2D, amount: float, color: Color, critical: bool = false) -> void:
	var id: int = source.get_instance_id()
	for i: int in _pos.size():
		if _source[i] == id and _age[i] < MERGE_TIME:
			_amount[i] += amount
			if critical:
				_critical[i] = 1
				_color[i] = color
			_age[i] = 0.0
			_pos[i] = source.global_position + Vector2(0.0, -18.0)
			return
	if _pos.size() >= MAX_NUMBERS:
		_remove(0)
	_pos.append(source.global_position + Vector2(randf_range(-8.0, 8.0), -18.0))
	_amount.append(amount)
	_age.append(0.0)
	_color.append(color)
	_source.append(id)
	_critical.append(1 if critical else 0)


func flash_damage(strength: float) -> void:
	_damage_flash = maxf(_damage_flash, strength)


func set_low_health(value: bool) -> void:
	_low_health = value


func tick(delta: float) -> void:
	var i: int = _pos.size() - 1
	while i >= 0:
		_age[i] += delta
		_pos[i].y -= RISE_SPEED * delta
		if _age[i] >= NUMBER_LIFE:
			_remove(i)
		i -= 1
	_canvas.queue_redraw()
	_damage_flash = maxf(0.0, _damage_flash - delta * 2.5)
	var alpha: float = _damage_flash
	if _low_health:
		_low_time += delta
		alpha = maxf(alpha, 0.18 + 0.14 * sin(_low_time * 5.0))
	_vignette.modulate.a = alpha


func _remove(i: int) -> void:
	_pos.remove_at(i)
	_amount.remove_at(i)
	_age.remove_at(i)
	_color.remove_at(i)
	_source.remove_at(i)
	_critical.remove_at(i)


func _draw_numbers(canvas: Node2D) -> void:
	if _pos.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	var to_screen: Transform2D = canvas.get_viewport().canvas_transform
	var outline := Color(0.0, 0.0, 0.0, 0.8)
	for i: int in _pos.size():
		var t: float = _age[i] / NUMBER_LIFE
		var pop: float = 1.0 + 0.5 * maxf(0.0, 1.0 - _age[i] / 0.08)
		var size: int = int(FONT_SIZE * pop * (1.0 + minf(_amount[i], 200.0) * 0.002))
		var text: String = _format(_amount[i])
		if _critical[i] == 1:
			size = int(size * CRIT_SCALE)
			text += "!"
		var at: Vector2 = to_screen * _pos[i]
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		at.x -= width * 0.5
		var color: Color = _color[i]
		color.a = 1.0 - t * t
		outline.a = color.a * 0.8
		if _critical[i] == 1:
			_draw_spark(canvas, at + Vector2(width * 0.5, -size * 0.35), size * (1.1 + 0.5 * pop), Color(color, color.a * 0.35))
		canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, outline)
		canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Long thin four-point star behind a critical number.
static func _draw_spark(canvas: Node2D, center: Vector2, reach: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i: int in 8:
		var radius: float = reach if i % 2 == 0 else reach * 0.16
		points.append(center + Vector2.from_angle(TAU * i / 8.0) * radius)
	canvas.draw_colored_polygon(points, color)


static func _format(amount: float) -> String:
	if is_equal_approx(amount, roundf(amount)):
		return str(int(roundf(amount)))
	return "%.1f" % amount


static func _make_vignette() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_offset(0, 0.55)
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	gradient.set_offset(1, 1.0)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.85))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 128
	texture.height = 128
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 1.0)
	return texture


class _NumberCanvas:
	extends Node2D
	var overlay: NeonFxOverlay

	func _draw() -> void:
		overlay._draw_numbers(self)
