extends Node2D
## Art style comparison for ships (test scene, not part of the game).
## Same ships in five looks: today's flat shapes and four candidates.
##   0 = all styles side by side · 1-5 = one style, big ships + a swarm
##   C = catalog of the style (5 player ships, 24 enemies, 3 bosses)
##   P = player ship designs in every style
##   Space = pause rotation · arrows = previous / next view
## Capture mode (used for the screenshots in the PR):
##   godot --path game res://tests/ship_styles/ship_styles.tscn -- --capture=/abs/dir

const StyledShip := preload("res://tests/ship_styles/styled_ship.gd")
const Style = StyledShip.Style

const VIEW_SIZE := Vector2(1600.0, 900.0)
const SWARM_COUNT: int = 200
const STYLE_NAMES: Array[String] = [
	"Actual: formas planas",
	"A · Vector neón",
	"B · Pixel art con glow",
	"C · Low-poly 3D (facetas iluminadas)",
	"D · Silueta sólida con luz de borde",
]
const SHORT_NAMES: Array[String] = ["Actual", "A · Neón", "B · Pixel", "C · Low-poly", "D · Silueta"]
const STYLE_NOTES: Array[String] = [
	"Lo que hay hoy: un polígono de color por nave.",
	"Relleno oscuro y contornos que brillan. Lo más 'Geometry Wars'. Muy barato: no se redibuja al girar.",
	"Sprites de píxeles con halo. Giran en 16 pasos, como fotogramas dibujados. El más barato en GPU.",
	"Facetas con luz fija del mundo: parece 3D. Se redibuja al girar (más vértices); en producción, sprites pre-renderizados.",
	"Masa casi negra con luz de borde cian/magenta y 'ojos' brillantes. Destaca mucho contra las balas.",
]

const Shapes := preload("res://entities/ship_art/ship_designs.gd")

## Ships of the overview and the big row of a single style.
const SHOWCASE: Array[StringName] = [&"player", &"chaser", &"sniper", &"bulwark", &"fortress"]
## Enemies mixed into the swarm (bosses and the player left out).
const SWARM_IDS: Array[StringName] = [
	&"chaser", &"chaser", &"chaser", &"charger", &"tracer", &"leech", &"leechling", &"blinker", &"orbiter",
	&"sniper", &"turret", &"bomber", &"mine", &"missile", &"phaser", &"bulwark", &"warden", &"linker",
]
const VIEW_OVERVIEW: int = 0
const VIEW_CATALOG: int = 6  # 6-10: catalog of one style.
const VIEW_PLAYERS: int = 11
const VIEW_COUNT: int = 12

var _view: int = 0
var _spin: bool = true
var _time: float = 0.0
var _ships: Array[Node2D] = []
var _swarm: Array[Node2D] = []
var _swarm_motion: Array[Vector3] = []  # (orbit radius, angle, speed)
var _swarm_player: Node2D
var _content: Node2D
var _ui: CanvasLayer
var _fps_label: Label
var _capturing: bool = false


func _ready() -> void:
	get_viewport().use_hdr_2d = true
	var environment := WorldEnvironment.new()
	environment.environment = _make_environment()
	add_child(environment)
	RenderingServer.set_default_clear_color(Color(0.02, 0.02, 0.06))
	_build_background()
	_content = Node2D.new()
	add_child(_content)
	_ui = CanvasLayer.new()
	_ui.layer = 1
	add_child(_ui)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			_capture_all(arg.trim_prefix("--capture="))
			return
		if arg == "--bench":
			_bench()
			return
	_show_view(VIEW_OVERVIEW)


func _make_environment() -> Environment:
	# Same settings as NeonGlow on the visual branch, so the look matches.
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = 0
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_strength = 1.0
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.75
	env.glow_hdr_scale = 2.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 1.0)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.6)
	env.set_glow_level(4, 0.3)
	return env


func _build_background() -> void:
	var grid := Node2D.new()
	grid.draw.connect(func() -> void:
		var line := Color(0.15, 0.25, 0.5, 0.18)
		for x: int in range(0, int(VIEW_SIZE.x) + 1, 80):
			grid.draw_line(Vector2(x, 0), Vector2(x, VIEW_SIZE.y), line, 1.0)
		for y: int in range(0, int(VIEW_SIZE.y) + 1, 80):
			grid.draw_line(Vector2(0, y), Vector2(VIEW_SIZE.x, y), line, 1.0))
	add_child(grid)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode >= KEY_0 and key.keycode <= KEY_5:
		_show_view(key.keycode - KEY_0)
	elif key.keycode == KEY_C:
		_show_view(VIEW_CATALOG + _current_style())
	elif key.keycode == KEY_P:
		_show_view(VIEW_PLAYERS)
	elif key.keycode == KEY_RIGHT:
		_show_view((_view + 1) % VIEW_COUNT)
	elif key.keycode == KEY_LEFT:
		_show_view((_view + VIEW_COUNT - 1) % VIEW_COUNT)
	elif key.keycode == KEY_SPACE:
		_spin = not _spin


func _process(delta: float) -> void:
	if _fps_label != null:
		_fps_label.text = "%d FPS · %d naves" % [Engine.get_frames_per_second(), _ships.size() + _swarm.size()]
	if not _spin:
		return
	_time += delta
	for i: int in _ships.size():
		var ship: Node2D = _ships[i]
		ship.rotation = ship.get_meta("base_rotation") + sin(_time * 0.6 + float(i)) * 0.6
	for i: int in _swarm.size():
		var motion: Vector3 = _swarm_motion[i]
		motion.y += motion.z * delta
		_swarm_motion[i] = motion
		var ship: Node2D = _swarm[i]
		var orbit: float = motion.x + sin(_time * 1.3 + float(i)) * 18.0
		ship.position = _swarm_player.position + Vector2.from_angle(motion.y) * Vector2(orbit * 1.9, orbit * 0.62)
		ship.rotation = motion.y + signf(motion.z) * PI * 0.5 + 0.35
	if _swarm_player != null:
		_swarm_player.rotation = sin(_time * 0.8) * 1.2


func _current_style() -> int:
	if _view >= 1 and _view <= 5:
		return _view - 1
	if _view >= VIEW_CATALOG and _view < VIEW_CATALOG + 5:
		return _view - VIEW_CATALOG
	return int(Style.NEON)


## 0 = side by side, 1-5 = one style (Style value = view - 1), 6-10 = catalog,
## 11 = player ships.
func _show_view(view: int) -> void:
	_view = view
	for child: Node in _content.get_children():
		child.queue_free()
	for child: Node in _ui.get_children():
		child.queue_free()
	_ships.clear()
	_swarm.clear()
	_swarm_motion.clear()
	_swarm_player = null
	if view == VIEW_OVERVIEW:
		_build_overview()
	elif view < VIEW_CATALOG:
		_build_single(view - 1)
	elif view < VIEW_PLAYERS:
		_build_catalog(view - VIEW_CATALOG)
	else:
		_build_players()
	if not _capturing:
		_fps_label = _add_label("", Vector2(VIEW_SIZE.x - 260.0, 14.0), 16, Color(0.6, 0.7, 0.85))
	_add_label("0 = todos · 1-5 = un estilo · C = catálogo del estilo · P = naves del jugador · ←/→ cambiar · Espacio = pausar giro",
			Vector2(20.0, VIEW_SIZE.y - 32.0), 15, Color(0.55, 0.65, 0.8))


func _build_overview() -> void:
	_add_label("Naves: 5 estilos lado a lado (mismas formas y colores)", Vector2(20.0, 14.0), 24, Color.WHITE)
	var column_width: float = VIEW_SIZE.x / float(STYLE_NAMES.size())
	var rows: Array[float] = [190.0, 340.0, 470.0, 640.0, 795.0]
	var scales: Array[float] = [3.2, 3.2, 2.6, 2.0, 0.95]
	for s: int in STYLE_NAMES.size():
		var x: float = column_width * (float(s) + 0.5)
		_add_label(SHORT_NAMES[s], Vector2(x - column_width * 0.5 + 12.0, 70.0), 18, Color(0.85, 0.92, 1.0), column_width - 24.0)
		for row: int in rows.size():
			_add_ship(SHOWCASE[row], s, Vector2(x, rows[row]), scales[row], -PI * 0.5 if row == 0 else 0.0)


func _build_single(style: int) -> void:
	_add_label(STYLE_NAMES[style], Vector2(20.0, 14.0), 26, Color.WHITE)
	_add_label(STYLE_NOTES[style], Vector2(20.0, 52.0), 16, Color(0.7, 0.8, 0.95), 1100.0)
	var xs: Array[float] = [150.0, 420.0, 690.0, 980.0, 1340.0]
	var scales: Array[float] = [3.6, 3.6, 3.0, 2.6, 1.6]
	for i: int in SHOWCASE.size():
		_add_ship(SHOWCASE[i], style, Vector2(xs[i], 235.0), scales[i], -PI * 0.5 if i == 0 else 0.0)
		_add_label(Shapes.get_shape(SHOWCASE[i])["name"], Vector2(xs[i] - 90.0, 345.0), 15, Color(0.6, 0.7, 0.85), 180.0, true)
	_add_label("A escala real, %d enemigos:" % SWARM_COUNT, Vector2(20.0, 390.0), 16, Color(0.7, 0.8, 0.95))
	_swarm_player = _new_ship(&"player", style)
	_swarm_player.position = Vector2(800.0, 650.0)
	_content.add_child(_swarm_player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in SWARM_COUNT:
		var ship: Node2D = _new_ship(SWARM_IDS[i % SWARM_IDS.size()], style)
		_content.add_child(ship)
		_swarm.append(ship)
		var speed: float = rng.randf_range(0.15, 0.45) * (1.0 if i % 2 == 0 else -1.0)
		_swarm_motion.append(Vector3(rng.randf_range(70.0, 225.0), rng.randf() * TAU, speed))
	_process(0.0)


## Every design in one style: players, the 24 enemies and the bosses, each
## shown at a similar on-screen size (real radius in the label).
func _build_catalog(style: int) -> void:
	_add_label("Catálogo · " + STYLE_NAMES[style], Vector2(20.0, 10.0), 24, Color.WHITE)
	var players: int = Shapes.PLAYER_IDS.size()
	for i: int in players:
		var x: float = 160.0 + 320.0 * float(i)
		_add_catalog_entry(Shapes.PLAYER_IDS[i], style, Vector2(x, 112.0), 34.0, -PI * 0.5)
	var columns: int = 8
	for i: int in Shapes.ENEMY_IDS.size():
		var x: float = 100.0 + 200.0 * float(i % columns)
		var y: float = 262.0 + 142.0 * float(i / columns)
		_add_catalog_entry(Shapes.ENEMY_IDS[i], style, Vector2(x, y), 30.0, 0.0)
	for i: int in Shapes.BOSS_IDS.size():
		var x: float = 300.0 + 500.0 * float(i)
		_add_catalog_entry(Shapes.BOSS_IDS[i], style, Vector2(x, 765.0), 56.0, 0.0)


func _add_catalog_entry(id: StringName, style: int, at: Vector2, size: float, base_rotation: float) -> void:
	var shape: Dictionary = Shapes.get_shape(id)
	var real_radius: float = shape["radius"]
	_add_ship(id, style, at, size / real_radius, base_rotation)
	var label_y: float = at.y + size * 1.3 + 2.0
	_add_label("%s · r%d" % [shape["name"], int(real_radius)], Vector2(at.x - 100.0, label_y), 13,
			Color(0.6, 0.7, 0.85), 200.0, true)


## The five player designs (today's + future classes) in every style.
func _build_players() -> void:
	_add_label("Naves del jugador: actual + ideas para las clases futuras", Vector2(20.0, 10.0), 24, Color.WHITE)
	var players: int = Shapes.PLAYER_IDS.size()
	for i: int in players:
		var shape: Dictionary = Shapes.get_shape(Shapes.PLAYER_IDS[i])
		_add_label(shape["name"], Vector2(250.0 + 270.0 * float(i) - 120.0, 56.0), 16, Color(0.85, 0.92, 1.0), 240.0, true)
	for s: int in STYLE_NAMES.size():
		var y: float = 165.0 + 160.0 * float(s)
		_add_label(SHORT_NAMES[s], Vector2(14.0, y - 12.0), 15, Color(0.7, 0.8, 0.95), 110.0)
		for i: int in players:
			_add_ship(Shapes.PLAYER_IDS[i], s, Vector2(250.0 + 270.0 * float(i), y), 3.3, -PI * 0.5)


func _add_ship(id: StringName, style: int, at: Vector2, ship_scale: float, base_rotation: float) -> void:
	var ship: Node2D = _new_ship(id, style)
	ship.position = at
	ship.scale = Vector2.ONE * ship_scale
	ship.rotation = base_rotation
	ship.set_meta("base_rotation", base_rotation)
	_content.add_child(ship)
	_ships.append(ship)


func _new_ship(id: StringName, style: int) -> Node2D:
	var ship := StyledShip.new()
	ship.setup(id)
	ship.set_style(style as Style)
	return ship


func _add_label(text: String, at: Vector2, size: int, color: Color, width: float = 0.0, centered: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if width > 0.0:
		label.size.x = width
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(label)
	return label


func _capture_all(folder: String) -> void:
	_capturing = true
	DirAccess.make_dir_recursive_absolute(folder)
	var names: Array[String] = ["0-todos", "1-actual", "2-neon", "3-pixel", "4-low-poly", "5-silueta",
		"6-catalogo-actual", "7-catalogo-neon", "8-catalogo-pixel", "9-catalogo-low-poly", "10-catalogo-silueta",
		"11-naves-jugador"]
	for view: int in names.size():
		_show_view(view)
		# Wall-clock wait: without vsync frames fly by, so count time, not frames.
		await _wait(1.5)
		await RenderingServer.frame_post_draw
		var image: Image = get_viewport().get_texture().get_image()
		image.save_png(folder.path_join(names[view] + ".png"))
	get_tree().quit()


## Prints the CPU cost of drawing each style with the swarm moving
## (pixel sprites are built before timing starts).
func _bench() -> void:
	_capturing = true
	for style: int in STYLE_NAMES.size():
		_show_view(style + 1)
		await _wait(0.5)
		StyledShip.draw_usec = 0
		StyledShip.draw_calls = 0
		var frames: int = 0
		var start: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - start < 2000:
			await get_tree().process_frame
			frames += 1
		var calls: int = maxi(StyledShip.draw_calls, 1)
		print("%s: %.1f redraws/frame, %.1f us per redraw, %.2f ms/frame in _draw" % [SHORT_NAMES[style],
				float(StyledShip.draw_calls) / float(frames), float(StyledShip.draw_usec) / float(calls),
				float(StyledShip.draw_usec) / 1000.0 / float(frames)])
	get_tree().quit()


func _wait(seconds: float) -> void:
	var start: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < int(seconds * 1000.0):
		await get_tree().process_frame
