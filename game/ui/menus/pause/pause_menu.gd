class_name PauseMenu
extends CanvasLayer
## Esc during a run: pauses and offers Continue, Stats, Items, Options and
## Main menu (plus fullscreen on the web). Items lists the run's items;
## hovering one says what it does.
## Keeps the pause state it found (the reward screen pauses too), so closing
## it over the reward does not unpause the game. The run turns it off with
## `enabled = false` once the ship is destroyed.

signal opened()
signal closed()

var enabled: bool = true
var is_open: bool = false

var _was_paused: bool = false

@onready var _root: Control = %Root
@onready var _continue_button: Button = %ContinueButton
@onready var _stats_button: Button = %StatsButton
@onready var _stats_label: Label = %StatsLabel
@onready var _items_button: Button = %ItemsButton
@onready var _items_panel: PauseItemsPanel = %ItemsPanel
@onready var _options_button: Button = %OptionsButton
@onready var _fullscreen_button: WebFullscreenButton = %FullscreenButton
@onready var _menu_button: Button = %MenuButton
@onready var _options_menu: OptionsMenu = %OptionsMenu


func _ready() -> void:
	_root.hide()
	_continue_button.pressed.connect(close)
	_stats_button.pressed.connect(toggle_stats)
	_items_button.pressed.connect(toggle_items)
	_options_button.pressed.connect(_options_menu.open)
	_options_menu.closed.connect(_options_button.grab_focus)
	_menu_button.pressed.connect(_on_menu_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"ui_cancel"):
		return
	if is_open:
		get_viewport().set_input_as_handled()
		close()
	elif enabled:
		get_viewport().set_input_as_handled()
		open()


func open() -> void:
	if is_open or not enabled:
		return
	is_open = true
	_was_paused = get_tree().paused
	get_tree().paused = true
	_root.show()
	_continue_button.grab_focus()
	_stats_label.hide()
	_items_panel.hide()
	var buttons: Array[Control] = [_continue_button, _stats_button, _items_button, _options_button,
			_fullscreen_button, _menu_button]
	NeonUi.stagger_in(buttons)
	opened.emit()


func close() -> void:
	if not is_open:
		return
	_options_menu.close()
	is_open = false
	_root.hide()
	get_tree().paused = _was_paused
	closed.emit()


## Shows or hides the ship's stats: the basic ones, then only the niche
## substats away from their default (SubstatSheet).
func toggle_stats() -> void:
	if _stats_label.visible:
		_stats_label.hide()
		return
	_items_panel.hide()
	_stats_label.text = get_stats_text()
	_stats_label.show()


## Shows or hides the run's items; hovering one shows what it does.
func toggle_items() -> void:
	if _items_panel.visible:
		_items_panel.hide()
		return
	_stats_label.hide()
	_items_panel.refresh(_find_inventory())
	_items_panel.show()


func _find_inventory() -> ItemInventory:
	var node: Node = get_tree().root.find_child("ItemInventory", true, false)
	return node as ItemInventory


func get_stats_text() -> String:
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return "Sin nave"
	var lines: PackedStringArray = PackedStringArray([
		"Casco: %d / %d" % [player.hp, player.max_hp],
		"Daño: %s" % SubstatSheet.format_number(player.damage),
		"Disparos por segundo: %s" % SubstatSheet.format_number(player.attack_speed),
		"Velocidad: %s" % SubstatSheet.format_number(player.move_speed),
	])
	var scrap_field: Node = _find_scrap_field()
	var extra: PackedStringArray = SubstatSheet.describe_ship(player, scrap_field)
	if not extra.is_empty():
		lines.append("— Subestadísticas —")
		lines.append_array(extra)
	return "\n".join(lines)


func _find_scrap_field() -> Node:
	var node: Node = get_tree().root.find_child("ScrapField", true, false)
	return node if node is ScrapField else null


func _on_menu_pressed() -> void:
	# Game is reached by path: class_name scripts compile before autoloads.
	get_node("/root/Game").call(&"change_screen", "main_menu")
