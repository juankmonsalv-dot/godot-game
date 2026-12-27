extends SceneTree
## An enemy dies only once, even when the ship answers its ram or its blast by
## hurting it (Onda de rechazo). Dying twice put it twice in the spawner's pool
## and a later wave never ended.
## Run: godot --headless --path game -s res://tests/gameplay/enemy_death_test.gd

const ENEMY_SCENE: String = "res://entities/enemies/enemy.tscn"

var _failed: bool = false


## A ship that strikes back at `enemy` whenever it is hit.
class SpikyShip extends Node2D:
	var enemy: Enemy
	var hits: int = 0

	func take_damage(_amount: int) -> void:
		hits += 1
		if hits < 10:
			enemy.take_damage(9999.0)


func _initialize() -> void:
	await process_frame
	_check_ram(load("res://data/enemies/%s.tres" % _find_enemy(false)))
	_check_ram(load("res://data/enemies/%s.tres" % _find_enemy(true)))
	print("enemy_death_test: ", "FAILED" if _failed else "OK")
	quit(1 if _failed else 0)


## Id of an enemy that hurts by touching, with or without a blast when it dies.
func _find_enemy(blasts: bool) -> String:
	for file: String in DirAccess.get_files_at("res://data/enemies"):
		var data: EnemyData = load("res://data/enemies/" + file.trim_suffix(".remap")) as EnemyData
		if data != null and not data.contact_harmless and data.contact_damage > 0 \
				and data.surprise_bomb_chance <= 0.0 and (data.blast_radius > 0.0) == blasts:
			return file.get_basename().trim_suffix(".tres")
	_check(false, "no enemy with blast = %s" % blasts)
	return ""


func _check_ram(data: EnemyData) -> void:
	var world := Node2D.new()
	root.add_child(world)
	var pool := EnemyProjectilePool.new()
	world.add_child(pool)
	var ship := SpikyShip.new()
	world.add_child(ship)
	var enemy: Enemy = (load(ENEMY_SCENE) as PackedScene).instantiate()
	world.add_child(enemy)
	ship.enemy = enemy
	enemy.activate(data, ship, Vector2(10.0, 0.0), pool)
	var deaths: Array[bool] = []
	enemy.died.connect(func(_enemy: Enemy, by_player: bool) -> void: deaths.append(by_player))
	enemy._on_contact(ship)
	_check(deaths.size() == 1, "%s: rammed the ship and died %d times" % [data.id, deaths.size()])
	_check(not enemy.is_active, "%s: out of play" % data.id)
	# Back from the pool it can die again.
	ship.hits = 10
	enemy.activate(data, ship, Vector2(10.0, 0.0), pool)
	enemy.destroy()
	_check(deaths.size() == 2 and not enemy.is_active, "%s: dies again after coming back" % data.id)
	world.free()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failed = true
		printerr("enemy_death_test FAIL: ", label)
