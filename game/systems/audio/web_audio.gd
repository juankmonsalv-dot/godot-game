class_name WebAudio
extends RefCounted
## The browser's audio output shared by WebMusic and WebSfx: one AudioContext,
## `window.gameAudioContext` (null if the browser has none).

const SCRIPT_SOURCE: String = """
(function () {
	if (window.gameAudioContext !== undefined) return;
	const Context = window.AudioContext || window.webkitAudioContext;
	const ctx = Context ? new Context() : null;
	window.gameAudioContext = ctx;
	if (!ctx) return;
	// Browsers keep a page silent until it is touched.
	const wake = function () { if (ctx.state !== 'running') ctx.resume(); };
	for (const name of ['pointerdown', 'pointerup', 'touchend', 'keydown']) window.addEventListener(name, wake, true);
})();
"""


static func is_supported() -> bool:
	return OS.has_feature("web")


static func open() -> void:
	JavaScriptBridge.eval(SCRIPT_SOURCE, true)


## Volume (0 to 1) of a bus with the Master volume applied, as Settings left them.
static func get_bus_volume(bus_name: StringName) -> float:
	var volume_db: float = 0.0
	for bus: int in [0, AudioServer.get_bus_index(bus_name)]:
		if AudioServer.is_bus_mute(bus):
			return 0.0
		volume_db += AudioServer.get_bus_volume_db(bus)
	return db_to_linear(volume_db)
