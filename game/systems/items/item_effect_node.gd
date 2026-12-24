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


## The ship's own ability, or null (test scenes, runs without a chosen ship).
func get_ability() -> ShipAbilityController:
	if player != null:
		for child: Node in player.get_children():
			if child is ShipAbilityController:
				return child as ShipAbilityController
	return null


## A canvas in the world, in global coordinates: `painter(canvas)` draws it
## every frame. It goes away with this node.
func add_sketch(painter: Callable, layer: int = 0) -> EffectSketch:
	var sketch := EffectSketch.new()
	sketch.painter = painter
	sketch.z_index = layer
	player.get_parent().add_child.call_deferred(sketch)
	tree_exiting.connect(sketch.queue_free)
	return sketch


## Where the fight happens: the spawner's bounds, or a box around the ship in
## scenes without an arena.
func get_arena() -> Rect2:
	if spawner != null and spawner.spawn_bounds.has_area():
		return spawner.spawn_bounds
	return Rect2(player.global_position - Vector2(800.0, 450.0), Vector2(1600.0, 900.0))


func is_fighting() -> bool:
	return spawner != null and spawner.is_running and not player.is_dead


## Hurts every enemy, and the boss, within `radius` of `center`, with no ring
## or push (Shockwave.blast has them). Returns how many.
func hurt_near(center: Vector2, radius: float, damage: int) -> int:
	var hits: int = 0
	for enemy: Enemy in spawner.get_active_enemies():
		var reach: float = radius + enemy.data.radius
		if enemy.global_position.distance_squared_to(center) <= reach * reach:
			enemy.take_damage(damage)
			hits += 1
	var boss: Boss = spawner.current_boss
	if is_instance_valid(boss) and boss.is_fighting \
			and boss.global_position.distance_to(center) <= radius + Shockwave.BOSS_REACH:
		boss.apply_damage(damage)
		hits += 1
	return hits


## The item's own sound, at the ship ("item_<name>" in the sound bank).
func play_item_sound(sound: StringName) -> void:
	if player != null and player.is_inside_tree():
		Sfx.play_at(sound, player.global_position)


func add_money(amount: int) -> void:
	# By path: class_name scripts compile before the autoloads in -s tests.
	var game_state: Node = get_node_or_null(^"/root/GameState")
	if game_state != null:
		game_state.call(&"add_loot", amount, 0)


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
