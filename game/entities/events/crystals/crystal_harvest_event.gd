extends FloorEvent
## "Recolección": crystals float around the ship while the floor's squads keep
## coming (wave_mode LOOP). Catch `quota` crystals before time runs out.
## Reaching the quota ends the floor with the bonus; time out ends it without.

const FIELD_SCRIPT: GDScript = preload("res://entities/events/crystals/crystal_field.gd")

@export var base_quota: int = 8
## One more crystal every this many floors.
@export var floors_per_extra: int = 4
@export var time_limit: float = 60.0
## Money a golden orb pays.
@export var gold_money: int = 5
## The volatile orb's blast: times the ship's damage, within this radius.
@export var blast_damage_factor: float = 8.0
@export var blast_radius: float = 220.0

var quota: int = 8
var field: CrystalField


func _on_event_start() -> void:
	quota = base_quota + context.floor_number / maxi(1, floors_per_extra)
	field = FIELD_SCRIPT.new() as CrystalField
	field.name = &"Crystals"
	field.target = context.player
	if context.arena_bounds.has_area():
		field.bounds = context.arena_bounds.grow(-60.0)
	add_child(field)
	field.orb_taken.connect(_on_orb_taken)
	field.collected.connect(_on_collected)
	field.start()
	_update_status()


func _on_event_process(_delta: float) -> void:
	if elapsed >= time_limit:
		field.stop()
		finish(false)
		return
	_update_status()


func _on_event_stop() -> void:
	if field != null:
		field.stop()


func _on_orb_taken(kind: CrystalField.Kind, at: Vector2) -> void:
	match kind:
		CrystalField.Kind.GOLD:
			# By path: this script also compiles in tests, before the autoloads exist.
			var state: Node = get_node_or_null(^"/root/GameState")
			if state != null:
				state.call(&"add_loot", gold_money, 0)
		CrystalField.Kind.VOLATILE:
			if context.player != null:
				Shockwave.blast(context.spawner, self, at, blast_radius,
						roundi(context.player.damage * blast_damage_factor), false, CrystalField.GLOWS[kind])


func _on_collected(total: int) -> void:
	if total >= quota:
		field.stop()
		finish(true)
	else:
		_update_status()


func _update_status() -> void:
	var left: int = ceili(maxf(0.0, time_limit - elapsed))
	set_status("Cristales %d/%d · %d:%02d" % [field.total_collected, quota, left / 60, left % 60])
