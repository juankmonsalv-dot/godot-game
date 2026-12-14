extends Control
## Sound test room: one button per sound of the bank, grouped by family.
## Click to hear it; music tracks crossfade; loops toggle on and off.
## Open this scene with F6 in Godot, or set it in
## res://tests/test_launch/test_launch.tres to open it from the Test button.

## Groups shown in this order: [title, id prefixes].
const GROUPS: Array = [
	["Música", ["music_"]],
	["Armas de la nave", ["shot", "drone_shot", "fragment", "chain_zap", "ricochet", "laser_", "shockwave"]],
	["Impactos", ["hit", "boss_hit"]],
	["Muertes de enemigos", ["enemy_death"]],
	["Disparos y movimientos enemigos", ["enemy_"]],
	["Jefes", ["boss_"]],
	["Nave", ["player_", "shield_block", "heal"]],
	["Cartas", ["card_"]],
	["Objetos y botín", ["item_pickup", "scrap_pickup", "reward_claim"]],
	["Eventos de piso", ["event_", "meteor_crack", "merchant_", "portal", "crystal", "black_hole", "ion_storm"]],
	["Eventos de decisión", ["decision_"]],
	["Partida", ["floor_start", "wave_clear", "game_over", "victory"]],
	["Interfaz", ["ui_", "pause"]],
]

var _audio: Node
var _layout: VBoxContainer
var _status: Label
var _filter: LineEdit
var _loop_owners: Dictionary = {}


func _ready() -> void:
	_audio = get_node_or_null(^"/root/Audio")
	_build_ui()
	if _audio == null:
		_status.text = "Falta el autoload Audio"
		return
	_fill()


func _process(_delta: float) -> void:
	if _audio == null:
		return
	_status.text = "Voces: %d / %d · Música: %s · Bucles: %d · Descartados por intervalo: %d" % [
		_audio.call(&"get_active_voice_count"), _audio.call(&"get_voice_capacity"),
		String(_audio.get(&"current_music")) if _audio.get(&"current_music") != &"" else "-",
		_audio.call(&"get_loop_count"), _audio.get(&"dropped_count")]


func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = load("res://ui/menus/neon_theme.tres")
	var background := ColorRect.new()
	background.color = Color(0.02, 0.02, 0.06)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)
	var title := Label.new()
	title.text = "Sala de sonido"
	title.add_theme_font_size_override("font_size", 36)
	root.add_child(title)
	var bar := HBoxContainer.new()
	root.add_child(bar)
	_filter = LineEdit.new()
	_filter.placeholder_text = "Filtrar (p. ej. leech, fortress, card)"
	_filter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter.text_changed.connect(func(_text: String) -> void: _fill())
	bar.add_child(_filter)
	var stop := Button.new()
	stop.text = "Parar todo"
	stop.pressed.connect(_stop_all)
	bar.add_child(stop)
	var flood := Button.new()
	flood.text = "Prueba: 200 enemigos mueren a la vez"
	flood.pressed.connect(_flood)
	bar.add_child(flood)
	_status = Label.new()
	root.add_child(_status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_layout = VBoxContainer.new()
	_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_layout)


func _fill() -> void:
	for child: Node in _layout.get_children():
		child.queue_free()
	var bank: SoundBank = _audio.get(&"bank")
	var filter: String = _filter.text.strip_edges().to_lower()
	var used: Dictionary = {}
	for group: Array in GROUPS:
		var ids: Array[StringName] = []
		for sound: SoundData in bank.sounds:
			if used.has(sound.id) or not _matches(sound.id, group[1]):
				continue
			if not filter.is_empty() and not String(sound.id).contains(filter):
				continue
			ids.append(sound.id)
			used[sound.id] = true
		_add_group(group[0], ids, bank)
	var rest: Array[StringName] = []
	for sound: SoundData in bank.sounds:
		if not used.has(sound.id) and (filter.is_empty() or String(sound.id).contains(filter)):
			rest.append(sound.id)
	_add_group("Otros", rest, bank)


func _add_group(title: String, ids: Array[StringName], bank: SoundBank) -> void:
	if ids.is_empty():
		return
	var label := Label.new()
	label.text = "%s (%d)" % [title, ids.size()]
	label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.95))
	_layout.add_child(label)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_layout.add_child(grid)
	var sounds: Dictionary = bank.to_dictionary()
	for id: StringName in ids:
		var data: SoundData = sounds[id]
		var button := Button.new()
		button.text = String(id) + ("  ♪" if data.bus == &"Music" else ("  ⟳" if data.loop else ""))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.clip_text = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_on_sound_pressed.bind(data))
		grid.add_child(button)


func _on_sound_pressed(data: SoundData) -> void:
	if data.bus == &"Music":
		_audio.call(&"play_music", data.id, 0.5)
	elif data.loop:
		var owner: Object = _loop_owners.get(data.id)
		if owner != null:
			_audio.call(&"stop_loop", owner)
			_loop_owners.erase(data.id)
		else:
			owner = RefCounted.new()
			_loop_owners[data.id] = owner
			_audio.call(&"start_loop", data.id, owner)
	else:
		_audio.call(&"play", data.id)


func _stop_all() -> void:
	_audio.call(&"stop_music", 0.3)
	_audio.call(&"stop_effects")
	_loop_owners.clear()


## 200 deaths in one frame: the voice limit keeps it to a few explosions.
func _flood() -> void:
	var center: Vector2 = get_viewport_rect().size * 0.5
	for i: int in 200:
		_audio.call(&"play_at", &"enemy_death", center + Vector2(randf_range(-600, 600), randf_range(-300, 300)))


static func _matches(id: StringName, prefixes: Array) -> bool:
	for prefix: String in prefixes:
		if String(id).begins_with(prefix):
			return true
	return false
