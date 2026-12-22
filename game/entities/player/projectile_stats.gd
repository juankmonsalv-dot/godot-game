class_name ProjectileStats
extends RefCounted
## Everything one volley of player bullets needs to know.
## Built by Player.get_projectile_stats(): ship stats first, then every
## ProjectileModifier on top. Bullets copy these values when they are fired.

## Hit radius of a bullet with size 1.0.
const BASE_RADIUS: float = 3.0

var damage: float = 3.0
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
## Damage of each fragment, relative to the bullet's damage (minimum Balance.MIN_SPLIT_DAMAGE).
var fragment_damage_ratio: float = 0.5
## Parallel copies of the whole fan, side by side (double barrel = 2).
var barrels: int = 1
## Every bullet is also fired backwards from the tail of the ship.
var rear_shot: bool = false
## Times a bullet bounces off a wall before a wall stops it.
var bounces: int = 0
## Enemies an electric arc jumps to after each enemy hit.
var chain_jumps: int = 0
## Distance an arc can jump, and its damage relative to the bullet's (minimum Balance.MIN_SPLIT_DAMAGE).
var chain_range: float = 170.0
var chain_damage_ratio: float = 0.5
## Seconds without shooting that charge the next shot. 0 = no charge.
var charge_time: float = 0.0
## Damage multiplier of a charged shot.
var charge_damage_multiplier: float = 5.0
## Chance (0-1) that a hit is critical, and its damage multiplier.
var crit_chance: float = 0.0
var crit_multiplier: float = 2.0
## Damage multiplier against enemy variants (enemies with an affix).
var affix_damage_multiplier: float = 1.0
## The ship that fired (Player.hit_dealt). May be null, or freed by now.
var source: Node2D
## Whether the last damage_against() rolled a critical hit.
var last_hit_critical: bool = false
## Random deviation of each shot, ± degrees.
var inaccuracy_degrees: float = 0.0
## See ProjectileModifier.kinetic_ratio (the Player applies it to damage).
var kinetic_ratio: float = 0.0
## Bullet behaviours (orbit, boomerang, mine...). Shared, read-only resources.
## Push given to an enemy on hit, in pixels per second (Player.knockback).
var knockback: float = 0.0
## Size of the blasts these bullets cause (mines), Player.blast_radius_multiplier.
var blast_radius_multiplier: float = 1.0
var behaviors: Array[BulletBehavior] = []
## Filled by BulletSynergies.resolve(): the behaviour that moves the bullet
## (null = straight line) and the ids of the synergies that are on.
var motion: BulletBehavior
var synergies: Array[StringName] = []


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
	other.crit_chance = crit_chance
	other.crit_multiplier = crit_multiplier
	other.source = source if is_instance_valid(source) else null
	other.affix_damage_multiplier = affix_damage_multiplier
	other.inaccuracy_degrees = inaccuracy_degrees
	other.kinetic_ratio = kinetic_ratio
	other.knockback = knockback
	other.blast_radius_multiplier = blast_radius_multiplier
	# Behaviours and synergies are read-only once resolved: share them.
	other.behaviors = behaviors
	other.motion = motion
	other.synergies = synergies
	return other


func find_behavior(kind: StringName) -> BulletBehavior:
	for behavior: BulletBehavior in behaviors:
		if behavior.get_kind() == kind:
			return behavior
	return null


## Damage of one hit on `target`: variant bonus and critical roll included.
func damage_against(target: Object) -> float:
	var amount: float = damage
	if affix_damage_multiplier != 1.0 and target is Enemy and (target as Enemy).affix != null:
		amount *= affix_damage_multiplier
	last_hit_critical = crit_chance > 0.0 and randf() < crit_chance
	if last_hit_critical:
		amount *= crit_multiplier
	return amount


## One hit on `target` at `at`: damage (times `ratio`), the golden number,
## flash and sound of a critical, and the ship's hit_dealt signal.
func deal_hit(target: Object, at: Vector2, ratio: float = 1.0) -> void:
	var amount: float = damage_against(target) * ratio
	var critical: bool = last_hit_critical
	NeonFx.critical_hit = critical
	target.call(&"take_damage", amount)
	NeonFx.critical_hit = false
	if critical:
		NeonFx.critical(at)
		Sfx.play_at(&"crit_hit", at)
	if is_instance_valid(source) and source is Player:
		(source as Player).hit_dealt.emit(target as Node2D, at, amount, critical)
