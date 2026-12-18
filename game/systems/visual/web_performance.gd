class_name WebPerformance
extends Node
## Browser-only helpers. Game adds this node when OS.has_feature("web"); a PC build never has it.
##
## 1) Warm-up in the menu: a moment after the game opens it loads the run and ship selection
##    scenes and bakes every pixel art ship (one per frame), so pressing Jugar no longer stalls
##    for seconds (measured: ~0.5 s loading run.tscn + ~1.2 s of bakes on a desktop CPU,
##    several times that in a phone browser). The run's own PixelShipArt.warm_up then finds
##    everything cached.
## 2) Run-start cover: the first frames of a run compile shaders and upload textures; a black
##    cover hides those frames and fades out.
## 3) Adaptive resolution (light mode only, without ?scale=): the page starts the canvas at
##    RENDER_HEIGHTS[0] pixels on its short side (sharp on a phone), and this node steps down
##    a level while the steady FPS stays under MIN_FPS. A step that does not help (a phone
##    capped at 30 FPS by power saving) is undone and the governor stops.

const WARM_DELAY_FRAMES: int = 20
## Canvas pixels on the screen's short side, best first. 0 = the old light mode (75 % of CSS).
## The page script (export_presets.cfg, html/head_include) reads window.__renderHeight.
const RENDER_HEIGHTS: Array[int] = [720, 540, 400, 0]
const MIN_FPS: float = 45.0
## A step down must raise the FPS by this share, or it is undone.
const MIN_GAIN: float = 0.1
const SAMPLE_SECONDS: float = 2.0
## Seconds ignored after a hitch or a resolution change before measuring again.
const SETTLE_SECONDS: float = 3.0
## A frame longer than this is a loading hitch, not steady load.
const HITCH_SECONDS: float = 0.25
const COVER_FRAMES: int = 4
const COVER_FADE: float = 0.35

## Scene paths to load ahead (Game passes its run and ship selection screens).
var preload_paths: Array[String] = []

var _preloaded: Array[Resource] = []
var _adaptive: bool = false
var _level: int = 0
var _fps_before_step: float = 0.0
var _settle: float = SETTLE_SECONDS
var _elapsed: float = 0.0
var _frames: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_adaptive = PerformanceProfile.is_light() and OS.has_feature("web") \
			and int(JavaScriptBridge.eval("window.__autoScale === true ? 1 : 0", true)) == 1
	_warm_up()


## Game calls this on every screen change: a new screen restarts the FPS sample, and the run
## gets its first, heavy frames hidden behind a fading black cover.
func on_screen_changed(screen_name: String) -> void:
	_fps_before_step = 0.0
	_restart_sample()
	if screen_name == "run":
		_cover_run_start()


func _cover_run_start() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	var rect := ColorRect.new()
	rect.color = Color.BLACK
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	add_child(layer)
	for i: int in COVER_FRAMES:
		await get_tree().process_frame
	var tween: Tween = rect.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(rect, "color:a", 0.0, COVER_FADE)
	tween.tween_callback(layer.queue_free)


## True when a step down raised the FPS enough to keep it.
static func step_helped(fps: float, fps_before_step: float) -> bool:
	return fps >= fps_before_step * (1.0 + MIN_GAIN)


## True when `fps` is low enough to try the next, lower level.
static func should_step_down(level: int, fps: float) -> bool:
	return fps < MIN_FPS and level < RENDER_HEIGHTS.size() - 1


func _process(delta: float) -> void:
	if not _adaptive:
		return
	var real: float = delta / maxf(Engine.time_scale, 0.01)
	if real > HITCH_SECONDS:
		_restart_sample()
		return
	if _settle > 0.0:
		_settle -= real
		return
	_elapsed += real
	_frames += 1
	if _elapsed < SAMPLE_SECONDS:
		return
	var fps: float = _frames / _elapsed
	_elapsed = 0.0
	_frames = 0
	if _fps_before_step > 0.0 and not step_helped(fps, _fps_before_step):
		_set_level(_level - 1)  # the GPU was not the limit (e.g. 30 FPS power saving): undo, stop
		_adaptive = false
	elif should_step_down(_level, fps):
		_fps_before_step = fps
		_set_level(_level + 1)
	else:
		_fps_before_step = 0.0  # fast enough (or already lowest): keep this level


func _set_level(level: int) -> void:
	_level = level
	JavaScriptBridge.eval("window.__renderHeight = %d; window.dispatchEvent(new Event('resize'));"
			% RENDER_HEIGHTS[level], true)
	_restart_sample()


func _restart_sample() -> void:
	_settle = SETTLE_SECONDS
	_elapsed = 0.0
	_frames = 0


func _warm_up() -> void:
	for i: int in WARM_DELAY_FRAMES:
		await get_tree().process_frame
	for path: String in preload_paths:
		_preloaded.append(load(path))  # kept referenced, so changing scene reuses it
		await get_tree().process_frame
	var ids: Array[StringName] = []
	ids.append_array(ShipDesigns.PLAYER_IDS)
	ids.append_array(ShipDesigns.ENEMY_IDS)
	for id: StringName in ids:
		PixelShipArt.get_art(id, ShipDesigns.get_shape(id)["radius"])
		await get_tree().process_frame
