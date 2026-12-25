class_name WebMusic
extends RefCounted
## Music on the web. Godot would have to unpack a whole song before its first note,
## freezing the game for 0.1-0.2 s on a PC and longer on a phone. Here the browser
## downloads the song when it is needed, unpacks it on its own thread and plays it.
## The songs are not in the .pck: they are published beside it, in FOLDER.
## If a song cannot be downloaded or read there is silence, and the next play tries again.

const FOLDER: String = "music/"
const MUTE_DB: float = -80.0
## Songs kept ready to play; each is ~15 MB of memory once unpacked.
const KEPT_SONGS: int = 3

const SCRIPT_SOURCE: String = """
(function (cutoff, kept) {
	const Context = window.AudioContext || window.webkitAudioContext;
	if (!Context) return;
	const ctx = new Context();
	const filter = ctx.createBiquadFilter();
	filter.type = 'lowpass';
	filter.frequency.value = 20000;
	const master = ctx.createGain();
	filter.connect(master);
	master.connect(ctx.destination);
	const songs = new Map();
	let current = null;
	let request = 0;
	// Browsers keep a page silent until it is touched.
	const wake = function () { if (ctx.state !== 'running') ctx.resume(); };
	for (const name of ['pointerdown', 'pointerup', 'touchend', 'keydown']) window.addEventListener(name, wake, true);
	const load = function (url) {
		let song = songs.get(url);
		songs.delete(url);
		if (!song) {
			song = fetch(url).then(function (answer) {
				if (!answer.ok) throw new Error(url + ': ' + answer.status);
				return answer.arrayBuffer();
			}).then(function (bytes) {
				return new Promise(function (done, fail) { ctx.decodeAudioData(bytes, done, fail); });
			});
			song.catch(function () { songs.delete(url); });
		}
		songs.set(url, song);
		while (songs.size > kept) songs.delete(songs.keys().next().value);
		return song;
	};
	const ramp = function (param, to, seconds) {
		const now = ctx.currentTime;
		const from = param.value;
		param.cancelScheduledValues(now);
		param.setValueAtTime(from, now);
		param.linearRampToValueAtTime(to, now + Math.max(seconds, 0.01));
	};
	const fadeOut = function (seconds) {
		if (!current) return;
		ramp(current.gain.gain, 0, seconds);
		current.source.stop(ctx.currentTime + seconds + 0.05);
		current = null;
	};
	window.gameMusic = {
		play: function (url, volume, seconds) {
			const mine = ++request;
			load(url).then(function (buffer) {
				if (mine !== request) return;
				fadeOut(seconds);
				const source = ctx.createBufferSource();
				const gain = ctx.createGain();
				source.buffer = buffer;
				source.loop = true;
				gain.gain.value = 0;
				source.connect(gain);
				gain.connect(filter);
				source.onended = function () { gain.disconnect(); };
				source.start();
				ramp(gain.gain, volume, seconds);
				current = { source: source, gain: gain };
			}).catch(function (error) {
				console.warn('Music: ' + error);
				if (mine === request) fadeOut(seconds);
			});
		},
		stop: function (seconds) { request++; fadeOut(seconds); },
		setVolume: function (volume) { ramp(master.gain, volume, 0.05); },
		setMuffled: function (muffled) { ramp(filter.frequency, muffled ? cutoff : 20000, 0.1); },
	};
})(%f, %d);
"""

var _player: JavaScriptObject
var _bus_volume: float = -1.0


static func is_supported() -> bool:
	return OS.has_feature("web")


func _init(muffled_cutoff: float) -> void:
	JavaScriptBridge.eval(SCRIPT_SOURCE % [muffled_cutoff, KEPT_SONGS], true)
	_player = JavaScriptBridge.get_interface("gameMusic")
	follow_buses()


## `file` is the path of the song in the project: only its name is used.
func play(file: String, volume_db: float, fade: float) -> void:
	if _player != null:
		_player.play(FOLDER + file.get_file(), db_to_linear(volume_db), fade)


func stop(fade: float) -> void:
	if _player != null:
		_player.stop(fade)


func set_muffled(muffled: bool) -> void:
	if _player != null:
		_player.setMuffled(muffled)


## The Music and Master volumes, which Settings writes on Godot's buses.
func follow_buses() -> void:
	var volume_db: float = 0.0
	for bus: int in [0, AudioServer.get_bus_index(&"Music")]:
		volume_db += MUTE_DB if AudioServer.is_bus_mute(bus) else AudioServer.get_bus_volume_db(bus)
	var volume: float = 0.0 if volume_db <= MUTE_DB else db_to_linear(volume_db)
	if _player != null and not is_equal_approx(volume, _bus_volume):
		_bus_volume = volume
		_player.setVolume(volume)
