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
## One of your shots landed (bullets, laser, mines). Items listen to it.
signal hit_dealt(target: Node2D, at: Vector2, amount: float, critical: bool)
## Shield points changed, or max_shield did.
signal shield_changed(shield: int, max_shield: int)
## A hit took the last shield point.
signal shield_broken()
## The ship gave up hull on purpose (pay_hull). Comes before its hp_changed.
signal hull_paid(amount: int)

const PROJECTILE_SCENE: PackedScene = preload("res://entities/player/player_projectile.tscn")
const MIN_ATTACK_SPEED: float = 0.1
## Inercia counts the ship as moving above this speed (px/s, squared).
const MOVING_SPEED_SQUARED: float = 40.0 * 40.0
## Spread used when a shot has several bullets but no modifier sets one.
const DEFAULT_SPREAD_DEGREES: float = 8.0
## Side distance between parallel barrels.
const BARREL_SPACING: float = 14.0
## Size multiplier of a charged shot (its damage comes from ProjectileStats).
const CHARGED_SIZE_MULTIPLIER: float = 1.8
## Body opacity while intangible.
## Each time the fire rate doubles over the ship's usual one, its shot loses this many dB.
const SHOT_FADE_DB: float = 3.5
const SHOT_FADE_MAX_DB: float = 9.0
const INTANGIBLE_ALPHA: float = 0.35
# Input actions are defined in project.godot (see docs/architecture/contracts/core.md).
const ACTION_UP: StringName = &"move_up"
const ACTION_DOWN: StringName = &"move_down"
const ACTION_LEFT: StringName = &"move_left"
const ACTION_RIGHT: StringName = &"move_right"
const ACTION_SHOOT: StringName = &"shoot"

@export_group("Stats")
@export var max_hp: int = 300:
	set(value):
		max_hp = maxi(1, value)
		hp = mini(hp, max_hp)
		hp_changed.emit(hp, max_hp)
@export var move_speed: float = 260.0
@export var acceleration: float = 1700.0
## Speed multiplier while Shift is held and `cruise_enabled` (no wave running).
@export var cruise_multiplier: float = 2.2
@export var damage: float = 30.0
## Shots per second while the shoot button is held.
@export var attack_speed: float = 4.0
@export var projectile_speed: float = 780.0
@export var projectile_lifetime: float = 1.4
## Bullet size multiplier: scales the drawing and the hit radius (Bala gruesa).
@export var projectile_size: float = 1.0
## Seconds without taking damage after a hit.
@export var invulnerability_time: float = 0.5
## Extra attack speed while the ship moves: 0.15 = +15 % (Inercia).
@export var moving_attack_speed_bonus: float = 0.0

## Extra damage of the ship's shots while it stands still (Ancla gravitatoria).
@export var still_damage_bonus: float = 0.0

@export_group("Substats")
## Niche stats (docs/design/substats.md). Items and cards change them with
## StatModifier / StatBuffEffect like any other stat; the pause menu lists the
## ones away from their default (SubstatSheet).
## Size of every blast you cause (volatile rounds, discharge, mines...): 1 = normal.
@export var blast_radius_multiplier: float = 1.0
## Chance (0-1) that an enemy killed by one of your blasts blows up too.
@export var chain_reaction_chance: float = 0.0
## Pixels per second your bullets and blasts push enemies away (bosses do not move).
@export var knockback: float = 0.0
## Length of the timed effects of your cards: 1 = normal, 1.3 = +30 %.
@export var card_duration_multiplier: float = 1.0
## Chance (0-1) that a hit of yours is critical, and how much it multiplies damage.
@export var crit_chance: float = 0.0
@export var crit_multiplier: float = 2.0

@export_group("Shield")
## Points in front of the hull that come back by themselves. 0 = no shield:
## only items give it. The first point creates the PlayerShield.
@export var max_shield: int = 0:
	set(value):
		max_shield = maxi(0, value)
		_update_shield()
## Seconds without being hit before the shield starts to come back.
@export var shield_recharge_delay: float = 6.0

@export_group("Nodes")
## Where projectiles are spawned. Empty = the current scene root.
@export var projectile_parent: Node

var hp: int = max_hp
var is_dead: bool = false
## Permanent bullet changes (from items). Use add/remove_projectile_modifier().
var projectile_modifiers: Array[ProjectileModifier] = []
## False while something else is the weapon (the laser): clicking fires no bullets.
var bullet_weapon_enabled: bool = true
## True while no weapon can fire, bullets or laser (Reactor overheated).
var weapon_locked: bool = false
## Multiplies the fire rate on top of attack_speed (Reactor heat). 1 = normal.
var fire_rate_factor: float = 1.0
## Touch aim (TouchControls): when not zero the ship faces this way instead of the mouse.
var aim_direction: Vector2 = Vector2.ZERO
## Called in order before a hit lands: func(amount: int) -> int returns the
## damage left. Items use it to block or soften hits (shield, last spark).
var damage_filters: Array[Callable] = []

var _fire_cooldown: float = 0.0
## Ship id: each shot plays "shot_<this>" (plain "shot" when empty or not in the bank).
var shot_sound: StringName = &""
## Bullet size and fire rate of the bare ship, the ones its shot sound is made for.
var _shot_sound_size: float = 1.0
var _shot_sound_rate: float = 4.0
var _invulnerable_left: float = 0.0
## Seconds since the last shot (charged shots).
var _idle_time: float = 0.0
## Sum of every modifier's charge_time, kept up to date by add/remove.
var _charge_time: float = 0.0
## Ship's own bullet speed when the run starts (Balas cinéticas compare to it).
var _base_projectile_speed: float = 0.0
## The run turns this on when the wave is cleared (fly to the portal faster
## with Shift) and off when the next wave starts.
var cruise_enabled: bool = false
## Same as holding Shift (tests, touch controls).
var cruise_held: bool = false
## Seconds left intangible (Fase): no hits land and enemy bullets fly through.
var _intangible_left: float = 0.0
## Physics layer saved while intangible (the ship leaves its layer meanwhile).
var _solid_collision_layer: int = 0
## Speed multiplier from slowing zones (anemones) and seconds it still lasts.
var _slow_factor: float = 1.0
var _slow_left: float = 0.0
var _shield: PlayerShield

@onready var _muzzle: Marker2D = $Muzzle
@onready var _body: Node2D = $Body


func _ready() -> void:
	add_to_group(&"player")
	_base_projectile_speed = projectile_speed
	hp = max_hp
	hp_changed.emit(hp, max_hp)
	_update_shield()


func _exit_tree() -> void:
	PlayerProjectile.clear_free()


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_move(delta)
	if aim_direction != Vector2.ZERO:
		look_at(global_position + aim_direction)
	else:
		look_at(get_global_mouse_position())
	_update_shooting(delta)
	if _intangible_left > 0.0:
		_intangible_left -= delta
		if _intangible_left <= 0.0:
			_end_intangibility()
	if _invulnerable_left > 0.0:
		_invulnerable_left -= delta
		_body.visible = _invulnerable_left <= 0.0 or fmod(_invulnerable_left, 0.1) > 0.05


func take_damage(amount: int) -> void:
	if is_dead or amount <= 0 or _invulnerable_left > 0.0 or _intangible_left > 0.0:
		return
	var incoming: int = amount
	if _shield != null:
		amount = _shield.absorb(amount)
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


## Destroys the ship at once, skipping shields and damage filters
## (swallowed by a black hole).
func kill() -> void:
	if is_dead:
		return
	hp = 0
	hp_changed.emit(hp, max_hp)
	_die()


## The ship turns intangible for `seconds` (longest wins): it leaves its
## physics layer, so enemy bullets and bodies go through it, and no hit lands.
## Black holes still kill it (kill() skips this).
func make_intangible(seconds: float) -> void:
	if is_dead or seconds <= 0.0:
		return
	if _intangible_left <= 0.0:
		_solid_collision_layer = collision_layer
		collision_layer = 0
		_body.modulate.a = INTANGIBLE_ALPHA
	_intangible_left = maxf(_intangible_left, seconds)


## The regenerating shield, or null while no item gives one.
func get_shield() -> PlayerShield:
	return _shield


func _update_shield() -> void:
	if not is_node_ready():
		return
	if _shield == null:
		if max_shield <= 0:
			return
		_shield = PlayerShield.new()
		_shield.name = "PlayerShield"
		_shield.player = self
		add_child(_shield)
	_shield.set_capacity(max_shield)


## True right after a hit, while no other one can land.
func is_invulnerable() -> bool:
	return _invulnerable_left > 0.0 or _intangible_left > 0.0


func is_intangible() -> bool:
	return _intangible_left > 0.0


## The ship's own shot, tuned to the bullet size it has now (ShipLoadout).
func set_shot_sound(ship_id: StringName) -> void:
	shot_sound = ship_id
	_shot_sound_size = projectile_size
	_shot_sound_rate = attack_speed


## Call after changing the base stats from outside (ShipLoadout): full hull
## and the bullet speed that Balas cinéticas compare to.
func refresh_base_stats() -> void:
	_base_projectile_speed = projectile_speed
	hp = max_hp
	hp_changed.emit(hp, max_hp)


func heal(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	hp = mini(max_hp, hp + amount)
	hp_changed.emit(hp, max_hp)


## Raises the max hull for the rest of the run; the new points arrive full.
func raise_max_hull(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	max_hp += amount
	heal(amount)


## Gives up hull as a price: no damage filters, no invulnerability, and never
## the last point. Returns false when the ship cannot pay.
func pay_hull(amount: int) -> bool:
	if is_dead or amount <= 0 or hp <= amount:
		return false
	hull_paid.emit(amount)
	hp -= amount
	hp_changed.emit(hp, max_hp)
	return true


func add_projectile_modifier(modifier: ProjectileModifier) -> void:
	if modifier != null:
		projectile_modifiers.append(modifier)
		_charge_time += modifier.charge_time


func remove_projectile_modifier(modifier: ProjectileModifier) -> void:
	if projectile_modifiers.has(modifier):
		projectile_modifiers.erase(modifier)
		_charge_time -= modifier.charge_time


## What the next shot will fire: ship stats with every modifier applied.
func get_projectile_stats() -> ProjectileStats:
	var stats := ProjectileStats.new()
	stats.damage = damage
	stats.speed = projectile_speed
	stats.lifetime = projectile_lifetime
	stats.size = projectile_size
	stats.knockback = knockback
	stats.crit_chance = crit_chance
	stats.crit_multiplier = crit_multiplier
	stats.source = self
	stats.blast_radius_multiplier = blast_radius_multiplier
	for modifier: ProjectileModifier in projectile_modifiers:
		modifier.apply_flat(stats)
	for modifier: ProjectileModifier in projectile_modifiers:
		modifier.apply_multipliers(stats)
	if stats.kinetic_ratio > 0.0 and _base_projectile_speed > 0.0:
		var extra_speed: float = maxf(0.0, stats.speed / _base_projectile_speed - 1.0)
		stats.damage *= 1.0 + stats.kinetic_ratio * extra_speed
	if still_damage_bonus > 0.0 and is_still():
		stats.damage *= 1.0 + still_damage_bonus
	stats.damage = maxf(0.1 * Balance.DAMAGE_UNIT, stats.damage)
	stats.count = maxi(1, stats.count)
	stats.pierce = maxi(0, stats.pierce)
	stats.fragments = maxi(0, stats.fragments)
	stats.size = maxf(0.1, stats.size)
	if stats.count > 1 and stats.spread_degrees <= 0.0:
		stats.spread_degrees = DEFAULT_SPREAD_DEGREES
	BulletSynergies.resolve(stats)
	return stats


## Where each bullet of one volley starts and flies: origin = spawn point,
## x axis = direction. Barrels side by side, each fanning stats.count bullets
## around the aim; with rear_shot every one is mirrored through the ship.
## The laser uses it too, so every bullet item shapes its beams the same way.
func get_volley(stats: ProjectileStats, barrel_spacing: float = BARREL_SPACING) -> Array[Transform2D]:
	var volley: Array[Transform2D] = []
	var muzzle: Vector2 = _muzzle.global_position
	var side: Vector2 = Vector2.from_angle(global_rotation + PI * 0.5)
	var step: float = deg_to_rad(stats.spread_degrees)
	var barrels: int = maxi(1, stats.barrels)
	for barrel: int in barrels:
		var origin: Vector2 = muzzle + side * barrel_spacing * (barrel - (barrels - 1) * 0.5)
		var angle: float = global_rotation - step * (stats.count - 1) * 0.5
		for i: int in stats.count:
			volley.append(Transform2D(angle, origin))
			angle += step
	if stats.rear_shot:
		var center: Vector2 = global_position
		for i: int in volley.size():
			var front: Transform2D = volley[i]
			volley.append(Transform2D(front.get_rotation() + PI, center * 2.0 - front.origin))
	return volley


## True while the ship is (almost) not moving: the opposite of what Inercia
## counts as moving.
func is_still() -> bool:
	return velocity.length_squared() <= MOVING_SPEED_SQUARED


## True while the ship flies fast between waves (Shift held, cruise allowed).
func is_cruising() -> bool:
	return cruise_enabled and (cruise_held or Input.is_physical_key_pressed(KEY_SHIFT))


## True when the next shot will be charged (an item gives charge_time and
## the ship has not shot for that long).
func is_shot_charged() -> bool:
	return _charge_time > 0.0 and _idle_time >= _charge_time and bullet_weapon_enabled


## Moves at `factor` times its speed for `seconds` (zones call it every frame
## while the ship is inside). The strongest slow wins.
func apply_slow(factor: float, seconds: float) -> void:
	if _slow_left <= 0.0 or factor < _slow_factor:
		_slow_factor = factor
	_slow_left = maxf(_slow_left, seconds)


func get_slow_factor() -> float:
	return _slow_factor if _slow_left > 0.0 else 1.0


func _move(delta: float) -> void:
	var direction: Vector2 = Input.get_vector(ACTION_LEFT, ACTION_RIGHT, ACTION_UP, ACTION_DOWN)
	var speed: float = move_speed
	if _slow_left > 0.0:
		_slow_left -= delta
		speed *= _slow_factor
	var accel: float = acceleration
	if is_cruising():
		speed *= cruise_multiplier
		accel *= cruise_multiplier
	velocity = velocity.move_toward(direction * speed, accel * delta)
	if GravityField.well_count > 0:
		# Gravity wells drag the ship without changing its own velocity.
		var drift: Vector2 = GravityField.pull_at(global_position)
		velocity += drift
		move_and_slide()
		velocity -= drift
		if GravityField.is_swallowed(global_position):
			HitSource.mark(HitSource.BLACK_HOLE)
			kill()
		return
	move_and_slide()


func _update_shooting(delta: float) -> void:
	_fire_cooldown -= delta
	_idle_time += delta
	if not bullet_weapon_enabled or weapon_locked or not Input.is_action_pressed(ACTION_SHOOT):
		# Idle: be ready to fire at once, but never bank extra shots.
		_fire_cooldown = maxf(_fire_cooldown, 0.0)
		return
	# Leftover time carries over, so the real fire rate matches attack_speed
	# exactly even when it does not divide the frame rate.
	var rate: float = attack_speed * fire_rate_factor
	if moving_attack_speed_bonus != 0.0 and velocity.length_squared() > MOVING_SPEED_SQUARED:
		rate *= 1.0 + moving_attack_speed_bonus
	var interval: float = 1.0 / maxf(rate, MIN_ATTACK_SPEED)
	# After a long frame (hitch) fire at most one catch-up shot, not a burst.
	_fire_cooldown = maxf(_fire_cooldown, -interval)
	while _fire_cooldown <= 0.0:
		_shoot()
		_fire_cooldown += interval


## Fires one volley (see get_volley). A charged shot hits harder and is bigger.
func _shoot() -> void:
	var stats: ProjectileStats = get_projectile_stats()
	var charged: bool = is_shot_charged()
	if charged:
		stats.damage = stats.damage * stats.charge_damage_multiplier
		stats.size *= CHARGED_SIZE_MULTIPLIER
	_idle_time = 0.0
	var parent: Node = projectile_parent if projectile_parent else get_tree().current_scene
	var wobble: float = deg_to_rad(stats.inaccuracy_degrees)
	for shot: Transform2D in get_volley(stats):
		var direction: Vector2 = shot.x
		if wobble > 0.0:
			direction = direction.rotated(randf_range(-wobble, wobble))
		var projectile: PlayerProjectile = PlayerProjectile.create()
		projectile.setup_with_stats(shot.origin, direction, stats)
		projectile.shooter = self
		parent.add_child(projectile)
	# The own sound of a ship is made for its usual bullet: only size gained later makes it deeper.
	if charged:
		Sfx.play(&"shot_charged", 0.0, 1.0 / sqrt(maxf(stats.size, 0.25)))
	else:
		var relative_size: float = stats.size / maxf(_shot_sound_size, 0.01)
		Sfx.play_variant(&"shot", shot_sound, _get_shot_volume_offset(), clampf(1.0 / sqrt(maxf(relative_size, 0.25)), 0.6, 1.25))
	shot_fired.emit()



## Fast fire gets quieter per shot, so a build full of attack speed does not tire the ear.
func _get_shot_volume_offset() -> float:
	var rate: float = attack_speed * fire_rate_factor
	return -minf(SHOT_FADE_DB * maxf(log(maxf(rate, 0.01) / maxf(_shot_sound_rate, 0.1)) / log(2.0), 0.0), SHOT_FADE_MAX_DB)


func _end_intangibility() -> void:
	_intangible_left = 0.0
	collision_layer = _solid_collision_layer
	_body.modulate.a = 1.0


func _die() -> void:
	if _intangible_left > 0.0:
		_end_intangibility()
	is_dead = true
	velocity = Vector2.ZERO
	died.emit()
	hide()
	set_deferred(&"process_mode", Node.PROCESS_MODE_DISABLED)

