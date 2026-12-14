class_name ProjectileStats
extends RefCounted
## Everything one volley of player bullets needs to know.
## Built by Player.get_projectile_stats(): ship stats first, then every
## ProjectileModifier on top. Bullets copy these values when they are fired.

## Hit radius of a bullet with size 1.0.
const BASE_RADIUS: float = 3.0

var damage: float = 1.0
var speed: float = 900.0
## Seconds before the bullet disappears (range = speed * lifetime).
var lifetime: float = 1.2
## Size multiplier: scales the drawing and the hit radius.
var size: float = 1.0
## Extra enemies a bullet goes through before it stops. Walls always stop it.
var pierce: int = 0
## Bullets per shot, fanned around the aim direction.
var count: int = 1
## Degrees between two neighbouring bullets of the same shot.
var spread_degrees: float = 0.0
## Degrees per second a bullet can turn toward the nearest enemy. 0 = straight.
var homing_turn_rate: float = 0.0
## Small bullets released on every enemy hit. Fragments never fragment again.
var fragments: int = 0
## Damage of each fragment, relative to the bullet's damage (minimum 1).
var fragment_damage_ratio: float = 0.5
## Parallel copies of the whole fan, side by side (double barrel = 2).
var barrels: int = 1
## Every bullet is also fired backwards from the tail of the ship.
var rear_shot: bool = false
## Times a bullet bounces off a wall before a wall stops it.
var bounces: int = 0
## Enemies an electric arc jumps to after each enemy hit.
var chain_jumps: int = 0
## Distance an arc can jump, and its damage relative to the bullet's (minimum 1).
var chain_range: float = 170.0
var chain_damage_ratio: float = 0.5
## Seconds without shooting that charge the next shot. 0 = no charge.
var charge_time: float = 0.0
## Damage multiplier of a charged shot.
var charge_damage_multiplier: float = 5.0


func get_radius() -> float:
	return BASE_RADIUS * size


func copy() -> ProjectileStats:
	var other := ProjectileStats.new()
	other.damage = damage
	other.speed = speed
	other.lifetime = lifetime
	other.size = size
	other.pierce = pierce
	other.count = count
	other.spread_degrees = spread_degrees
	other.homing_turn_rate = homing_turn_rate
	other.fragments = fragments
	other.fragment_damage_ratio = fragment_damage_ratio
	other.barrels = barrels
	other.rear_shot = rear_shot
	other.bounces = bounces
	other.chain_jumps = chain_jumps
	other.chain_range = chain_range
	other.chain_damage_ratio = chain_damage_ratio
	other.charge_time = charge_time
	other.charge_damage_multiplier = charge_damage_multiplier
	return other
