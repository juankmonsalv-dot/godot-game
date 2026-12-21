class_name SpawnerTuningEffect
extends ItemEffect
## Permanent change to every floor through the WaveSpawner's item factors.
## Factors multiply (1 = no change); the extra squad chance adds up.

## Enemy bullets fly this much faster (Gravedad invertida = 0.8).
@export var enemy_projectile_speed_factor: float = 1.0
## Wait before each enemy's first shot (Sabotaje = 2).
@export var first_shot_delay_factor: float = 1.0
## Added to the squad chance of every floor (Apuesta = 0.5); past 100 %, second squads.
@export_range(0.0, 1.0) var extra_squad_chance: float = 0.0


func attach(inventory: ItemInventory) -> void:
	var spawner: WaveSpawner = inventory.spawner
	if spawner == null:
		return
	spawner.enemy_projectile_speed_factor *= enemy_projectile_speed_factor
	spawner.first_shot_delay_factor *= first_shot_delay_factor
	spawner.extra_squad_chance = minf(1.0, spawner.extra_squad_chance + extra_squad_chance)
