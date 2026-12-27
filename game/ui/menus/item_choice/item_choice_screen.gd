class_name ItemChoiceScreen
extends CanvasLayer
## End-of-wave item choice: the items on offer as big cards that fill about
## 90 % of the screen. Click one (or tap it, press its number, or move with the
## arrows and press Enter) to take it. Runs while the tree is paused.

signal item_chosen(item: ItemData)

## Share of the screen the row of cards fills (width and height).
const FILL: float = 0.9
## Band at the top for the title; the cards sit just under it.
const TITLE_BAND: float = 0.075
## Gap between cards, as a share of the screen width.
const GAP: float = 0.02
## A card is never wider than this share of its height (2 cards stay card-shaped).
const MAX_ASPECT: float = 0.78
## Clicks are ignored this long after opening, so a click meant for the
## previous screen never picks an item by accident.
const ARM_DELAY: float = 0.25
## Seconds the chosen card shows before the screen closes.
const PICK_TIME: float = 0.35

var is_open: bool = false

var _root: Control
var _dim: ColorRect
var _title: Label
var _cards: Array[ItemChoiceCard] = []
var _armed_at: int = 0
var _picking: bool = false
## Bumped on every open/close, so a pick that outlives its screen does nothing.
var _generation: int = 0


func _init() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.theme = NeonUi.hud_theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	_dim = ColorRect.new()
	_dim.color = Color(0.01, 0.01, 0.04, 0.9)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_dim)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_title)
	visible = false


func _ready() -> void:
	get_viewport().size_changed.connect(_layout)


## Shows one card per item. `title` goes above the cards.
func open(items: Array[ItemData], title: String = "Elige un objeto") -> void:
	_clear_cards()
	if items.is_empty():
		return
	_title.text = title
	for i: int in items.size():
		var card := ItemChoiceCard.new()
		_root.add_child(card)
		card.set_item(items[i], i)
		card.pressed.connect(_on_card_pressed.bind(card))
		_cards.append(card)
	for i: int in _cards.size():
		var left: ItemChoiceCard = _cards[(i - 1 + _cards.size()) % _cards.size()]
		var right: ItemChoiceCard = _cards[(i + 1) % _cards.size()]
		_cards[i].focus_neighbor_left = _cards[i].get_path_to(left)
		_cards[i].focus_neighbor_right = _cards[i].get_path_to(right)
	is_open = true
	_picking = false
	_generation += 1
	_armed_at = Time.get_ticks_msec() + roundi(ARM_DELAY * 1000.0)
	visible = true
	add_to_group(MilestoneNotice.WAIT_GROUP)
	_layout()
	var animated: Array[Control] = []
	for card: ItemChoiceCard in _cards:
		animated.append(card)
	NeonUi.stagger_in.call_deferred(animated, 0.08)
	_cards[0].grab_focus.call_deferred()


## Closes without choosing.
func close() -> void:
	is_open = false
	_picking = false
	_generation += 1
	_clear_cards()
	visible = false
	if is_in_group(MilestoneNotice.WAIT_GROUP):
		remove_from_group(MilestoneNotice.WAIT_GROUP)


func get_cards() -> Array[ItemChoiceCard]:
	return _cards.duplicate()


func get_items() -> Array[ItemData]:
	var items: Array[ItemData] = []
	for card: ItemChoiceCard in _cards:
		items.append(card.item)
	return items


## Takes the item of card `index` (what a click does), without the arm delay.
func choose(index: int) -> void:
	if not is_open or _picking or index < 0 or index >= _cards.size():
		return
	_pick(_cards[index])


## Rectangles of the cards for a screen of `screen` size: together they fill
## FILL of it, centred sideways under the title band, each at most MAX_ASPECT as wide as it is tall.
static func get_card_rects(count: int, screen: Vector2) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if count <= 0:
		return rects
	var height: float = screen.y * FILL
	var gap: float = screen.x * GAP
	var width: float = minf((screen.x * FILL - gap * float(count - 1)) / float(count), height * MAX_ASPECT)
	var total: float = width * float(count) + gap * float(count - 1)
	var left: float = (screen.x - total) * 0.5
	var top: float = minf(screen.y * TITLE_BAND, screen.y - height)
	for i: int in count:
		rects.append(Rect2(left + float(i) * (width + gap), top, width, height))
	return rects


func _layout() -> void:
	if not is_inside_tree():
		return
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var band: float = screen.y * TITLE_BAND
	_title.position = Vector2.ZERO
	_title.size = Vector2(screen.x, band * 0.8)
	_title.add_theme_font_size_override(&"font_size", maxi(14, roundi(band * 0.5)))
	var rects: Array[Rect2] = get_card_rects(_cards.size(), screen)
	for i: int in _cards.size():
		_cards[i].position = rects[i].position
		_cards[i].size = rects[i].size


## No pause menu while the chosen card is on show: it would remember this screen's
## pause and put it back when closed, with nothing left to end it.
func _input(event: InputEvent) -> void:
	if _picking and event.is_action(&"ui_cancel"):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or _picking:
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var number: int = key.keycode - KEY_1
	if number >= 0 and number < _cards.size():
		get_viewport().set_input_as_handled()
		_pick(_cards[number])


func _on_card_pressed(card: ItemChoiceCard) -> void:
	if not is_open or _picking or Time.get_ticks_msec() < _armed_at:
		return
	_pick(card)


func _pick(card: ItemChoiceCard) -> void:
	_picking = true
	var generation: int = _generation
	var item: ItemData = card.item
	var audio: Node = Sfx.get_audio()
	if audio != null:
		audio.call(&"play", audio.call(&"resolve", &"item_pickup", StringName("r%d" % (item.rarity + 1))))
	for other: ItemChoiceCard in _cards:
		other.disabled = true
		other.release_focus()
		var tween: Tween = other.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if other == card:
			other.modulate = Color(1.6, 1.6, 1.6)
			tween.tween_property(other, "scale", Vector2.ONE * 1.08, PICK_TIME * 0.6)
			tween.tween_property(other, "modulate", Color.WHITE, PICK_TIME)
		else:
			tween.tween_property(other, "modulate:a", 0.0, PICK_TIME * 0.6)
			tween.tween_property(other, "position:y", other.position.y + 40.0, PICK_TIME * 0.6)
	var timer: SceneTreeTimer = get_tree().create_timer(PICK_TIME, true, false, true)
	await timer.timeout
	if generation != _generation:
		return
	close()
	item_chosen.emit(item)


func _clear_cards() -> void:
	for card: ItemChoiceCard in _cards:
		card.queue_free()
	_cards.clear()
