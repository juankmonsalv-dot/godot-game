class_name FpsCounter
extends CanvasLayer
## Small FPS readout in the top-left corner, above everything. Game adds it when the page URL
## has ?fps=1 (PerformanceProfile.wants_fps_counter), so it works on a phone in the normal game.
## Shows the average FPS over half a second, the worst frame in that time, and whether light
## mode is on with its canvas height and render scale.

const REFRESH_SECONDS: float = 0.5

var _label := Label.new()
var _elapsed: float = 0.0
var _frames: int = 0
var _worst: float = 0.0


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_label.position = Vector2(8.0, 4.0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override(&"font_size", 22)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 6)
	add_child(_label)


func _process(delta: float) -> void:
	# Real seconds, so hit-stop or a slowed game does not fake the numbers.
	var real: float = delta / maxf(Engine.time_scale, 0.01)
	_elapsed += real
	_frames += 1
	_worst = maxf(_worst, real)
	if _elapsed < REFRESH_SECONDS:
		return
	_label.text = build_text(_frames / _elapsed, _worst * 1000.0)
	_elapsed = 0.0
	_frames = 0
	_worst = 0.0


static func build_text(fps: float, worst_ms: float) -> String:
	var mode: String = "ligero %dp (%d %%)" % [DisplayServer.window_get_size().y,
			roundi(PerformanceProfile.render_scale() * 100.0)] if PerformanceProfile.is_light() else "normal"
	return "%d FPS · peor %.0f ms · %s" % [roundi(fps), worst_ms, mode]
