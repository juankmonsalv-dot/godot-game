extends FloorEvent
## Ion storm (Tormenta de iones): the ship's sensors fail. Only a circle
## around the ship is lit; enemies show for a moment when they shoot and
## their bullets glow. Ends with the wave. See IonStorm.

@export var light_radius: float = 260.0

var _storm: IonStorm


func _on_event_start() -> void:
	_storm = IonStorm.new()
	_storm.light_radius = light_radius
	add_child(_storm)
	var pool: EnemyProjectilePool = context.spawner.get_projectile_pool() if context.spawner != null else null
	_storm.start(context.player, context.camera, pool)
	set_status("Radar sin señal")


func _on_event_stop() -> void:
	if _storm != null:
		_storm.stop(true)
