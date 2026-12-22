extends Node
## Manual room for the special beacons and the harvest orbs (F6). A normal run where:
##   1 drifter · 2 guarded · 3 pulse · 4 aid · 5 corsair   put that beacon on the arena
##   6   drops one orb of each kind around the ship
## The ship cannot die here.

const FIELD_SCRIPT: GDScript = preload("res://entities/events/crystals/crystal_field.gd")

@onready var _run: Node = $Run

var _field: CrystalField


func _ready() -> void:
	(_run.get_node("Player") as Player).invulnerability_time = 9999.0
	(_run.get_node("Player") as Player).take_damage(0)
	(_run.get_node("RouteDirector") as RouteDirector).beacon_delay = 9999.0


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var index: int = key.physical_keycode - KEY_1
	if index >= 0 and index < BeaconKind.SPECIALS.size():
		var kinds: Array[BeaconKind.Type] = [BeaconKind.SPECIALS[index]]
		var node := MapNode.new(MapNode.Type.TREASURE)
		var nodes: Array[MapNode] = [node]
		(_run.get_node("RouteDirector") as RouteDirector).spawn_beacons_now(nodes, kinds)
	elif key.physical_keycode == KEY_6:
		_drop_orbs()


func _drop_orbs() -> void:
	var player: Player = _run.get_node("Player")
	if _field == null:
		_field = FIELD_SCRIPT.new() as CrystalField
		_field.target = player
		_field.spawn_interval = 9999.0
		_run.add_child(_field)
		_field.start()
	for i: int in CrystalField.Kind.size():
		var offset: Vector2 = Vector2.from_angle(TAU * i / CrystalField.Kind.size()) * 200.0
		_field.spawn_at(player.global_position + offset, i as CrystalField.Kind)
