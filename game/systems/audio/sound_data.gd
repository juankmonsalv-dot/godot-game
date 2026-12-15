class_name SoundData
extends Resource
## One sound of the SoundBank: its id, the files it picks from at random and
## how the Audio autoload plays it. Contract: docs/architecture/contracts/audio.md

@export var id: StringName = &""
## Variants: each play picks one at random.
@export var streams: Array[AudioStream] = []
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


func pick_stream() -> AudioStream:
	if streams.is_empty():
		return null
	if streams.size() == 1:
		return streams[0]
	return streams[randi() % streams.size()]
