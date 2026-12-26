class_name DebugModifiersTab
extends VBoxContainer
## "Modificadores" tab of the debug panel: sliders that make the run harder or
## easier while testing (issue #63).
## - Enemy shooting, enemies: DifficultyModifiers (game code, neutral by
##   default). They reach the enemies that appear afterwards.
## - Ship speed, arena size and obstacles: applied here to the current scene.
##   Obstacles are an AsteroidField (rocks that stop every bullet and the
##   ship) scattered when each floor starts and removed when it is cleared,
##   so the reward items never land inside a rock.
## Leaving test mode puts everything back (cleanup()).

## The status line of the panel.
signal action_done(text: String)

const FONT_SIZE: int = 15
const LABEL_WIDTH: float = 230.0
## Empty circle kept around the ship when the obstacles appear.
const OBSTACLE_CLEAR_RADIUS: float = 300.0
const OBSTACLE_MIN_RADIUS: float = 40.0
const OBSTACLE_MAX_RADIUS: float = 110.0

var tools: DebugRunTools

var ship_speed: float = 1.0
## 0 = leave the arena as the scene made it.
var arena_size: float = 0.0
var obstacle_count: int = 0
var obstacle_size: float = 1.0

var _sliders: Array[HSlider] = []
var _defaults: Array[float] = []
var _curve_check := CheckBox.new()
## Sliders that the floor curve replaces (greyed out while it is on).
var _curve_sliders: Array[HSlider] = []
var _arena_slider: HSlider
var _player: Player
var _ship_factor_applied: float = 1.0
var _spawner: WaveSpawner
var _arena: Arena
var _scene_arena_size: Vector2 = Vector2.ZERO
var _field: AsteroidField
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "Modificadores"
	_rng.randomize()
	add_theme_constant_override(&"separation", 4)


func _ready() -> void:
	_add_title("Disparo enemigo")
	_curve_check.text = "Curva por piso (los datos de cada piso)"
	_curve_check.focus_mode = Control.FOCUS_NONE
	_curve_check.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_curve_check.toggled.connect(_on_curve_toggled)
	add_child(_curve_check)
	_curve_sliders.append(_add_slider("Puntería predictiva", 0.0, 1.0, 0.05, 0.0, _percent,
			func(v: float) -> void: DifficultyModifiers.predictive_chance = v))
	_curve_sliders.append(_add_slider("Velocidad de balas", 0.5, 2.5, 0.05, 1.0, _times,
			func(v: float) -> void: DifficultyModifiers.projectile_speed = v))
	_curve_sliders.append(_add_slider("Cadencia de disparo", 0.5, 3.0, 0.05, 1.0, _times,
			func(v: float) -> void: DifficultyModifiers.fire_rate = v))
	_add_title("Enemigos")
	_add_slider("Vida", 0.25, 4.0, 0.05, 1.0, _times,
			func(v: float) -> void: DifficultyModifiers.enemy_health = v)
	_add_slider("Velocidad", 0.5, 2.0, 0.05, 1.0, _times,
			func(v: float) -> void: DifficultyModifiers.enemy_speed = v)
	_add_slider("Daño", 0.5, 4.0, 0.05, 1.0, _times,
			func(v: float) -> void: DifficultyModifiers.enemy_damage = v)
	_add_slider("Más escuadrones", 0.0, 1.0, 0.05, 0.0, _percent,
			func(v: float) -> void: DifficultyModifiers.extra_squad_chance = v)
	_add_slider("Nivel de Amenaza", 0.0, float(ThreatLevels.max_level()), 1.0, 0.0,
			func(v: float) -> String: return str(roundi(v)),
			func(v: float) -> void: DifficultyModifiers.threat_level = roundi(v))
	_add_title("Nave y arena")
	_add_slider("Velocidad de la nave", 0.5, 1.5, 0.05, 1.0, _times, _set_ship_speed)
	_arena_slider = _add_slider("Tamaño de la arena", 0.0, 3600.0, 100.0, 0.0, _arena_text, _set_arena_size)
	_add_slider("Obstáculos", 0.0, 60.0, 1.0, 0.0, func(v: float) -> String: return "%d" % roundi(v),
			_set_obstacle_count)
	_add_slider("Tamaño de obstáculos", 0.5, 2.0, 0.05, 1.0, _times, _set_obstacle_size)
	var note := Label.new()
	note.text = "Los enemigos nuevos usan los valores al aparecer.\n«Repetir piso» lo aplica a todo el piso."
	note.add_theme_font_size_override(&"font_size", 13)
	note.modulate = Color(1.0, 1.0, 1.0, 0.6)
	add_child(note)
	var buttons := HFlowContainer.new()
	var again := DebugListTab._make_button("Repetir piso")
	again.pressed.connect(func() -> void: action_done.emit(tools.go_to_floor(tools.get_floor_number())))
	buttons.add_child(again)
	var reset := DebugListTab._make_button("Restablecer")
	reset.pressed.connect(_reset_all)
	buttons.add_child(reset)
	add_child(buttons)


## Called every frame by the panel: follows scene changes (new ship, new run).
func update() -> void:
	var player: Player = tools.get_player()
	if player != _player:
		_player = player
		_ship_factor_applied = 1.0
	_apply_ship_speed()
	var arena: Arena = tools.find_piece(&"Arena") as Arena
	if arena != _arena:
		_arena = arena
		_scene_arena_size = arena.size if arena != null else Vector2.ZERO
		_apply_arena_size()
	var spawner: WaveSpawner = tools.get_spawner()
	if spawner != _spawner:
		_bind_spawner(spawner)


## Puts the scene and DifficultyModifiers back as they were.
func cleanup() -> void:
	DifficultyModifiers.reset()
	if is_instance_valid(_player) and _ship_factor_applied != 1.0:
		_player.move_speed /= _ship_factor_applied
	_ship_factor_applied = 1.0
	if is_instance_valid(_arena) and arena_size > 0.0:
		_arena.set_size(_scene_arena_size)
	if is_instance_valid(_field):
		_field.queue_free()
	_field = null


func get_obstacle_field() -> AsteroidField:
	return _field


# --- Ship and arena ---------------------------------------------------------

func _set_ship_speed(value: float) -> void:
	ship_speed = value
	_apply_ship_speed()


func _apply_ship_speed() -> void:
	if not is_instance_valid(_player) or is_equal_approx(_ship_factor_applied, ship_speed):
		return
	_player.move_speed *= ship_speed / _ship_factor_applied
	_ship_factor_applied = ship_speed


func _set_arena_size(value: float) -> void:
	arena_size = value
	_apply_arena_size()
	_regenerate_obstacles()


func _apply_arena_size() -> void:
	if not is_instance_valid(_arena) or not _arena.is_active():
		return
	var target: Vector2 = Vector2(arena_size, arena_size) if arena_size > 0.0 else _scene_arena_size
	if target != Vector2.ZERO and not _arena.size.is_equal_approx(target):
		_arena.set_size(target)


func _arena_text(value: float) -> String:
	if value <= 0.0:
		var current: float = _scene_arena_size.x if _scene_arena_size != Vector2.ZERO else 0.0
		return "como el piso (%d)" % roundi(current) if current > 0.0 else "como el piso"
	return "%d px" % roundi(value)


# --- Obstacles --------------------------------------------------------------

func _set_obstacle_count(value: float) -> void:
	obstacle_count = roundi(value)
	_regenerate_obstacles()


func _set_obstacle_size(value: float) -> void:
	obstacle_size = value
	_regenerate_obstacles()


func _bind_spawner(spawner: WaveSpawner) -> void:
	if is_instance_valid(_spawner):
		_spawner.wave_started.disconnect(_on_wave_started)
		_spawner.wave_cleared.disconnect(_on_wave_cleared)
	_spawner = spawner
	if _spawner == null:
		return
	_spawner.wave_started.connect(_on_wave_started)
	_spawner.wave_cleared.connect(_on_wave_cleared)
	if _spawner.is_running:
		_regenerate_obstacles()


func _on_wave_started(_wave: WaveData) -> void:
	_regenerate_obstacles()


func _on_wave_cleared(_wave: WaveData) -> void:
	if is_instance_valid(_field):
		_field.clear()


## Scatters the obstacles over the arena while a floor is being fought.
func _regenerate_obstacles() -> void:
	if obstacle_count <= 0 or not is_instance_valid(_arena) or not _arena.is_active() \
			or not is_instance_valid(_spawner) or not _spawner.is_running:
		if is_instance_valid(_field):
			_field.clear()
		return
	var scene: Node = tools.tree.current_scene
	if scene == null:
		return
	if not is_instance_valid(_field) or _field.get_parent() != scene:
		if is_instance_valid(_field):
			_field.queue_free()
		_field = AsteroidField.new()
		_field.name = "DebugObstacles"
		scene.add_child(_field)
	_field.min_radius = OBSTACLE_MIN_RADIUS * obstacle_size
	_field.max_radius = OBSTACLE_MAX_RADIUS * obstacle_size
	var ship: Vector2 = _player.global_position if is_instance_valid(_player) else _arena.get_bounds().get_center()
	_field.generate(_arena.get_bounds().grow(-60.0), obstacle_count, _rng, ship, OBSTACLE_CLEAR_RADIUS)


# --- Controls ---------------------------------------------------------------

func _on_curve_toggled(enabled: bool) -> void:
	DifficultyModifiers.use_floor_curve = enabled
	for slider: HSlider in _curve_sliders:
		slider.editable = not enabled
		slider.modulate.a = 0.4 if enabled else 1.0
	action_done.emit("Curva por piso: %s" % ("SÍ" if enabled else "no"))


func _reset_all() -> void:
	_curve_check.button_pressed = false
	for i: int in _sliders.size():
		_sliders[i].value = _defaults[i]
	action_done.emit("Modificadores restablecidos")


func _add_title(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", FONT_SIZE + 1)
	label.modulate = Color(0.6, 0.95, 1.0)
	add_child(label)


## "name  value  [slider]" row. `format` turns the value into text; `apply`
## receives every new value (also the first one).
func _add_slider(text: String, min_value: float, max_value: float, step: float, value: float,
		format: Callable, apply: Callable) -> HSlider:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.custom_minimum_size = Vector2(LABEL_WIDTH, 0.0)
	label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value = value
	slider.focus_mode = Control.FOCUS_NONE
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var refresh := func(v: float) -> void:
		label.text = "%s: %s" % [text, format.call(v)]
	slider.value_changed.connect(func(v: float) -> void:
		refresh.call(v)
		apply.call(v))
	refresh.call(value)
	add_child(row)
	_sliders.append(slider)
	_defaults.append(value)
	return slider


static func _percent(value: float) -> String:
	return "%d %%" % roundi(value * 100.0)


static func _times(value: float) -> String:
	return "×%.2f" % value
