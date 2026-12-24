class_name RingPart
extends BossPart
## A broken ring of a boss: arcs that stop bullets with gaps between them. The
## shape is a chain of convex pieces, so shots fly through the gaps. Turn it
## with `rotation`; gap 0 is centered on angle 0.

const PIECE_DEGREES: float = 14.0

var gaps: int = 3

var _pieces: Array[CollisionPolygon2D] = []


func build(ring_radius: float, thickness: float, gap_count: int, gap_degrees: float) -> void:
	radius = ring_radius
	shielded = true
	gaps = gap_count
	var sector: float = TAU / float(gap_count)
	var gap: float = minf(deg_to_rad(gap_degrees), sector * 0.9)
	var arc: float = sector - gap
	var count: int = maxi(1, ceili(rad_to_deg(arc) / PIECE_DEGREES))
	var inner: float = ring_radius - thickness * 0.5
	var outer: float = ring_radius + thickness * 0.5
	for i: int in gap_count:
		var from: float = sector * float(i) + gap * 0.5
		for j: int in count:
			var a: Vector2 = Vector2.from_angle(from + arc * float(j) / float(count))
			var b: Vector2 = Vector2.from_angle(from + arc * float(j + 1) / float(count))
			var piece := CollisionPolygon2D.new()
			piece.polygon = PackedVector2Array([a * inner, a * outer, b * outer, b * inner])
			piece.disabled = true
			add_child(piece)
			_pieces.append(piece)


func set_active(value: bool) -> void:
	super(value)
	_collision.set_deferred(&"disabled", true)  # The pieces are the shape, not the circle.
	for piece: CollisionPolygon2D in _pieces:
		piece.set_deferred(&"disabled", not value)


## True if a shot at global angle `angle` would pass through a gap of
## `gap_degrees`.
func is_open_at(angle: float, gap_degrees: float) -> bool:
	return absf(_offset_to_gap(angle)) < deg_to_rad(gap_degrees) * 0.5


## Turns the nearest gap toward `angle` by at most `step` radians.
func turn_gap_toward(angle: float, step: float) -> void:
	rotation += clampf(_offset_to_gap(angle), -step, step)


## Radians from the nearest gap to `angle`.
func _offset_to_gap(angle: float) -> float:
	var sector: float = TAU / float(gaps)
	return wrapf(angle - rotation, -sector * 0.5, sector * 0.5)
