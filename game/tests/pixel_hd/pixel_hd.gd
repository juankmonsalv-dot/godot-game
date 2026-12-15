extends Node2D
## Pixel art "hi-bit" test room (issue #67). Not part of the game: the game keeps the neon vector look.
##
## The world is drawn at 960×540 inside a SubViewport and scaled by a whole number (×2 at 1080p)
## with nearest filtering, so every game pixel is a clean square. Glow, exhaust, bullets and sparks
## are drawn on top at full screen resolution. Ships are baked by code (pixel_baker.gd).
##
## Controls:
##   WASD move · mouse aim · left click shoot
##   1 = free rotation on the pixel grid · 2 = 16 baked directions · 3 = 32 baked directions
##   4 = free rotation at full resolution · Tab = next mode
##   G = glow on/off · I = close-up on/off · H = hide help · F = full screen · Esc = leave full screen / quit
## Capture mode (screenshots and GIF frames for the PR):
##   godot --path game --resolution 1920x1080 res://tests/pixel_hd/pixel_hd.tscn -- --capture=/abs/dir

const Baker := preload("res://tests/pixel_hd/pixel_baker.gd")
const Designs := preload("res://tests/pixel_hd/pixel_designs.gd")
const Backdrop := preload("res://tests/pixel_hd/pixel_backdrop.gd")
const NEBULA_SHADER := preload("res://tests/pixel_hd/nebula.gdshader")
const FLASH_SHADER := preload("res://tests/pixel_hd/flash.gdshader")
const VIEW_SHADER := preload("res://tests/pixel_hd/pixel_view.gdshader")

const LOW_RES := Vector2i(960, 540)
const PLAYER_SIZE: int = 64
const PLAYER_SPEED: float = 230.0
const BULLET_SPEED: float = 560.0
const FIRE_DELAY: float = 0.11
const CAPTURE_DT: float = 1.0 / 30.0

enum Mode { FREE, DIR16, DIR32, FREE_HIRES }
enum Brain { CHASER, SNIPER, BULWARK, MINE }

const MODE_NAMES: Array[String] = [
	"1 · Rotación libre en la rejilla de píxeles",
	"2 · 16 direcciones prehorneadas",
	"3 · 32 direcciones prehorneadas",
	"4 · Rotación libre a resolución completa",
]
const MODE_NOTES: Array[String] = [
	"Se gira el sprite dentro de la imagen de 960×540: los píxeles se reacomodan y 'bailan', y la luz gira con la nave.",
	"Un dibujo cada 22,5°, con la luz siempre arriba-izquierda. Nítido, pero se notan los saltos al apuntar.",
	"Un dibujo cada 11,25°: casi fluido y con la luz siempre bien. El doble de dibujos que retocar a mano.",
	"El sprite gira encima a 1920×1080: suave, pero sus píxeles quedan torcidos y no casan con el resto (mezcla de píxeles).",
]


## One ship: baked frames, a sprite in the pixel world and one in the full-resolution layer.
class PixelShip:
	extends RefCounted
	var design: Dictionary
	var size: int
	var brain: int
	var frames: Dictionary = {}  # directions (1, 16 or 32) -> Array[Texture2D]; 1 = pointing up
	var sprite: Sprite2D
	var hires: Sprite2D
	var position := Vector2.ZERO
	var velocity := Vector2.ZERO
	var facing: float = -PI * 0.5
	var hp: int = 3
	var flash: float = 0.0
	var dead_time: float = 0.0
	var cooldown: float = 0.0
	var phase: float = 0.0

	func alive() -> bool:
		return dead_time <= 0.0

	func radius() -> float:
		return size * 0.38

	## Shows the ship as the given mode draws it.
	func apply(mode: int) -> void:
		var visible: bool = alive()
		sprite.position = position.round()
		hires.position = position
		match mode:
			Mode.FREE:
				sprite.texture = frames[1][0]
				sprite.rotation = facing + PI * 0.5
			Mode.DIR16, Mode.DIR32:
				var count: int = 16 if mode == Mode.DIR16 else 32
				sprite.texture = frames[count][wrapi(roundi(facing / TAU * count), 0, count)]
				sprite.rotation = 0.0
			Mode.FREE_HIRES:
				hires.texture = frames[1][0]
				hires.rotation = facing + PI * 0.5
		sprite.visible = visible and mode != Mode.FREE_HIRES
		hires.visible = visible and mode == Mode.FREE_HIRES
		(sprite.material as ShaderMaterial).set_shader_parameter(&"flash", flash)
		hires.modulate = Color.WHITE * (1.0 + flash * 3.0)


var _mode: Mode = Mode.FREE_HIRES
var _scale: int = 1
var _rng := RandomNumberGenerator.new()
var _sub: SubViewport
var _camera: Camera2D
var _world: Node2D
var _screen: Node2D
var _overlay: Node2D
var _fx: Node2D
var _nebula: ShaderMaterial
var _environment: Environment
var _hud: Label
var _inset: Sprite2D
var _inset_frame: Panel
var _show_help: bool = true
var _show_inset: bool = true
var _player: PixelShip
var _enemies: Array[PixelShip] = []
var _bullets: Array[Dictionary] = []  # pos, vel, life, color, enemy
var _particles: Array[Dictionary] = []  # pos, vel, life, max, size, color
var _rings: Array[Dictionary] = []  # pos, life, max, color
var _fire_cooldown: float = 0.0
var _bake_ms: int = 0
var _bake_frames: int = 0
var _glow_texture: GradientTexture2D
var _capturing: bool = false
var _auto_move := Vector2.ZERO
var _auto_aim: float = NAN
var _auto_fire: bool = false
var _srgb_table := PackedByteArray()


func _ready() -> void:
	_rng.seed = 67
	var root: Window = get_tree().root
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.use_hdr_2d = true
	root.size_changed.connect(_layout)
	_environment = _make_environment()
	var world_environment := WorldEnvironment.new()
	world_environment.environment = _environment
	add_child(world_environment)
	RenderingServer.set_default_clear_color(Color.BLACK)
	_glow_texture = _make_glow_texture()
	_build_pixel_world()
	_build_screen()
	_build_hud()
	var started: int = Time.get_ticks_msec()
	_spawn_ships()
	_bake_ms = Time.get_ticks_msec() - started
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_capture_all(arg.trim_prefix("--capture="))
			_layout()
			return
	if DisplayServer.screen_get_size().x >= LOW_RES.x * 2:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_layout()


func _make_environment() -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0  # only the HDR effects glow: the pixel art stays crisp
	env.glow_hdr_scale = 2.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 1.0)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.6)
	env.set_glow_level(4, 0.3)
	return env


func _make_glow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.35, Color(1, 1, 1, 0.45))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	return texture


# --- Pixel world (960×540) ---------------------------------------------------------------------

func _build_pixel_world() -> void:
	_sub = SubViewport.new()
	_sub.size = LOW_RES
	_sub.disable_3d = true
	_sub.use_hdr_2d = false  # plain sRGB picture; only the main screen is HDR (for the glow)
	_sub.snap_2d_transforms_to_pixel = true
	_sub.snap_2d_vertices_to_pixel = true
	_sub.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_sub)

	# Nebula: a shader drawn behind everything, one fragment per game pixel.
	var back := CanvasLayer.new()
	back.layer = -10
	_sub.add_child(back)
	var nebula := ColorRect.new()
	nebula.size = Vector2(LOW_RES)
	_nebula = ShaderMaterial.new()
	_nebula.shader = NEBULA_SHADER
	nebula.material = _nebula
	back.add_child(nebula)

	_add_parallax(Backdrop.stars(LOW_RES, 420, 1, false), 0.08, LOW_RES)
	_add_parallax(Backdrop.stars(LOW_RES, 110, 2, true), 0.16, LOW_RES)
	var planet := _add_parallax(Backdrop.planet(96), 0.22, Vector2i(2600, 1700))
	planet.get_child(0).position = Vector2(700, 90)
	var rocks := _make_parallax(0.5, Vector2i(1500, 1000))
	for i: int in 9:
		var rock := Sprite2D.new()
		var size: int = _rng.randi_range(10, 34)
		rock.texture = ImageTexture.create_from_image(Baker.bake(Backdrop.asteroid_design(100 + i), size, _rng.randf() * TAU))
		rock.position = Vector2(_rng.randf_range(0, 1500), _rng.randf_range(0, 1000))
		rock.modulate = Color(0.55, 0.55, 0.7)
		rocks.add_child(rock)

	_world = Node2D.new()
	_sub.add_child(_world)
	for i: int in 6:  # near rocks, on the same layer as the ships
		var rock := Sprite2D.new()
		rock.texture = ImageTexture.create_from_image(Baker.bake(Backdrop.asteroid_design(200 + i), _rng.randi_range(24, 44), _rng.randf() * TAU))
		rock.position = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(260, 700)
		_world.add_child(rock)
	_camera = Camera2D.new()
	_sub.add_child(_camera)
	_camera.make_current()


func _make_parallax(factor: float, repeat: Vector2i) -> Parallax2D:
	var layer := Parallax2D.new()
	layer.scroll_scale = Vector2(factor, factor)
	layer.repeat_size = Vector2(repeat)
	layer.repeat_times = 3
	_sub.add_child(layer)
	return layer


func _add_parallax(image: Image, factor: float, repeat: Vector2i) -> Parallax2D:
	var layer := _make_parallax(factor, repeat)
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(image)
	sprite.centered = false
	layer.add_child(sprite)
	return layer


# --- Screen: the scaled pixel world plus the full-resolution layer ------------------------------

func _build_screen() -> void:
	_screen = Node2D.new()
	add_child(_screen)
	var view := Sprite2D.new()
	view.texture = _sub.get_texture()
	view.centered = false
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var colour_fix := ShaderMaterial.new()
	colour_fix.shader = VIEW_SHADER
	view.material = colour_fix
	_screen.add_child(view)
	_overlay = Node2D.new()
	_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_screen.add_child(_overlay)
	_fx = Node2D.new()
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fx.material = additive
	_fx.z_index = 1
	_fx.draw.connect(_draw_fx)
	_overlay.add_child(_fx)


func _layout() -> void:
	var window: Vector2i = get_viewport().get_visible_rect().size
	_scale = maxi(1, mini(window.x / LOW_RES.x, window.y / LOW_RES.y))
	_screen.scale = Vector2(_scale, _scale)
	_screen.position = ((window - LOW_RES * _scale) / 2).max(Vector2i.ZERO)
	_inset_frame.position = Vector2(window) - _inset_frame.size - Vector2(24, 24)
	_inset.position = _inset_frame.position + _inset_frame.size * 0.5


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_hud = Label.new()
	_hud.position = Vector2(24, 18)
	_hud.add_theme_font_size_override(&"font_size", 20)
	_hud.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_hud.add_theme_constant_override(&"outline_size", 6)
	layer.add_child(_hud)
	_inset_frame = Panel.new()
	_inset_frame.size = Vector2(336, 336)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.02, 0.06)
	style.border_color = Color("#5ff6ff")
	style.set_border_width_all(2)
	_inset_frame.add_theme_stylebox_override(&"panel", style)
	_inset_frame.clip_contents = true
	layer.add_child(_inset_frame)
	_inset = Sprite2D.new()
	_inset.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_inset.scale = Vector2(4, 4)
	layer.add_child(_inset)


# --- Ships -------------------------------------------------------------------------------------

func _spawn_ships() -> void:
	_player = _make_ship(Designs.player(), PLAYER_SIZE, -1)
	var roster: Array = [
		[Designs.chaser(), 32, Brain.CHASER], [Designs.chaser(), 32, Brain.CHASER],
		[Designs.sniper(), 40, Brain.SNIPER], [Designs.bulwark(), 48, Brain.BULWARK],
		[Designs.mine(), 32, Brain.MINE], [Designs.mine(), 32, Brain.MINE],
	]
	var looks: Dictionary = {}  # same design shares its frames
	for entry: Array in roster:
		var design: Dictionary = entry[0]
		var ship: PixelShip
		if looks.has(design.name):
			ship = _make_ship(design, entry[1], entry[2], looks[design.name])
		else:
			ship = _make_ship(design, entry[1], entry[2])
			looks[design.name] = ship.frames
		ship.position = Vector2.from_angle(TAU * _enemies.size() / roster.size()) * _rng.randf_range(170, 260)
		ship.phase = _rng.randf() * TAU
		_enemies.append(ship)


func _make_ship(design: Dictionary, size: int, brain: int, frames: Dictionary = {}) -> PixelShip:
	var ship := PixelShip.new()
	ship.design = design
	ship.size = size
	ship.brain = brain
	if frames.is_empty():
		frames[1] = [ImageTexture.create_from_image(Baker.bake(design, size, -PI * 0.5))]
		for count: int in [16, 32]:
			var list: Array = []
			for i: int in count:
				list.append(ImageTexture.create_from_image(Baker.bake(design, size, TAU * i / count)))
			frames[count] = list
		_bake_frames += 49
	ship.frames = frames
	ship.sprite = Sprite2D.new()
	ship.sprite.material = _flash_material()
	_world.add_child(ship.sprite)
	ship.hires = Sprite2D.new()
	ship.hires.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# No custom shader here: on the HDR main screen it would skip the sRGB step and darken the
	# sprite. The flash is an over-bright modulate instead (HDR allows colours above 1).
	_overlay.add_child(ship.hires)
	if brain < 0:  # the player is drawn above the enemies
		ship.sprite.z_index = 1
	return ship


func _flash_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FLASH_SHADER
	return material


# --- Update ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not _capturing:
		_step(delta)


func _step(dt: float) -> void:
	_move_player(dt)
	for enemy: PixelShip in _enemies:
		_think(enemy, dt)
	_move_bullets(dt)
	_emit_exhaust(_player, dt)
	for enemy: PixelShip in _enemies:
		if enemy.alive():
			_emit_exhaust(enemy, dt)
	_age_fx(dt)
	_camera.position = _player.position.round()
	_overlay.position = Vector2(LOW_RES) * 0.5 - _camera.position
	_nebula.set_shader_parameter(&"scroll", _camera.position * 0.04)
	_player.apply(_mode)
	for enemy: PixelShip in _enemies:
		enemy.apply(_mode)
	_fx.queue_redraw()
	_update_inset()
	_update_hud()


func _move_player(dt: float) -> void:
	var input := _auto_move
	if not _capturing:
		input = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	_player.velocity = _player.velocity.lerp(input * PLAYER_SPEED, minf(1.0, dt * 10.0))
	_player.position += _player.velocity * dt
	if _capturing:
		if not is_nan(_auto_aim):
			_player.facing = _auto_aim
	else:
		var mouse: Vector2 = get_viewport().get_mouse_position()
		var target: Vector2 = (mouse - _screen.position) / _scale - Vector2(LOW_RES) * 0.5 + _camera.position
		if target.distance_to(_player.position) > 4.0:
			_player.facing = (target - _player.position).angle()
	_player.flash = maxf(0.0, _player.flash - dt * 6.0)
	_fire_cooldown -= dt
	var firing: bool = _auto_fire if _capturing else Input.is_action_pressed(&"shoot")
	if firing and _fire_cooldown <= 0.0:
		_fire_cooldown = FIRE_DELAY
		var forward := Vector2.from_angle(_player.facing)
		for side: float in [-1.0, 1.0]:
			var muzzle: Vector2 = _player.position + forward * 26.0 + forward.orthogonal() * side * 6.0
			_bullets.append({"pos": muzzle, "vel": forward * BULLET_SPEED + _player.velocity * 0.3, "life": 1.4,
					"color": Color(0.4, 1.8, 2.1), "enemy": false})
			_spawn_particles(muzzle, forward, 2, 90.0, Color(0.6, 2.2, 2.6), 0.12, 2.0)


func _think(enemy: PixelShip, dt: float) -> void:
	enemy.flash = maxf(0.0, enemy.flash - dt * 6.0)
	if not enemy.alive():
		enemy.dead_time -= dt
		if enemy.dead_time <= 0.0:
			enemy.hp = 3 if enemy.brain != Brain.BULWARK else 8
			enemy.position = _player.position + Vector2.from_angle(_rng.randf() * TAU) * 520.0
			enemy.velocity = Vector2.ZERO
		return
	enemy.phase += dt
	var to_player: Vector2 = _player.position - enemy.position
	var distance: float = to_player.length()
	var direction: Vector2 = to_player / maxf(distance, 0.001)
	var desired := Vector2.ZERO
	match enemy.brain:
		Brain.CHASER:  # swoops around the player, always facing where it flies
			desired = (direction.rotated(0.9 * sin(enemy.phase * 0.7)) * 150.0)
			if distance < 70.0:
				desired = direction.orthogonal() * 170.0
			enemy.velocity = enemy.velocity.lerp(desired, minf(1.0, dt * 2.0))
			enemy.facing = enemy.velocity.angle()
		Brain.SNIPER:  # keeps its distance, strafes and fires slow shots
			desired = direction * (distance - 230.0) * 0.8 + direction.orthogonal() * 60.0 * sin(enemy.phase * 0.5)
			enemy.velocity = enemy.velocity.lerp(desired.limit_length(90.0), minf(1.0, dt * 2.0))
			enemy.facing = rotate_toward(enemy.facing, direction.angle(), dt * 2.5)
			enemy.cooldown -= dt
			if enemy.cooldown <= 0.0 and distance < 420.0:
				enemy.cooldown = 1.8
				var forward := Vector2.from_angle(enemy.facing)
				_bullets.append({"pos": enemy.position + forward * 22.0, "vel": forward * 170.0, "life": 3.0,
						"color": Color(3.0, 0.6, 2.4), "enemy": true})
		Brain.BULWARK:  # slow, turns heavily
			desired = direction * clampf(distance - 140.0, -40.0, 50.0)
			enemy.velocity = enemy.velocity.lerp(desired, minf(1.0, dt))
			enemy.facing = rotate_toward(enemy.facing, direction.angle(), dt * 0.9)
		Brain.MINE:  # drifts and spins
			desired = direction * 25.0 + Vector2.from_angle(enemy.phase * 0.3) * 20.0
			enemy.velocity = enemy.velocity.lerp(desired, minf(1.0, dt))
			enemy.facing += dt * 0.8
	enemy.position += enemy.velocity * dt


func _move_bullets(dt: float) -> void:
	for i: int in range(_bullets.size() - 1, -1, -1):
		var bullet: Dictionary = _bullets[i]
		bullet.pos += bullet.vel * dt
		bullet.life -= dt
		var hit: bool = false
		if not bullet.enemy:
			for enemy: PixelShip in _enemies:
				if enemy.alive() and enemy.position.distance_to(bullet.pos) < enemy.radius():
					_hit(enemy, bullet)
					hit = true
					break
		if hit or bullet.life <= 0.0:
			_bullets.remove_at(i)


func _hit(enemy: PixelShip, bullet: Dictionary) -> void:
	enemy.flash = 1.0
	enemy.hp -= 1
	enemy.velocity += (bullet.vel as Vector2).normalized() * 30.0
	_spawn_particles(bullet.pos, -(bullet.vel as Vector2).normalized(), 6, 160.0, Color(2.6, 2.4, 1.6), 0.25, 1.6)
	if enemy.hp > 0:
		return
	enemy.dead_time = 1.4
	var glow: Color = enemy.design.get("glow", Color.WHITE)
	_spawn_particles(enemy.position, Vector2.ZERO, 34, 210.0, glow * 2.8, 0.7, 2.6)
	_spawn_particles(enemy.position, Vector2.ZERO, 14, 90.0, Color(3, 3, 3), 0.35, 3.5)
	_rings.append({"pos": enemy.position, "life": 0.45, "max": 0.45, "color": glow * 2.2})


func _emit_exhaust(ship: PixelShip, dt: float) -> void:
	var engines: Array = ship.design.get("engines", [])
	var back := Vector2.from_angle(ship.facing + PI)
	var chance: float = dt * (60.0 if ship == _player else 20.0)
	for engine: Vector2 in engines:
		if _rng.randf() > chance:
			continue
		var at: Vector2 = ship.position + ((engine - Vector2(0.5, 0.5)) * ship.size).rotated(ship.facing + PI * 0.5)
		var colour: Color = ship.design.get("glow", Color.WHITE) * 1.6
		_particles.append({"pos": at, "vel": back.rotated(_rng.randf_range(-0.25, 0.25)) * _rng.randf_range(50, 90) + ship.velocity * 0.4,
				"life": 0.3, "max": 0.3, "size": 1.6 if ship == _player else 1.1, "color": colour})


func _spawn_particles(at: Vector2, direction: Vector2, count: int, speed: float, colour: Color, life: float, size: float) -> void:
	for i: int in count:
		var heading: Vector2 = Vector2.from_angle(_rng.randf() * TAU) if direction == Vector2.ZERO \
				else direction.rotated(_rng.randf_range(-0.6, 0.6))
		var span: float = life * _rng.randf_range(0.6, 1.0)
		_particles.append({"pos": at, "vel": heading * speed * _rng.randf_range(0.4, 1.0), "life": span, "max": span,
				"size": size, "color": colour})


func _age_fx(dt: float) -> void:
	for i: int in range(_particles.size() - 1, -1, -1):
		var particle: Dictionary = _particles[i]
		particle.life -= dt
		particle.pos += particle.vel * dt
		particle.vel *= 1.0 - minf(1.0, dt * 3.0)
		if particle.life <= 0.0:
			_particles.remove_at(i)
	for i: int in range(_rings.size() - 1, -1, -1):
		_rings[i].life -= dt
		if _rings[i].life <= 0.0:
			_rings.remove_at(i)


## Full-resolution effects, drawn additively in world units (the layer is scaled to the screen).
func _draw_fx() -> void:
	for ship: PixelShip in [_player] + _enemies:
		if not ship.alive():
			continue
		var colour: Color = ship.design.get("glow", Color.WHITE)
		for engine: Vector2 in ship.design.get("engines", []):
			var at: Vector2 = ship.position + ((engine + Vector2(0.0, 0.03) - Vector2(0.5, 0.5)) * ship.size).rotated(ship.facing + PI * 0.5)
			var radius: float = 2.5 + ship.size * 0.04
			_fx.draw_texture_rect(_glow_texture, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, colour * 0.9)
	for particle: Dictionary in _particles:
		var t: float = particle.life / particle.max
		var size: float = particle.size * (0.4 + t * 0.6)
		var colour: Color = particle.color
		colour.a = t
		_fx.draw_texture_rect(_glow_texture, Rect2(particle.pos - Vector2(size, size), Vector2(size, size) * 2.0), false, colour)
	for bullet: Dictionary in _bullets:
		var tail: Vector2 = bullet.pos - (bullet.vel as Vector2) * 0.025
		var colour: Color = bullet.color
		_fx.draw_line(tail, bullet.pos, Color(colour, 0.3), 2.5)
		_fx.draw_line(tail.lerp(bullet.pos, 0.4), bullet.pos, colour, 1.0)
		_fx.draw_texture_rect(_glow_texture, Rect2(bullet.pos - Vector2(2.5, 2.5), Vector2(5, 5)), false, colour)
	for ring: Dictionary in _rings:
		var t: float = 1.0 - ring.life / ring.max
		var colour: Color = ring.color
		colour.a = 1.0 - t
		_fx.draw_arc(ring.pos, 8.0 + t * 46.0, 0.0, TAU, 40, colour, 2.0 * (1.0 - t) + 0.5)


func _update_inset() -> void:
	_inset_frame.visible = _show_inset
	_inset.visible = _show_inset
	if not _show_inset:
		return
	if _mode == Mode.FREE_HIRES:
		# The sprite is turned at full resolution: show it big, turned the same way.
		_inset.texture = _player.frames[1][0]
		_inset.region_enabled = false
		_inset.rotation = _player.facing + PI * 0.5
		_inset.scale = Vector2(2, 2) * 2.0
		return
	# The other modes: a 4× crop of the 960×540 picture around the player.
	_inset.texture = _sub.get_texture()
	_inset.region_enabled = true
	var centre: Vector2 = Vector2(LOW_RES) * 0.5 + (_player.position.round() - _camera.position)
	_inset.region_rect = Rect2(centre - Vector2(42, 42), Vector2(84, 84))
	_inset.rotation = 0.0
	_inset.scale = Vector2(4, 4)


func _update_hud() -> void:
	_hud.visible = _show_help
	if not _show_help:
		return
	_hud.text = "Pixel art 64 px · resolución interna %d×%d escalada ×%d\n%s\n%s\n\n" % [LOW_RES.x, LOW_RES.y, _scale, MODE_NAMES[_mode], MODE_NOTES[_mode]] \
			+ "WASD mover · ratón apuntar · clic disparar · 1-4 / Tab modo · G glow (%s) · I zoom · H ocultar · F pantalla completa\n" % ("sí" if _environment.glow_enabled else "no") \
			+ "Horneado por código: %d dibujos en %d ms · %d FPS" % [_bake_frames, _bake_ms, Engine.get_frames_per_second()]


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			_mode = (key.keycode - KEY_1) as Mode
		KEY_TAB:
			_mode = ((_mode + 1) % 4) as Mode
		KEY_G:
			_environment.glow_enabled = not _environment.glow_enabled
		KEY_I:
			_show_inset = not _show_inset
		KEY_H:
			_show_help = not _show_help
		KEY_F:
			var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		KEY_ESCAPE:
			if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			else:
				get_tree().quit()


# --- Capture mode ------------------------------------------------------------------------------

func _capture_all(directory: String) -> void:
	_capturing = true
	DirAccess.make_dir_recursive_absolute(directory)
	await _frames(4)
	_layout()
	_save_sheets(directory)
	# Same moment in the four modes.
	_auto_aim = deg_to_rad(-62.0)
	for i: int in 50:
		_step(CAPTURE_DT)
	for mode: int in 4:
		_mode = mode as Mode
		_step(0.0)
		await _frames(3)
		_grab().save_png("%s/modo-%d.png" % [directory, mode + 1])
	if OS.get_cmdline_user_args().has("--quick"):  # only the four mode screenshots
		get_tree().quit()
		return
	# Close-up turn in each mode: GIF frames cropped around the player.
	_show_help = false
	_show_inset = false
	for mode: int in 4:
		_mode = mode as Mode
		for frame: int in 48:
			_auto_aim = -PI * 0.5 + TAU * frame / 48.0 * 0.5
			_step(0.0)
			await _frames(2)
			var shot := _grab(false)
			var centre: Vector2i = Vector2i(_screen.position) + (LOW_RES / 2) * _scale
			_to_srgb(shot.get_region(Rect2i(centre - Vector2i(110, 110), Vector2i(220, 220)))).save_png(
					"%s/giro-%d-%02d.png" % [directory, mode + 1, frame])
	# A short fight in mode 4, saved at the internal resolution.
	_mode = Mode.FREE_HIRES
	_show_help = true
	_auto_fire = true
	for frame: int in 120:
		var t: float = frame * CAPTURE_DT
		_auto_move = Vector2(cos(t * 0.9), sin(t * 1.3)).normalized() * 0.8
		var target: PixelShip = _nearest_enemy()
		_auto_aim = (target.position - _player.position).angle() if target != null else _player.facing
		_step(CAPTURE_DT)
		await _frames(2)
		var shot := _grab(false)
		shot.resize(shot.get_width() / 2, shot.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		_to_srgb(shot).save_png("%s/partida-%03d.png" % [directory, frame])
		if frame == 70:
			_grab().save_png("%s/partida.png" % directory)
	get_tree().quit()


func _nearest_enemy() -> PixelShip:
	var best: PixelShip = null
	for enemy: PixelShip in _enemies:
		if enemy.alive() and (best == null or enemy.position.distance_to(_player.position) < best.position.distance_to(_player.position)):
			best = enemy
	return best


## Every baked direction of each ship, 3× bigger.
func _save_sheets(directory: String) -> void:
	for ship: PixelShip in [_player, _enemies[0], _enemies[2], _enemies[3], _enemies[4]]:
		var list: Array = ship.frames[32]
		var cell: int = ship.size + 2
		var sheet := Image.create(cell * 8 + 9, cell * 4 + 5, false, Image.FORMAT_RGBA8)
		sheet.fill(Color(0.03, 0.025, 0.08))
		for i: int in list.size():
			var image: Image = (list[i] as Texture2D).get_image()
			sheet.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(1 + (i % 8) * (cell + 1), 1 + (i / 8) * (cell + 1)))
		sheet.resize(sheet.get_width() * 3, sheet.get_height() * 3, Image.INTERPOLATE_NEAREST)
		sheet.save_png("%s/direcciones-%s.png" % [directory, String(ship.design.name).to_lower()])


## What the screen shows. The main screen is HDR (for the glow), so its pixels are read back in
## linear colour; `srgb` turns them back into what the monitor shows (slow: crop first).
func _grab(srgb: bool = true) -> Image:
	var image: Image = get_viewport().get_texture().get_image()
	return _to_srgb(image) if srgb else image


func _to_srgb(image: Image) -> Image:
	if _srgb_table.is_empty():
		_srgb_table.resize(256)
		for i: int in 256:
			var c: float = i / 255.0
			var v: float = c * 12.92 if c < 0.0031308 else 1.055 * pow(c, 1.0 / 2.4) - 0.055
			_srgb_table[i] = clampi(roundi(v * 255.0), 0, 255)
	image.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = image.get_data()
	for i: int in data.size():
		if i % 4 != 3:
			data[i] = _srgb_table[data[i]]
	return Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)


func _frames(count: int) -> void:
	for i: int in count:
		await RenderingServer.frame_post_draw
