class_name RouteBeacon
extends Node2D
## A route signal in the arena during a wave: one per place the ship can jump
## to next. Stay inside its ring for `capture_time` seconds (fighting goes on)
## to decode it: the portal to that place will show what it is. Leaving the
## ring slowly loses the progress. Plain drawing, no physics: the director
## gives it the ship each frame.

signal captured(beacon: RouteBeacon)

const SIGNAL_COLOR := Color(0.55, 1.0, 0.75)

@export var radius: float = 110.0
@export var capture_time: float = 3.0
## Progress lost per second outside the ring (fraction of the whole).
@export var decay_per_second: float = 0.15

var node: MapNode
var target: Node2D
## 0..1
var progress: float = 0.0
var is_captured: bool = false

var _time: float = 0.0
var _appear: float = 0.0
var _label: Label


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -1
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 18)
	_label.add_theme_constant_override(&"outline_size", 5)
	_label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(260.0, 24.0)
	_label.position = Vector2(-130.0, radius + 8.0)
	_label.text = "Señal sin descifrar"
	_label.modulate = SIGNAL_COLOR
	add_child(_label)


func _process(delta: float) -> void:
	_time += delta
	_appear = minf(1.0, _appear + delta * 2.5)
	if not is_captured and is_instance_valid(target):
		var inside: bool = target.global_position.distance_to(global_position) <= radius
		if inside:
			progress = minf(1.0, progress + delta / capture_time)
			if progress >= 1.0:
				_capture()
		else:
			progress = maxf(0.0, progress - decay_per_second * delta)
	queue_redraw()


func _capture() -> void:
	is_captured = true
	if node != null:
		node.revealed = true
		_label.text = "Señal: %s" % node.get_display_name()
		_label.modulate = MapView.TYPE_COLORS.get(node.type, SIGNAL_COLOR)
	Sfx.play_at(&"ui_click", global_position)
	captured.emit(self)


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	var r: float = radius * (0.5 + 0.5 * _appear)
	var color: Color = SIGNAL_COLOR
	if is_captured and node != null:
		color = MapView.TYPE_COLORS.get(node.type, SIGNAL_COLOR)
	var pulse: float = 0.5 + 0.5 * sin(_time * 3.0)
	draw_circle(Vector2.ZERO, r, Color(color, 0.05 + 0.04 * pulse))
	draw_dashed_line(Vector2(-r, 0.0), Vector2(r, 0.0), Color(color, 0.12), 1.0, 8.0)
	draw_dashed_line(Vector2(0.0, -r), Vector2(0.0, r), Color(color, 0.12), 1.0, 8.0)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(color, 0.45 + 0.25 * pulse), 2.0, true)
	# Expanding radar sweep rings while it is still a signal.
	if not is_captured:
		for i: int in 2:
			var t: float = fmod(_time * 0.6 + float(i) * 0.5, 1.0)
			draw_arc(Vector2.ZERO, r * t, 0.0, TAU, 48, Color(color, 0.35 * (1.0 - t)), 1.5, true)
	# Pixel art pad with a blinking lamp in the middle (the lamp blooms).
	PixelShipArt.get_custom("beacon_pad", PixelDesigns.beacon_pad(), 84.0, PixelArt.NEUTRAL_EDGE) \
			.draw_at(self, Vector2.ZERO, 0.0, Color(1.0, 1.0, 1.0, _appear))
	draw_circle(Vector2.ZERO, 3.0 + 2.0 * pulse, palette.glow(color))
	if progress > 0.0 and not is_captured:
		draw_arc(Vector2.ZERO, r + 8.0, -PI * 0.5, -PI * 0.5 + TAU * progress, 64,
				palette.glow(color), 5.0, true)
	if is_captured and node != null:
		MapView.draw_icon(self, node.type, Vector2(0.0, -58.0), 14.0, palette.glow(color))
