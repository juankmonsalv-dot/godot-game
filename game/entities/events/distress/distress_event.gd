extends FloorEvent
## "Nave en apuros": a damaged friendly ship drifts somewhere in the arena while
## the floor's wave attacks. Stay close to it until the tow link charges up to
## rescue it; it rewards you with a card or an item (decided at random when it
## appears, shown on the HUD). If it is destroyed, or the wave is cleared
## before the rescue, the event fails (the floor's normal reward still comes).

const SHIP_SCRIPT: GDScript = preload("res://entities/events/distress/distressed_ship.gd")
const INDICATOR_SCRIPT: GDScript = preload("res://ui/hud/offscreen_indicator.gd")

@export var min_distance_from_player: float = 600.0
@export var base_health: int = 960
@export var health_per_floor: int = 60

var ship: DistressedShip
var gives_card: bool = false
var _indicator: OffscreenIndicator


func _on_event_start() -> void:
	gives_card = context.rng.randf() < 0.5
	# The resource reward is replaced: one card or one item.
	reward.bonus_cards = 1 if gives_card else 0
	reward.bonus_items = 0 if gives_card else 1
	ship = SHIP_SCRIPT.new() as DistressedShip
	ship.name = &"DistressedShip"
	ship.max_health = base_health + health_per_floor * context.floor_number
	add_child(ship)
	ship.global_position = _pick_position()
	ship.rotation = context.rng.randf() * TAU
	ship.start(context.player)
	ship.rescued.connect(_on_rescued)
	ship.destroyed.connect(_on_destroyed)
	ship.rescue_progress_changed.connect(_update_status.unbind(1))
	ship.health_changed.connect(_update_status.unbind(2))
	if context.hud != null:
		_indicator = INDICATOR_SCRIPT.new() as OffscreenIndicator
		_indicator.target = ship
		_indicator.color = DistressedShip.COLOR
		_indicator.label = "Auxilio"
		context.hud.add_child(_indicator)
	_update_status()


func _judge() -> bool:
	return false  # Only a rescue (finish(true) before the wave ends) counts.


func _on_event_stop() -> void:
	if is_instance_valid(_indicator):
		_indicator.queue_free()


func _on_rescued() -> void:
	set_status("¡Rescatada! Te dará %s" % ("una carta" if gives_card else "un objeto"))
	if is_instance_valid(_indicator):
		_indicator.queue_free()
	finish(true)


func _on_destroyed() -> void:
	set_status("La nave fue destruida")
	if is_instance_valid(_indicator):
		_indicator.queue_free()
	finish(false)


func _update_status() -> void:
	if not is_running:
		return
	set_status("Remolque %d %% · Casco %d/%d\nPremio: %s" % [
			roundi(ship.progress * 100.0), ship.health, ship.max_health,
			"carta" if gives_card else "objeto"])


func _pick_position() -> Vector2:
	var player_position: Vector2 = context.player.global_position if context.player != null else Vector2.ZERO
	var best: Vector2 = context.random_point(200.0) if context.arena_bounds.has_area() else Vector2(700.0, 0.0)
	for attempt: int in 10:
		if best.distance_to(player_position) >= min_distance_from_player:
			break
		best = context.random_point(200.0) if context.arena_bounds.has_area() else player_position + Vector2.from_angle(context.rng.randf() * TAU) * min_distance_from_player
	return best
