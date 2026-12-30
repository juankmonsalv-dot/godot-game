class_name AllyTurret
extends StaticBody2D
## Abandoned turret. Off, nothing touches it; stay close to switch it on. On, it
## shoots the nearest enemy and sits on layer 1 like the ship, so enemies and
## their bullets can break it. The ship and its bullets ignore it.

signal activated(turret: AllyTurret)
signal destroyed(turret: AllyTurret)

const PLAYER_LAYER: int = 1
const COLOR := Color(0.42, 0.94, 0.63)
const BASE: Array[Texture2D] = [preload("res://assets/textures/events/turret_base_off.png"),
		preload("res://assets/textures/events/turret_base_on.png")]
const HEAD: Array[Texture2D] = [preload("res://assets/textures/events/turret_head_off.png"),
		preload("res://assets/textures/events/turret_head_on.png")]
const MUZZLE: float = 27.0
const TRACER_TIME: float = 0.07

var max_health: int = 840
var link_radius: float = 90.0
var link_time: float = 3.0
var fire_range: float = 430.0
var fire_interval: float = 0.35
var shot_damage: float = 20.0
var ship: Node2D
var spawner: WaveSpawner

var health: int = 0
var progress: float = 0.0
var is_on: bool = false
var is_destroyed: bool = false

var _fire_left: float = 0.0
var _tracer_left: float = 0.0
var _tracer_to: Vector2 = Vector2.ZERO
var _aim: float = -PI * 0.5
var _flash: float = 0.0
var _damage_carry: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	collision_layer = 0
	collision_mask = 0
	health = max_health
	var circle := CircleShape2D.new()
	circle.radius = 18.0
	var collision := CollisionShape2D.new()
	collision.shape = circle
	add_child(collision)


func take_damage(raw_amount: float) -> void:
	if not is_on or is_destroyed or raw_amount <= 0.0:
		return
	_damage_carry += raw_amount
	var whole: int = floori(_damage_carry + 0.0001)
	_damage_carry -= float(whole)
	health = maxi(0, health - whole)
	_flash = 0.1
	if health == 0:
		is_destroyed = true
		set_deferred(&"collision_layer", 0)
		hide()
		destroyed.emit(self)


func switch_on() -> void:
	if is_on:
		return
	is_on = true
	progress = 1.0
	set_deferred(&"collision_layer", PLAYER_LAYER)
	activated.emit(self)


func _physics_process(delta: float) -> void:
	if is_destroyed:
		return
	_flash = maxf(0.0, _flash - delta)
	_tracer_left = maxf(0.0, _tracer_left - delta)
	if is_on:
		_shoot(delta)
	else:
		var near: bool = is_instance_valid(ship) and ship.global_position.distance_to(global_position) <= link_radius
		progress = clampf(progress + (delta if near else -delta * 0.5) / link_time, 0.0, 1.0)
		if progress >= 1.0:
			switch_on()
	queue_redraw()


func _shoot(delta: float) -> void:
	_fire_left -= delta
	if _fire_left > 0.0 or spawner == null:
		return
	var target: Enemy = null
	var best: float = fire_range
	for enemy: Enemy in spawner.get_active_enemies():
		var distance: float = enemy.global_position.distance_to(global_position)
		if distance < best:
			best = distance
			target = enemy
	if target == null:
		_fire_left = 0.15
		return
	_fire_left = fire_interval
	_tracer_left = TRACER_TIME
	_tracer_to = to_local(target.global_position)
	_aim = _tracer_to.angle()
	NeonFx.hit(target.global_position, COLOR, _tracer_to.normalized())
	target.take_damage(shot_damage)


func _draw() -> void:
	var state: int = 1 if is_on else 0
	var tint: Color = Color(2.2, 2.2, 2.2) if _flash > 0.0 else Color.WHITE
	if not is_on:
		draw_arc(Vector2.ZERO, link_radius, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.25), 1.5)
		if progress > 0.0:
			draw_arc(Vector2.ZERO, link_radius, -PI * 0.5, -PI * 0.5 + TAU * progress, 48, COLOR, 3.0)
	if _tracer_left > 0.0:
		var side: Vector2 = Vector2.from_angle(_aim).orthogonal() * 6.0
		for offset: Vector2 in [side, -side]:
			draw_line(Vector2.from_angle(_aim) * MUZZLE + offset, _tracer_to, Color(COLOR * 1.6, 0.9), 2.0)
	var size: Vector2 = BASE[state].get_size() * PixelArt.TEXEL
	draw_texture_rect(BASE[state], Rect2(-size * 0.5, size), false, tint)
	# The head is drawn facing up.
	draw_set_transform(Vector2.ZERO, _aim + PI * 0.5)
	draw_texture_rect(HEAD[state], Rect2(-size * 0.5, size), false, tint)
	draw_set_transform(Vector2.ZERO)
	if is_on and health < max_health:
		draw_rect(Rect2(-18.0, -40.0, 36.0, 4.0), Color(0.08, 0.08, 0.12, 0.85))
		draw_rect(Rect2(-18.0, -40.0, 36.0 * float(health) / float(max_health), 4.0), COLOR)
