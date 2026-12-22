extends Node2D
## The jump gate of the main menu (Play): pixel frame plus the swirl shader in its hole.

const VORTEX: Shader = preload("res://ui/menus/main_menu/menu_vortex.gdshader")
const FRAME: Texture2D = preload("res://assets/textures/menu/gate_flat.png")
## Size of the hole and half width of the ring in texels (tools/menu/menu_art.py, gate()).
const HOLE := Vector2(172.0, 86.0)
const RING_RADIUS: float = 108.0

@export var pixel: float = 5.0 / 3.0

var focused: bool = true
## 0-1 extra light while the ship dives in.
var surge: float = 0.0

var _focus: float = 0.0
var _vortex := ColorRect.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_vortex.size = HOLE
	_vortex.position = -HOLE * 0.5
	_vortex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = VORTEX
	material.set_shader_parameter(&"texels", HOLE)
	_vortex.material = material
	add_child(_vortex)
	var frame := Sprite2D.new()
	frame.texture = FRAME
	add_child(frame)
	scale = Vector2.ONE * pixel


func get_radius() -> float:
	return RING_RADIUS * pixel


func _process(delta: float) -> void:
	_focus = move_toward(_focus, 1.0 if focused else 0.0, delta * 4.0)
	(_vortex.material as ShaderMaterial).set_shader_parameter(&"boost", _focus * 0.6 + surge)
