extends SceneTree
## Magnet enemies pull the ship and the bullets, never their own squad: allies used
## to end up glued to one point and the floor dragged on. Black holes pull everyone.
## Run: godot --headless --path game -s res://tests/gameplay/magnet_pull_test.gd

const ENEMY_SCENE: String = "res://entities/enemies/enemy.tscn"
const MAGNETS: Array[String] = ["magnet", "ironclad"]

var _failed: bool = false


func _initialize() -> void:
	await process_frame
	for id: String in MAGNETS:
		_check_magnet(id)
	_check_black_hole()
	GravityField.clear()
	print("magnet_pull_test: ", "FAILED" if _failed else "OK")
	quit(1 if _failed else 0)


func _check_magnet(id: String) -> void:
	GravityField.clear()
	var world := Node2D.new()
	root.add_child(world)
	_spawn(world, id, Vector2.ZERO)
	var ally: Enemy = _spawn(world, "javelin", Vector2(200.0, 0.0))
	_check(GravityField.well_count == 1, "%s: has a well" % id)
	_check(GravityField.pull_at(ally.global_position).x < 0.0, "%s: pulls the ship" % id)
	_check(GravityField.pull_at(ally.global_position, true).x < 0.0, "%s: pulls the bullets" % id)
	ally._movement.update_gravity(1.0)
	_check(ally.global_position == Vector2(200.0, 0.0), "%s: leaves its ally in place" % id)
	world.free()


func _check_black_hole() -> void:
	GravityField.clear()
	var world := Node2D.new()
	root.add_child(world)
	var enemy: Enemy = _spawn(world, "javelin", Vector2(200.0, 0.0))
	GravityField.add_well(Vector2.ZERO, 22000.0, 90.0, 40.0)
	enemy._movement.update_gravity(0.5)
	_check(enemy.global_position.x < 200.0, "a black hole still pulls enemies")
	world.free()


func _spawn(world: Node2D, id: String, at: Vector2) -> Enemy:
	var target := Node2D.new()
	world.add_child(target)
	target.position = Vector2(0.0, 600.0)
	var pool := EnemyProjectilePool.new()
	world.add_child(pool)
	var enemy: Enemy = (load(ENEMY_SCENE) as PackedScene).instantiate()
	world.add_child(enemy)
	enemy.activate(load("res://data/enemies/%s.tres" % id) as EnemyData, target, at, pool)
	return enemy


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failed = true
		printerr("magnet_pull_test FAIL: ", label)
