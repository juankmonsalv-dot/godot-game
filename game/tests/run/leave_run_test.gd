extends SceneTree
## Leaving a run with enemies alive must not leave them in the shared lists: the next run would
## touch freed enemies (with an Ark alive, the first shot closed the game).
## Exits with code 1 if something stays behind.
## Run: godot --headless --path game -s res://tests/run/leave_run_test.gd

const KINDS: Array[String] = ["ark", "cargo_pod", "patroller", "anemone", "medic"]
const MAX_FRAMES: int = 3000

var _frames: int = 0
var _wait: int = 0
var _step: int = 0


func _initialize() -> void:
	RunMap.auto_pick = true
	change_scene_to_file("res://levels/run/run.tscn")


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > MAX_FRAMES:
		return _fail("timed out at step %d" % _step)
	if _wait > 0:
		_wait -= 1
		return false
	var spawner: WaveSpawner = null
	if current_scene != null:
		spawner = current_scene.get_node_or_null(^"WaveSpawner") as WaveSpawner
	match _step:
		0:
			if spawner == null or not spawner.is_running:
				return false
			for i: int in KINDS.size():
				var data: EnemyData = load("res://data/enemies/%s.tres" % KINDS[i])
				spawner.spawn_enemy_at(data, Vector2(300.0 + 60.0 * i, 0.0))
			_next(30)
		1:
			if Enemy.deflectors.is_empty() or EnemyTactics.blockers.is_empty():
				return _fail("the test enemies never joined the shared lists")
			change_scene_to_file("res://ui/menus/main_menu/main_menu.tscn")
			_next(10)
		2:
			for list: Array in [Enemy.deflectors, EnemyTactics.blockers, EnemyTactics.absorbers]:
				if not list.is_empty():
					return _fail("%d enemies left behind in a shared list" % list.size())
			change_scene_to_file("res://levels/run/run.tscn")
			_next(30)
		3:
			if spawner == null or not spawner.is_running:
				return false
			Input.action_press(&"shoot")
			_next(120)
		4:
			print("leave_run_test: OK")
			quit(0)
			return true
	return false


func _next(frames: int) -> void:
	_step += 1
	_wait = frames


func _fail(message: String) -> bool:
	printerr("leave_run_test: %s" % message)
	quit(1)
	return true
