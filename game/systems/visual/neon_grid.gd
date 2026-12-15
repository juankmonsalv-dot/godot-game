class_name NeonGrid
extends Node2D
## Neon floor grid drawn by a shader on one rectangle. Explosions send
## ripples (NeonGrid.ripple) that bend the lines and light them up. The Arena
## creates one; set_area() follows its size. It also draws the arena border. Colors come from NeonPalette and
## change with the stage (set_stage).

const SHADER: Shader = preload("res://systems/visual/neon_grid.gdshader")
const MAX_RIPPLES: int = 16
const RIPPLE_LIFE: float = 0.9
## Seconds a stage color change takes.
const STAGE_BLEND_TIME: float = 1.5

static var _grids: Array[NeonGrid] = []

var _material := ShaderMaterial.new()
var _area: Rect2 = Rect2(-1200.0, -1200.0, 2400.0, 2400.0)
var _ripples := PackedVector4Array()
var _ripple_data: Array[Vector4] = []
var _grid_color: Color
var _crest_color: Color
var _tween: Tween
## False = only the arena border (Juan: no grid floor in the pixel art look).
var show_lines: bool = true:
	set(value):
		show_lines = value
		_material.set_shader_parameter(&"lines_visible", 1.0 if value else 0.0)


## Every grid blends to a stage's colors (1-3).
static func set_stage_all(stage: int) -> void:
	for grid: NeonGrid in _grids:
		grid.set_stage(stage)


## Sends a ripple from `at` (global) to every grid that covers it.
static func ripple(at: Vector2, strength: float = 1.0) -> void:
	for grid: NeonGrid in _grids:
		if grid.visible and grid.is_inside_tree():
			grid._add_ripple(at, strength)


func _enter_tree() -> void:
	_grids.append(self)


func _exit_tree() -> void:
	_grids.erase(self)


func _ready() -> void:
	var palette: NeonPalette = NeonPalette.current()
	_material.shader = SHADER
	material = _material
	_material.set_shader_parameter(&"ripple_life", RIPPLE_LIFE)
	_material.set_shader_parameter(&"glow_energy", palette.glow_energy)
	var stage: NeonStageColors = palette.get_stage(1)
	_set_colors(stage.grid, stage.border)
	z_index = -10
	set_process(false)


## Local rectangle the grid covers and the distance between lines.
func set_area(area: Rect2, step: float) -> void:
	_area = area
	_material.set_shader_parameter(&"step_size", step)
	_material.set_shader_parameter(&"area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	queue_redraw()


## Blends to the colors of a stage (1-3).
func set_stage(stage: int) -> void:
	var colors: NeonStageColors = NeonPalette.current().get_stage(stage)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_blend_colors.bind(_grid_color, _crest_color, colors.grid, colors.border), 0.0, 1.0, STAGE_BLEND_TIME)


func _draw() -> void:
	draw_rect(_area, Color.WHITE)


func _process(delta: float) -> void:
	var i: int = _ripple_data.size() - 1
	while i >= 0:
		var r: Vector4 = _ripple_data[i]
		r.z += delta
		if r.z >= RIPPLE_LIFE:
			_ripple_data.remove_at(i)
		else:
			_ripple_data[i] = r
		i -= 1
	_push_ripples()
	if _ripple_data.is_empty():
		set_process(false)


func _add_ripple(at: Vector2, strength: float) -> void:
	if _ripple_data.size() >= MAX_RIPPLES:
		_ripple_data.remove_at(0)
	var local: Vector2 = to_local(at)
	_ripple_data.append(Vector4(local.x, local.y, 0.0, strength))
	set_process(true)


func _push_ripples() -> void:
	_ripples.resize(MAX_RIPPLES)
	for i: int in MAX_RIPPLES:
		_ripples[i] = _ripple_data[i] if i < _ripple_data.size() else Vector4.ZERO
	_material.set_shader_parameter(&"ripples", _ripples)
	_material.set_shader_parameter(&"ripple_count", _ripple_data.size())


func _blend_colors(t: float, from_grid: Color, from_crest: Color, to_grid: Color, to_crest: Color) -> void:
	_set_colors(from_grid.lerp(to_grid, t), from_crest.lerp(to_crest, t))


func _set_colors(grid: Color, crest: Color) -> void:
	_grid_color = grid
	_crest_color = crest
	_material.set_shader_parameter(&"grid_color", grid)
	_material.set_shader_parameter(&"crest_color", crest)
