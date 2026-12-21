extends SceneTree
## Painted backdrops by enemy theme (issue #190): every scene loads, each theme gets its own and
## the general ones without repeats, and the scene shown in a jump matches the floor's theme.
## Run: godot --headless --path game -s res://tests/visual/backdrop_scenes_test.gd
## Exits with code 1 if any check fails.

const Scenes := preload("res://systems/visual/pixel_backdrop/backdrop_scenes.gd")
const Picker := preload("res://systems/visual/pixel_backdrop/backdrop_picker.gd")

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_test_catalog()
	_test_picker()
	await _test_jump()
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		push_error("FAIL " + message)


func _test_catalog() -> void:
	_check(Scenes.SCENES.size() == 25, "25 scenes")
	for scene: StringName in Scenes.SCENES:
		var missing: int = 0
		for layer: Dictionary in Scenes.SCENES[scene].layers:
			if not ResourceLoader.exists(PixelBackdrop.SCENE_TEXTURES % layer.texture):
				missing += 1
		_check(missing == 0 and Scenes.SCENES[scene].sky.size() == 4, "%s: textures and sky" % scene)


func _test_picker() -> void:
	for id: StringName in Picker.OWN:
		_check(ThemeCatalog.get_theme(id) != null, "theme %s exists" % id)
	var used: Dictionary = {}
	for id: StringName in [&"creatures", &"pirates", &"derelict", &"titans", &"nebula", &"order", &"cult", &"machines"]:
		var allowed: Dictionary = Picker.get_weights(id)
		var picker := Picker.new()
		var strays: int = 0
		var repeats: int = 0
		var last: StringName = &"none"
		for i: int in 400:
			var scene: StringName = picker.pick(id)
			strays += 0 if allowed.has(scene) else 1
			repeats += 1 if scene == last else 0
			last = scene
			used[scene] = true
		_check(strays == 0 and repeats == 0, "%s: only its scenes, never twice in a row" % id)
	_check(used.size() == Scenes.SCENES.size() + 1, "every scene comes up (%d)" % used.size())


func _test_jump() -> void:
	var spawner := WaveSpawner.new()
	spawner.themes_enabled = true
	root.add_child(spawner)
	var target := Node2D.new()
	root.add_child(target)
	var backdrop := PixelBackdrop.new()
	backdrop.spawner = spawner
	root.add_child(backdrop)
	_check(backdrop.get_scene_name() == Picker.CLASSIC, "starts with the stage's scenery")
	var wave: WaveData = load("res://data/waves/floor_01.tres")
	spawner.start_wave(wave, target)
	_check(Picker.get_weights(spawner.current_theme.id).has(backdrop.get_scene_name()), "first floor: scene of its theme")
	for i: int in 12:
		spawner.stop_wave()
		backdrop.travel(Vector2(3000.0 * i, 0.0), 0.05)
		var peeked: EnemyTheme = spawner.peek_theme(wave.stage)
		var shown: StringName = backdrop.get_scene_name()
		await create_timer(0.1).timeout
		spawner.start_wave(wave, target)
		if spawner.current_theme != peeked or backdrop.get_scene_name() != shown \
				or not Picker.get_weights(peeked.id).has(shown):
			_check(false, "jump %d: the scene matches the floor's theme and stays" % i)
			return
	_check(true, "12 jumps: the scene matches the floor's theme and stays")
