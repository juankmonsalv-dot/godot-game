class_name Player
extends CharacterBody2D
## Player ship: WASD movement, aims at the mouse, shoots with left click.
## Holding the shoot button fires continuously at `attack_speed` shots per second.
## Stats are plain properties so cards and upgrades can modify them at runtime.

signal hp_changed(hp: int, max_hp: int)
signal died()
signal shot_fired()

const PROJECTILE_SCENE: PackedScene = preload("res://entities/player/player_projectile.tscn")
const MIN_ATTACK_SPEED: float = 0.1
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


func _shoot() -> void:
	var projectile: PlayerProjectile = PROJECTILE_SCENE.instantiate() as PlayerProjectile
	var direction: Vector2 = Vector2.RIGHT.rotated(global_rotation)
	projectile.setup(_muzzle.global_position, direction, projectile_speed, damage, projectile_lifetime)
	var parent: Node = projectile_parent if projectile_parent else get_tree().current_scene
	parent.add_child(projectile)
	shot_fired.emit()


func _die() -> void:
	is_dead = true
	velocity = Vector2.ZERO
	died.emit()
	hide()
	set_deferred(&"process_mode", Node.PROCESS_MODE_DISABLED)

