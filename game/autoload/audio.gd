extends Node
## Central audio: buses, a fixed pool of players with a voice limit, looping
## effects and music with crossfade. Sounds come from the SoundBank
## (res://data/audio/sound_bank.tres) and are named by id.
## Gameplay code calls Sfx.play()/Sfx.play_at() (works from class_name scripts);
## most sounds are wired by signals in AudioHooks (game/systems/audio/), so
## the rest of the game does not need to know about audio.
## Contract: docs/architecture/contracts/audio.md

signal music_changed(track_id: StringName)

const BANK_PATH: String = "res://data/audio/sound_bank.tres"
const BUS_MUSIC: StringName = &"Music"
const BUS_SFX: StringName = &"SFX"
const BUS_UI: StringName = &"UI"
## Players for sounds placed in the world (pan and fade with the camera).
const WORLD_VOICES: int = 32
## Players for sounds without a place (UI, stings, the ship's own gun).
const FLAT_VOICES: int = 16
const DEFAULT_MUSIC_FADE: float = 1.2
## How fast the old track leaves when the new one enters on a bar.
const BAR_MUSIC_FADE: float = 0.12
## Positional sounds fade out over this distance from the camera (px).
const HEARING_DISTANCE: float = 2400.0
const HEARING_ATTENUATION: float = 1.2
const PANNING_STRENGTH: float = 0.8
## Music bus low-pass while the pause menu is open (Hz).
const PAUSED_MUSIC_CUTOFF: float = 900.0

var bank: SoundBank
var current_music: StringName = &""
## Times each id was played (debug panel and tests).
var play_counts: Dictionary = {}
## Plays skipped by min_interval (debug and tests).
var dropped_count: int = 0
## Plays that had to cut another sound short because every voice was busy.
var stolen_count: int = 0

var _sounds: Dictionary = {}
## id -> Time.get_ticks_usec() of its last play.
var _last_played: Dictionary = {}
var _variant_cache: Dictionary = {}
## The voices are AudioStreamPlayer2D (world) and AudioStreamPlayer (flat), or
## WebSfx.Voice on the web: untyped because they only share the members used here.
var _world: Array = []
var _world_ids: Array[StringName] = []
var _world_started: PackedInt64Array = PackedInt64Array()
var _flat: Array = []
var _flat_ids: Array[StringName] = []
var _flat_started: PackedInt64Array = PackedInt64Array()
## owner instance id -> {player, owner, id}
var _loops: Dictionary = {}
var _music_players: Array[AudioStreamPlayer] = []
var _music_index: int = 0
var _music_tween: Tween
var _music_filter: AudioEffectLowPassFilter
## Track waiting for the end of the bar that is playing (null = none).
var _queued_music: SoundData
var _queued_bar_length: float = 0.0
var _queued_bar_index: int = 0
## Only on the web: the browser plays the music (see WebMusic).
var _web_music: WebMusic
## Only on the web: the browser plays the effects (see WebSfx). Loops stay in Godot.
var _web_sfx: WebSfx


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_create_buses()
	_load_bank()
	if WebAudio.is_supported():
		_web_sfx = WebSfx.new([BUS_SFX, BUS_UI])
		_web_music = WebMusic.new(PAUSED_MUSIC_CUTOFF)
	_create_players()
	var settings: Node = get_node_or_null(^"/root/Settings")
	if settings != null and settings.has_method(&"apply_volumes"):
		settings.call(&"apply_volumes")
	var hooks: Node = AudioHooks.new()
	hooks.name = "Hooks"
	add_child(hooks)


func _process(_delta: float) -> void:
	if _web_music == null:
		_wait_for_mixer()
	if _queued_music != null:
		_update_queued_music()
	if _web_music != null:
		_web_music.follow_buses()
		_web_sfx.follow_buses()
	if not _loops.is_empty():
		for key: int in _loops.keys():
			var entry: Dictionary = _loops[key]
			if not is_instance_valid(entry.owner):
				_stop_loop_entry(key, 0.1)


## Works around a crash of the engine (signal 11, godotengine/godot#124217): a
## volume or pan change swaps data that the mixing thread may still be reading,
## and Godot frees the old copy two frames later. The mixer holds this lock for
## its whole step, so taking it once per frame outlives any old copy.
## Remove it when the engine has the fix.
func _wait_for_mixer() -> void:
	AudioServer.lock()
	AudioServer.unlock()


# ---------------------------------------------------------------- effects

## Plays a sound without a place in the world.
func play(id: StringName, volume_offset_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	var data: SoundData = _accept(id)
	if data == null:
		return
	_play_flat(data, volume_offset_db, pitch_scale)


## Plays a sound at a world position (if the sound is not positional, it
## sounds like play()).
func play_at(id: StringName, position: Vector2, volume_offset_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	var data: SoundData = _accept(id)
	if data == null:
		return
	if not data.positional:
		_play_flat(data, volume_offset_db, pitch_scale)
		return
	var index: int = _pick_voice(_world, _world_ids, _world_started, data)
	var player: Variant = _world[index]
	player.stream = data.pick_stream()
	player.bus = data.bus
	player.volume_db = data.volume_db + volume_offset_db
	player.pitch_scale = _pitch(data, pitch_scale)
	player.global_position = position
	player.play()
	_world_ids[index] = data.id
	_world_started[index] = Time.get_ticks_usec()


## Adds or replaces a sound at runtime (tests, mods).
func register_sound(data: SoundData) -> void:
	if data != null and data.id != &"":
		_sounds[data.id] = data
		_variant_cache.clear()


func has_sound(id: StringName) -> bool:
	return _sounds.has(id)


## `id_variant` if the bank has it, else `id`. Cached: cheap every frame.
func resolve(id: StringName, variant: StringName) -> StringName:
	var per_id: Dictionary = _variant_cache.get(id, {})
	if per_id.is_empty():
		_variant_cache[id] = per_id
	var found: Variant = per_id.get(variant)
	if found != null:
		return found
	var candidate: StringName = StringName("%s_%s" % [id, variant])
	var result: StringName = candidate if _sounds.has(candidate) else id
	per_id[variant] = result
	return result


## Voices sounding now (both pools).
func get_active_voice_count() -> int:
	var count: int = 0
	for player: Variant in _world:
		if player.playing:
			count += 1
	for player: Variant in _flat:
		if player.playing:
			count += 1
	return count


func get_voice_capacity() -> int:
	return WORLD_VOICES + FLAT_VOICES


## Stops every effect and loop (not the music). Used when the ship dies or
## the screen changes.
func stop_effects() -> void:
	for player: Variant in _world:
		player.stop()
	for player: Variant in _flat:
		player.stop()
	for key: int in _loops.keys():
		_stop_loop_entry(key, 0.05)


# ---------------------------------------------------------------- loops

## Starts a looping sound tied to `owner` (one loop per owner). It stops when
## stop_loop(owner) is called or the owner is freed.
func start_loop(id: StringName, owner: Object, volume_offset_db: float = 0.0, fade_in: float = 0.1) -> void:
	if owner == null:
		return
	var key: int = owner.get_instance_id()
	if _loops.has(key):
		var current: Dictionary = _loops[key]
		if current.id == id:
			set_loop_volume(owner, volume_offset_db)
			return
		_stop_loop_entry(key, 0.05)
	var data: SoundData = _sounds.get(id)
	if data == null or data.streams.is_empty():
		return
	var player := AudioStreamPlayer.new()
	player.stream = data.pick_stream()
	_set_looping(player.stream)
	player.bus = data.bus
	var target_db: float = data.volume_db + volume_offset_db
	player.volume_db = target_db - 30.0 if fade_in > 0.0 else target_db
	add_child(player)
	player.play()
	if fade_in > 0.0:
		player.create_tween().tween_property(player, ^"volume_db", target_db, fade_in)
	_loops[key] = {player = player, owner = owner, id = id}
	play_counts[id] = int(play_counts.get(id, 0)) + 1


func stop_loop(owner: Object, fade_out: float = 0.15) -> void:
	if owner == null:
		return
	_stop_loop_entry(owner.get_instance_id(), fade_out)


func is_loop_playing(owner: Object) -> bool:
	return owner != null and _loops.has(owner.get_instance_id())


func set_loop_volume(owner: Object, volume_offset_db: float) -> void:
	if owner == null or not _loops.has(owner.get_instance_id()):
		return
	var entry: Dictionary = _loops[owner.get_instance_id()]
	var data: SoundData = _sounds.get(entry.id)
	var player: AudioStreamPlayer = entry.player
	player.volume_db = data.volume_db + volume_offset_db


func set_loop_pitch(owner: Object, pitch_scale: float) -> void:
	if owner == null or not _loops.has(owner.get_instance_id()):
		return
	var player: AudioStreamPlayer = _loops[owner.get_instance_id()].player
	player.pitch_scale = maxf(0.05, pitch_scale)


func get_loop_count() -> int:
	return _loops.size()


# ---------------------------------------------------------------- music

## Crossfades to a track of the bank (bus Music). Same track = nothing happens.
func play_music(id: StringName, fade: float = DEFAULT_MUSIC_FADE) -> void:
	if id == current_music:
		return
	var data: SoundData = _sounds.get(id)
	if data == null or not data.has_audio():
		push_warning("Audio: unknown music '%s'" % id)
		return
	current_music = id
	play_counts[id] = int(play_counts.get(id, 0)) + 1
	_queued_music = null
	if _web_music != null and not data.files.is_empty():
		_web_music.play(data.pick_file(), data.volume_db, fade)
	else:
		_start_music(data, fade)
	music_changed.emit(id)


## Changes track when the bar that is playing ends, so the beat never stumbles.
## `current_music` changes at once. Without a known tempo it is a plain crossfade.
func play_music_on_bar(id: StringName) -> void:
	if id == current_music:
		return
	var data: SoundData = _sounds.get(id)
	var current: SoundData = _sounds.get(current_music)
	var bar_length: float = current.get_bar_length() if current != null else 0.0
	if data == null or not data.has_audio() or bar_length <= 0.0:
		play_music(id)
		return
	current_music = id
	play_counts[id] = int(play_counts.get(id, 0)) + 1
	if _web_music != null and not data.files.is_empty():
		_web_music.play(data.pick_file(), data.volume_db, BAR_MUSIC_FADE, bar_length)
	elif _queued_music != null:
		_queued_music = data  # The track that sounds is still the old one: same bar.
	else:
		_queued_music = data
		_queued_bar_length = bar_length
		_queued_bar_index = floori(_get_music_position() / bar_length)
	music_changed.emit(id)


## Gets a track ready before it is needed (on the web it has to be downloaded).
func prepare_music(id: StringName) -> void:
	var data: SoundData = _sounds.get(id)
	if _web_music != null and data != null and not data.files.is_empty():
		_web_music.prepare(data.files[0])


func _get_music_position() -> float:
	return _music_players[_music_index].get_playback_position() + AudioServer.get_time_since_last_mix()


func _update_queued_music() -> void:
	var position: float = _get_music_position()
	if _music_players[_music_index].playing and floori(position / _queued_bar_length) == _queued_bar_index:
		return
	var data: SoundData = _queued_music
	_queued_music = null
	# The frame arrives a little after the bar: enter that far into the track.
	_start_music(data, BAR_MUSIC_FADE, fposmod(position, _queued_bar_length))


## `from` >= 0 enters at full volume from that second (a change on the bar).
func _start_music(data: SoundData, fade: float, from: float = -1.0) -> void:
	var stream: AudioStream = data.pick_stream() if data.files.is_empty() else load(data.pick_file()) as AudioStream
	if stream == null:
		push_warning("Audio: missing file for music '%s'" % data.id)
		return
	var old: AudioStreamPlayer = _music_players[_music_index]
	_music_index = 1 - _music_index
	var new: AudioStreamPlayer = _music_players[_music_index]
	new.stream = stream
	_set_looping(stream)
	new.volume_db = data.volume_db - 40.0 if fade > 0.0 and from < 0.0 else data.volume_db
	new.play(maxf(from, 0.0))
	if fade > 0.0:
		_restart_music_tween()
		_music_tween.tween_property(new, ^"volume_db", data.volume_db, fade)
		if old.playing:
			_music_tween.tween_property(old, ^"volume_db", -60.0, fade)
		_music_tween.chain().tween_callback(old.stop)
	else:
		_kill_music_tween()
		old.stop()


func stop_music(fade: float = DEFAULT_MUSIC_FADE) -> void:
	if current_music == &"":
		return
	current_music = &""
	_queued_music = null
	if _web_music != null:
		_web_music.stop(fade)
	_kill_music_tween()
	if fade > 0.0:
		_restart_music_tween()
	for player: AudioStreamPlayer in _music_players:
		if not player.playing:
			continue
		if fade > 0.0:
			_music_tween.tween_property(player, ^"volume_db", -60.0, fade)
		else:
			player.stop()
	if fade > 0.0:
		_music_tween.chain().tween_callback(_stop_music_players)
	music_changed.emit(&"")


## Muffles the music (low-pass) while a menu like Pause is open.
func set_music_muffled(muffled: bool) -> void:
	var bus: int = AudioServer.get_bus_index(BUS_MUSIC)
	if bus >= 0 and AudioServer.get_bus_effect_count(bus) > 0:
		AudioServer.set_bus_effect_enabled(bus, 0, muffled)
	if _web_music != null:
		_web_music.set_muffled(muffled)


func is_music_playing() -> bool:
	return current_music != &""


# ---------------------------------------------------------------- inside

## The sound if it may play now (exists, has files, outside min_interval).
func _accept(id: StringName) -> SoundData:
	var data: SoundData = _sounds.get(id)
	if data == null or data.streams.is_empty():
		return null
	var now: int = Time.get_ticks_usec()
	var last: int = _last_played.get(id, -10000000)
	# Game time, not wall time: a faster time_scale (tests) shortens the wait.
	var min_wait_usec: float = data.min_interval * 1000000.0 / maxf(Engine.time_scale, 0.01)
	if float(now - last) < min_wait_usec:
		dropped_count += 1
		return null
	_last_played[id] = now
	play_counts[id] = int(play_counts.get(id, 0)) + 1
	return data


func _play_flat(data: SoundData, volume_offset_db: float, pitch_scale: float) -> void:
	var index: int = _pick_voice(_flat, _flat_ids, _flat_started, data)
	var player: Variant = _flat[index]
	player.stream = data.pick_stream()
	player.bus = data.bus
	player.volume_db = data.volume_db + volume_offset_db
	player.pitch_scale = _pitch(data, pitch_scale)
	player.play()
	_flat_ids[index] = data.id
	_flat_started[index] = Time.get_ticks_usec()


## Index of the voice to use: a free one unless this sound already uses
## max_voices (then its oldest copy), else the oldest voice of the pool.
func _pick_voice(pool: Array, ids: Array[StringName], started: PackedInt64Array, data: SoundData) -> int:
	var free_index: int = -1
	var same_count: int = 0
	var oldest_same: int = -1
	var oldest_any: int = 0
	for i: int in pool.size():
		if not pool[i].playing:
			if free_index < 0:
				free_index = i
			continue
		if ids[i] == data.id:
			same_count += 1
			if oldest_same < 0 or started[i] < started[oldest_same]:
				oldest_same = i
		if started[i] < started[oldest_any] or not pool[oldest_any].playing:
			oldest_any = i
	if same_count >= data.max_voices and oldest_same >= 0:
		stolen_count += 1
		return oldest_same
	if free_index >= 0:
		return free_index
	stolen_count += 1
	return oldest_any


func _pitch(data: SoundData, pitch_scale: float) -> float:
	var pitch: float = pitch_scale
	if data.pitch_jitter > 0.0:
		pitch *= 1.0 + randf_range(-data.pitch_jitter, data.pitch_jitter)
	return clampf(pitch, 0.05, 4.0)


func _stop_loop_entry(key: int, fade_out: float) -> void:
	var entry: Dictionary = _loops.get(key, {})
	if entry.is_empty():
		return
	_loops.erase(key)
	var player: AudioStreamPlayer = entry.player
	if fade_out <= 0.0 or not player.playing:
		player.queue_free()
		return
	var tween: Tween = player.create_tween()
	tween.tween_property(player, ^"volume_db", player.volume_db - 40.0, fade_out)
	tween.tween_callback(player.queue_free)


func _restart_music_tween() -> void:
	_kill_music_tween()
	_music_tween = create_tween().set_parallel(true)


func _kill_music_tween() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = null


func _stop_music_players() -> void:
	if current_music != &"":
		return
	for player: AudioStreamPlayer in _music_players:
		player.stop()


static func _set_looping(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * wav.mix_rate)


func _create_buses() -> void:
	for bus_name: StringName in [BUS_MUSIC, BUS_SFX, BUS_UI]:
		if AudioServer.get_bus_index(bus_name) >= 0:
			continue
		# Not add_bus(): on the web (Godot 4.3) it puts the new bus before
		# Master in the browser's own bus list, and the whole game goes silent.
		var index: int = AudioServer.bus_count
		AudioServer.bus_count = index + 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, &"Master")
	var music: int = AudioServer.get_bus_index(BUS_MUSIC)
	if AudioServer.get_bus_effect_count(music) == 0:
		_music_filter = AudioEffectLowPassFilter.new()
		_music_filter.cutoff_hz = PAUSED_MUSIC_CUTOFF
		AudioServer.add_bus_effect(music, _music_filter, 0)
		AudioServer.set_bus_effect_enabled(music, 0, false)
	# Many explosions at once must not clip: a limiter on everything.
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, limiter)


func _load_bank() -> void:
	bank = load(BANK_PATH) as SoundBank
	if bank == null:
		push_warning("Audio: no sound bank at %s" % BANK_PATH)
		bank = SoundBank.new()
	_sounds = bank.to_dictionary()


func _create_players() -> void:
	for i: int in WORLD_VOICES:
		_world.append(_create_world_voice())
		_world_ids.append(&"")
	_world_started.resize(WORLD_VOICES)
	for i: int in FLAT_VOICES:
		_flat.append(_create_flat_voice())
		_flat_ids.append(&"")
	_flat_started.resize(FLAT_VOICES)
	for i: int in 2:
		var player := AudioStreamPlayer.new()
		player.bus = BUS_MUSIC
		add_child(player)
		_music_players.append(player)


func _create_world_voice() -> Variant:
	if _web_sfx != null:
		return _web_sfx.create_world_voice(get_viewport(), HEARING_DISTANCE, HEARING_ATTENUATION, PANNING_STRENGTH)
	var player := AudioStreamPlayer2D.new()
	player.max_distance = HEARING_DISTANCE
	player.attenuation = HEARING_ATTENUATION
	player.panning_strength = PANNING_STRENGTH
	add_child(player)
	return player


func _create_flat_voice() -> Variant:
	if _web_sfx != null:
		return _web_sfx.create_flat_voice()
	var player := AudioStreamPlayer.new()
	add_child(player)
	return player
