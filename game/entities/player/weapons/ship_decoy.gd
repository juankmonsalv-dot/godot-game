class_name ShipDecoy
extends Node2D
## Copy of the ship left by the Fantasma (DecoyJumpAbility). Enemies that were
## after the ship turn to it; when its time ends it blows up and they go back.

const BLINK_FROM: float = 0.6

var _player: Player
var _spawner: WaveSpawner
var _seconds: float = 2.0
var _damage: int = 90
var _radius: float = 130.0
var _color: Color = Color.WHITE
var _fooled: Array[Enemy] = []


func setup(player: Player, spawner: WaveSpawner, ability: DecoyJumpAbility) -> void:
	_player = player
	_spawner = spawner
	_seconds = ability.decoy_seconds
	_damage = ability.damage
	_radius = ability.radius
	_color = ability.color


func _ready() -> void:
	var body := ShipBody.new()
	var original: ShipBody = _player.get_node_or_null(^"Body") as ShipBody if _player != null else null
	if original != null:
		body.design = original.design
		body.radius = original.radius
	body.modulate = Color(_color * 1.3, 0.6)
	add_child(body)
	if _spawner == null:
		return
	for enemy: Enemy in _spawner.get_active_enemies():
		if enemy.get_target() == _player:
			enemy.set_target(self)
			_fooled.append(enemy)


func _exit_tree() -> void:
	_release()


func _physics_process(delta: float) -> void:
	_seconds -= delta
	if _seconds > 0.0:
		modulate.a = 1.0 if _seconds > BLINK_FROM or fmod(_seconds, 0.12) > 0.06 else 0.4
		return
	_release()
	Shockwave.blast(_spawner, get_parent(), global_position, _radius, _damage, false, _color)
	Sfx.play_at(&"ship_decoy_burst", global_position)
	queue_free()


## Gives the enemies back to the ship (pooled ones may already be someone else's).
func _release() -> void:
	for enemy: Enemy in _fooled:
		if is_instance_valid(enemy) and is_instance_valid(_player) and enemy.get_target() == self:
			enemy.set_target(_player)
	_fooled.clear()
