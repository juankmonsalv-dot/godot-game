class_name WebSfx
extends RefCounted
## Sound effects on the web, played by the browser. Godot 4.3 never frees what it
## creates for each sound there (~11 KB a play, over 100 MB in a long run; fixed in
## Godot 4.4). Here every voice is built once and a play only leaves a node that the
## browser frees by itself.
## Each file is unpacked the first time it plays and kept, like Godot does.

const SCRIPT_SOURCE: String = """
(function () {
	const ctx = window.gameAudioContext;
	if (!ctx) return;
	const buses = {};
	const voices = [];
	const samples = [];
	const bytesOf = function (text) {
		const raw = atob(text);
		const bytes = new Uint8Array(raw.length);
		for (let i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
		return new DataView(bytes.buffer);
	};
	const readPcm16 = function (view, channels) {
		const length = Math.floor(view.byteLength / 2 / channels);
		const out = [];
		for (let c = 0; c < channels; c++) {
			out.push(new Float32Array(length));
			for (let i = 0; i < length; i++) out[c][i] = view.getInt16((i * channels + c) * 2, true) / 32768;
		}
		return out;
	};
	// QOA, the format of the imported sounds: https://qoaformat.org/qoa-specification.pdf
	const STEPS = [0.75, -0.75, 2.5, -2.5, 4.5, -4.5, 7, -7];
	const RESIDUALS = [];
	for (let s = 0; s < 16; s++) {
		const scale = Math.round(Math.pow(s + 1, 2.75));
		RESIDUALS.push(STEPS.map(function (step) { return Math.sign(step) * Math.round(scale * Math.abs(step)); }));
	}
	const readQoa = function (view, channels) {
		const length = view.getUint32(4);
		const out = [];
		for (let c = 0; c < channels; c++) out.push(new Float32Array(length));
		let at = 8;
		let start = 0;
		// Per channel: the last 4 samples, then the 4 weights that predict the next one.
		const states = new Int32Array(channels * 8);
		while (start < length && at + 8 <= view.byteLength) {
			const frame = view.getUint16(at + 4);
			at += 8;
			for (let i = 0; i < states.length; i++, at += 2) states[i] = view.getInt16(at);
			for (let first = 0; first < frame; first += 20) {
				const last = Math.min(20, frame - first);
				for (let c = 0; c < channels; c++) {
					const high = view.getUint32(at);
					const low = view.getUint32(at + 4);
					at += 8;
					const table = RESIDUALS[high >>> 28];
					const target = out[c];
					const s = c * 8;
					let h0 = states[s], h1 = states[s + 1], h2 = states[s + 2], h3 = states[s + 3];
					let w0 = states[s + 4], w1 = states[s + 5], w2 = states[s + 6], w3 = states[s + 7];
					for (let i = 0; i < last; i++) {
						// 3 bits per sample, from bit 59 down; the tenth crosses the two halves.
						const shift = 57 - i * 3;
						const code = shift >= 32 ? high >>> (shift - 32) : shift === 30 ? (high << 2) | (low >>> 30) : low >>> shift;
						const residual = table[code & 7];
						const guess = (w0 * h0 + w1 * h1 + w2 * h2 + w3 * h3) >> 13;
						const value = Math.max(-32768, Math.min(32767, guess + residual));
						const delta = residual >> 4;
						w0 += h0 < 0 ? -delta : delta;
						w1 += h1 < 0 ? -delta : delta;
						w2 += h2 < 0 ? -delta : delta;
						w3 += h3 < 0 ? -delta : delta;
						h0 = h1; h1 = h2; h2 = h3; h3 = value;
						target[start + first + i] = value / 32768;
					}
					states[s] = h0; states[s + 1] = h1; states[s + 2] = h2; states[s + 3] = h3;
					states[s + 4] = w0; states[s + 5] = w1; states[s + 6] = w2; states[s + 7] = w3;
				}
			}
			start += frame;
		}
		return out;
	};
	const silence = function (voice) {
		if (!voice.source) return;
		voice.source.onended = null;
		voice.source.stop();
		voice.source.disconnect();
		voice.source = null;
	};
	window.gameSfx = {
		addBus: function (name) {
			buses[name] = ctx.createGain();
			buses[name].connect(ctx.destination);
		},
		setBusVolume: function (name, volume) { buses[name].gain.value = volume; },
		addVoice: function () {
			const voice = { left: ctx.createGain(), right: ctx.createGain(), out: ctx.createChannelMerger(2), source: null, bus: '' };
			voice.left.connect(voice.out, 0, 0);
			voice.right.connect(voice.out, 0, 1);
			return voices.push(voice) - 1;
		},
		addSample: function (text, isQoa, channels, rate) {
			const view = bytesOf(text);
			const data = isQoa ? readQoa(view, channels) : readPcm16(view, channels);
			const buffer = ctx.createBuffer(channels, Math.max(1, data[0].length), rate);
			for (let c = 0; c < channels; c++) buffer.getChannelData(c).set(data[c]);
			return samples.push(buffer) - 1;
		},
		play: function (index, sample, bus, left, right, pitch) {
			const voice = voices[index];
			silence(voice);
			// Without this, everything asked for while silent would sound at once on waking.
			if (ctx.state !== 'running') return;
			if (voice.bus !== bus) {
				voice.out.disconnect();
				voice.out.connect(buses[bus]);
				voice.bus = bus;
			}
			voice.left.gain.value = left;
			voice.right.gain.value = right;
			const source = ctx.createBufferSource();
			source.buffer = samples[sample];
			source.playbackRate.value = pitch;
			source.connect(voice.left);
			source.connect(voice.right);
			source.onended = function () { silence(voice); };
			source.start();
			voice.source = source;
		},
		stop: function (index) { silence(voices[index]); },
	};
})();
"""

var _player: JavaScriptObject
## AudioStreamWAV -> its number in the browser.
var _samples: Dictionary = {}
## Bus -> last volume sent.
var _bus_volumes: Dictionary = {}


func _init(buses: Array[StringName]) -> void:
	WebAudio.open()
	JavaScriptBridge.eval(SCRIPT_SOURCE, true)
	_player = JavaScriptBridge.get_interface("gameSfx")
	if _player == null:
		return
	for bus: StringName in buses:
		_player.addBus(String(bus))
		_bus_volumes[bus] = -1.0
	follow_buses()


## The volumes that Settings writes on Godot's buses.
func follow_buses() -> void:
	for bus: StringName in _bus_volumes:
		var volume: float = WebAudio.get_bus_volume(bus)
		if not is_equal_approx(volume, _bus_volumes[bus]):
			_bus_volumes[bus] = volume
			_player.setBusVolume(String(bus), volume)


## A voice heard the same everywhere.
func create_flat_voice() -> Voice:
	return Voice.new(self)


## A voice with a place in the world of `viewport`.
func create_world_voice(viewport: Viewport, max_distance: float, attenuation: float, panning_strength: float) -> Voice:
	var voice := Voice.new(self)
	voice.viewport = viewport
	voice.max_distance = max_distance
	voice.attenuation = attenuation
	voice.panning_strength = panning_strength
	return voice


func _add_voice() -> int:
	return int(_player.addVoice()) if _player != null else -1


## The number of a stream in the browser, or -1 if it cannot be played.
func _get_sample(stream: AudioStream) -> int:
	if _samples.has(stream):
		return _samples[stream]
	var index: int = -1
	var wav: AudioStreamWAV = stream as AudioStreamWAV
	if wav != null and wav.format in [AudioStreamWAV.FORMAT_QOA, AudioStreamWAV.FORMAT_16_BITS]:
		index = int(_player.addSample(Marshalls.raw_to_base64(wav.data), wav.format == AudioStreamWAV.FORMAT_QOA,
				2 if wav.stereo else 1, wav.mix_rate))
	else:
		push_warning("WebSfx: only QOA and 16-bit WAV sounds play on the web (%s)" % stream.resource_path)
	_samples[stream] = index
	return index


## Same members as AudioStreamPlayer and AudioStreamPlayer2D, as far as Audio uses them.
class Voice:
	extends RefCounted

	var stream: AudioStream
	var bus: StringName = &"SFX"
	var volume_db: float = 0.0
	var pitch_scale: float = 1.0
	var global_position: Vector2 = Vector2.ZERO
	## Null in a flat voice.
	var viewport: Viewport
	var max_distance: float = 2000.0
	var attenuation: float = 1.0
	var panning_strength: float = 1.0
	var playing: bool:
		get:
			return Time.get_ticks_usec() < _ends_at

	var _sfx: WebSfx
	var _index: int = -1
	var _ends_at: int = 0

	func _init(sfx: WebSfx) -> void:
		_sfx = sfx
		_index = sfx._add_voice()

	func play() -> void:
		if _index < 0 or stream == null:
			return
		var sample: int = _sfx._get_sample(stream)
		if sample < 0:
			return
		_ends_at = Time.get_ticks_usec() + int(stream.get_length() / pitch_scale * 1000000.0)
		var sides: Vector2 = _get_sides()
		_sfx._player.play(_index, sample, String(bus), sides.x, sides.y, pitch_scale)

	func stop() -> void:
		if playing:
			_ends_at = 0
			_sfx._player.stop(_index)

	## Volume of the left (x) and right (y) sides: the formula of AudioStreamPlayer2D,
	## with the center of the screen as listener. Fixed when the sound starts.
	func _get_sides() -> Vector2:
		var volume: float = db_to_linear(volume_db)
		if viewport == null:
			return Vector2(volume, volume)
		var screen_size: Vector2 = viewport.get_visible_rect().size
		var to_screen: Transform2D = viewport.global_canvas_transform * viewport.canvas_transform
		var distance: float = global_position.distance_to(to_screen.affine_inverse() * (screen_size * 0.5))
		if distance >= max_distance:
			return Vector2.ZERO
		volume *= pow(1.0 - distance / max_distance, attenuation)
		var pan: float = clampf(((to_screen * global_position).x - screen_size.x * 0.5) / screen_size.x, -1.0, 1.0)
		var strength: float = ProjectSettings.get_setting("audio/general/2d_panning_strength", 0.5)
		pan = clampf(pan * panning_strength * strength * 0.5 + 0.5, 0.0, 1.0)
		return Vector2(1.0 - pan, pan) * volume
