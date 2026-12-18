extends Node2D
## A route beacon on the main menu map (Options, Test, Quit): the same pixel
## pad, ring and radar sweep as RouteBeacon in a run, without the capture
## logic. `focused` lights it up while the ship sits on it.

@export var color: Color = Color(0.55, 1.0, 0.75)
@export var radius: float = 58.0

var focused: bool = false

var _time: float = 0.0
var _focus: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_time = randf() * 4.0


func _process(delta: float) -> void:
	_time += delta
	_focus = move_toward(_focus, 1.0 if focused else 0.0, delta * 5.0)
	queue_redraw()


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	var pulse: float = 0.5 + 0.5 * sin(_time * 3.0)
	var r: float = radius * (1.0 + 0.12 * _focus)
	draw_circle(Vector2.ZERO, r, Color(color, 0.05 + 0.04 * pulse + 0.06 * _focus))
	draw_dashed_line(Vector2(-r, 0.0), Vector2(r, 0.0), Color(color, 0.12), 1.0, 8.0)
	draw_dashed_line(Vector2(0.0, -r), Vector2(0.0, r), Color(color, 0.12), 1.0, 8.0)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(color, 0.4 + 0.25 * pulse + 0.3 * _focus), 2.0, true)
	for i: int in 2:
		var t: float = fmod(_time * 0.6 + float(i) * 0.5, 1.0)
		draw_arc(Vector2.ZERO, r * t, 0.0, TAU, 48, Color(color, 0.35 * (1.0 - t)), 1.5, true)
	PixelShipArt.get_custom("beacon_pad", PixelDesigns.beacon_pad(), 84.0, PixelArt.NEUTRAL_EDGE) \
			.draw_at(self, Vector2.ZERO, 0.0)
	draw_circle(Vector2.ZERO, 3.0 + 2.0 * pulse + 2.0 * _focus, palette.glow(color))
	if _focus > 0.0:
		# Four turning brackets around the selected beacon.
		var spin: float = _time * 1.2
		var outer: float = r + 10.0
		for k: int in 4:
			var a: float = spin + TAU * float(k) / 4.0
			draw_arc(Vector2.ZERO, outer, a, a + 0.7, 12, palette.glow(Color(color, _focus)), 3.0, true)
