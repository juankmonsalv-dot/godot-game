extends Node2D
## The jump gate of the main menu (Play): pixel frame plus the swirl shader in its hole.

const VORTEX: Shader = preload("res://ui/menus/main_menu/menu_vortex.gdshader")
const HOLOGRAM: Shader = preload("res://ui/menus/main_menu/menu_hologram.gdshader")

@export var tall: bool = false
@export var hologram: bool = false
@export var color: Color = Color(1.0, 0.36, 0.88)
@export var pixel: float = 5.0 / 3.0

var focused: bool = true
## 0-1 extra light while the ship dives in.
var surge: float = 0.0

var _focus: float = 0.0
var _vortex := ColorRect.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Size of the hole in texels (tools/menu/menu_art.py, gate()).
	var hole: Vector2 = Vector2(206.0, 287.0) if tall else Vector2(172.0, 86.0)
	_vortex.size = hole
	_vortex.position = -hole * 0.5
	_vortex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = VORTEX
	material.set_shader_parameter(&"texels", hole)
	_vortex.material = material
	add_child(_vortex)
	var frame := Sprite2D.new()
	frame.texture = load("res://assets/textures/menu/gate_%s.png" % ("tall" if tall else "flat"))
	if hologram:
		var holo := ShaderMaterial.new()
		holo.shader = HOLOGRAM
		holo.set_shader_parameter(&"tint", color)
		holo.set_shader_parameter(&"focus", 0.6)
		frame.material = holo
		_vortex.modulate.a = 0.8
	add_child(frame)
	scale = Vector2.ONE * pixel


func get_radius() -> float:
	return (128.0 if tall else 108.0) * pixel


func _process(delta: float) -> void:
	_focus = move_toward(_focus, 1.0 if focused else 0.0, delta * 4.0)
	(_vortex.material as ShaderMaterial).set_shader_parameter(&"boost", _focus * 0.6 + surge)
