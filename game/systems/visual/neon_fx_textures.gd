class_name NeonFxTextures
extends RefCounted
## Textures and particle materials shared by every NeonFx emitter. Built once
## in code (no image files) and cached, so all emitters share them.

static var _dot: Texture2D
static var _disc: Texture2D
static var _streak: Texture2D
static var _explosion: ParticleProcessMaterial
static var _spark: ParticleProcessMaterial
static var _trail: ParticleProcessMaterial


## Soft round dot (16x16), white: the emitter's modulate gives the color.
static func dot() -> Texture2D:
	if _dot == null:
		_dot = _radial(16)
	return _dot


## Plain white circle with a smooth edge. Many of these in a row are one draw call; draw_circle is
## one call each, and calls are what a phone browser pays for.
static func disc() -> Texture2D:
	if _disc == null:
		const SIZE: int = 32
		var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		for y: int in SIZE:
			for x: int in SIZE:
				var edge: float = SIZE * 0.5 - Vector2(x + 0.5 - SIZE * 0.5, y + 0.5 - SIZE * 0.5).length()
				image.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(edge + 0.5, 0.0, 1.0)))
		_disc = ImageTexture.create_from_image(image)
	return _disc


## Draws disc() on `canvas` (inside its _draw) like draw_circle.
static func draw_disc(canvas: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	canvas.draw_texture_rect(disc(), Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, color)


## Thin bright line (4x20) for sparks that stretch along their velocity.
static func streak() -> Texture2D:
	if _streak == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.width = 4
		texture.height = 20
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(0.5, 0.0)
		_streak = texture
	return _streak


static func explosion_material() -> ParticleProcessMaterial:
	if _explosion == null:
		var m := _base_material()
		m.spread = 180.0
		m.initial_velocity_min = 120.0
		m.initial_velocity_max = 420.0
		m.damping_min = 380.0
		m.damping_max = 600.0
		m.scale_min = 0.6
		m.scale_max = 1.4
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		m.emission_sphere_radius = 6.0
		_explosion = m
	return _explosion


static func spark_material() -> ParticleProcessMaterial:
	if _spark == null:
		var m := _base_material()
		m.direction = Vector3(1.0, 0.0, 0.0)
		m.spread = 55.0
		m.initial_velocity_min = 140.0
		m.initial_velocity_max = 320.0
		m.damping_min = 500.0
		m.damping_max = 800.0
		m.scale_min = 0.4
		m.scale_max = 0.8
		_spark = m
	return _spark


static func trail_material() -> ParticleProcessMaterial:
	if _trail == null:
		var m := ParticleProcessMaterial.new()
		m.particle_flag_disable_z = true
		m.gravity = Vector3.ZERO
		m.direction = Vector3(-1.0, 0.0, 0.0)
		m.spread = 12.0
		m.initial_velocity_min = 20.0
		m.initial_velocity_max = 60.0
		m.scale_min = 0.5
		m.scale_max = 0.9
		m.scale_curve = _fade_curve()
		m.color_ramp = _fade_ramp()
		_trail = m
	return _trail


static func _base_material() -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.particle_flag_disable_z = true
	m.particle_flag_align_y = true
	m.gravity = Vector3.ZERO
	m.direction = Vector3(1.0, 0.0, 0.0)
	m.scale_curve = _fade_curve()
	m.color_ramp = _fade_ramp()
	return m


static func _fade_curve() -> CurveTexture:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.1))
	var texture := CurveTexture.new()
	texture.curve = curve
	return texture


static func _fade_ramp() -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture := GradientTexture1D.new()
	texture.gradient = gradient
	return texture


static func _radial(size: int) -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = size
	texture.height = size
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	return texture
