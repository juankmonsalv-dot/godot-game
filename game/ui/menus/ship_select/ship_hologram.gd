extends Node2D
## A ship as a hologram of the table: its pixel sprite in stacked slices (so it has thickness),
## turning on a flat plane. The big one also draws the beam that comes up from the table; the
## small ones (mini) are the picks along the rim. The origin is the centre of the ship.

const SHADER: Shader = preload("res://ui/menus/ship_select/ship_hologram.gdshader")
const BAKE_RADIUS: float = 34.0
## Height of the circle seen in perspective over its width.
const TILT: float = 0.6
const LOCKED := Color(0.62, 0.66, 0.8)

@export var mini: bool = false
## Distance down to the table, where the beam starts.
@export var beam_height: float = 270.0

var ship: ShipData
var locked: bool = false
var selected: bool = false

var _time: float = 0.0
var _focus: float = 0.0
var _reveal: float = 1.0
var _model := Node2D.new()
var _material := ShaderMaterial.new()
var _tween: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_material.shader = SHADER
	_model.material = _material
	_model.draw.connect(_draw_model)
	add_child(_model)
	if ship != null:
		_apply()


## Projects `next`; animated, with the beam drawing it from scratch.
func project(next: ShipData, is_locked: bool) -> void:
	ship = next
	locked = is_locked
	_apply()
	if _tween != null:
		_tween.kill()
	_reveal = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "_reveal", 1.0, 0.4)


## The ship leaves upwards (launch); awaits until it is gone.
func launch(time: float) -> void:
	_tween = create_tween().set_parallel()
	_tween.tween_property(_model, "position:y", -620.0, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tween.tween_property(_model, "scale", Vector2.ONE * 0.5, time).set_ease(Tween.EASE_IN)
	await _tween.finished


func get_color() -> Color:
	return LOCKED if locked or ship == null else ship.color


func _apply() -> void:
	_material.set_shader_parameter(&"tint", get_color())


func _process(delta: float) -> void:
	_time += delta
	_focus = move_toward(_focus, 1.0 if selected else 0.0, delta * 5.0)
	_material.set_shader_parameter(&"reveal", _reveal)
	_model.queue_redraw()
	queue_redraw()


func _draw_model() -> void:
	if ship == null:
		return
	var art: PixelShipArt = PixelShipArt.get_art(ship.design, BAKE_RADIUS)
	var zoom: float = 0.95 + 0.2 * _focus if mini else 3.4
	var slices: int = 4 if mini else 9
	var step: float = 1.6 if mini else 4.0
	var bob: float = 0.0 if mini else sin(_time * 1.3) * 7.0
	var angle: float = -PI * 0.5 if mini else _time * 0.55
	var plane := Transform2D(0.0, Vector2(1.0, TILT), 0.0, Vector2.ZERO)
	for k: int in slices:
		var top: float = float(k) / (slices - 1)
		var lift := Transform2D(0.0, Vector2(0.0, bob - step * (k - slices * 0.5)))
		_model.draw_set_transform_matrix(lift * plane * Transform2D(angle, Vector2.ONE * zoom, 0.0, Vector2.ZERO))
		var lit: float = 1.0 if k == slices - 1 else 0.18 + 0.3 * top
		_model.draw_texture_rect(art.texture, art.rect, false, Color(lit, lit, lit, 1.0 if k == slices - 1 else 0.7))


func _draw() -> void:
	var color: Color = get_color()
	if mini:
		var on: float = 0.45 + 0.55 * _focus
		draw_colored_polygon(_oval(Vector2(0.0, 26.0), 58.0), Color(color, 0.1 + 0.16 * _focus))
		draw_polyline(_oval(Vector2(0.0, 26.0), 58.0), Color(color, on), 3.0)
		draw_polyline(_oval(Vector2(0.0, 26.0), 48.0 + 2.0 * sin(_time * 4.0) * _focus), Color(color, on * 0.5), 2.0)
		return
	var foot := Vector2(0.0, beam_height)
	for k: int in 2:
		var top: float = 210.0 - 70.0 * k
		var low: float = 66.0 - 22.0 * k
		draw_polygon(PackedVector2Array([Vector2(-top, 10.0), Vector2(top, 10.0), foot + Vector2(low, 0.0), foot - Vector2(low, 0.0)]),
				PackedColorArray([Color(color, 0.0), Color(color, 0.0), Color(color, 0.22), Color(color, 0.22)]))
	# Dust of light rising in the beam.
	for k: int in 26:
		var t: float = fmod(_time * (0.16 + 0.05 * (k % 4)) + k * 0.381, 1.0)
		var x: float = sin(k * 2.4) * lerpf(50.0, 170.0, t)
		draw_rect(Rect2((foot.lerp(Vector2.ZERO, t) + Vector2(x, 0.0)).floor(), Vector2(4.0, 4.0)), Color(color.lightened(0.4), 0.7 * sin(t * PI)))
	for k: int in 4:
		draw_polyline(_oval(foot, 56.0 + 22.0 * k + 3.0 * sin(_time * 2.4 - k)), Color(color, 0.9 - 0.2 * k), 3.0)
	# Measuring ring around the ship, with its ticks turning.
	draw_polyline(_oval(Vector2(0.0, 22.0), 216.0), Color(color, 0.35), 2.0)
	for k: int in 36:
		var a: float = -_time * 0.2 + TAU * k / 36.0
		var dir := Vector2(cos(a), sin(a) * TILT)
		var length: float = 16.0 if k % 9 == 0 else 7.0
		draw_line(Vector2(0.0, 22.0) + dir * 220.0, Vector2(0.0, 22.0) + dir * (220.0 + length), Color(color, 0.8), 3.0)


func _oval(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 41:
		var a: float = TAU * i / 40.0
		points.append(center + Vector2(cos(a) * radius, sin(a) * radius * (TILT if not mini else 0.42) * (0.5 if not mini and center.y > 100.0 else 1.0)))
	return points
