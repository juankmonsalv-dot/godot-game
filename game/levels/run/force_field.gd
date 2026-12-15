class_name ForceField
extends Node2D
## The arena wall as a force field that only shows up close (Juan, 2026-12-15:
## no neon border line). Away from the walls nothing is drawn; when the ship
## comes within `reveal_distance` of a wall a patch of hexagons lights up
## around it, brighter the closer it gets, and touching the wall sends a
## ripple of light through the cells. The Arena creates it and keeps `size`.
## Drawn with plain lines, only while something shows (cheap).

const HEX_RADIUS: float = 24.0
const ROWS: int = 3
const RIPPLE_SPEED: float = 420.0
const RIPPLE_LIFE: float = 0.7
const RIPPLE_WIDTH: float = 46.0

## Size of the play area (the walls are its edges).
var size: Vector2 = Vector2(2400.0, 2400.0)
@export var reveal_distance: float = 280.0
## Half length of the lit patch along the wall.
@export var reveal_span: float = 400.0
@export var color: Color = Color(0.35, 0.9, 1.0)

## Per ripple: x, y (local), age.
var _ripples: Array[Vector3] = []
var _ship: Node2D
var _touching: Array[bool] = [false, false, false, false]
var _drawn: bool = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Lights a ripple from `at` (global), e.g. something hitting the wall.
func ripple(at: Vector2) -> void:
	_ripples.append(Vector3(to_local(at).x, to_local(at).y, 0.0))


func _process(delta: float) -> void:
	for i: int in range(_ripples.size() - 1, -1, -1):
		var r: Vector3 = _ripples[i]
		r.z += delta
		if r.z >= RIPPLE_LIFE:
			_ripples.remove_at(i)
		else:
			_ripples[i] = r
	if not is_instance_valid(_ship):
		_ship = get_tree().get_first_node_in_group(&"player") as Node2D
	var near: bool = false
	if is_instance_valid(_ship) and _ship.visible:
		var p: Vector2 = to_local(_ship.global_position)
		for side: int in 4:
			var gap: float = _wall_gap(side, p)
			near = near or gap < reveal_distance
			var touching: bool = gap < 30.0
			if touching and not _touching[side]:
				_ripples.append(Vector3(_on_wall(side, p).x, _on_wall(side, p).y, 0.0))
			_touching[side] = touching
	if near or not _ripples.is_empty() or _drawn:
		queue_redraw()


func _draw() -> void:
	_drawn = false
	var p: Vector2 = Vector2(INF, INF)
	if is_instance_valid(_ship) and _ship.visible:
		p = to_local(_ship.global_position)
	var palette: NeonPalette = NeonPalette.current()
	var w: float = sqrt(3.0) * HEX_RADIUS
	for side: int in 4:
		var near: float = 0.0
		var along_ship: float = 0.0
		if p.x != INF:
			near = clampf(1.0 - _wall_gap(side, p) / reveal_distance, 0.0, 1.0)
			near *= near  # faint at first, clear only right at the wall
			along_ship = _along(side, p)
		var waves: Array[Vector3] = []
		for r: Vector3 in _ripples:
			if _wall_gap(side, Vector2(r.x, r.y)) < 40.0:
				waves.append(r)
		if near <= 0.0 and waves.is_empty():
			continue
		var half_len: float = (size.y if side < 2 else size.x) * 0.5
		var from: float = -half_len
		var to: float = half_len
		if waves.is_empty():
			from = maxf(from, along_ship - reveal_span)
			to = minf(to, along_ship + reveal_span)
		for row: int in ROWS:
			var offset: float = w * 0.5 if row % 2 == 1 else 0.0
			var u: float = floorf((from - offset) / w) * w + offset
			while u <= to:
				var cell: Vector2 = _wall_point(side, u, row * HEX_RADIUS * 1.5)
				var alpha: float = near * clampf(1.0 - absf(u - along_ship) / reveal_span, 0.0, 1.0)
				alpha *= 1.0 - row * 0.3
				for r: Vector3 in waves:
					var ring: float = r.z * RIPPLE_SPEED
					var d: float = cell.distance_to(Vector2(r.x, r.y))
					alpha += maxf(0.0, 1.0 - absf(d - ring) / RIPPLE_WIDTH) * (1.0 - r.z / RIPPLE_LIFE) * (1.0 - row * 0.25)
				if alpha > 0.04 and absf(u) <= half_len:
					_draw_hex(cell, minf(alpha, 1.0), palette)
				u += w


func _draw_hex(center: Vector2, alpha: float, palette: NeonPalette) -> void:
	var points := PackedVector2Array()
	for i: int in 7:
		var a: float = PI / 6.0 + TAU * float(i % 6) / 6.0
		points.append(center + Vector2(cos(a), sin(a)) * (HEX_RADIUS - 2.0))
	var fill := Color(color, alpha * 0.1)
	draw_colored_polygon(points.slice(0, 6), fill)
	var line: Color = palette.glow(color) if alpha > 0.75 else color
	line.a = alpha
	draw_polyline(points, line, 1.5)
	_drawn = true


## Walls: 0 west, 1 east, 2 north, 3 south. Distance from `p` (local) to it,
## positive inside the arena.
func _wall_gap(side: int, p: Vector2) -> float:
	var half: Vector2 = size * 0.5
	match side:
		0:
			return p.x + half.x
		1:
			return half.x - p.x
		2:
			return p.y + half.y
	return half.y - p.y


func _along(side: int, p: Vector2) -> float:
	return p.y if side < 2 else p.x


func _on_wall(side: int, p: Vector2) -> Vector2:
	return _wall_point(side, _along(side, p), 0.0)


## A point on wall `side`, `u` along it and `out` past it (outside the arena).
func _wall_point(side: int, u: float, out: float) -> Vector2:
	var half: Vector2 = size * 0.5
	match side:
		0:
			return Vector2(-half.x - out, u)
		1:
			return Vector2(half.x + out, u)
		2:
			return Vector2(u, -half.y - out)
	return Vector2(u, half.y + out)
