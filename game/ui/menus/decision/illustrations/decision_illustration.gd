class_name DecisionIllustration
extends Node2D
## Animated scene behind a decision event (Slay the Spire style), drawn by code
## in neon vector style: dark fills, bright outlines, glow made of a few
## wider transparent passes. No hand-drawn art.
##
## The DecisionScreen instantiates DecisionEventData.illustration (or the
## generic one), adds it behind its panel and calls setup(). A subclass:
##   _build()       once, after setup: precompute shapes, add particles
##   _draw_scene()  every frame, in design space: (0, 0) is the center of the
##                  free area left of the panel, DESIGN_SIZE fits inside it
##   _on_react(i)   optional, when the player picks choice i
## `time` counts seconds since it opened (it runs while the game is paused).

const BACKDROP_SHADER: Shader = preload("res://ui/menus/decision/illustrations/nebula_backdrop.gdshader")
## The box every scene is drawn in, scaled to fit the free area.
const DESIGN_SIZE: Vector2 = Vector2(860.0, 900.0)
## The central palette (another branch); read by path so this works without it.
const PALETTE_PATH: String = "res://data/visual/neon_palette.tres"

## Event color: the scene's main neon.
var accent: Color = Color(1.0, 0.3, 0.9)
## Palette colors (defaults match NeonPalette's).
var primary: Color = Color(0.2, 0.9, 1.0)
var secondary: Color = Color(1.0, 0.25, 0.85)
var gold: Color = Color(1.0, 0.82, 0.25)
var danger: Color = Color(1.0, 0.2, 0.3)
var heal: Color = Color(0.3, 1.0, 0.55)
var deep: Color = Color(0.02, 0.02, 0.06)
## Dark inside of shapes.
var hull: Color = Color(0.03, 0.045, 0.1)
var ink: Color = Color(0.008, 0.01, 0.03)

var time: float = 0.0
## 1.0 right after a choice, fades to 0 in about a second.
var reaction: float = 0.0
var area: Rect2 = Rect2(Vector2.ZERO, DESIGN_SIZE)
## Design units to pixels.
var unit: float = 1.0
var rng := RandomNumberGenerator.new()
## Particles behind the drawing and in front of it, in design space.
var back_stage: Node2D
var front_stage: Node2D

var _origin: Transform2D = Transform2D.IDENTITY
var _font: Font = ThemeDB.fallback_font
static var _dot_texture: Texture2D


## `art_area`: the free part of the screen (left of the panel), in pixels.
func setup(event: DecisionEventData, art_area: Rect2, viewport_size: Vector2) -> void:
	if event != null:
		accent = event.color
		rng.seed = hash(event.id)
	_read_palette()
	area = art_area
	unit = minf(area.size.x / DESIGN_SIZE.x, area.size.y / DESIGN_SIZE.y)
	_origin = Transform2D(0.0, Vector2(unit, unit), 0.0, area.get_center())
	_add_backdrop(viewport_size)
	back_stage = _make_stage(true)
	front_stage = _make_stage(false)
	_build()


## Called by the screen when the player picks a choice.
func react(choice_index: int) -> void:
	reaction = 1.0
	_on_react(choice_index)


func _process(delta: float) -> void:
	time += delta
	reaction = move_toward(reaction, 0.0, delta)
	_animate(delta)
	queue_redraw()


func _draw() -> void:
	draw_set_transform_matrix(_origin)
	_draw_scene()


# --- For subclasses -----------------------------------------------------------

func _build() -> void:
	pass


func _animate(_delta: float) -> void:
	pass


func _draw_scene() -> void:
	pass


func _on_react(_choice_index: int) -> void:
	pass


## 0 -> 1 between `delay` and `delay + duration` seconds, eased out.
func intro(delay: float, duration: float) -> float:
	var t: float = clampf((time - delay) / duration, 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)


## Draws from now on at `pos`, turned and scaled (design space).
func push(pos: Vector2, rotation_angle: float = 0.0, scale_by: Vector2 = Vector2.ONE) -> void:
	draw_set_transform_matrix(_origin * Transform2D(rotation_angle, scale_by, 0.0, pos))


## Back to plain design space.
func pop() -> void:
	draw_set_transform_matrix(_origin)


## Neon line: a wide faint halo, a mid glow, the line and a white-hot core.
func glow_line(points: PackedVector2Array, color: Color, width: float = 3.0, closed: bool = false) -> void:
	if points.size() < 2:
		return
	if closed:
		points = points.duplicate()
		points.append(points[0])
	draw_polyline(points, Color(color, color.a * 0.1), width * 5.0, true)
	draw_polyline(points, Color(color, color.a * 0.28), width * 2.4, true)
	draw_polyline(points, color, width, true)
	draw_polyline(points, Color(color.lerp(Color.WHITE, 0.6), color.a * 0.9), maxf(width * 0.35, 1.0), true)


## Dark filled shape with a neon outline.
## `fill` defaults to `hull`; pass Color.TRANSPARENT for none.
func neon_shape(points: PackedVector2Array, color: Color, width: float = 3.0, fill: Color = Color(0.0, 0.0, 0.0, -1.0)) -> void:
	var inside: Color = hull if fill.a < 0.0 else fill
	if inside.a > 0.0:
		draw_colored_polygon(points, inside)
	glow_line(points, color, width, true)


func glow_dot(pos: Vector2, radius: float, color: Color) -> void:
	draw_circle(pos, radius * 3.2, Color(color, color.a * 0.07))
	draw_circle(pos, radius * 1.8, Color(color, color.a * 0.22))
	draw_circle(pos, radius, color)
	draw_circle(pos, radius * 0.45, Color(1.0, 1.0, 1.0, color.a * 0.9))


func glow_arc(center: Vector2, radius: float, from: float, to: float, color: Color, width: float = 3.0) -> void:
	glow_line(arc_points(center, radius, radius, from, to), color, width)


## Points of an ellipse arc (rotated by `turn`).
func arc_points(center: Vector2, rx: float, ry: float, from: float = 0.0, to: float = TAU, turn: float = 0.0, steps: int = 0) -> PackedVector2Array:
	var count: int = steps if steps > 0 else maxi(8, int(absf(to - from) * maxf(rx, ry) / 12.0))
	var points := PackedVector2Array()
	points.resize(count + 1)
	for i: int in count + 1:
		var angle: float = lerpf(from, to, float(i) / float(count))
		points[i] = center + Vector2(cos(angle) * rx, sin(angle) * ry).rotated(turn)
	return points


## A cone of light from `apex` (bright) to `base_a`-`base_b` (transparent).
func light_cone(apex: Vector2, base_a: Vector2, base_b: Vector2, color: Color) -> void:
	draw_polygon(PackedVector2Array([apex, base_a, base_b]),
			PackedColorArray([color, Color(color, 0.0), Color(color, 0.0)]))


func text(pos: Vector2, value: String, size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, box_width: float = 600.0) -> void:
	var x: float = pos.x - box_width * 0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else pos.x
	var at := Vector2(x, pos.y)
	draw_string_outline(_font, at, value, align, box_width, size, 10, Color(color, color.a * 0.12))
	draw_string_outline(_font, at, value, align, box_width, size, 4, Color(color, color.a * 0.3))
	draw_string(_font, at, value, align, box_width, size, color)


## A soft glowing particle emitter in `stage` (back_stage or front_stage).
func add_particles(stage: Node2D, pos: Vector2, amount: int, lifetime: float, color: Color) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.position = pos
	particles.amount = PerformanceProfile.particles(amount)
	particles.lifetime = lifetime
	particles.preprocess = lifetime
	particles.texture = _get_dot_texture()
	particles.color = color
	particles.scale_amount_min = 0.15
	particles.scale_amount_max = 0.4
	particles.gravity = Vector2.ZERO
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	fade.add_point(0.2, Color.WHITE)
	fade.add_point(0.7, Color(1.0, 1.0, 1.0, 0.7))
	particles.color_ramp = fade
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	particles.material = additive
	stage.add_child(particles)
	return particles


## Deterministic noise in -1..1 (flicker, glitches).
func flicker(seed_value: float, speed: float = 10.0) -> float:
	var t: float = time * speed + seed_value * 17.3
	return sin(t) * 0.5 + sin(t * 2.71 + 1.3) * 0.3 + sin(t * 7.13 + 4.1) * 0.2


# --- Internals ----------------------------------------------------------------

func _read_palette() -> void:
	if not ResourceLoader.exists(PALETTE_PATH):
		return
	var palette: Resource = load(PALETTE_PATH)
	if palette == null:
		return
	primary = _palette_color(palette, &"primary", primary)
	secondary = _palette_color(palette, &"secondary", secondary)
	gold = _palette_color(palette, &"accent", gold)
	danger = _palette_color(palette, &"danger", danger)
	heal = _palette_color(palette, &"heal", heal)
	deep = _palette_color(palette, &"background", deep)


func _palette_color(palette: Resource, key: StringName, fallback: Color) -> Color:
	var value: Variant = palette.get(key)
	return value if value is Color else fallback


func _add_backdrop(viewport_size: Vector2) -> void:
	var backdrop := ColorRect.new()
	backdrop.name = &"Backdrop"
	backdrop.size = viewport_size
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.show_behind_parent = true
	var shader := ShaderMaterial.new()
	shader.shader = BACKDROP_SHADER
	shader.set_shader_parameter(&"tint", accent)
	shader.set_shader_parameter(&"second_tint", Color(primary.darkened(0.5)))
	shader.set_shader_parameter(&"deep", deep.darkened(0.3))
	shader.set_shader_parameter(&"focus_uv", area.get_center() / viewport_size)
	shader.set_shader_parameter(&"aspect", viewport_size.x / viewport_size.y)
	shader.set_shader_parameter(&"seed", float(rng.seed % 1000) * 0.37)
	backdrop.material = shader
	add_child(backdrop)


func _make_stage(behind: bool) -> Node2D:
	var stage := Node2D.new()
	stage.name = &"BackStage" if behind else &"FrontStage"
	stage.show_behind_parent = behind
	stage.position = area.get_center()
	stage.scale = Vector2(unit, unit)
	add_child(stage)
	return stage


static func _get_dot_texture() -> Texture2D:
	if _dot_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color.WHITE)
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		gradient.add_point(0.35, Color(1.0, 1.0, 1.0, 0.6))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(0.5, 0.0)
		texture.width = 32
		texture.height = 32
		_dot_texture = texture
	return _dot_texture
