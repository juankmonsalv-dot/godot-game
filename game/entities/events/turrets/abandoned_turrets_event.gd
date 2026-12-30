extends FieldEvent
## "Torretas abandonadas": three turrets are off. Stay 3 s next to one and it
## fights for the ship until the floor ends or it breaks. All three on and
## alive at the end = extra money.

@export var turret_count: int = 3
@export var base_health: int = 840
@export var health_per_floor: float = 60.0
## Part of the ship's damage each turret shot does.
@export var damage_share: float = 0.6

var turrets: Array[AllyTurret] = []


func _on_event_start() -> void:
	for spot: Vector2 in pick_spots(turret_count, 260.0, 380.0):
		var turret := AllyTurret.new()
		turret.max_health = base_health + roundi(health_per_floor * context.floor_number)
		turret.ship = context.player
		turret.spawner = context.spawner
		if context.player != null:
			turret.shot_damage = context.player.damage * damage_share
		turret.position = to_local(spot)
		add_child(turret)
		turret.activated.connect(_on_activated)
		turret.destroyed.connect(_on_destroyed)
		turrets.append(turret)
		point_at(turret, "Torreta", AllyTurret.COLOR)
	_update_status()


func count_on() -> int:
	var total: int = 0
	for turret: AllyTurret in turrets:
		if turret.is_on and not turret.is_destroyed:
			total += 1
	return total


func _judge() -> bool:
	return count_on() == turrets.size()


func _on_activated(turret: AllyTurret) -> void:
	stop_pointing_at(turret)
	play_sound(&"turret_online", turret.global_position)
	NeonFx.ring(turret.global_position, AllyTurret.COLOR, 70.0)
	_update_status()


func _on_destroyed(turret: AllyTurret) -> void:
	NeonFx.explosion(turret.global_position, AllyTurret.COLOR, 26.0)
	play_sound(&"enemy_death_big", turret.global_position)
	_update_status()


func _update_status() -> void:
	var lost: int = 0
	for turret: AllyTurret in turrets:
		lost += 1 if turret.is_destroyed else 0
	var text: String = "Torretas encendidas %d/%d" % [count_on(), turrets.size()]
	set_status(text + (" · Perdidas %d" % lost if lost > 0 else ""))
