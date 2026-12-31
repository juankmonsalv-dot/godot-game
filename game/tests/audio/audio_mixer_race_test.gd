extends SceneTree
## The mixing thread must never read freed data (godotengine/godot#124217).
## Changes the volume of many voices every frame, as fast as it can, for SECONDS.
## Without the lock in Audio the engine crashes (signal 11) in about one run of
## three, so repeat it a few times. One core and scrambled freed memory help:
##   GLIBC_TUNABLES=glibc.malloc.perturb=165 taskset -c 0 godot --headless \
##     --fixed-fps 60 --path game -s res://tests/audio/audio_mixer_race_test.gd
## Add `-- --no-lock` to see it crash.

const SECONDS: float = 30.0
const VOICES: int = 200
const RATE: int = 44100

var _voices: Array[AudioStreamPlayer] = []
var _started_at: int = 0
var _frames: int = 0


func _initialize() -> void:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = RATE
	var silence := PackedByteArray()
	silence.resize(RATE * 2)
	stream.data = silence
	for i: int in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.stream = stream
		root.add_child(voice)
		voice.play.call_deferred()
		_voices.append(voice)
	_started_at = Time.get_ticks_msec()


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 1 and OS.get_cmdline_user_args().has("--no-lock"):
		root.get_node(^"Audio").set_process(false)
	for voice: AudioStreamPlayer in _voices:
		voice.volume_db = -20.0 - randf()
	if Time.get_ticks_msec() - _started_at < SECONDS * 1000.0:
		return false
	print("audio_mixer_race_test: OK (%d frames)" % _frames)
	return true
