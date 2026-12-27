class_name TunnelRoom
extends Node2D
## Inside of the hyperspace tunnel, where decisions, the merchant and the workshop happen in the
## middle of a jump (Juan, 2026-12-27) instead of in an empty dock. Only a drawing: it covers the
## screen wherever the camera is, with walls of light along the trip and streaks rushing past.
## RouteDirector places it and opens the mouths (RoutePortal) at its far end.

const PIXEL: float = 2.4
const STREAKS: int = 80
const FLOW_SPEED: float = 900.0
const SPACE := Color(0.035, 0.022, 0.09)
const BANDS: Array[Color] = [Color(0.1, 0.06, 0.24), Color(0.17, 0.09, 0.4),
		Color(0.28, 0.14, 0.58), Color(0.4, 0.24, 0.8), Color(0.5, 0.8, 0.98)]
## Width of each band of the wall and of the pixel steps along it.
const BAND_WIDTH: float = 15.0
const STEP: float = 12.0

## The way the ship flies.
var direction: Vector2 = Vector2.RIGHT
## Free space across the tunnel; the walls start here.
var width: float = 600.0

var _flow: float = 0.0
var _streaks: PackedVector3Array = PackedVector3Array()  # along and across (0..1), speed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps flowing behind the shop and the workshop
	var rng := RandomNumberGenerator.new()
	rng.seed = 27
	for i: int in STREAKS:
		_streaks.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.6, 2.0)))


func _process(delta: float) -> void:
	_flow += FLOW_SPEED * delta
	queue_redraw()


func _draw() -> void:
	# The view in the tunnel's own frame: x along the trip, y across it.
	var view: Transform2D = get_viewport().canvas_transform.affine_inverse()
	var half: Vector2 = get_viewport_rect().size * 0.5 * view.get_scale().x
	var middle: Vector2 = (view * (get_viewport_rect().size * 0.5) - global_position).rotated(-direction.angle())
	if absf(direction.y) > 0.5:
		half = Vector2(half.y, half.x)
	half += Vector2.ONE * 40.0
	draw_set_transform(Vector2.ZERO, direction.angle())
	draw_rect(Rect2(middle - half, half * 2.0), SPACE)
	var from: float = floorf((middle.x - half.x) / STEP) * STEP
	var steps: int = ceili(half.x * 2.0 / STEP) + 1
	for side: float in [-1.0, 1.0]:
		var outer: float = maxf(absf(middle.y) + half.y, width)
		for band: int in BANDS.size():
			for i: int in steps:
				var x: float = from + i * STEP
				var wave: float = sin((x + _flow * 0.6) * 0.012 + band * 0.7 + side) * 9.0
				var inner: float = snappedf(width * 0.5 + band * BAND_WIDTH + wave, PIXEL)
				if inner < outer:
					draw_rect(Rect2(x, inner if side > 0.0 else -outer, STEP, outer - inner), BANDS[band])
	var span: float = half.x * 2.0 + 200.0
	for s: Vector3 in _streaks:
		var x: float = middle.x + half.x - fposmod(s.x * span + _flow * s.z, span)
		var y: float = snappedf((s.y - 0.5) * (width - 30.0), PIXEL)
		draw_rect(Rect2(snappedf(x, PIXEL), y, 26.0 * s.z, PIXEL), Color(0.65, 0.8, 1.0, 0.14 + 0.2 * s.z))
