class_name NeonBackground
extends Control
## Menu backdrop: drifting stars over a scrolling neon floor grid. Stars are
## made once; each frame only moves offsets and redraws.

@export var star_count: int = 140
@export var grid_color: Color = Color(1.0, 0.25, 0.85, 0.35)
@export var horizon_color: Color = Color(0.2, 0.85, 1.0, 0.9)
@export var scroll_speed: float = 0.25

var _stars: PackedVector3Array = PackedVector3Array()  # x, y in 0..1, z = depth
var _time: float = 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_stars.resize(star_count)
	for i: int in star_count:
		_stars[i] = Vector3(rng.randf(), rng.randf() * 0.62, rng.randf_range(0.2, 1.0))


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var area: Vector2 = size
	draw_rect(Rect2(Vector2.ZERO, area), Color(0.015, 0.015, 0.05))
	for star: Vector3 in _stars:
		var x: float = fposmod(star.x - _time * 0.01 * star.z, 1.0) * area.x
		var twinkle: float = 0.6 + 0.4 * sin(_time * 2.0 + star.x * 40.0)
		draw_circle(Vector2(x, star.y * area.y), 1.0 + star.z, Color(0.7, 0.9, 1.0, star.z * twinkle))
	_draw_grid(area)


func _draw_grid(area: Vector2) -> void:
	var horizon: float = area.y * 0.62
	var center_x: float = area.x * 0.5
	# Horizontal lines get closer together towards the horizon.
	var phase: float = fposmod(_time * scroll_speed, 1.0)
	for i: int in 14:
		var t: float = (float(i) + phase) / 14.0
		var y: float = horizon + (area.y - horizon) * t * t
		var color: Color = grid_color
		color.a *= t
		draw_line(Vector2(0.0, y), Vector2(area.x, y), color, 2.0)
	# Vertical lines fan out from the vanishing point.
	for i: int in range(-12, 13):
		var bottom_x: float = center_x + float(i) * area.x * 0.12
		draw_line(Vector2(center_x + float(i) * area.x * 0.01, horizon), Vector2(bottom_x, area.y), grid_color, 2.0)
	draw_line(Vector2(0.0, horizon), Vector2(area.x, horizon), horizon_color, 3.0)
