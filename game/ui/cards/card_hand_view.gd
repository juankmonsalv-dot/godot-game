class_name CardHandView
extends HBoxContainer
## The hand of punch cards (Q, E, R), animated from CardHand's signals:
## cards slide into their reader when drawn, get scanned when used (and a use
## hole punched if they stay), fly to the discard tray when they leave, shake
## when rejected, show a cooldown veil and ring when ready again.
## Children must be CardView nodes (one per slot). Call bind() once.
##
## Works with the basic CardHand (hand_changed, card_played...) and uses the
## richer signals (card_drawn, card_used, card_discarded, slot_cooldown_started,
## slot_ready, card_effect_started, deck_counts_changed) when CardHand has them.

## A card was rejected (for example no_energy), after its view shook.
signal card_rejected(slot: int, reason: StringName)

## TouchControls looks for the hand here.
const GROUP: StringName = &"card_hand_views"
const KEY_HINTS: Array[String] = ["Q", "E", "R"]
const CARD_VIEW_SCENE: PackedScene = preload("res://ui/cards/card_view.tscn")
const GHOST_TIME: float = 0.45

## Deck/discard trays (optional). Discarded cards fly to it.
@export var deck_pile: CardDeckPile
## Running card effects (optional).
@export var active_effects: ActiveCardEffects

var _card_hand: CardHand
var _views: Array[CardView] = []
## Card each view shows, to spot changes in hand_changed.
var _shown: Array[CardData] = []
var _cooldown_total: PackedFloat32Array = PackedFloat32Array()
var _has_discard_signal: bool = false
var _has_deck_signal: bool = false
var _has_cooldown_query: bool = false
var _has_uses_query: bool = false


func bind(card_hand: CardHand) -> void:
	_card_hand = card_hand
	add_to_group(GROUP)
	_views.clear()
	for child: Node in get_children():
		if child is CardView and not (child as CardView).top_level:
			_views.append(child)
	_shown.resize(_views.size())
	_cooldown_total.resize(_views.size())
	for slot: int in _views.size():
		var view: CardView = _views[slot]
		view.focus_mode = Control.FOCUS_NONE
		view.pressed.connect(_card_hand.play_slot.bind(slot))
	_has_discard_signal = card_hand.has_signal(&"card_discarded")
	_has_deck_signal = card_hand.has_signal(&"deck_counts_changed")
	_has_cooldown_query = card_hand.has_method(&"get_slot_cooldown")
	_has_uses_query = card_hand.has_method(&"get_uses_left")
	card_hand.hand_changed.connect(_on_hand_changed)
	card_hand.energy_changed.connect(_on_energy_changed)
	card_hand.card_played.connect(_on_card_played)
	card_hand.card_rejected.connect(_on_card_rejected)
	card_hand.slot_jammed_changed.connect(_on_slot_jammed_changed)
	if card_hand.has_signal(&"card_drawn"):
		card_hand.connect(&"card_drawn", _on_card_drawn)
	if card_hand.has_signal(&"card_used"):
		card_hand.connect(&"card_used", _on_card_used)
	if _has_discard_signal:
		card_hand.connect(&"card_discarded", _on_card_discarded)
	if card_hand.has_signal(&"slot_cooldown_started"):
		card_hand.connect(&"slot_cooldown_started", _on_slot_cooldown_started)
	if card_hand.has_signal(&"slot_ready"):
		card_hand.connect(&"slot_ready", _on_slot_ready)
	if _has_deck_signal and deck_pile != null:
		card_hand.connect(&"deck_counts_changed", deck_pile.set_counts)
	if active_effects != null:
		active_effects.bind(card_hand)
	set_process(false)
	_on_hand_changed(card_hand.hand)


func get_view(slot: int) -> CardView:
	return _views[slot] if slot >= 0 and slot < _views.size() else null


## Slot of the card under a point of the viewport, or -1 (empty slots don't count).
func get_slot_at(viewport_position: Vector2) -> int:
	if not is_visible_in_tree():
		return -1
	for slot: int in _views.size():
		var view: CardView = _views[slot]
		var local: Vector2 = view.get_global_transform_with_canvas().affine_inverse() * viewport_position
		if view.card != null and Rect2(Vector2.ZERO, view.size).has_point(local):
			return slot
	return -1


## Lights the card while a finger is on it.
func set_slot_held(slot: int, held: bool) -> void:
	var view: CardView = get_view(slot)
	if view != null:
		view.set_highlighted(held)


## Phones have no keys: the corner stays clean there.
func _key_hint(slot: int) -> String:
	if slot >= KEY_HINTS.size() or OS.has_feature("mobile") \
			or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return ""
	return KEY_HINTS[slot]


func _on_hand_changed(hand: Array[CardData]) -> void:
	var inserted: int = 0
	for slot: int in _views.size():
		var card: CardData = hand[slot] if slot < hand.size() else null
		var view: CardView = _views[slot]
		view.set_card(card, _key_hint(slot),
				_card_hand.get_card_cost(card))
		if card != _shown[slot]:
			_shown[slot] = card
			if card != null:
				_refresh_uses(slot)
				# A whole new hand (start of floor) comes in one card after another.
				view.play_insert(0.08 * float(inserted))
				inserted += 1
		if _card_hand.is_slot_jammed(slot):
			view.set_jammed(true)
	_on_energy_changed(_card_hand.energy, _card_hand.max_energy)
	_refresh_deck()


## Richer CardHand: the card enters its slot (after the draw delay).
func _on_card_drawn(card: CardData, slot: int) -> void:
	var view: CardView = get_view(slot)
	if view == null or _shown[slot] == card:
		return
	_shown[slot] = card
	view.set_card(card, _key_hint(slot), _card_hand.get_card_cost(card))
	_refresh_uses(slot)
	view.play_insert()
	_refresh_deck()


## Richer CardHand: the card was used and stays (uses left).
func _on_card_used(_card: CardData, slot: int, uses_left: int) -> void:
	var view: CardView = get_view(slot)
	if view != null:
		view.play_read(uses_left)


## Richer CardHand: the card leaves the hand. A copy is read and flies to the
## discard tray while the slot empties.
func _on_card_discarded(card: CardData, slot: int) -> void:
	var view: CardView = get_view(slot)
	if view == null:
		return
	_spawn_ghost(card, view)
	_shown[slot] = null
	view.set_card(null, _key_hint(slot))
	view.set_cooldown(0.0, 0.0)
	_refresh_deck()


func _on_card_played(card: CardData, slot: int) -> void:
	if _has_discard_signal:
		return
	# Basic CardHand: the card always leaves and the slot already holds the next one.
	var view: CardView = get_view(slot)
	if view != null:
		_spawn_ghost(card, view)


func _on_card_rejected(slot: int, reason: StringName) -> void:
	var view: CardView = get_view(slot)
	if view != null:
		view.play_reject(reason)
	card_rejected.emit(slot, reason)


func _on_slot_jammed_changed(slot: int, jammed: bool) -> void:
	var view: CardView = get_view(slot)
	if view != null:
		view.set_jammed(jammed)


func _on_slot_cooldown_started(slot: int, seconds: float) -> void:
	if slot < 0 or slot >= _views.size():
		return
	_cooldown_total[slot] = seconds
	_views[slot].set_cooldown(seconds, seconds)
	set_process(true)


func _on_slot_ready(slot: int) -> void:
	if slot < 0 or slot >= _views.size():
		return
	_views[slot].set_cooldown(0.0, _cooldown_total[slot])
	_cooldown_total[slot] = 0.0


## Only runs while a slot is cooling down.
func _process(_delta: float) -> void:
	var cooling: bool = false
	for slot: int in _views.size():
		var total: float = _cooldown_total[slot]
		if total <= 0.0:
			continue
		var left: float = float(_card_hand.call(&"get_slot_cooldown", slot)) if _has_cooldown_query else 0.0
		_views[slot].set_cooldown(left, total)
		if left > 0.0:
			cooling = true
		else:
			_cooldown_total[slot] = 0.0
	if not cooling:
		set_process(false)
	_on_energy_changed(_card_hand.energy, _card_hand.max_energy)


func _on_energy_changed(energy: float, _max_energy: float) -> void:
	for slot: int in _views.size():
		var view: CardView = _views[slot]
		var short: bool = view.card != null and energy < float(_card_hand.get_card_cost(view.card))
		var affordable: bool = _card_hand.can_afford(view.card)
		var ready_to_use: bool = _cooldown_total[slot] <= 0.0 and not _card_hand.is_slot_jammed(slot)
		# Playable with a red cost = it will be paid with hull (Pacto de sangre).
		view.set_playable(affordable and ready_to_use, short)


func _refresh_uses(slot: int) -> void:
	if _has_uses_query:
		_views[slot].set_uses_left(int(_card_hand.call(&"get_uses_left", slot)))


func _refresh_deck() -> void:
	# Also with deck_counts_changed: it may have fired before bind().
	if deck_pile == null or _card_hand.deck == null:
		return
	deck_pile.set_counts(_card_hand.deck.draw_pile.size(), _card_hand.deck.discard_pile.size())


## A throwaway copy of the card: scanned, then shrinks into the discard tray.
func _spawn_ghost(card: CardData, view: CardView) -> void:
	if card == null:
		return
	var ghost: CardView = CARD_VIEW_SCENE.instantiate()
	ghost.top_level = true
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.focus_mode = Control.FOCUS_NONE
	add_child(ghost)
	ghost.set_card(card)
	ghost.size = view.size
	ghost.global_position = view.get_body_global_position()
	ghost.pivot_offset = ghost.size * 0.5
	ghost.play_read()
	var target: Vector2 = ghost.global_position + Vector2(0.0, -140.0)
	# A once_per_floor card does not go to the tray: it just floats away.
	if not card.once_per_floor and deck_pile != null and deck_pile.is_visible_in_tree():
		target = deck_pile.get_discard_point() - ghost.size * 0.5
	var tween: Tween = ghost.create_tween().set_parallel()
	tween.tween_property(ghost, "global_position:y", ghost.global_position.y - 30.0, 0.18) \
			.set_ease(Tween.EASE_OUT)
	tween.chain().set_parallel()
	tween.tween_property(ghost, "global_position", target, GHOST_TIME) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(ghost, "scale", Vector2(0.2, 0.2), GHOST_TIME).set_ease(Tween.EASE_IN)
	tween.tween_property(ghost, "rotation", 0.35, GHOST_TIME)
	tween.tween_property(ghost, "modulate:a", 0.0, GHOST_TIME * 0.5).set_delay(GHOST_TIME * 0.5)
	tween.chain().tween_callback(ghost.queue_free)
