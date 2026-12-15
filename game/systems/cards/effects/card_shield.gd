class_name CardShield
extends Node
## Runtime of ShieldCardEffect: first damage filter of the ship plus the
## Escudo de energía ring. Frees itself when its charges run out.

const RING_RADIUS: float = 34.0
const RING_WIDTH: float = 2.5

var charges: int = 1
var color: Color = Color(0.35, 0.8, 1.0, 1.0)

var _player: Player
var _ring: EnergyShieldNode.ShieldRing


func _ready() -> void:
	_player = get_parent() as Player
	if _player == null:
		push_error("CardShield: must be a child of the Player")
		return
	_ring = EnergyShieldNode.ShieldRing.new()
	_ring.color = color
	_ring.radius = RING_RADIUS
	_ring.width = RING_WIDTH
	_player.add_child(_ring)
	# First in line, like the item shield: a blocked hit never reaches softer filters.
	_player.damage_filters.push_front(_filter_damage)


func _filter_damage(amount: int) -> int:
	if charges <= 0:
		return amount
	charges -= 1
	if charges <= 0:
		queue_free()
	return 0


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.damage_filters.erase(_filter_damage)
	if is_instance_valid(_ring):
		_ring.queue_free()
