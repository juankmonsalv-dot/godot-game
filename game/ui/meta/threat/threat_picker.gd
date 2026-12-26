class_name ThreatPicker
extends Control
## Row of threat levels (0 = normal) of one ship on the selection screen, with
## the rule of the level under the pointer or, else, of the one picked.
## Locked levels show a padlock and say how to open them.

signal level_picked(level: int)

const WIDTH: float = 760.0
const BADGE: float = 58.0
const GAP: float = 14.0
const TEXT_TOP: float = 84.0

var level: int = 0

## The last level the player picked: comes back after passing over a ship that has fewer.
## The selection screen sets it before show_ship().
var wanted: int = 0

var _ship: ShipData
var _open: int = 0
var _hovered: int = -1
var _buttons: Array[Button] = []
var _emblems: Array[ThreatEmblem] = []


func _init() -> void:
	custom_minimum_size = Vector2(WIDTH, 134.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var count: int = ThreatLevels.max_level() + 1
	var left: float = (WIDTH - count * BADGE - (count - 1) * GAP) * 0.5
	for i: int in count:
		var button := Button.new()
		button.name = "Level%d" % i
		button.position = Vector2(left + i * (BADGE + GAP), 22.0)
		button.size = Vector2(BADGE, BADGE)
		var box := StyleBoxEmpty.new()
		for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
			button.add_theme_stylebox_override(state, box)
		button.pressed.connect(pick.bind(i))
		button.mouse_entered.connect(_set_hovered.bind(i))
		button.mouse_exited.connect(_set_hovered.bind(-1))
		button.focus_entered.connect(_set_hovered.bind(i))
		button.focus_exited.connect(_set_hovered.bind(-1))
		add_child(button)
		_buttons.append(button)
		var emblem := ThreatEmblem.new()
		emblem.level = i
		emblem.size = Vector2(BADGE, BADGE)
		button.add_child(emblem)
		_emblems.append(emblem)


func get_buttons() -> Array[Button]:
	return _buttons


## The levels of `ship`, on the last level picked or the highest it has open.
func show_ship(ship: ShipData, ship_locked: bool) -> void:
	_ship = ship
	visible = not ship_locked
	_open = 0 if ship_locked else ThreatLevels.highest_open(get_node_or_null(^"/root/Profile"), ship)
	for i: int in _emblems.size():
		_emblems[i].locked = i > _open
	_select(mini(wanted, _open))


## Picks a level. A locked one only shows how to open it (taps have no hover).
func pick(new_level: int) -> void:
	if new_level > _open:
		_set_hovered(new_level)
		return
	wanted = new_level
	_select(new_level)


func _select(new_level: int) -> void:
	level = new_level
	for i: int in _emblems.size():
		_emblems[i].picked = i == level
	queue_redraw()
	level_picked.emit(level)


## What the row says about a level.
func describe(shown: int) -> String:
	if shown <= 0:
		return "La partida normal, sin reglas extra"
	if shown > _open:
		var ship_name: String = _ship.display_name if _ship != null else "esta nave"
		if shown == 1:
			return "Bloqueada: gana una partida con %s" % ship_name
		return "Bloqueada: gana con %s en Amenaza %d" % [ship_name, shown - 1]
	return ThreatLevels.RULES[shown - 1]


func _set_hovered(index: int) -> void:
	_hovered = index
	queue_redraw()


func _draw() -> void:
	var shown: int = _hovered if _hovered >= 0 else level
	var color: Color = ThreatLevels.color_of(shown) if shown <= _open else Color(1.0, 0.8, 0.3)
	draw_rect(Rect2(0.0, 0.0, WIDTH, 134.0 if shown > 0 else 112.0), Color(0.03, 0.04, 0.12, 0.5))
	draw_rect(Rect2(0.0, 0.0, WIDTH, 2.0), Color(color, 0.8))
	_text(18.0, "NIVEL DE AMENAZA", 17, Color(1.0, 1.0, 1.0, 0.65))
	_text(TEXT_TOP + 18.0, describe(shown), 21, color.lightened(0.25))
	if shown > 0:
		var note: String = "+%d Núcleos al ganar" % (_get_bonus() * shown)
		if shown > 1:
			note = "Suma las reglas anteriores · " + note
		_text(TEXT_TOP + 42.0, note, 16, Color(1.0, 1.0, 1.0, 0.75))


func _get_bonus() -> int:
	var rewards: CoreRewards = load(RunTracker.REWARDS_PATH) as CoreRewards
	return rewards.per_threat_level if rewards != null else 0


func _text(y: float, text: String, font_size: int, color: Color) -> void:
	draw_string_outline(NeonUi.PIXEL_FONT, Vector2(0.0, y), text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size, 6, Color(0, 0, 0, 0.85))
	draw_string(NeonUi.PIXEL_FONT, Vector2(0.0, y), text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, font_size, color)
