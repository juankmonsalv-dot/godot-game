class_name SoundData
extends Resource
## One sound of the SoundBank: its id, the files it picks from at random and
## how the Audio autoload plays it. Contract: docs/architecture/contracts/audio.md

@export var id: StringName = &""
## Variants: each play picks one at random, never the last one again.
@export var streams: Array[AudioStream] = []
## Music: paths instead of streams, so a song is only loaded when it is about to play
## (the web version does not even download it before).
@export_file("*.ogg") var files: PackedStringArray = PackedStringArray()
## "Music", "SFX" or "UI" (buses created by the Audio autoload).
@export var bus: StringName = &"SFX"
@export_range(-40.0, 12.0, 0.5) var volume_db: float = 0.0
## Random pitch change per play: 0.06 = up to ±6 %.
@export_range(0.0, 0.5, 0.01) var pitch_jitter: float = 0.0
## Copies of this sound that may sound at once. A new play steals the oldest.
@export_range(1, 16) var max_voices: int = 4
## Seconds a new play must wait after the last one (plays inside are dropped).
@export_range(0.0, 2.0, 0.005) var min_interval: float = 0.03
## Heard from its place in the world (pans and fades with distance).
@export var positional: bool = false
## Looping sound or music track (played with start_loop / play_music).
@export var loop: bool = false
## Music: beats per minute in bars of four, so play_music_on_bar() can leave this
## track at the end of a bar. 0 = unknown.
@export_range(0.0, 300.0) var bpm: float = 0.0

var _last_pick: int = -1


func pick_stream() -> AudioStream:
	if streams.is_empty():
		return null
	if streams.size() == 1:
		return streams[0]
	_last_pick = (_last_pick + 1 + randi() % (streams.size() - 1)) % streams.size() if _last_pick >= 0 else randi() % streams.size()
	return streams[_last_pick]


## Seconds in one bar, 0 when the tempo is unknown.
func get_bar_length() -> float:
	return 240.0 / bpm if bpm > 0.0 else 0.0


func has_audio() -> bool:
	return not streams.is_empty() or not files.is_empty()


## One of `files` at random, or "" if this sound has streams instead.
func pick_file() -> String:
	return "" if files.is_empty() else files[randi() % files.size()]
