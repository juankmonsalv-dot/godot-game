extends FloorEvent
## "Portal inestable": the floor starts quiet (wave_mode NONE) with a portal
## near the ship that collapses after `open_time` seconds. Fly in to play a
## short, hard rift floor (tougher enemies, more squads) for better loot: the
## reward multiplies the floor's money and minerals and adds a rare item.
## Ignore it and the portal collapses: the normal wave of the floor plays
## instead, without the bonus.

const GATE_SCRIPT: GDScript = preload("res://entities/events/portal/event_gate.gd")

@export var open_time: float = 12.0
@export var spawn_distance: float = 380.0
## Rift enemies: health and speed on top of the floor's own multipliers.
@export var rift_health_multiplier: float = 1.6
@export var rift_speed_multiplier: float = 1.15
## Extra squad chance in the rift (undone when it ends).
@export var rift_extra_squad_chance: float = 0.5
@export var rift_tint: Color = Color(0.85, 0.7, 1.0)

var portal: EventGate
var in_rift: bool = false
## True once the rift or the normal wave is actually running.
var _wave_running: bool = false
var _normal_wave: bool = false
var _added_chance: float = 0.0
var _tint: CanvasModulate


func _on_event_start() -> void:
	portal = GATE_SCRIPT.new() as EventGate
	portal.name = &"Portal"
	portal.style = EventGate.Style.PORTAL
	portal.lifetime = open_time
	portal.caption = "Portal inestable"
	add_child(portal)
	portal.entered.connect(_enter_rift)
	portal.closed.connect(_on_portal_closed)
	var player_position: Vector2 = context.player.global_position if context.player != null else Vector2.ZERO
	var spot: Vector2 = player_position + Vector2.from_angle(context.rng.randf() * TAU) * spawn_distance
	if context.arena_bounds.has_area():
		var area: Rect2 = context.arena_bounds.grow(-120.0)
		spot = spot.clamp(area.position, area.end)
	portal.open(spot)
	set_status("Entra al portal: piso difícil, mejor botín")


func _on_event_process(_delta: float) -> void:
	var spawner: WaveSpawner = context.spawner
	if spawner == null:
		return
	if _wave_running and spawner.is_timeline_done() and spawner.alive_count <= 0:
		# The field is empty: the floor ends. Only the rift earns the bonus.
		finish(in_rift)
		return
	if in_rift:
		set_status("Grieta: %d enemigos" % spawner.alive_count)


func _on_event_stop() -> void:
	if _added_chance > 0.0 and context.spawner != null:
		context.spawner.extra_squad_chance = maxf(0.0, context.spawner.extra_squad_chance - _added_chance)
		_added_chance = 0.0


func _enter_rift() -> void:
	in_rift = true
	_tint = CanvasModulate.new()
	_tint.color = rift_tint
	add_child(_tint)
	var rift: WaveData = context.wave.duplicate() as WaveData
	rift.boss = null
	rift.enemy_health_multiplier *= rift_health_multiplier
	rift.enemy_speed_multiplier *= rift_speed_multiplier
	var spawner: WaveSpawner = context.spawner
	var before: float = spawner.extra_squad_chance
	spawner.extra_squad_chance = minf(1.0, before + rift_extra_squad_chance)
	_added_chance = spawner.extra_squad_chance - before
	# Deferred: the portal reports from a physics callback.
	_start_wave.call_deferred(rift)
	set_status("¡Dentro de la grieta! Acaba con todo")


func _on_portal_closed() -> void:
	if in_rift:
		return
	_normal_wave = true
	set_status("El portal colapsó")
	_start_wave.call_deferred(context.wave)


func _start_wave(wave: WaveData) -> void:
	if not is_running or context.spawner == null:
		return
	context.spawner.start_wave(wave, context.player, WaveSpawner.TimelineMode.ONCE)
	_wave_running = true
