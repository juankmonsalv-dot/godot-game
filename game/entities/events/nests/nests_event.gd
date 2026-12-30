extends FieldEvent
## "Nidos": three nests hatch when time runs out. Destroy them first: each one
## broken in time adds minerals; each one left releases hatchlings.

const TEXTURE: Texture2D = preload("res://assets/textures/events/nest.png")
const HATCHLING: EnemyData = preload("res://data/enemies/swarmling.tres")
const COLOR := Color(1.0, 0.62, 0.36)

@export var nest_count: int = 3
@export var hatch_time: float = 25.0
@export var base_health: int = 300
@export var health_per_floor: float = 30.0
@export var minerals_per_nest: int = 3
@export var hatchlings: int = 5

var nests: Array[EventTarget] = []
var destroyed_count: int = 0
var has_hatched: bool = false


func _on_event_start() -> void:
	hold_floor()
	for spot: Vector2 in pick_spots(nest_count, 300.0, 420.0):
		var nest := EventTarget.new()
		nest.texture = TEXTURE
		nest.radius = 27.0
		nest.bar_offset = -44.0
		nest.max_health = base_health + roundi(health_per_floor * context.floor_number)
		nest.position = to_local(spot)
		add_child(nest)
		nest.destroyed.connect(_on_nest_destroyed)
		nests.append(nest)
		point_at(nest, "Nido", COLOR)
	_update_status()


func _judge() -> bool:
	return destroyed_count > 0


func _on_event_process(_delta: float) -> void:
	if has_hatched:
		return
	if elapsed >= hatch_time:
		_hatch()
		return
	# The closer to hatching, the faster and harder they beat.
	var ripe: float = elapsed / hatch_time
	for nest: EventTarget in nests:
		if not nest.is_destroyed:
			nest.pulse = 1.0 + (0.03 + 0.07 * ripe) * sin(elapsed * (3.0 + 6.0 * ripe))
			nest.queue_redraw()
	_update_status()


func _hatch() -> void:
	has_hatched = true
	for nest: EventTarget in nests:
		if nest.is_destroyed:
			continue
		var at: Vector2 = nest.global_position
		nest.is_destroyed = true
		nest.collision_layer = 0
		nest.hide()
		stop_pointing_at(nest)
		NeonFx.explosion(at, COLOR, 30.0)
		play_sound(&"nest_hatch", at)
		if context.spawner != null:
			for i: int in hatchlings:
				context.spawner.spawn_enemy_at(HATCHLING, at + Vector2.from_angle(TAU * float(i) / float(hatchlings)) * 26.0)
	set_status("¡Eclosión! Nidos destruidos %d/%d" % [destroyed_count, nests.size()])
	release_floor()


func _on_nest_destroyed(nest: EventTarget) -> void:
	destroyed_count += 1
	reward.minerals += minerals_per_nest
	stop_pointing_at(nest)
	NeonFx.explosion(nest.global_position, COLOR, 32.0)
	play_sound(&"enemy_death_big", nest.global_position)
	if destroyed_count == nests.size():
		has_hatched = true
		set_status("¡Nidos destruidos!")
		release_floor()
	else:
		_update_status()


func _update_status() -> void:
	var text: String = "Nidos %d/%d · Eclosionan en %d s" % [destroyed_count, nests.size(), ceili(maxf(0.0, hatch_time - elapsed))]
	if text != status_text:
		set_status(text)
