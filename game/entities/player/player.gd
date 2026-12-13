class_name Player
extends CharacterBody2D
## Player ship: WASD movement, aims at the mouse, shoots with left click.
## Holding the shoot button fires continuously at `attack_speed` shots per second.
## Stats are plain properties so cards and upgrades can modify them at runtime.
## Bullets: ship stats + projectile_modifiers (items) -> ProjectileStats -> one volley.

signal hp_changed(hp: int, max_hp: int)
signal died()
signal shot_fired()
## A hit was fully absorbed by a damage filter (shield, items...).
signal damage_blocked(amount: int)

const PROJECTILE_SCENE: PackedScene = preload("res://entities/player/player_projectile.tscn")
const MIN_ATTACK_SPEED: float = 0.1
## Spread used when a shot has several bullets but no modifier sets one.
const DEFAULT_SPREAD_DEGREES: float = 8.0
# Input actions are defined in project.godot (see docs/architecture/contracts.md).
const ACTION_UP: StringName = &"move_up"
const ACTION_DOWN: StringName = &"move_down"
const ACTION_LEFT: StringName = &"move_left"
const ACTION_RIGHT: StringName = &"move_right"
const ACTION_SHOOT: StringName = &"shoot"

@export_group("Stats")
@export var max_hp: int = 5:
	set(value):
		max_hp = maxi(1, value)
		hp = mini(hp, max_hp)
		hp_changed.emit(hp, max_hp)
@export var move_speed: float = 320.0
@export var acceleration: float = 2400.0
@export var damage: int = 1
## Shots per second while the shoot button is held.
@export var attack_speed: float = 4.0
@export var projectile_speed: float = 900.0
@export var projectile_lifetime: float = 1.2
## Seconds without taking damage after a hit.
@export var invulnerability_time: float = 0.5

@export_group("Nodes")
## Where projectiles are spawned. Empty = the current scene root.
@export var projectile_parent: Node

var hp: int = max_hp
var is_dead: bool = false
## Permanent bullet changes (from items). Use add/remove_projectile_modifier().
var projectile_modifiers: Array[ProjectileModifier] = []
## Called in order before a hit lands: func(amount: int) -> int returns the
## damage left. Items use it to block or soften hits (shield, last spark).
var damage_filters: Array[Callable] = []

var _fire_cooldown: float = 0.0
var _invulnerable_left: float = 0.0

@onready var _muzzle: Marker2D = $Muzzle
@onready var _body: Node2D = $Body


func _ready() -> void:
	add_to_group(&"player")
	hp = max_hp
	hp_changed.emit(hp, max_hp)


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_move(delta)
	look_at(get_global_mouse_position())
	_update_shooting(delta)
	if _invulnerable_left > 0.0:
		_invulnerable_left -= delta
		_body.visible = _invulnerable_left <= 0.0 or fmod(_invulnerable_left, 0.1) > 0.05


func take_damage(amount: int) -> void:
	if is_dead or amount <= 0 or _invulnerable_left > 0.0:
		return
	var incoming: int = amount
	for filter: Callable in damage_filters:
		if amount <= 0:
			break
		amount = filter.call(amount)
	if amount <= 0:
		# Blocked hits still give invulnerability, so touching a boss part
		# does not eat the block and the next hit in the same frame.
		_invulnerable_left = invulnerability_time
		damage_blocked.emit(incoming)
		return
	hp = maxi(0, hp - amount)
	hp_changed.emit(hp, max_hp)
	if hp == 0:
		_die()
	else:
		_invulnerable_left = invulnerability_time


func heal(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	hp = mini(max_hp, hp + amount)
	hp_changed.emit(hp, max_hp)


func add_projectile_modifier(modifier: ProjectileModifier) -> void:
	if modifier != null:
		projectile_modifiers.append(modifier)


func remove_projectile_modifier(modifier: ProjectileModifier) -> void:
	projectile_modifiers.erase(modifier)


## What the next shot will fire: ship stats with every modifier applied.
func get_projectile_stats() -> ProjectileStats:
	var stats := ProjectileStats.new()
	stats.damage = damage
	stats.speed = projectile_speed
	stats.lifetime = projectile_lifetime
	for modifier: ProjectileModifier in projectile_modifiers:
		modifier.apply_flat(stats)
	for modifier: ProjectileModifier in projectile_modifiers:
		modifier.apply_multipliers(stats)
	stats.damage = maxi(1, stats.damage)
	stats.count = maxi(1, stats.count)
	stats.pierce = maxi(0, stats.pierce)
	stats.fragments = maxi(0, stats.fragments)
	stats.size = maxf(0.1, stats.size)
	if stats.count > 1 and stats.spread_degrees <= 0.0:
		stats.spread_degrees = DEFAULT_SPREAD_DEGREES
	return stats


func _move(delta: float) -> void:
	var direction: Vector2 = Input.get_vector(ACTION_LEFT, ACTION_RIGHT, ACTION_UP, ACTION_DOWN)
	velocity = velocity.move_toward(direction * move_speed, acceleration * delta)
	move_and_slide()


func _update_shooting(delta: float) -> void:
	_fire_cooldown -= delta
	if not Input.is_action_pressed(ACTION_SHOOT):
		# Idle: be ready to fire at once, but never bank extra shots.
		_fire_cooldown = maxf(_fire_cooldown, 0.0)
		return
	# Leftover time carries over, so the real fire rate matches attack_speed
	# exactly even when it does not divide the frame rate.
	var interval: float = 1.0 / maxf(attack_speed, MIN_ATTACK_SPEED)
	# After a long frame (hitch) fire at most one catch-up shot, not a burst.
	_fire_cooldown = maxf(_fire_cooldown, -interval)
	while _fire_cooldown <= 0.0:
		_shoot()
		_fire_cooldown += interval


## Fires one volley: stats.count bullets fanned evenly around the aim.
func _shoot() -> void:
	var stats: ProjectileStats = get_projectile_stats()
	var parent: Node = projectile_parent if projectile_parent else get_tree().current_scene
	var step: float = deg_to_rad(stats.spread_degrees)
	var angle: float = global_rotation - step * (stats.count - 1) * 0.5
	for i: int in stats.count:
		var projectile: PlayerProjectile = PROJECTILE_SCENE.instantiate() as PlayerProjectile
		projectile.setup_with_stats(_muzzle.global_position, Vector2.from_angle(angle), stats)
		parent.add_child(projectile)
		angle += step
	shot_fired.emit()


func _die() -> void:
	is_dead = true
	velocity = Vector2.ZERO
	died.emit()
	hide()
	set_deferred(&"process_mode", Node.PROCESS_MODE_DISABLED)

