class_name HitSource
extends RefCounted
## Who is about to hurt the ship. Player.take_damage() only gets an amount, so
## whatever deals the damage calls HitSource.mark(id) right before it, and
## RunTracker reads it with current() when the hull drops. Ids are the ones of
## EnemyData / BossData, or one of the hazards below.
## A mark only counts in the physics frame it was made, so a blocked hit never
## gets blamed for a later one.

const METEOR: StringName = &"meteor"
const CARGO_TRAIN: StringName = &"cargo_train"
const FRIGATE: StringName = &"frigate_assault"
const BLACK_HOLE: StringName = &"black_hole"

static var _id: StringName = &""
static var _frame: int = -1


static func mark(id: StringName) -> void:
	_id = id
	_frame = Engine.get_physics_frames()


## The last mark, or empty when nothing was marked this frame.
static func current() -> StringName:
	return _id if _frame == Engine.get_physics_frames() else &""


static func clear() -> void:
	_id = &""
	_frame = -1
