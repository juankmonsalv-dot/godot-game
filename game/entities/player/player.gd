class_name Player
extends CharacterBody2D
## Player ship: WASD movement, aims at the mouse, shoots with left click.
## Holding the shoot button fires continuously at `attack_speed` shots per second.
## Stats are plain properties so cards and upgrades can modify them at runtime.

signal hp_changed(hp: int, max_hp: int)
signal died()
signal shot_fired()

const PROJECTILE_SCENE: PackedScene = preload("res://entities/player/player_projectile.tscn")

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
	add_to_group("player")
	_ensure_input_actions()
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
	var direction: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	velocity = velocity.move_toward(direction * move_speed, acceleration * delta)
	move_and_slide()


func _update_shooting(delta: float) -> void:
	# Cooldown keeps counting down while idle, but never banks extra shots.
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	if not Input.is_action_pressed(&"shoot") or _fire_cooldown > 0.0:
		return
	_shoot()
	_fire_cooldown = 1.0 / maxf(attack_speed, 0.01)


func _shoot() -> void:
	var projectile: PlayerProjectile = PROJECTILE_SCENE.instantiate()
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


## Registers default bindings when project.godot does not define them yet.
## Architecture owns the input map; this is only a fallback.
static func _ensure_input_actions() -> void:
	var keys: Dictionary = {
		&"move_up": [KEY_W, KEY_UP],
		&"move_down": [KEY_S, KEY_DOWN],
		&"move_left": [KEY_A, KEY_LEFT],
		&"move_right": [KEY_D, KEY_RIGHT],
	}
	for action: StringName in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for keycode: Key in keys[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action, event)
	if not InputMap.has_action(&"shoot"):
		InputMap.add_action(&"shoot")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event(&"shoot", click)
