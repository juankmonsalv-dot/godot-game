class_name DebugPanel
extends CanvasLayer
## Debug panel shown over any scene opened with the main menu's Test button
## (Game adds it in test mode and removes it when you leave). F1 hides it.
## Everything debug lives in this folder (ui/debug/); the game never refers
## to it, so deleting the folder removes the tool and nothing else.
##
## Tabs: General (shortcuts and cheats), Objetos, Cartas, Eventos,
## Enemigos, Pisos, Modificadores (difficulty sliders, obstacles). Lists are read from res://data/ (DebugCatalog), so new
## items, enemies, squads, bosses, events and floors appear on their own.
## The work on the scene is done by DebugRunTools.
##
## To add a General action: one add_action() line in _register_actions()
## and a function that returns the status text ("" for none).
## Autoloads are reached by path (/root/...): class_name scripts compile
## before autoloads exist in -s tests.

const TOGGLE_KEY: Key = KEY_F1
const GOLD_AMOUNT: int = 100
const BIG_GOLD_AMOUNT: int = 1000
const TIME_SCALES: Array[float] = [0.25, 0.5, 1.0, 2.0, 4.0]
const RANDOM_ITEMS: int = 3
const MAX_SPAWN_COUNT: int = 50

var catalog := DebugCatalog.new()
var tools: DebugRunTools

var _shortcuts: Dictionary = {}  # Key -> Callable
## Button -> func() -> String giving its current text (toggles, speed).
var _dynamic_labels: Dictionary = {}
var _hitboxes: bool = false
var _paused_by_typing: bool = false
var _spawn_count: SpinBox
var _floor_input: SpinBox
var _tabs_by_name: Dictionary = {}  # tab title -> DebugListTab
var _modifiers: DebugModifiersTab

@onready var _panel: PanelContainer = %Panel
@onready var _tabs: TabContainer = %Tabs
@onready var _actions: VBoxContainer = %Actions
@onready var _status: Label = %Status
@onready var _overlay: DebugOverlay = %Overlay


func _init() -> void:
	tools = DebugRunTools.new(Engine.get_main_loop() as SceneTree)


func _ready() -> void:
	tools.tree = get_tree()
	_overlay.tools = tools
	_register_actions()
	_build_items_tab()
	_build_cards_tab()
	_build_events_tab()
	_build_enemies_tab()
	_build_floors_tab()
	_build_themes_tab()
	_build_modifiers_tab()
	_refresh_labels()


func _exit_tree() -> void:
	tools.cleanup()
	if _modifiers != null:
		_modifiers.cleanup()
	Engine.time_scale = 1.0
	if _hitboxes:
		_set_hitboxes(false)
	if _paused_by_typing and is_inside_tree():
		get_tree().paused = false


func _process(_delta: float) -> void:
	tools.update()
	_modifiers.update()


func _register_actions() -> void:
	add_action("+%d oro" % GOLD_AMOUNT, KEY_F2, tools.add_gold.bind(GOLD_AMOUNT))
	add_action("Pasar oleada", KEY_F3, tools.skip_wave)
	add_action("Invencible", KEY_F4, _toggle_invincible, _invincible_label)
	add_action("Reparar casco", KEY_F5, tools.heal_full)
	add_action("Energía llena", KEY_F6, tools.fill_energy)
	add_action("Matar a todos", KEY_F7, tools.kill_all_enemies)
	add_action("Velocidad", KEY_F8, _cycle_time_scale, _time_scale_label)
	add_action("Hitboxes", KEY_F9, _toggle_hitboxes, _hitboxes_label)
	add_action("Estadísticas", KEY_F11, _toggle_overlay, _overlay_label)
	add_action("+%d oro" % BIG_GOLD_AMOUNT, KEY_NONE, tools.add_gold.bind(BIG_GOLD_AMOUNT))
	add_action("+%d casco máximo" % Balance.HULL_UNIT, KEY_NONE, tools.add_max_hp.bind(Balance.HULL_UNIT))
	add_action("Borrar balas enemigas", KEY_NONE, tools.clear_enemy_bullets)
	add_action("Piso abierto", KEY_NONE, _toggle_hold_floor, _hold_floor_label)
	add_action("Destruir nave", KEY_NONE, tools.kill_player)
	add_action("+100 Núcleos", KEY_NONE, tools.add_cores.bind(100))
	add_action("Desbloquear todo", KEY_NONE, tools.unlock_all)
	add_action("Abrir la grieta (etapa 4)", KEY_NONE, tools.open_rift)
	add_action("Menú principal", KEY_F10, _back_to_menu)


## Adds a button "label [key]" that calls `action` (returns a status text).
## KEY_NONE: button only. `label_fn` (func() -> String) replaces the label
## after every action, for toggles that show their state.
func add_action(label: String, key: Key, action: Callable, label_fn: Callable = Callable()) -> Button:
	var button := DebugListTab._make_button(label)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(_run.bind(action))
	_actions.add_child(button)
	if key != KEY_NONE:
		_shortcuts[key] = action
	button.set_meta(&"key", key)
	button.set_meta(&"label", label)
	if label_fn.is_valid():
		_dynamic_labels[button] = label_fn
	_set_button_text(button, label)
	return button


## The list tab with that title (tests and future tabs).
func get_list_tab(title: String) -> DebugListTab:
	return _tabs_by_name.get(title) as DebugListTab


func _unhandled_key_input(event: InputEvent) -> void:
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == TOGGLE_KEY:
		_panel.visible = not _panel.visible
		get_viewport().set_input_as_handled()
	elif _shortcuts.has(key_event.keycode):
		get_viewport().set_input_as_handled()
		_run(_shortcuts[key_event.keycode])


func _run(action: Callable) -> void:
	var message: String = action.call()
	if not message.is_empty():
		_status.text = message
	_refresh_labels()


func _refresh_labels() -> void:
	for button: Button in _dynamic_labels:
		_set_button_text(button, (_dynamic_labels[button] as Callable).call())


func _set_button_text(button: Button, label: String) -> void:
	var key: Key = button.get_meta(&"key", KEY_NONE)
	button.text = "%s  [%s]" % [label, OS.get_keycode_string(key)] if key != KEY_NONE else label


# --- General ------------------------------------------------------------------

func _toggle_invincible() -> String:
	tools.invincible = not tools.invincible
	return "Invencible" if tools.invincible else "La nave vuelve a recibir daño"


func _invincible_label() -> String:
	return "Invencible: %s" % _on_off(tools.invincible)


func _cycle_time_scale() -> String:
	var index: int = TIME_SCALES.find(Engine.time_scale)
	Engine.time_scale = TIME_SCALES[(index + 1) % TIME_SCALES.size()]
	return "Velocidad del juego ×%s" % str(Engine.time_scale)


func _time_scale_label() -> String:
	return "Velocidad ×%s" % str(Engine.time_scale)


func _toggle_hitboxes() -> String:
	_set_hitboxes(not _hitboxes)
	return "Hitboxes visibles" if _hitboxes else "Hitboxes ocultas"


func _hitboxes_label() -> String:
	return "Hitboxes: %s" % _on_off(_hitboxes)


func _toggle_overlay() -> String:
	_overlay.visible = not _overlay.visible
	return ""


func _overlay_label() -> String:
	return "Estadísticas: %s" % _on_off(_overlay.visible)


func _toggle_hold_floor() -> String:
	tools.hold_floor = not tools.hold_floor
	if tools.hold_floor:
		return "El piso no termina al matar a todos (Pasar oleada lo termina)"
	var spawner: WaveSpawner = tools.get_spawner()
	if spawner != null and spawner.is_running and spawner.alive_count <= 0:
		spawner.finish_wave()
	return "El piso termina al matar a todos"


func _hold_floor_label() -> String:
	return "Piso abierto: %s" % _on_off(tools.hold_floor)


func _back_to_menu() -> String:
	get_node("/root/Game").call(&"change_screen", "main_menu")
	return ""


## Collision shapes draw themselves when the tree's debug hint is on; the
## ones already in play need a redraw to show or hide.
func _set_hitboxes(enabled: bool) -> void:
	_hitboxes = enabled
	get_tree().debug_collisions_hint = enabled
	if get_tree().current_scene != null:
		_redraw_shapes(get_tree().current_scene)


func _redraw_shapes(node: Node) -> void:
	if node is CollisionShape2D or node is CollisionPolygon2D:
		(node as CanvasItem).queue_redraw()
	for child: Node in node.get_children():
		_redraw_shapes(child)


# --- Tabs -----------------------------------------------------------------------

func _build_items_tab() -> void:
	var tab: DebugListTab = _add_list_tab("Objetos", catalog.get_all(&"ItemData"))
	tab.label_for = _item_label
	tab.add_button("Dar objeto", func(item: Resource) -> String: return tools.give_item(item as ItemData))
	tab.add_button("%d al azar" % RANDOM_ITEMS, func(_item: Resource) -> String:
		return tools.give_random_items(catalog.get_all(&"ItemData"), RANDOM_ITEMS))
	tab.refresh()


func _item_label(item: Resource) -> String:
	var rarity: String = DebugCatalog.get_enum_name(item, &"rarity", "Rarity")
	return "%s%s · %s%s" % ["✓ " if tools.owns_item(item as ItemData) else "",
			DebugCatalog.get_label(item), DebugCatalog.get_id(item),
			" · " + rarity.capitalize() if not rarity.is_empty() else ""]


func _build_cards_tab() -> void:
	var tab: DebugListTab = _add_list_tab("Cartas", catalog.get_all(&"CardData"))
	tab.label_for = func(card: Resource) -> String:
		return "%s · coste %d · %s" % [DebugCatalog.get_label(card), int(card.get(&"cost")),
				DebugCatalog.get_enum_name(card, &"rarity", "Rarity").capitalize()]
	tab.add_button("Al mazo", func(card: Resource) -> String: return tools.give_card(card as CardData, false))
	tab.add_button("A la mano (Q)", func(card: Resource) -> String: return tools.give_card(card as CardData, true))
	tab.refresh()


## Floor events and, when the game has them, decision events (PR #41).
func _build_events_tab() -> void:
	var entries: Array[Resource] = catalog.get_all(&"EventData")
	entries.append_array(catalog.get_all(&"DecisionEventData"))
	var tab: DebugListTab = _add_list_tab("Eventos", entries)
	tab.label_for = _event_label
	tab.add_button("Lanzar ahora", func(entry: Resource) -> String:
		if entry is EventData:
			return tools.start_event_now(entry as EventData)
		return tools.show_decision_now(entry))
	tab.add_button("Fijar en cada piso", func(entry: Resource) -> String:
		if entry is EventData:
			return tools.force_event(entry as EventData)
		return tools.force_decision(entry))
	tab.add_button("Quitar fijos", func(_entry: Resource) -> String:
		tools.force_event(null)
		tools.force_decision(null)
		return "Eventos y decisiones al azar otra vez")
	tab.refresh()


func _event_label(entry: Resource) -> String:
	var pinned: bool = false
	var kind: String = "Decisión"
	if entry is EventData:
		pinned = tools.get_forced_event() == entry
		kind = DebugCatalog.get_enum_name(entry, &"category", "Category").capitalize()
	else:
		var decisions: Node = tools.get_decisions()
		pinned = decisions != null and decisions.get(&"forced_event") == entry
	return "%s[%s] %s" % ["★ " if pinned else "", kind, DebugCatalog.get_label(entry)]


func _build_enemies_tab() -> void:
	var entries: Array[Resource] = catalog.get_all(&"EnemyData")
	entries.append_array(catalog.get_all(&"SquadData"))
	entries.append_array(catalog.get_all(&"BossData"))
	var tab: DebugListTab = _add_list_tab("Enemigos", entries)
	tab.label_for = _enemy_label
	tab.add_button("Generar", _spawn_entry)
	tab.add_button("Arena vacía", func(_entry: Resource) -> String: return tools.empty_arena())
	tab.add_button("Matar a todos", func(_entry: Resource) -> String: return tools.kill_all_enemies())
	var row := _make_number_row("Cantidad", MAX_SPAWN_COUNT)
	_spawn_count = row.get_child(1) as SpinBox
	tab.add_extra(row)
	tab.refresh()


func _enemy_label(entry: Resource) -> String:
	if entry is SquadData:
		return "[Escuadrón] %s (%d)" % [DebugCatalog.get_label(entry), (entry as SquadData).get_size()]
	if entry is BossData:
		return "[Jefe] %s" % DebugCatalog.get_label(entry)
	var enemy: EnemyData = entry as EnemyData
	return "[Enemigo] %s · vida %d" % [DebugCatalog.get_label(entry), enemy.max_health]


func _spawn_entry(entry: Resource) -> String:
	var count: int = int(_spawn_count.value)
	if entry is SquadData:
		return tools.spawn_squads(entry as SquadData, count)
	if entry is BossData:
		return tools.fight_boss(entry as BossData)
	return tools.spawn_enemies(entry as EnemyData, count)


func _build_floors_tab() -> void:
	var tab: DebugListTab = _add_list_tab("Pisos", catalog.get_all(&"WaveData"))
	tab.label_for = func(wave: Resource) -> String:
		var data: WaveData = wave as WaveData
		return "%s · etapa %d%s · %s" % [DebugCatalog.get_label(wave), data.stage,
				" · jefe" if data.has_boss() else "", wave.resource_path.get_file().get_basename()]
	tab.add_button("Jugar ahora", func(wave: Resource) -> String:
		return tools.play_wave(wave as WaveData, tools.get_forced_event()))
	var row := _make_number_row("Piso", 99)
	_floor_input = row.get_child(1) as SpinBox
	var go := DebugListTab._make_button("Ir al piso")
	go.pressed.connect(func() -> void:
		_run(func() -> String: return tools.go_to_floor(int(_floor_input.value))))
	row.add_child(go)
	var again := DebugListTab._make_button("Repetir piso")
	again.pressed.connect(func() -> void:
		_run(func() -> String: return tools.go_to_floor(tools.get_floor_number())))
	row.add_child(again)
	tab.add_extra(row)
	tab.refresh()


func _build_themes_tab() -> void:
	var tab: DebugListTab = _add_list_tab("Temáticas", catalog.get_all(&"EnemyTheme"))
	tab.label_for = func(entry: Resource) -> String:
		return "Etapa %d · %s" % [(entry as EnemyTheme).stage, DebugCatalog.get_label(entry)]
	tab.add_button("Usar en su etapa", func(entry: Resource) -> String: return tools.use_theme(entry as EnemyTheme))
	tab.refresh()


func _build_modifiers_tab() -> void:
	_modifiers = DebugModifiersTab.new()
	_modifiers.tools = tools
	_modifiers.action_done.connect(func(text: String) -> void:
		_status.text = text
		_refresh_labels())
	_tabs.add_child(_modifiers)


func get_modifiers_tab() -> DebugModifiersTab:
	return _modifiers


## "label [number]" row; the SpinBox is child 1.
func _make_number_row(text: String, max_value: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", DebugListTab.FONT_SIZE)
	row.add_child(label)
	var spin := SpinBox.new()
	spin.min_value = 1
	spin.max_value = max_value
	spin.value = 1
	spin.get_line_edit().focus_mode = Control.FOCUS_CLICK
	spin.get_line_edit().add_theme_font_size_override(&"font_size", DebugListTab.FONT_SIZE)
	spin.get_line_edit().focus_entered.connect(_on_typing_changed.bind(true))
	spin.get_line_edit().focus_exited.connect(_on_typing_changed.bind(false))
	row.add_child(spin)
	return row


func _add_list_tab(title: String, entries: Array[Resource]) -> DebugListTab:
	var tab := DebugListTab.new()
	tab.name = title
	tab.set_entries(entries)
	tab.action_done.connect(func(text: String) -> void:
		_status.text = text
		_refresh_labels())
	tab.typing_changed.connect(_on_typing_changed)
	_tabs.add_child(tab)
	_tabs_by_name[title] = tab
	return tab


## While a search box has the keyboard the game is paused: typing would move
## the ship (WASD) and play cards (Q/E/R).
func _on_typing_changed(typing: bool) -> void:
	if typing and not get_tree().paused:
		get_tree().paused = true
		_paused_by_typing = true
	elif not typing and _paused_by_typing:
		get_tree().paused = false
		_paused_by_typing = false


static func _on_off(value: bool) -> String:
	return "SÍ" if value else "no"
