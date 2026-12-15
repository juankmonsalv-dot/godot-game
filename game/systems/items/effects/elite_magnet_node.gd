class_name EliteMagnetNode
extends KillScrapNode
## Runtime of EliteMagnetEffect: raises the spawner's variant chance and
## pays scrap for every variant killed (also the floor's own variants).


func _setup_tracking() -> void:
	if spawner == null:
		return
	var data: EliteMagnetEffect = effect as EliteMagnetEffect
	spawner.extra_affix_chance = minf(1.0, spawner.extra_affix_chance + data.extra_chance)
	for affix: EnemyAffix in data.affixes:
		if not spawner.extra_affixes.has(affix):
			spawner.extra_affixes.append(affix)
	spawner.enemy_spawned.connect(_on_enemy_spawned)


func _on_enemy_spawned(enemy: Enemy) -> void:
	if enemy.affix != null:
		track(enemy, (effect as EliteMagnetEffect).scrap_pieces)
