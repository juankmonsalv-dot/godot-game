class_name BossPart
extends Area2D
## A piece of a boss that bullets hit and the ship bumps into: a leech body,
## a turret, a core. Layer 2 (enemies) like any enemy, mask 1 (player).
## It does not decide what damage does: it emits `hit` and the boss decides.
## While shielded, bullets still stop on it but do nothing.
## Parts are created when the boss appears and only turned on and off after.

signal hit(part: BossPart, amount: int)

const ENEMY_LAYER: int = 1 << 1
const PLAYER_MASK: int = 1 << 0
## Seconds the part flashes white after a hit.
const FLASH_TIME: float = 0.08

var radius: float = 20.0:
	set(value):
		radius = value
		_shape.radius = value
		queue_redraw()
var contact_damage: int = Balance.HULL_UNIT
var is_active: bool = false
var shielded: bool = false
## Own health when the boss tracks one per part (turrets, leech bodies).
var health: int = 0
## Fraction of decimal damage not removed yet (see _whole_damage).
var _damage_carry: float = 0.0
var color: Color = Color.WHITE

var _flash_left: float = 0.0
var _touching: Node2D
var _shape := CircleShape2D.new()
var _collision := CollisionShape2D.new()


func _init() -> void:
	collision_layer = ENEMY_LAYER
	collision_mask = PLAYER_MASK
	monitorable = false
	_collision.shape = _shape
	_collision.disabled = true
	add_child(_collision)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	visible = false
	set_physics_process(false)


func take_damage(raw_amount: float) -> void:
	if not is_active:
		return
	_flash_left = FLASH_TIME
	queue_redraw()
	if shielded or raw_amount <= 0.0:
		return
	var amount: int = _whole_damage(raw_amount)
	if amount > 0:
		hit.emit(self, amount)


func set_active(value: bool) -> void:
	is_active = value
	visible = value
	set_physics_process(value)
	if not value:
		_touching = null
	# Deferred: shapes cannot change during a physics callback.
	_collision.set_deferred(&"disabled", not value)


func is_flashing() -> bool:
	return _flash_left > 0.0


func _physics_process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			queue_redraw()
	# Keeps hurting while the ship stays inside (its invulnerability sets the pace).
	if is_instance_valid(_touching) and contact_damage > 0:
		HitSource.mark(_boss_id())
		_touching.call(&"take_damage", contact_damage)


## Id of the boss this part belongs to (the nearest ancestor with BossData).
func _boss_id() -> StringName:
	var node: Node = get_parent()
	while node != null:
		var boss_data: BossData = node.get(&"data") as BossData
		if boss_data != null:
			return boss_data.id
		node = node.get_parent()
	return &""


func _on_body_entered(body: Node2D) -> void:
	if is_active and body.has_method(&"take_damage"):
		_touching = body


func _on_body_exited(body: Node2D) -> void:
	if body == _touching:
		_touching = null


## Player damage can be decimal (1.25): health stays whole and the fraction
## carries over to the next hit, so 4 hits of 1.25 remove exactly 5.
func _whole_damage(raw_amount: float) -> int:
	_damage_carry += raw_amount
	var whole: int = floori(_damage_carry + 0.0001)
	_damage_carry -= float(whole)
	return whole
