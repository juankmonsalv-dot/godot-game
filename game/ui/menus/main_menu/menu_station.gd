extends Node2D
## A station of the main menu (Options, Test, Quit, Codex): its pixel sprite floating gently,
## with a signal ring that lights up while the ship sits on it.

const TEXTURE_PATH: String = "res://assets/textures/menu/station_%s.png"
const HOLOGRAM: Shader = preload("res://ui/menus/main_menu/menu_hologram.gdshader")

@export var id: StringName = &"options"
@export var color: Color = Color(0.55, 1.0, 0.75)
@export var radius: float = 100.0
@export var pixel: float = 5.0 / 3.0
@export var hologram: bool = false
@export var show_ring: bool = true

var focused: bool = false

var _time: float = 0.0
var _focus: float = 0.0
var _sprite := Sprite2D.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_time = float(hash(id) % 628) * 0.01
	_sprite.texture = load(TEXTURE_PATH % id)
	_sprite.scale = Vector2.ONE * pixel
	if hologram:
		var material := ShaderMaterial.new()
		material.shader = HOLOGRAM
		material.set_shader_parameter(&"tint", color)
		_sprite.material = material
	add_child(_sprite)


func _process(delta: float) -> void:
	_time += delta
	_focus = move_toward(_focus, 1.0 if focused else 0.0, delta * 5.0)
	_sprite.position = Vector2(0.0, roundf(sin(_time * 1.1) * 3.0) * pixel)
	_sprite.scale = Vector2.ONE * pixel * (1.0 + 0.08 * _focus)
	if hologram:
		(_sprite.material as ShaderMaterial).set_shader_parameter(&"focus", _focus)
	else:
		_sprite.modulate = Color.WHITE.lerp(Color(1.25, 1.25, 1.25), _focus)
	queue_redraw()


func _draw() -> void:
	for k: int in 5:
		draw_circle(Vector2.ZERO, radius * (1.1 - 0.17 * k), Color(color, 0.012 + 0.03 * _focus))
	if not show_ring:
		return
	# Signal ring: dashes that turn slowly, brighter with focus.
	var tint: Color = NeonPalette.current().glow(color) if _focus > 0.5 else color
	for k: int in 24:
		var a: float = _time * 0.15 + TAU * float(k) / 24.0
		draw_arc(Vector2.ZERO, radius, a, a + 0.12, 4, Color(tint, 0.3 + 0.6 * _focus), 2.5)
	if _focus > 0.0:
		for k: int in 4:
			var a: float = -_time * 0.9 + TAU * float(k) / 4.0
			draw_arc(Vector2.ZERO, radius + 10.0, a, a + 0.6, 12, Color(tint, _focus), 4.0)
