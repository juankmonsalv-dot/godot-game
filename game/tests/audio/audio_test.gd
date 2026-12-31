extends SceneTree
## Audio: buses, sound bank, voice limits, volumes from Settings, music and
## the hooks inside a real run (shots, floor start, enemy deaths).
## Exits with code 1 if something breaks.
## Run: godot --headless --path game -s res://tests/audio/audio_test.gd

const MAX_FRAMES: int = 4000

var _frames: int = 0
var _step: int = 0
var _wait: int = 0
var _audio: Node
var _old_player: AudioStreamPlayer


func _initialize() -> void:
	# The route map waits for a pick: this test is about something else.
	RunMap.auto_pick = true
	Engine.time_scale = 4.0


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > MAX_FRAMES:
		return _fail("timed out at step %d" % _step)
	if _wait > 0:
		_wait -= 1
		return false
	match _step:
		0:
			_audio = root.get_node_or_null(^"Audio")
			if _audio == null:
				return _fail("no Audio autoload")
			var error: String = _check_static()
			if not error.is_empty():
				return _fail(error)
			error = _check_boss_songs()
			if not error.is_empty():
				return _fail(error)
			_audio.call(&"play_music", &"music_boss_borer_p1", 0.0)
			_old_player = _get_music_player()
		1:
			# Off the beat, so the change has to wait for the bar.
			if _old_player.get_playback_position() < 0.4:
				return false
			_audio.call(&"play_music_on_bar", &"music_boss_borer_p2")
			if _get_music_player() != _old_player:
				return _fail("the boss song did not wait for the bar")
		2:
			var player: AudioStreamPlayer = _get_music_player()
			if player == _old_player:
				return false
			var bar: float = _get_sound(&"music_boss_borer_p1").get_bar_length()
			var late: float = _old_player.get_playback_position() - bar
			if late < -0.05 or late > 0.4:
				return _fail("the boss song changed %.2f s away from the bar" % late)
			if not player.playing or not player.stream.resource_path.ends_with("music_boss_borer_p2.ogg"):
				return _fail("the second boss song does not play")
			_audio.call(&"stop_music", 0.0)
			change_scene_to_file("res://levels/run/run.tscn")
			_wait = 10
		3:
			var scene: Node = current_scene
			if scene == null or scene.name != "Run":
				return false
			# The ship does not dodge, and dying stops the music.
			scene.get_node(^"Player").set(&"hp", 9999)
			Input.action_press(&"shoot")
			_wait = 120
		4:
			Input.action_release(&"shoot")
			var counts: Dictionary = _audio.get(&"play_counts")
			for id: StringName in [&"shot", &"floor_start"]:
				if int(counts.get(id, 0)) == 0:
					return _fail("'%s' never played in a run" % id)
			var shot_error: String = _check_ship_shots(current_scene.get_node(^"Player"))
			if not shot_error.is_empty():
				return _fail(shot_error)
			var song: String = String(_audio.get(&"current_music"))
			if not (song.begins_with("music_stage") or song.begins_with("music_theme")):
				return _fail("run did not start floor music (%s)" % song)
			var spawner: WaveSpawner = current_scene.find_child("WaveSpawner", true, false) as WaveSpawner
			if spawner == null:
				return _fail("no WaveSpawner in run")
			if spawner.get_active_enemies().is_empty():
				return false  # Wait for the first squad.
			spawner.damage_all_enemies(9999, false, true)
			var error: String = _check_theme_music(spawner)
			if not error.is_empty():
				return _fail(error)
			_wait = 5
		5:
			var counts: Dictionary = _audio.get(&"play_counts")
			var deaths: int = 0
			for id: StringName in counts:
				if String(id).begins_with("enemy_death"):
					deaths += int(counts[id])
			if deaths == 0:
				return _fail("enemy deaths made no sound")
			if int(_audio.call(&"get_active_voice_count")) > int(_audio.call(&"get_voice_capacity")):
				return _fail("more voices than the pool")
			print("audio_test: OK (%d plays, %d dropped, %d stolen)" % [_sum(counts), _audio.get(&"dropped_count"), _audio.get(&"stolen_count")])
			quit(0)
			return true
	_step += 1
	return false


func _get_music_player() -> AudioStreamPlayer:
	return (_audio.get(&"_music_players") as Array)[int(_audio.get(&"_music_index"))]


func _get_sound(id: StringName) -> SoundData:
	return (_audio.get(&"_sounds") as Dictionary).get(id)


## Every boss has a song per phase with a known tempo, and its phases choose it.
func _check_boss_songs() -> String:
	var hooks: Node
	for child: Node in _audio.get_children():
		if child is AudioHooks:
			hooks = child
	for id: StringName in _ids_in("res://data/bosses"):
		for phase: int in 3:
			var song := StringName("music_boss_%s_p%d" % [id, phase + 1])
			if _get_sound(song) == null or _get_sound(song).get_bar_length() <= 0.0:
				return "bank lacks '%s' or its bpm" % song
			if phase == 0:
				hooks.call(&"_start_boss_music", id)
			else:
				hooks.call(&"_on_boss_phase", phase, id)
			if _audio.get(&"current_music") != song:
				return "%s phase %d plays '%s'" % [id, phase + 1, _audio.get(&"current_music")]
		hooks.call(&"_on_boss_phase", 1, id)
		hooks.call(&"_on_boss_phase", 2, &"another_boss")
		if _audio.get(&"current_music") != StringName("music_boss_%s_p3" % id):
			return "the music of %s went back a phase" % id
	hooks.set(&"_music_override", &"")
	_audio.call(&"stop_music", 0.0)
	return ""


func _ship_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for ship: Resource in load("res://data/ships/ship_catalog.tres").get(&"ships"):
		ids.append(ship.get(&"id"))
	return ids


## Each ship fires its own sound, and quieter when it fires very fast.
func _check_ship_shots(player: Node) -> String:
	for id: StringName in _ship_ids():
		player.call(&"set_shot_sound", id)
		player.call(&"_shoot")
		if int((_audio.get(&"play_counts") as Dictionary).get(StringName("shot_" + id), 0)) == 0:
			return "ship '%s' does not play its own shot" % id
	var last: AudioStream
	for i: int in 20:
		var stream: AudioStream = _get_sound(&"shot_fighter").pick_stream()
		if stream == last:
			return "the same shot variant twice in a row"
		last = stream
	var usual: float = player.get(&"attack_speed")
	var normal: float = player.call(&"_get_shot_volume_offset")
	player.set(&"attack_speed", usual * 8.0)
	var fast: float = player.call(&"_get_shot_volume_offset")
	player.set(&"attack_speed", usual)
	player.call(&"set_shot_sound", &"")
	return "" if normal == 0.0 and fast <= -8.9 else "shot volume does not fall with fire rate (%.1f, %.1f)" % [normal, fast]


func _check_static() -> String:
	for bus_name: String in ["Music", "SFX", "UI"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			return "missing bus %s" % bus_name
	var bank: SoundBank = _audio.get(&"bank")
	if bank == null or bank.sounds.size() < 40:
		return "sound bank missing or too small"
	var ids: Dictionary = {}
	for sound: SoundData in bank.sounds:
		if not sound.has_audio():
			return "sound '%s' has no files" % sound.id
		if (sound.bus == &"Music") != not sound.files.is_empty():
			return "sound '%s': music goes in files, the rest in streams" % sound.id
		for file: String in sound.files:
			if not ResourceLoader.exists(file, "AudioStream"):
				return "music '%s' lacks %s" % [sound.id, file]
		for stream: AudioStream in sound.streams:
			if stream == null:
				return "sound '%s' has a missing file" % sound.id
		if ids.has(sound.id):
			return "sound id '%s' repeated" % sound.id
		ids[sound.id] = true
		if not [&"Music", &"SFX", &"UI"].has(sound.bus):
			return "sound '%s' on unknown bus %s" % [sound.id, sound.bus]
	for needed: StringName in [&"shot", &"laser_loop", &"chain_zap", &"drone_shot", &"hit", &"enemy_death",
			&"boss_roar", &"card_play", &"item_pickup", &"ui_click", &"music_menu", &"music_stage1",
			&"music_stage2", &"music_stage3", &"music_boss"]:
		if not ids.has(needed):
			return "bank lacks '%s'" % needed
	# Every enemy, boss, card, event and decision has its own sound.
	var coverage: Array[String] = [
		"res://data/enemies|enemy_death_", "res://data/bosses|boss_roar_", "res://data/bosses|boss_death_",
		"res://data/events|event_start_", "res://data/decisions|decision_open_",
	]
	for entry: String in coverage:
		var parts: PackedStringArray = entry.split("|")
		for id: StringName in _ids_in(parts[0]):
			if not ids.has(StringName(parts[1] + id)):
				return "bank lacks '%s%s'" % [parts[1], id]
	for card_id: StringName in _ids_in("res://data/cards"):
		if not ids.has(StringName("card_play_" + card_id)):
			return "bank lacks 'card_play_%s'" % card_id
	for ship_id: StringName in _ship_ids():
		if not ids.has(StringName("shot_" + ship_id)):
			return "bank lacks 'shot_%s'" % ship_id
	for rarity: int in range(1, 5):
		if not ids.has(StringName("item_pickup_r%d" % rarity)):
			return "bank lacks 'item_pickup_r%d'" % rarity
	# Per-sound voice limit: never more than max_voices copies at once.
	var probe := SoundData.new()
	probe.id = &"test_probe"
	probe.streams = [bank.sounds[0].streams[0]]
	probe.max_voices = 3
	probe.min_interval = 0.0
	probe.positional = true
	_audio.call(&"register_sound", probe)
	for i: int in 50:
		_audio.call(&"play_at", &"test_probe", Vector2(i, 0))
	var same: int = 0
	for child: Node in _audio.get_children():
		if child is AudioStreamPlayer2D and child.playing and child.stream == probe.streams[0]:
			same += 1
	if same > 3:
		return "max_voices ignored (%d copies)" % same
	# Flood: 2000 plays of every effect in one frame never exceed the pool.
	for i: int in 2000:
		var sound: SoundData = bank.sounds[i % bank.sounds.size()]
		if not sound.loop:
			_audio.call(&"play_at", sound.id, Vector2(i, i))
	if int(_audio.call(&"get_active_voice_count")) > int(_audio.call(&"get_voice_capacity")):
		return "voice pool overflow"
	if int(_audio.get(&"dropped_count")) == 0:
		return "min_interval never dropped a flooded sound"
	_audio.call(&"stop_effects")
	# Resolve variants.
	if _audio.call(&"resolve", &"enemy_death", &"no_such_enemy") != &"enemy_death":
		return "resolve should fall back to the base id"
	# Settings volumes reach the buses.
	var settings: Node = root.get_node(^"Settings")
	settings.call(&"set_music_volume", 0.5)
	settings.call(&"set_sfx_volume", 0.25)
	if absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")) - linear_to_db(0.5)) > 0.01:
		return "music volume not applied"
	if absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("UI")) - linear_to_db(0.25)) > 0.01:
		return "effects volume not applied to UI"
	settings.call(&"set_music_volume", 0.0)
	if not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")):
		return "music at 0 is not muted"
	settings.call(&"load_settings")
	settings.call(&"apply_volumes")
	# Music and loops.
	_audio.call(&"play_music", &"music_stage2", 0.0)
	if _audio.get(&"current_music") != &"music_stage2":
		return "play_music did not switch"
	_audio.call(&"stop_music", 0.0)
	var owner := Node.new()
	_audio.call(&"start_loop", &"laser_loop", owner)
	if not _audio.call(&"is_loop_playing", owner):
		return "loop did not start"
	_audio.call(&"stop_loop", owner, 0.0)
	if int(_audio.call(&"get_loop_count")) != 0:
		return "loop did not stop"
	owner.free()
	return ""


## A floor whose theme has a song plays it; the others keep the stage music.
func _check_theme_music(spawner: WaveSpawner) -> String:
	var before: EnemyTheme = spawner.current_theme
	var error: String = ""
	for case: Array in [[&"miners", "music_theme_miners"], [&"no_song", "music_stage"], [&"signal", "music_theme_signal"]]:
		var theme := EnemyTheme.new()
		theme.id = case[0]
		spawner.current_theme = theme
		spawner.wave_started.emit(spawner.current_wave)
		if not String(_audio.get(&"current_music")).begins_with(case[1]):
			error = "theme '%s' plays '%s'" % [case[0], _audio.get(&"current_music")]
	if int((_audio.get(&"play_counts") as Dictionary).get(&"theme_arrive_miners", 0)) == 0:
		error = "faction arrival never played"
	spawner.current_theme = before
	return error


## Ids of the resources in a folder that have one (pools and lists have none).
func _ids_in(folder: String) -> Array[StringName]:
	var result: Array[StringName] = []
	for file: String in DirAccess.get_files_at(folder):
		if not file.ends_with(".tres"):
			continue
		var resource: Resource = load(folder.path_join(file))
		if resource == null or not (&"id" in resource):
			continue
		var id: StringName = resource.get(&"id")
		if id != &"" and not result.has(id):
			result.append(id)
	return result


func _sum(counts: Dictionary) -> int:
	var total: int = 0
	for id: StringName in counts:
		total += int(counts[id])
	return total


func _fail(message: String) -> bool:
	push_error("audio_test: " + message)
	print("audio_test: FAIL " + message)
	quit(1)
	return true
