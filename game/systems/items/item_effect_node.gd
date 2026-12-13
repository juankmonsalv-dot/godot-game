class_name ItemEffectNode
extends Node
## Runtime half of an ItemEffect: lives under the ItemInventory for the rest of
## the run. Subclasses override _setup(); player, card_hand and spawner are
## ready to use there (card_hand and spawner can be null in test scenes).

const POPUP_RISE: float = 48.0
const POPUP_TIME: float = 1.1
const POPUP_WIDTH: float = 240.0

var effect: ItemEffect
var inventory: ItemInventory
var player: Player:
	get:
		return inventory.player if inventory != null else null
var card_hand: CardHand:
	get:
		return inventory.card_hand if inventory != null else null
var spawner: WaveSpawner:
	get:
		return inventory.spawner if inventory != null else null


func _ready() -> void:
	if player == null:
		push_error("%s: the inventory has no player" % name)
		return
	_setup()


func _setup() -> void:
	pass


## Short floating text over the ship (feedback when an item triggers).
func show_popup(text: String, color: Color) -> void:
	if player == null or not player.is_inside_tree() or player.get_parent() == null:
		return
	var label := Label.new()
	label.text = text
	label.modulate = color
	label.z_index = 10
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(POPUP_WIDTH, 0.0)
	label.add_theme_font_size_override(&"font_size", 22)
	label.add_theme_constant_override(&"outline_size", 6)
	label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	player.get_parent().add_child(label)
	label.position = player.position + Vector2(-POPUP_WIDTH * 0.5, -64.0)
	var tween: Tween = label.create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, ^"position:y", label.position.y - POPUP_RISE, POPUP_TIME)
	# Stays solid for most of its life, then fades quickly.
	tween.tween_property(label, ^"modulate:a", 0.0, POPUP_TIME * 0.4).set_delay(POPUP_TIME * 0.6)
	tween.chain().tween_callback(label.queue_free)
