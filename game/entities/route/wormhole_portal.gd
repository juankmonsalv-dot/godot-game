class_name WormholePortal
extends RoutePortal
## The way to the next stage after a boss (Juan, 2026-12-27): unlike the gates on the walls, one
## huge sphere in the open that bends the space around it and shows the next stage's real backdrop
## turning inside. It pulls the ship in once it comes close, weaker than the engines, so the player
## can always fly away; like any portal it does nothing until the ship has been outside it.
## RouteDirector.choose_wormhole opens it and plays the trip (swallow, dissolve).

const SHADER: Shader = preload("res://entities/route/wormhole.gdshader")
## Half-size of the drawn square, in radii: how far the bent space reaches.
const EXTENT: float = 2.4
## The ship is taken when it gets this close, in radii.
const MOUTH: float = 0.45
const OPEN_TIME: float = 1.2

## Reach of the pull (radii) and its strength next to the mouth (px/s; the slowest ship flies faster).
@export var pull_reach: float = 2.2
@export var pull_speed: float = 150.0

## Scenery of the next stage; the wormhole owns it. Null = an empty sky.
var preview: BackdropPreview
var caption: String = ""
## 0 = sphere in the arena, 1 = it covers the whole screen (RouteDirector's trip).
var expand: float = 0.0

var _material := ShaderMaterial.new()
var _lens := Sprite2D.new()


func _init() -> void:
	radius = 170.0


func _ready() -> void:
	_material.shader = SHADER
	_material.set_shader_parameter(&"extent", EXTENT)
	if preview != null:
		add_child(preview)
		_material.set_shader_parameter(&"beyond", preview.get_texture())
		_material.set_shader_parameter(&"beyond_size", Vector2(BackdropPreview.SIZE))
		_material.set_shader_parameter(&"focus", preview.focus)
		_material.set_shader_parameter(&"painted", preview.painted)
	var white: Image = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	_lens.texture = ImageTexture.create_from_image(white)
	_lens.material = _material
	add_child(_lens)
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_constant_override(&"outline_size", 6)
	_label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(420.0, 56.0)
	_label.position = Vector2(-210.0, radius * 0.5)
	add_child(_label)
	refresh()
	_update_lens()


func refresh() -> void:
	if _label == null:
		return
	_label.text = node.quest_text if _is_quest() and node.quest_text != "" else caption
	_label.modulate = _color().lightened(0.3)
	var rim: Color = _color()
	_material.set_shader_parameter(&"rim_color", Vector3(rim.r, rim.g, rim.b))


func _color() -> Color:
	if node != null and node.quest_tag == RunMap.ENTRY_TAG:
		return RIFT_COLOR
	return Color(0.45, 0.8, 1.0)


func _process(delta: float) -> void:
	_time += delta
	_appear = minf(1.0, _appear + delta / OPEN_TIME)
	is_armed = _time >= OPEN_TIME
	_label.modulate.a = _appear * (1.0 - expand)
	_update_lens()
	if _used or decorative or not is_instance_valid(target):
		return
	var away: float = target.global_position.distance_to(global_position) / radius
	if away > 1.0:
		is_clear = true
	if not is_armed or not is_clear or away >= pull_reach:
		return
	if away <= MOUTH:
		_used = true
		entered.emit(self)
		return
	var pull: float = pull_speed * (1.0 - away / pull_reach)
	target.global_position = target.global_position.move_toward(global_position, pull * delta)


## Radius on show: grows when it opens, breathes, covers the screen at the end of the trip.
func get_drawn_radius() -> float:
	var breath: float = 1.0 + 0.012 * sin(_time * 3.0)
	return maxf(1.0, radius * _ease(_appear) * breath * lerpf(1.0, 9.0, expand * expand))


func _update_lens() -> void:
	var drawn: float = get_drawn_radius()
	_lens.scale = Vector2.ONE * drawn * EXTENT * 2.0
	_material.set_shader_parameter(&"clock", _time)
	_material.set_shader_parameter(&"expand", expand)
	var zoom: float = get_viewport().canvas_transform.get_scale().x
	_material.set_shader_parameter(&"texel", PixelArt.BACKDROP_PIXEL / (drawn * zoom))
	_material.set_shader_parameter(&"screen_radius",
			Vector2.ONE * drawn * zoom / get_viewport().get_visible_rect().size)
