class_name SpaceBackground
extends CanvasLayer
## Space behind everything: stars in three parallax layers and a nebula with
## the colors of the current stage (NeonPalette.stages). One full-screen
## shader rectangle; it follows the camera on its own.

const SHADER: Shader = preload("res://systems/visual/space_background.gdshader")
const STAGE_BLEND_TIME: float = 2.0

## Optional: blends to each floor's stage when a wave starts.
@export var spawner: WaveSpawner

var _rect := ColorRect.new()
var _material := ShaderMaterial.new()
var _stage: NeonStageColors
var _tween: Tween


func _ready() -> void:
	layer = -100
	_material.shader = SHADER
	_rect.material = _material
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	var palette: NeonPalette = NeonPalette.current()
	_material.set_shader_parameter(&"base_color", palette.background)
	_stage = palette.get_stage(1)
	_apply(1.0, _stage, _stage)
	if spawner != null:
		spawner.wave_started.connect(func(wave: WaveData) -> void: set_stage(wave.stage))


## Blends the nebula and stars to a stage's colors (1-3).
func set_stage(stage: int) -> void:
	var target: NeonStageColors = NeonPalette.current().get_stage(stage)
	if target == _stage:
		return
	var from: NeonStageColors = _stage
	_stage = target
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_apply.bind(from, target), 0.0, 1.0, STAGE_BLEND_TIME)


func _process(_delta: float) -> void:
	var view: Transform2D = get_viewport().canvas_transform
	var zoom: float = view.get_scale().x
	_material.set_shader_parameter(&"camera_offset", -view.origin / maxf(zoom, 0.01))
	_material.set_shader_parameter(&"screen_size", _rect.size)


func _apply(t: float, from: NeonStageColors, to: NeonStageColors) -> void:
	_material.set_shader_parameter(&"nebula_a", from.nebula_a.lerp(to.nebula_a, t))
	_material.set_shader_parameter(&"nebula_b", from.nebula_b.lerp(to.nebula_b, t))
	_material.set_shader_parameter(&"nebula_strength", lerpf(from.nebula_strength, to.nebula_strength, t))
	_material.set_shader_parameter(&"star_tint", from.star_tint.lerp(to.star_tint, t))
