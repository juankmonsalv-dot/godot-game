class_name TravelOverlay
extends CanvasLayer
## Portal trip screen. RouteDirector shows it while the ship crosses the tunnel between two
## arenas (the walls swap and the next arena is laid out meanwhile): pixel speed streaks that
## rush past the way the ship flies, the floor ahead, where the portal leads and a tip.
## It lasts exactly the tunnel's own time (RouteDirector.tunnel_time); it adds no waiting.

const LAYER: int = 2
const PIXEL: float = 4.0
const STREAK_COUNT: int = 70
const MAX_DIM: float = 0.82
const FADE_IN: float = 0.15
## Share of the trip spent fading out at the end, as the far gate comes into view.
const FADE_OUT_SHARE: float = 0.3

## Direction of the trip on screen (the way the gate faced).
var direction: Vector2 = Vector2.UP
var floor_number: int = 0
## Where the portal leads ("" = unknown, "?").
var destination: String = ""

var _fill: Control
var _title: Label
var _subtitle: Label
var _tip: Label
var _streaks: PackedVector3Array = PackedVector3Array()  # x, y in 0..1, z = length/speed
var _palette: NeonPalette


func _init() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_palette = NeonPalette.current()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i: int in STREAK_COUNT:
		_streaks.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(1.0, 4.0)))
	_fill = Control.new()
	_fill.name = "Fill"
	_fill.theme = NeonUi.hud_theme()
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fill.draw.connect(_draw_fill)
	_fill.modulate.a = 0.0
	add_child(_fill)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(1000.0, 0.0)
	box.position = Vector2(-500.0, -90.0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.add_child(box)
	_title = _label(box, 64, _palette.primary)
	_title.text = "PISO %d" % floor_number if floor_number > 0 else "SALTO"
	_subtitle = _label(box, 34, _palette.secondary)
	_subtitle.text = ("Destino: %s" % destination) if not destination.is_empty() else "Destino desconocido"
	_tip = _label(box, 28, _palette.text_dim)
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip.text = LoadingTips.pick()


## Fades in, holds and fades out over `duration` seconds, then frees itself.
func play(duration: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_fill, ^"modulate:a", 1.0, FADE_IN)
	var out_time: float = maxf(duration * FADE_OUT_SHARE, 0.05)
	tween.tween_interval(maxf(duration - FADE_IN - out_time, 0.0))
	tween.tween_property(_fill, ^"modulate:a", 0.0, out_time)
	tween.tween_callback(queue_free)


func get_tip() -> String:
	return _tip.text


func _process(delta: float) -> void:
	# Streaks rush past against the trip: flying north, they fall down the screen.
	var flow: Vector2 = -direction.normalized() * delta * 1.6
	for i: int in _streaks.size():
		var s: Vector3 = _streaks[i]
		s.x = fposmod(s.x + flow.x * s.z * 0.5, 1.0)
		s.y = fposmod(s.y + flow.y * s.z * 0.5, 1.0)
		_streaks[i] = s
	_fill.queue_redraw()


func _draw_fill() -> void:
	var view: Vector2 = _fill.size
	_fill.draw_rect(Rect2(Vector2.ZERO, view), Color(_palette.background, MAX_DIM))
	var along: Vector2 = direction.normalized().abs()
	for s: Vector3 in _streaks:
		var at: Vector2 = (Vector2(s.x, s.y) * view / PIXEL).floor() * PIXEL
		var length: float = PIXEL * roundf(6.0 * s.z)
		var size := Vector2(PIXEL, PIXEL) + along * (length - PIXEL)
		var color: Color = _palette.primary if s.z < 3.2 else _palette.secondary
		_fill.draw_rect(Rect2(at, size), Color(color, 0.18 + 0.12 * s.z))
	# A dark band keeps the text readable over the streaks.
	var band := Rect2(0.0, view.y * 0.5 - 110.0, view.x, 220.0)
	_fill.draw_rect(band, Color(_palette.background, 0.85))
	_fill.draw_rect(Rect2(band.position, Vector2(view.x, PIXEL)), Color(_palette.primary, 0.5))
	_fill.draw_rect(Rect2(band.position + Vector2(0.0, band.size.y - PIXEL), Vector2(view.x, PIXEL)),
			Color(_palette.primary, 0.5))


func _label(parent: Control, size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
