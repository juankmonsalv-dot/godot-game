extends Node
## Global game flow: screens, test mode and quit.
## Contract: docs/architecture/contracts/core.md

signal screen_changed(screen_name: String)

const SCREENS: Dictionary = {
	"main_menu": "res://ui/menus/main_menu/main_menu.tscn",
	"run": "res://levels/run/run.tscn",
	"ship_select": "res://ui/menus/ship_select/ship_select.tscn",
}
## Every playable ship (selection screen).
const SHIP_CATALOG_PATH: String = "res://data/ships/ship_catalog.tres"
## Screen name used while a test scene from the Test button is open.
const TEST_SCREEN: String = "test"
## What the Test button opens. Edit this resource to test something else.
const TEST_CONFIG_PATH: String = "res://tests/test_launch/test_launch.tres"
## Debug panel for test mode. Optional: the game runs the same without it
## (delete ui/debug/ and the Test button simply opens the scene alone).
const DEBUG_PANEL_PATH: String = "res://ui/debug/debug_panel.tscn"

var current_screen: String = ""
## True while a scene opened by the Test button is running.
var is_test_mode: bool = false
var test_config: TestLaunchConfig
## Ship picked on the selection screen for the next run. null = the Player
## scene's own stats (tests, opening run.tscn directly).
var selected_ship: ShipData
## Stage the next run starts on (selection screen; only open stages, see
## StageKeyCatalog). 1 = from the first floor.
var start_stage: int = 1
## Threat level picked on the selection screen (0 = normal). The run plays it
## only if the ship has it open and starts on stage 1 (ThreatLevels.playable).
var threat_level: int = 0

var _debug_panel: CanvasLayer
## Browser-only warm-up, run-start cover and adaptive resolution (null on a PC).
var _web: WebPerformance
## Run-start loading screen while it is up (null otherwise).
var _loading: LoadingScreen


func _ready() -> void:
	test_config = load(TEST_CONFIG_PATH) as TestLaunchConfig
	if PerformanceProfile.wants_fps_counter():
		add_child(FpsCounter.new())
	if OS.has_feature("web"):
		_web = WebPerformance.new()
		_web.preload_paths = [SCREENS["run"], SCREENS["ship_select"]]
		add_child(_web)
	_detect_start_screen.call_deferred()


## Android's back button does what Esc does (pause, close a screen) instead of closing the app.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = &"ui_cancel"
		event.pressed = pressed
		Input.parse_input_event(event)


## Goes to one of SCREENS ("main_menu", "run"). Leaves test mode.
## "run" opens behind a loading screen (LoadingScreen): the change happens a few
## frames later, once the run is loaded; current_screen updates then.
func change_screen(screen_name: String) -> void:
	var path: String = SCREENS.get(screen_name, "")
	if path.is_empty():
		push_error("Game: unknown screen '%s'" % screen_name)
		return
	if screen_name == "run" and _loading != null:
		return  # a run is already on its way
	_set_test_mode(false)
	if screen_name == "run":
		_load_run(path)
		return
	_go_to(path, screen_name)


## True while the run-start loading screen is up.
func is_loading() -> bool:
	return _loading != null


## Opens the scene in test_config with the debug panel on top. Returns false
## (and opens nothing) when no scene is configured or the file is missing.
func start_test() -> bool:
	var path: String = get_test_scene_path()
	if path.is_empty() or not ResourceLoader.exists(path):
		return false
	_set_test_mode(true)
	_go_to(path, TEST_SCREEN)
	return true


func get_test_scene_path() -> String:
	if test_config == null:
		return ""
	return test_config.scene_path.strip_edges()


func quit() -> void:
	get_tree().quit()


func _load_run(path: String) -> void:
	get_tree().paused = false
	_loading = LoadingScreen.new()
	add_child(_loading)
	await _loading.load_scene(path, selected_ship, _go_to_packed.bind("run"))
	_loading = null


func _go_to(path: String, screen_name: String) -> void:
	get_tree().paused = false
	var error: Error = get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("Game: could not open '%s' (%s)" % [path, error_string(error)])
		return
	_entered(screen_name)


func _go_to_packed(packed: PackedScene, screen_name: String) -> void:
	get_tree().paused = false
	var error: Error = get_tree().change_scene_to_packed(packed)
	if error != OK:
		push_error("Game: could not open '%s' (%s)" % [screen_name, error_string(error)])
		return
	_entered(screen_name)


func _entered(screen_name: String) -> void:
	current_screen = screen_name
	if _web != null:
		_web.on_screen_changed(screen_name)
	screen_changed.emit(screen_name)


func _set_test_mode(enabled: bool) -> void:
	is_test_mode = enabled
	if enabled and _debug_panel == null and ResourceLoader.exists(DEBUG_PANEL_PATH):
		var scene: PackedScene = load(DEBUG_PANEL_PATH) as PackedScene
		_debug_panel = scene.instantiate() as CanvasLayer if scene != null else null
		if _debug_panel != null:
			add_child(_debug_panel)
	elif not enabled and _debug_panel != null:
		_debug_panel.queue_free()
		_debug_panel = null


## The project starts straight into its main scene: name it after the fact.
func _detect_start_screen() -> void:
	if not current_screen.is_empty() or get_tree().current_scene == null:
		return
	var path: String = get_tree().current_scene.scene_file_path
	for screen_name: String in SCREENS:
		if SCREENS[screen_name] == path:
			current_screen = screen_name
			return
