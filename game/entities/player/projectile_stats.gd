class_name ProjectileStats
extends RefCounted
## Everything one volley of player bullets needs to know.
## Built by Player.get_projectile_stats(): ship stats first, then every
## ProjectileModifier on top. Bullets copy these values when they are fired.

## Hit radius of a bullet with size 1.0.
const BASE_RADIUS: float = 3.0

var damage: int = 1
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
	return other
