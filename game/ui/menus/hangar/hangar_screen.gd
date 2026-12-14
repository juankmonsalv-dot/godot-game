class_name HangarScreen
extends CanvasLayer
## Pre-boss hangar: before each boss floor the player picks 1 of 3 cards for
## the deck and 1 of 3 items (uncommon or better when there are enough left).
## Clicking a choice selects it; "Al combate" confirms once both rows have one
## (a row with nothing to offer does not need a pick). The tree is paused by
## the run while it is open, so this layer always processes.

## card or item is null when its row had nothing to offer.
signal choices_made(card: CardData, item: ItemData)

const CARD_VIEW_SCENE: PackedScene = preload("res://ui/cards/card_view.tscn")
const ITEM_VIEW_SCENE: PackedScene = preload("res://ui/items/item_view.tscn")
const SELECTED_TINT := Color(1.25, 1.25, 1.25)
const UNSELECTED_TINT := Color(0.55, 0.55, 0.6)

@export var cards_count: int = 3
@export var items_count: int = 3
## Items below this rarity only fill the row when not enough better ones are left.
@export var item_min_rarity: ItemData.Rarity = ItemData.Rarity.UNCOMMON

var _card: CardData
var _item: ItemData
var _needs_card: bool = false
var _needs_item: bool = false
var _card_group := ButtonGroup.new()
var _item_group := ButtonGroup.new()

@onready var _title_label: Label = %TitleLabel
@onready var _cards_label: Label = %CardsLabel
@onready var _items_label: Label = %ItemsLabel
@onready var _cards_box: HBoxContainer = %Cards
@onready var _items_box: HBoxContainer = %Items
@onready var _confirm_button: Button = %ConfirmButton


func _ready() -> void:
	hide()
	_confirm_button.pressed.connect(_on_confirm_pressed)


## Opens the hangar. `owned` = ids of the items the player already has.
## Stays closed when there is no card and no item to offer.
func open(boss_name: String, card_pool: CardPool, item_pool: ItemPool,
		owned: Array[StringName], rng: RandomNumberGenerator) -> void:
	_title_label.text = "Hangar · Se acerca %s" % boss_name if boss_name != "" else "Hangar"
	_card = null
	_item = null
	_clear(_cards_box)
	_clear(_items_box)
	var cards: Array[CardData] = card_pool.pick_random(cards_count, rng) if card_pool != null else []
	var items: Array[ItemData] = pick_items(item_pool, owned, rng)
	_needs_card = not cards.is_empty()
	_needs_item = not items.is_empty()
	if not _needs_card and not _needs_item:
		return
	for card: CardData in cards:
		var view: CardView = CARD_VIEW_SCENE.instantiate()
		_setup_choice(view, _card_group, _cards_box)
		view.set_card(card)
		view.toggled.connect(_on_card_toggled.bind(card))
	for item: ItemData in items:
		var view: ItemView = ITEM_VIEW_SCENE.instantiate()
		_setup_choice(view, _item_group, _items_box)
		view.set_item(item)
		view.toggled.connect(_on_item_toggled.bind(item))
	_cards_label.visible = _needs_card
	_items_label.visible = _needs_item
	_update_confirm()
	show()
	var first: Control = _first_choice()
	if first != null:
		first.grab_focus()
	else:
		_confirm_button.grab_focus()


## Up to items_count items: as many of item_min_rarity or better as there are,
## then commons to fill the row.
func pick_items(item_pool: ItemPool, owned: Array[StringName], rng: RandomNumberGenerator) -> Array[ItemData]:
	if item_pool == null or items_count <= 0:
		return []
	var excluded: Array[StringName] = owned.duplicate()
	var items: Array[ItemData] = item_pool.pick_random(items_count, rng, excluded, item_min_rarity)
	for item: ItemData in items:
		excluded.append(item.id)
	if items.size() < items_count:
		items.append_array(item_pool.pick_random(items_count - items.size(), rng, excluded))
	return items


## Tests and the debug panel: pick by index as if clicked.
func select(card_index: int, item_index: int) -> void:
	if card_index >= 0 and card_index < _cards_box.get_child_count():
		(_cards_box.get_child(card_index) as Button).button_pressed = true
	if item_index >= 0 and item_index < _items_box.get_child_count():
		(_items_box.get_child(item_index) as Button).button_pressed = true


func can_confirm() -> bool:
	return (_card != null or not _needs_card) and (_item != null or not _needs_item)


func confirm() -> void:
	if not visible or not can_confirm():
		return
	hide()
	var card: CardData = _card
	var item: ItemData = _item
	_clear(_cards_box)
	_clear(_items_box)
	choices_made.emit(card, item)


func _setup_choice(view: Button, group: ButtonGroup, box: HBoxContainer) -> void:
	view.toggle_mode = true
	view.button_group = group
	box.add_child(view)
	view.toggled.connect(_on_any_toggled.bind(box), CONNECT_DEFERRED)


func _on_card_toggled(pressed: bool, card: CardData) -> void:
	if pressed:
		_card = card
		_update_confirm()


func _on_item_toggled(pressed: bool, item: ItemData) -> void:
	if pressed:
		_item = item
		_update_confirm()


## Highlights the chosen one in its row and dims the rest.
func _on_any_toggled(_pressed: bool, box: HBoxContainer) -> void:
	var group_has_pick: bool = false
	for child: Node in box.get_children():
		group_has_pick = group_has_pick or (child as Button).button_pressed
	for child: Node in box.get_children():
		var view: Button = child as Button
		if not group_has_pick:
			view.modulate = Color.WHITE
		else:
			view.modulate = SELECTED_TINT if view.button_pressed else UNSELECTED_TINT


func _update_confirm() -> void:
	_confirm_button.disabled = not can_confirm()
	if can_confirm():
		_confirm_button.text = "Al combate"
	elif _needs_card and _card == null and _needs_item and _item == null:
		_confirm_button.text = "Elige una carta y un objeto"
	elif _needs_card and _card == null:
		_confirm_button.text = "Elige una carta"
	else:
		_confirm_button.text = "Elige un objeto"


func _on_confirm_pressed() -> void:
	confirm()


func _first_choice() -> Control:
	if _cards_box.get_child_count() > 0:
		return _cards_box.get_child(0) as Control
	if _items_box.get_child_count() > 0:
		return _items_box.get_child(0) as Control
	return null


func _clear(box: HBoxContainer) -> void:
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()
