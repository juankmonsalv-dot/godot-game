class_name WebFullscreenButton
extends Button
## Enters or leaves the browser's fullscreen. Only shown on the web build, and only
## where the browser can do it (Safari on iPhone cannot).
## Talks to the page instead of DisplayServer: on phones the first tap makes the whole
## page fullscreen (export_presets.cfg), and Godot only knows about its own canvas.

const ENTER_TEXT: String = "Pantalla completa"
const EXIT_TEXT: String = "Salir de pantalla completa"

const JS_SUPPORTED: String = "(document.fullscreenEnabled || document.webkitFullscreenEnabled) ? 1 : 0"
const JS_ACTIVE: String = "(document.fullscreenElement || document.webkitFullscreenElement) ? 1 : 0"
const JS_TOGGLE: String = """(function () {
	var page = document.documentElement;
	var active = document.fullscreenElement || document.webkitFullscreenElement;
	var action = active ? (document.exitFullscreen || document.webkitExitFullscreen)
			: (page.requestFullscreen || page.webkitRequestFullscreen);
	var done = action.call(active ? document : page);
	if (!done || !done.then) return;
	done.then(function () {
		if (!active && 'ontouchstart' in window && screen.orientation && screen.orientation.lock)
			return screen.orientation.lock('landscape');
	}).catch(function () {});
})();"""

## Kept alive here: the page only holds a weak link to it.
var _change_callback: JavaScriptObject


func _ready() -> void:
	visible = OS.has_feature("web") and _eval_flag(JS_SUPPORTED)
	if not visible:
		return
	pressed.connect(_on_pressed)
	_change_callback = JavaScriptBridge.create_callback(_on_fullscreen_changed)
	var document: JavaScriptObject = JavaScriptBridge.get_interface("document")
	document.addEventListener("fullscreenchange", _change_callback)
	document.addEventListener("webkitfullscreenchange", _change_callback)
	_refresh()


func _exit_tree() -> void:
	if _change_callback == null:
		return
	var document: JavaScriptObject = JavaScriptBridge.get_interface("document")
	document.removeEventListener("fullscreenchange", _change_callback)
	document.removeEventListener("webkitfullscreenchange", _change_callback)
	_change_callback = null


func _on_pressed() -> void:
	JavaScriptBridge.eval(JS_TOGGLE, true)


## Also runs when the player leaves with Esc or a phone gesture.
func _on_fullscreen_changed(_args: Array) -> void:
	_refresh()


func _refresh() -> void:
	text = EXIT_TEXT if _eval_flag(JS_ACTIVE) else ENTER_TEXT


## The bridge hands booleans back as ints on 4.3, so expressions return 1 or 0.
func _eval_flag(expression: String) -> bool:
	return int(JavaScriptBridge.eval(expression, true)) == 1
