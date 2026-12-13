class_name FearNode
extends ItemEffectNode
## Runtime of FearEffect. The spawner emits enemy_spawned for each member
## before squad_spawned, so every enemy seen before the first squad_spawned of
## a wave belongs to the first squad.

var _waiting_first_squad: bool = false


func _setup() -> void:
	if spawner == null:
		return
	spawner.wave_started.connect(_on_wave_started)
	spawner.enemy_spawned.connect(_on_enemy_spawned)
	spawner.squad_spawned.connect(_on_squad_spawned)


func _on_wave_started(_wave: WaveData) -> void:
	_waiting_first_squad = true


func _on_enemy_spawned(enemy: Enemy) -> void:
	if _waiting_first_squad:
		enemy.scale_health((effect as FearEffect).health_factor)


func _on_squad_spawned(_squad: SquadData, _position: Vector2) -> void:
	_waiting_first_squad = false
