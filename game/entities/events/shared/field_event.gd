class_name FieldEvent
extends FloorEvent
## Base of the floor events that put pieces in the arena (issue #209): keeps the
## floor open until the event is decided, edge arrows, sounds and instant loot.
## Subclasses that override _on_event_stop() must call super().

## The audio hooks play it (scripts here never touch the Audio autoload).
signal sound_requested(id: StringName, at: Vector2)

const HIT_SOURCE_PATH: String = "res://systems/meta/hit_source.gd"

var _indicators: Dictionary = {}
var _holding: bool = false


## The floor waits for the event: clearing the wave does not end it until release_floor().
func hold_floor() -> void:
	if context.spawner != null:
		_holding = true
		context.spawner.hold_clear = true


## The event is decided: the floor ends when the wave is cleared, or now if it already was.
func release_floor() -> void:
	if not _holding:
		return
	_holding = false
	var spawner: WaveSpawner = context.spawner
	spawner.hold_clear = false
	if spawner.is_timeline_done() and spawner.alive_count <= 0:
		# Deferred: this may run inside a physics callback.
		spawner.finish_wave.call_deferred()


func play_sound(id: StringName, at: Vector2) -> void:
	sound_requested.emit(id, at)


## Arrow on the edge of the screen (and minimap icon) towards `target`.
func point_at(target: Node2D, label: String, color: Color) -> void:
	if context.hud == null:
		return
	var indicator := OffscreenIndicator.new()
	indicator.target = target
	indicator.color = color
	indicator.label = label
	context.hud.add_child(indicator)
	_indicators[target] = indicator


func stop_pointing_at(target: Node2D) -> void:
	var indicator: Variant = _indicators.get(target)
	_indicators.erase(target)
	if is_instance_valid(indicator):
		(indicator as Node).queue_free()


## Loot paid at once, whatever happens to the event later.
func pay(money: int, minerals: int) -> void:
	var state: Node = get_node_or_null(^"/root/GameState")
	if state != null:
		state.call(&"add_loot", money, minerals)


## Random card of the reward pool, straight into the deck. Returns its name ("" = none).
func give_card() -> String:
	if context.reward_pool == null or context.card_hand == null:
		return ""
	var cards: Array[CardData] = context.reward_pool.pick_random(1, context.rng,
			CardPool.progress_for_floor(context.floor_number))
	if cards.is_empty():
		return ""
	context.card_hand.add_card_to_collection(cards[0])
	return cards[0].display_name


## One hit to the ship. `source` tells the final report what did it, once
## HitSource (PR #199) is in the game; without it the hit works the same.
func hurt_ship(source: StringName, amount: int = 1) -> void:
	if context.player == null:
		return
	if ResourceLoader.exists(HIT_SOURCE_PATH):
		(load(HIT_SOURCE_PATH) as GDScript).call(&"mark", source)
	context.player.take_damage(amount)


## Hits every enemy within `radius` of `center` (boss not included).
func damage_enemies(center: Vector2, radius: float, amount: int) -> void:
	if context.spawner == null:
		return
	for enemy: Enemy in context.spawner.get_active_enemies():
		if enemy.is_active and enemy.global_position.distance_to(center) <= radius + enemy.data.radius:
			enemy.take_damage(amount)


func ship_position() -> Vector2:
	return context.player.global_position if context.player != null else Vector2.ZERO


## Points inside the arena, away from the ship and from each other.
func pick_spots(count: int, from_ship: float, apart: float, margin: float = 220.0) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	for i: int in count:
		var best: Vector2 = Vector2.ZERO
		var best_room: float = -INF
		for attempt: int in 24:
			var point: Vector2 = context.random_point(margin) if context.arena_bounds.has_area() \
					else ship_position() + Vector2.from_angle(context.rng.randf() * TAU) * from_ship * 1.5
			var room: float = minf(0.0, point.distance_to(ship_position()) - from_ship)
			for other: Vector2 in spots:
				room = minf(room, point.distance_to(other) - apart)
			if room > best_room:
				best = point
				best_room = room
			if room >= 0.0:
				break
		spots.append(best)
	return spots


func _on_event_stop() -> void:
	for target: Variant in _indicators.keys():
		var indicator: Variant = _indicators[target]
		if is_instance_valid(indicator):
			(indicator as Node).queue_free()
	_indicators.clear()
	if _holding and context.spawner != null:
		context.spawner.hold_clear = false
	_holding = false
