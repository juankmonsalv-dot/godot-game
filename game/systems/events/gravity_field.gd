class_name GravityField
extends RefCounted
## Shared pull of every gravity well in play (black hole). The ship, enemies
## and bullets ask it for a drift velocity each physics frame, so the well
## never iterates over 200 enemies itself. With no wells, `well_count` is 0
## and callers skip it with one integer check.

## Wells in play. Read it before calling pull_at().
static var well_count: int = 0

static var _centers: PackedVector2Array = PackedVector2Array()
static var _strengths: PackedFloat32Array = PackedFloat32Array()
static var _max_pulls: PackedFloat32Array = PackedFloat32Array()
static var _kill_radii: PackedFloat32Array = PackedFloat32Array()
static var _ids: PackedInt64Array = PackedInt64Array()
## Wells that only pull the player's bullets (living holes).
static var _bullets_only: PackedByteArray = PackedByteArray()


## Adds a well and returns its id. Pull speed at distance d = strength / d,
## capped at max_pull (pixels per second).
## `bullets_only` wells are ignored unless pull_at() is asked for bullets.
static func add_well(center: Vector2, strength: float, max_pull: float, kill_radius: float,
		bullets_only: bool = false) -> int:
	var id: int = Time.get_ticks_usec() + well_count
	_ids.append(id)
	_bullets_only.append(1 if bullets_only else 0)
	_centers.append(center)
	_strengths.append(strength)
	_max_pulls.append(max_pull)
	_kill_radii.append(kill_radius)
	well_count = _ids.size()
	return id


static func update_well(id: int, center: Vector2, strength: float) -> void:
	var i: int = _ids.find(id)
	if i >= 0:
		_centers[i] = center
		_strengths[i] = strength


static func remove_well(id: int) -> void:
	var i: int = _ids.find(id)
	if i < 0:
		return
	_ids.remove_at(i)
	_bullets_only.remove_at(i)
	_centers.remove_at(i)
	_strengths.remove_at(i)
	_max_pulls.remove_at(i)
	_kill_radii.remove_at(i)
	well_count = _ids.size()


static func clear() -> void:
	_ids.clear()
	_bullets_only.clear()
	_centers.clear()
	_strengths.clear()
	_max_pulls.clear()
	_kill_radii.clear()
	well_count = 0


## Drift velocity (pixels per second) at `point`, all wells added up. Bullet-only
## wells count only when `for_bullets` (the player's bullets ask with true).
## `only_deadly` leaves out the wells that never swallow (magnet enemies): enemies
## ask with true, or a magnet would glue its own squad to one point.
static func pull_at(point: Vector2, for_bullets: bool = false, only_deadly: bool = false) -> Vector2:
	var pull: Vector2 = Vector2.ZERO
	for i: int in well_count:
		if _bullets_only[i] != 0 and not for_bullets:
			continue
		if only_deadly and _kill_radii[i] <= 0.0:
			continue
		var offset: Vector2 = _centers[i] - point
		var distance: float = offset.length()
		if distance < 1.0:
			continue
		var speed: float = minf(_strengths[i] / distance, _max_pulls[i])
		pull += offset * (speed / distance)
	return pull


## True when `point` (with `radius`) is inside a well's kill radius.
## Wells with kill radius 0 only pull (magnet enemies), they never swallow.
static func is_swallowed(point: Vector2, radius: float = 0.0) -> bool:
	for i: int in well_count:
		if _kill_radii[i] <= 0.0:
			continue
		var reach: float = _kill_radii[i] + radius
		if point.distance_squared_to(_centers[i]) <= reach * reach:
			return true
	return false
