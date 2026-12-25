class_name UpdateNotice
extends Button
## "New version, tap to install" on the main menu, only in the Android and Windows apps (the web
## version updates itself: tools/web/pwa/). Hidden until a newer build is found; without a
## connection it simply never shows.
##
## app.yml writes both sides: application/config/build_number in the app and version.json
## ({"build": 57}) next to the downloads. Builds made by hand have number 0 and never ask.
## Android downloads the .apk here and hands it to the system installer, which only accepts it
## when it is signed with the same key. Windows opens the download in the browser: a running
## .exe cannot replace itself.

const BUILD_SETTING: String = "application/config/build_number"
const URL_SETTING: String = "application/config/update_url"
const VERSION_FILE: String = "version.json"
const APK_FILE: String = "ProyectoOleada.apk"
const EXE_FILE: String = "ProyectoOleada.exe"
const APK_PATH: String = "user://update.apk"

enum State { IDLE, AVAILABLE, DOWNLOADING, READY }

var _state: State = State.IDLE
var _http: HTTPRequest
var _base_url: String = ""
var _build: int = 0


func _ready() -> void:
	visible = false
	focus_mode = Control.FOCUS_NONE
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -260.0
	offset_right = 260.0
	offset_top = -84.0
	offset_bottom = -24.0
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		add_theme_stylebox_override(state, NeonUi.panel_style(Color(0.56, 0.92, 1.0)))
	add_theme_font_size_override(&"font_size", 26)
	pressed.connect(_on_pressed)
	set_process(false)
	_http = HTTPRequest.new()
	# By default it reads 64 KB per frame, which ties the download speed to the frame rate.
	_http.use_threads = true
	_http.download_chunk_size = 1048576
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)
	if OS.has_feature("android") or OS.has_feature("windows"):
		check(int(ProjectSettings.get_setting(BUILD_SETTING, 0)), str(ProjectSettings.get_setting(URL_SETTING, "")))


## Asks `base_url` for the newest build and shows the notice when it is above `current_build`.
func check(current_build: int, base_url: String) -> void:
	if current_build <= 0 or base_url.is_empty():
		return
	_build = current_build
	_base_url = base_url
	if FileAccess.file_exists(APK_PATH):
		DirAccess.remove_absolute(APK_PATH)  # left over from the last update
	_http.timeout = 10.0
	_http.request(_base_url + VERSION_FILE)


## True when `body` (version.json) announces a build above `current_build`.
static func is_newer(body: String, current_build: int) -> bool:
	var json := JSON.new()
	if json.parse(body) != OK or not json.data is Dictionary:
		return false
	var build: Variant = (json.data as Dictionary).get("build")
	return (build is float or build is int) and int(build) > current_build


func _process(_delta: float) -> void:
	var total: int = _http.get_body_size()
	if total > 0:
		text = "Descargando... %d %%" % (100 * _http.get_downloaded_bytes() / total)


func _on_pressed() -> void:
	match _state:
		State.AVAILABLE:
			if OS.has_feature("android"):
				_download()
			else:
				OS.shell_open(_base_url + EXE_FILE)
		State.READY:
			_install()


func _download() -> void:
	_http.timeout = 0.0
	_http.download_file = APK_PATH
	if _http.request(_base_url + APK_FILE) != OK:
		_show_available("No se pudo descargar · Toca para reintentar")
		return
	_state = State.DOWNLOADING
	text = "Descargando..."
	set_process(true)


func _on_request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var ok: bool = result == HTTPRequest.RESULT_SUCCESS and code == HTTPClient.RESPONSE_OK
	if _state == State.IDLE:
		if ok and is_newer(body.get_string_from_utf8(), _build):
			_show_available("Nueva versión · Toca para instalar")
		return
	set_process(false)
	if not ok:
		_show_available("No se pudo descargar · Toca para reintentar")
		return
	_state = State.READY
	text = "Descargada · Toca para instalar"
	_install()


func _show_available(message: String) -> void:
	_state = State.AVAILABLE
	text = message
	visible = true


## Android shows its own confirmation; the first time it also asks for permission to install.
func _install() -> void:
	if OS.shell_open(ProjectSettings.globalize_path(APK_PATH)) != OK:
		OS.shell_open(_base_url + APK_FILE)
