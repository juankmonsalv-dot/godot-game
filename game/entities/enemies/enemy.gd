class_name Enemy
extends Area2D
## Generic pooled enemy. Its look and behavior come from an EnemyData resource.
## Collision: layer 2 (enemies), mask 1 (player).
## While pooled (inactive) its shape is disabled, so bullets and the player
## never touch an invisible enemy.
## Abilities that need other enemies (dropping mines or escorts, healing) are
## asked to the spawner through signals; the enemy never creates nodes.
## This class is the facade: it keeps the state and public API, and hands the
## logic to four helpers (EnemyMovement, EnemyWeapons, EnemyAbilities, EnemyDrawer).

## Emitted once when the enemy leaves play. The spawner returns it to the pool.
signal died(enemy: Enemy, killed_by_player: bool)
## Wants `count` enemies of `enemy_data` around `center` (they count for the wave).
signal spawn_requested(enemy_data: EnemyData, count: int, center: Vector2)
## Wants every other enemy within `radius` of `center` healed by `amount`.
signal heal_requested(source: Enemy, center: Vector2, radius: float, amount: int)
## Dish antennas: the enemies of its theme around `center` fire `factor` times as fast for `seconds`.
signal boost_requested(source: Enemy, center: Vector2, radius: float, factor: float, seconds: float)
## Health lost to a hit (after shields), for run stats.
signal damaged(amount: int)
## Wants its data's mount_enemy riding on it (dreadnought turrets); see EnemyMounts.
signal mounts_requested(host: Enemy)
## Powder kegs: every other enemy within its blast_radius takes blast_enemy_damage.
signal blast_requested(source: EnemyData, center: Vector2)
## Wants an EnemyZone at `center` (wall: turned `angle`), with the numbers of its data.
signal zone_requested(source: Enemy, center: Vector2, angle: float)
## Salvagers: wants the wreck (see EnemyTactics.wrecks) back in play.
signal revive_requested(source: Enemy, wreck: Dictionary)
## Alarm buoys: the ship was seen, every enemy shoots.
signal alarm_raised(source: Enemy)
## Something EnemyTricks needs from the spawner: "rock", "charge", "scrap", "launch", "veil" or "echo".
signal trick_requested(source: Enemy, kind: StringName, info: Dictionary)

enum DashState { APPROACH, WINDUP, DASH, RECOVER }

const MIN_MOVE_SQUARED: float = 0.0001
const HEAL_FLASH_TIME: float = 0.35
const BLINK_RECOVER: float = 0.35
## Mines pulse faster during their last seconds.
const MINE_WARN_TIME: float = 2.0
const ENEMY_LAYER: int = 2
## Hit radius of the target for beams, fences and trails (the ship is 14).
const TARGET_RADIUS: float = 12.0
## Beams, fences and trails hurt a target at most this often (the ship also
## has its own invulnerability; this protects cores and other targets).
const HAZARD_HIT_COOLDOWN: float = 0.5
const LINK_SEARCH_INTERVAL: float = 0.4
const LINK_WIDTH: float = 6.0
## A link breaks when partners drift further than link_range times this.
const LINK_BREAK_FACTOR: float = 1.3
const TRAIL_STEP: float = 20.0
const TRAIL_WIDTH: float = 6.0
## Ghosts flicker this long before turning solid again.
const PHASE_WARN_TIME: float = 0.4
const GUARD_FLASH_TIME: float = 0.15
## Guard ring colours: when it breaks and when it comes back.
const GUARD_BROKEN_COLOR := Color(1.0, 0.45, 0.2)
const GUARD_COLOR := Color(0.5, 0.9, 1.0)
## White flash when hit: how long and how bright (above 1 = it glows).
const HIT_FLASH_TIME: float = 0.07
const HIT_FLASH_COLOR := Color(2.6, 2.6, 2.6)
## Launchers glow this long before dropping what they carry (missiles).
const SPAWN_WARN_TIME: float = 0.6
## Cloaked enemies stay visible this long after a shot.
const CLOAK_REVEAL_TIME: float = 0.6
## Seconds the boost ring of a dish antenna shows after it boosts.
const BOOST_FLASH_TIME: float = 0.5

## Every linker in play, so partners find each other without asking the spawner.
static var _linkers: Array[Enemy] = []
## Active enemies that curve the player's bullets (PlayerProjectile reads it).
static var deflectors: Array[Enemy] = []

var data: EnemyData
## Variant on top of the type (Overcharged, Kamikaze, Titan). Null = plain.
var affix: EnemyAffix
## Theme it shows (ring and shots): its EnemyData.theme, or the floor's theme when it has a look
## for it (sniper on pirate floors). Null = no theme (red ring, data colours).
var theme: EnemyTheme
## Colour of its shots, charge glow and aim lines (theme colour or data.projectile_color).
var shot_color: Color = Color.WHITE
## Colour of its warnings, trails and links (theme ring colour or data.color).
var accent_color: Color = Color.WHITE
var health: int = 0
## Health when it appeared (after the floor's health multiplier).
var max_health: int = 0
## Fraction of decimal damage not removed yet (see _whole_damage).
var _damage_carry: float = 0.0
var shield: int = 0
## Most shield it can hold: shield_max, or more if a shieldbearer granted it.
var shield_cap: int = 0
var is_active: bool = false
## The enemy that dropped this one (node station → its drones), or null. Set by the spawner.
var spawn_parent: Enemy
## Enemies that are not CHASE or ORBIT stay inside this rect (global
## coordinates) so they never hide behind the arena walls. Empty = no limit.
var move_bounds: Rect2 = Rect2()
## Bounty target (item Cazarrecompensas): drawn with a gold ring. Cleared on activate.
var is_marked: bool = false:
	set(value):
		is_marked = value
		queue_redraw()

var _target: Node2D
var _projectiles: EnemyProjectilePool
## Floor damage multiplier for contact hits and bullets (see get_scaled_damage).
var _damage_scale: float = 1.0
## Difficulty experiments (issue #63, see set_difficulty): bullet speed factor
## and whether it aims where the target is going.
var _projectile_speed_scale: float = 1.0
var _predictive: bool = false
var _speed_scale: float = 1.0
## Speed from the floor, before temporary slows (set_speed_factor).
var _base_speed_scale: float = 1.0
var _age: float = 0.0
var _orbit_angle: float = 0.0
var _orbit_radius: float = 0.0
var _strafe_sign: float = 1.0
var _fire_cooldown: float = 0.0
var _is_charging: bool = false
var _aim: Vector2 = Vector2.RIGHT
var _spin_angle: float = 0.0
var _dash_state: DashState = DashState.APPROACH
var _dash_timer: float = 0.0
var _dash_left: float = 0.0
var _blink_timer: float = 0.0
var _blink_destination: Vector2 = Vector2.ZERO
var _is_blink_marked: bool = false
var _shield_wait: float = 0.0
var _shield_progress: float = 0.0
var _spawn_timer: float = 0.0
var _spawned: int = 0
var _heal_timer: float = 0.0
var _heal_flash: float = 0.0
var _jam_timer: float = 0.0
var _life_left: float = 0.0
var _shape: CircleShape2D = CircleShape2D.new()
## Pixel art (shared, cached) for this kind, size and variant of enemy.
var _art: PixelShipArt
## Size the art was built for (data.radius × affix size).
var _radius: float = 0.0
var _contact_damage: int = 0
var _fire_interval: float = 1.0
var _speed_factor: float = 1.0
var _ghost_speed: float = 1.0
## Movement direction for turn-limited steering (missiles, bulwarks, tracers).
var _heading: Vector2 = Vector2.RIGHT
var _kamikaze_time: float = 0.0
var _hazard_cooldown: float = 0.0
var _beam_left: float = 0.0
var _beam_angle: float = 0.0
var _beam_sign: float = 1.0
var _partner: Enemy
var _link_search: float = 0.0
var _phase_timer: float = 0.0
var _is_ghost: bool = false
var _guard_cos: float = 1.0
var _guard_flash: float = 0.0
## Damage the front guard has taken, and seconds until it is whole again.
var _guard_damage: float = 0.0
var _guard_wait: float = 0.0
var _is_guard_broken: bool = false
var _trace_timer: float = 0.0
## Trail pieces in global coordinates, oldest first, with the age they were laid.
var _trail_points: PackedVector2Array = PackedVector2Array()
## Push from the player's knockback (Player.knockback), fades out quickly.
var _knockback: Vector2 = Vector2.ZERO
var _trail_times: PackedFloat32Array = PackedFloat32Array()
var _well_id: int = -1
## Seconds left of the white flash after a hit (NeonFx look).
var _hit_flash: float = 0.0
## Changes every time it is activated, so allies can tell a pooled enemy reused
## as another one from the one that shielded them.
var life_id: int = 0
static var _next_life_id: int = 0
## Centurion whose granted shield this one holds (gone when it dies).
var _shield_source: Enemy
var _shield_source_life: int = 0
## Seconds left intangible because an acolyte made it so.
var _ghost_left: float = 0.0
## Cloaked enemies show fully while this is above 0 (after a shot).
var _reveal_left: float = 0.0
## Rune circles in play (global positions) and the seconds left on each.
var _runes: PackedVector2Array = PackedVector2Array()
var _rune_times: PackedFloat32Array = PackedFloat32Array()
## Hits swallowed since the last release, and seconds to the next one.
var _swallowed: int = 0
var _swallow_timer: float = 0.0
var _retaliate_left: float = 0.0
## Fire rate multiplier from a dish antenna and the seconds it still lasts.
var _fire_boost: float = 1.0
var _fire_boost_left: float = 0.0
var _boost_flash: float = 0.0
## Inside _die(): nothing can hurt it or kill it again.
var _is_dying: bool = false

@onready var _collision: CollisionShape2D = $CollisionShape2D

var _movement: EnemyMovement = EnemyMovement.new(self)
var _weapons: EnemyWeapons = EnemyWeapons.new(self)
var _abilities: EnemyAbilities = EnemyAbilities.new(self)
var _drawer: EnemyDrawer = EnemyDrawer.new(self)
var _mounts: EnemyMounts = EnemyMounts.new(self)
var _tactics: EnemyTactics = EnemyTactics.new(self)
var _tricks: EnemyTricks = EnemyTricks.new(self)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # crisp pixel art sprite
	_collision.shape = _shape
	body_entered.connect(_on_contact)
	if not is_active:
		_set_active(false)


## Picks the theme and builds the sprite: the hand-picked PNG (EnemySprites) or the vector
## design. The ring takes the variant's colour, else the theme's.
func _apply_look(size: float, floor_theme: EnemyTheme) -> void:
	var skin: StringName = &""
	if floor_theme != null and floor_theme.id != data.theme and EnemySprites.has_sprite(data.id, floor_theme.id):
		theme = floor_theme
		skin = floor_theme.id
	else:
		theme = ThemeCatalog.get_theme(data.theme)
	shot_color = theme.projectile_color if theme != null else data.projectile_color
	accent_color = theme.edge_color if theme != null else data.color
	var mark: Color = Color.TRANSPARENT
	if affix != null:
		mark = affix.aura_color
	elif theme != null:
		mark = theme.edge_color
	_art = EnemySprites.get_art(data.id, skin, size / data.radius, mark if mark.a > 0.0 else PixelArt.ENEMY_EDGE)
	if _art == null:
		_art = PixelShipArt.get_art(ShipDesigns.for_enemy(data.id, data.look), size, mark)


## Called by the spawner when taking the enemy out of the pool.
## `projectiles` is where it fires; without it it never shoots.
## `health_scale`, `speed_scale` and `damage_scale` come from the floor (later floors are tougher).
## `enemy_affix` turns it into a variant (null = plain). `floor_theme` may change its look
## (EnemySprites skins).
func activate(enemy_data: EnemyData, target: Node2D, spawn_position: Vector2,
		projectiles: EnemyProjectilePool = null, health_scale: float = 1.0, speed_scale: float = 1.0,
		damage_scale: float = 1.0, enemy_affix: EnemyAffix = null, floor_theme: EnemyTheme = null) -> void:
	var size: float = enemy_data.radius * (enemy_affix.size_multiplier if enemy_affix != null else 1.0)
	if data != enemy_data or not is_equal_approx(_radius, size):
		data = enemy_data
		_radius = size
		_shape.radius = size
	affix = enemy_affix
	_next_life_id += 1
	life_id = _next_life_id
	_shield_source = null
	_ghost_left = 0.0
	_reveal_left = 0.0
	_runes.clear()
	_rune_times.clear()
	_swallowed = 0
	_swallow_timer = data.swallow_interval
	_retaliate_left = 0.0
	_apply_look(size, floor_theme)
	var affix_health: float = 1.0
	var affix_speed: float = 1.0
	var affix_fire_rate: float = 1.0
	_contact_damage = data.contact_damage
	if affix != null:
		affix_health = affix.health_multiplier
		affix_speed = affix.speed_multiplier
		affix_fire_rate = affix.fire_rate_multiplier
		_contact_damage = maxi(0, _contact_damage + affix.contact_damage_bonus)
	max_health = maxi(1, ceili(float(data.max_health) * health_scale * affix_health * Balance.ENEMY_HEALTH_TUNING))
	health = max_health
	_damage_carry = 0.0
	shield = data.shield_max
	shield_cap = data.shield_max
	_fire_interval = data.fire_interval / affix_fire_rate
	_base_speed_scale = speed_scale * affix_speed
	_speed_factor = 1.0
	_ghost_speed = 1.0
	_speed_scale = _base_speed_scale
	_damage_scale = damage_scale
	_projectile_speed_scale = 1.0
	_predictive = false
	is_marked = false
	spawn_parent = null
	_fire_boost = 1.0
	_fire_boost_left = 0.0
	_boost_flash = 0.0
	_target = target
	_projectiles = projectiles
	global_position = spawn_position
	_age = randf() * 10.0  # Desyncs the weave of a squad.
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0
	# First shot after a random part of the interval (plus the windup), so a
	# squad of turrets does not fire in unison.
	_fire_cooldown = data.fire_windup + randf_range(0.5, 1.0) * _fire_interval
	_is_charging = false
	_spin_angle = randf() * TAU
	_dash_state = DashState.APPROACH
	_dash_timer = 0.0
	_blink_timer = randf_range(0.6, 1.0) * data.blink_interval
	_is_blink_marked = false
	_shield_wait = 0.0
	_shield_progress = 0.0
	_spawn_timer = randf_range(0.5, 1.0) * data.spawn_interval
	_spawned = 0
	_heal_timer = randf_range(0.5, 1.0) * data.heal_interval
	_heal_flash = 0.0
	_jam_timer = randf_range(0.6, 1.0) * data.jam_interval
	_life_left = data.lifetime
	_kamikaze_time = 0.0
	_hazard_cooldown = 0.0
	_beam_left = 0.0
	_beam_sign = 1.0
	_partner = null
	_link_search = 0.0
	_phase_timer = randf_range(0.3, 1.0) * data.phase_solid_time
	_is_ghost = false
	_guard_cos = cos(deg_to_rad(data.guard_degrees))
	_guard_flash = 0.0
	_guard_damage = 0.0
	_guard_wait = 0.0
	_is_guard_broken = false
	_trace_timer = data.trace_turn_interval
	_trail_points.clear()
	_trail_times.clear()
	if is_instance_valid(target):
		var offset: Vector2 = spawn_position - target.global_position
		_orbit_angle = offset.angle()
		_orbit_radius = offset.length()
		rotation = (-offset).angle()
		_aim = (-offset).normalized() if offset != Vector2.ZERO else Vector2.RIGHT
	_heading = _aim
	if data.behavior == EnemyData.Behavior.TRACE:
		_heading = EnemyMovement.axis_towards(_aim)
		rotation = _heading.angle()
	queue_redraw()
	_set_active(true)
	if data.links():
		_linkers.append(self)
	if data.pulls():
		_well_id = GravityField.add_well(global_position, data.pull_strength, data.pull_max, 0.0)
	elif data.bullet_pull_strength > 0.0:
		_well_id = GravityField.add_well(global_position, data.bullet_pull_strength, data.pull_max, 0.0, true)
	if data.deflects():
		deflectors.append(self)
	_mounts.reset()
	_tactics.reset()
	_tricks.reset()
	if data.has_mounts():
		mounts_requested.emit(self)


## Enemies resist a black hole's pull (the ship feels all of it).
const TIDAL_PULL_SCALE: float = 0.55
## Share of max health lost per second inside a black hole's horizon.
const TIDAL_DAMAGE_FRACTION: float = 0.35
var _tidal_damage: float = 0.0
## Knockback lost per second, and the strongest push an enemy can carry.
const KNOCKBACK_DECAY: float = 2400.0
const KNOCKBACK_MAX: float = 900.0


## Shoves the enemy along `velocity` (pixels per second); it fades out in a
## fraction of a second. Pushes add up but stay under KNOCKBACK_MAX.
func push(velocity: Vector2) -> void:
	if not is_active or _is_ghost:
		return
	_knockback = (_knockback + velocity).limit_length(KNOCKBACK_MAX)


func take_damage(raw_amount: float) -> void:
	if not is_active or _is_dying or raw_amount <= 0.0 or _is_ghost:
		return
	if data.has_guard() and _abilities.is_guarded():
		_guard_flash = GUARD_FLASH_TIME
		queue_redraw()
		_abilities.hit_guard(raw_amount)
		return
	if data.swallows():
		_swallowed += 1
	if data.retaliate and _retaliate_left <= 0.0 and _projectiles != null and is_instance_valid(_target):
		_retaliate_left = data.retaliate_cooldown
		_weapons.shoot(global_position.direction_to(_target.global_position), data.projectile_speed)
	var amount: int = _whole_damage(raw_amount)
	if amount <= 0:
		return
	if shield > 0:
		var absorbed: int = mini(shield, amount)
		shield -= absorbed
		amount -= absorbed
		_shield_wait = data.shield_regen_delay
		_shield_progress = 0.0
		queue_redraw()
	if amount <= 0:
		return
	NeonFx.damage_number(self, mini(amount, health))
	damaged.emit(mini(amount, health))
	health -= amount
	_tactics.on_damaged()
	if health <= 0 and _tricks.try_rewind():
		return
	if health <= 0:
		_die(true)
	elif _hit_flash <= 0.0:
		_hit_flash = HIT_FLASH_TIME
		modulate = HIT_FLASH_COLOR
	else:
		_hit_flash = HIT_FLASH_TIME


## Multiplies current and max health (at least 1). Floor effects use it right
## after the enemy appears.
func scale_health(factor: float) -> void:
	max_health = maxi(1, ceili(float(max_health) * factor))
	health = mini(max_health, maxi(1, ceili(float(health) * factor)))


## Temporary slow or haste on top of the floor's speed (1 = normal).
func set_speed_factor(factor: float) -> void:
	_speed_factor = factor
	_speed_scale = _base_speed_scale * _speed_factor * _ghost_speed


## True while its front guard is down (it comes back on its own).
func is_guard_broken() -> bool:
	return _is_guard_broken


## True while it ignores bullets and contact (phasers between solid spells).
func is_ghost() -> bool:
	return _is_ghost


## Linked partner (linkers), or null.
func get_partner() -> Enemy:
	return _partner


## What it chases or shoots now (the ship, a core, a decoy). May be freed: check it.
func get_target() -> Node2D:
	return _target if is_instance_valid(_target) else null


## New target to chase, orbit or shoot (events: the core, back to the ship).
func set_target(target: Node2D) -> void:
	_target = target
	if is_instance_valid(target):
		var offset: Vector2 = global_position - target.global_position
		_orbit_angle = offset.angle()
		_orbit_radius = maxf(offset.length(), data.radius * 4.0) if data != null else offset.length()


## Stretches the wait before the first shot (2 = twice as long).
## Floor difficulty on top of activate() (issue #63): fires `fire_rate` times
## as often, its bullets fly `projectile_speed` times faster and, if
## `predictive`, it aims where the target will be when the bullet arrives.
func set_difficulty(fire_rate: float, projectile_speed: float, predictive: bool) -> void:
	fire_rate = maxf(fire_rate, 0.1)
	_fire_interval /= fire_rate
	_fire_cooldown = data.fire_windup + maxf(0.0, _fire_cooldown - data.fire_windup) / fire_rate
	_projectile_speed_scale = maxf(projectile_speed, 0.1)
	_predictive = predictive


func is_predictive() -> bool:
	return _predictive


func get_fire_interval() -> float:
	return _fire_interval


func delay_first_shot(factor: float) -> void:
	_fire_cooldown *= factor


## Adds shield points up to `cap` (shieldbearers call this through the spawner).
func grant_shield(amount: int, cap: int) -> void:
	if not is_active or amount <= 0:
		return
	shield_cap = maxi(shield_cap, maxi(data.shield_max, cap))
	if shield < shield_cap:
		shield = mini(shield_cap, shield + amount)
		queue_redraw()


## Centurions: the shield they grant is tied to them and goes away when they die.
func bind_shield_to(source: Enemy) -> void:
	_shield_source = source
	_shield_source_life = source.life_id


## Acolytes: intangible for `seconds` (bullets and contact pass through). Phasers
## that are already ghosts keep their own cycle.
func grant_ghost(seconds: float) -> void:
	if not is_active or seconds <= 0.0:
		return
	if data.phases():
		return
	_ghost_left = maxf(_ghost_left, seconds)
	_phase_timer = _ghost_left
	if not _is_ghost:
		_is_ghost = true
		set_deferred(&"collision_layer", 0)
		queue_redraw()


## Heals up to the health it appeared with. Healers call this through the spawner.
## Fires `factor` times as fast for `seconds` (dish antennas). The strongest boost wins.
func boost_fire(factor: float, seconds: float) -> void:
	if not is_active or factor <= 1.0 or seconds <= 0.0:
		return
	_fire_boost = maxf(_fire_boost, factor)
	_fire_boost_left = maxf(_fire_boost_left, seconds)
	queue_redraw()


func is_fire_boosted() -> bool:
	return _fire_boost_left > 0.0


func heal(amount: int) -> void:
	if is_active and amount > 0 and health < max_health:
		health = mini(max_health, health + amount)


## Destroyed by the environment (black hole, meteor): counts as a death,
## not as a kill by the player (no scrap, no split, no death burst).
func destroy() -> void:
	if is_active:
		_die(false)


## Removes the enemy silently (no died signal). Used when a wave is aborted.
func despawn() -> void:
	_set_active(false)


func _physics_process(delta: float) -> void:
	if _hit_flash > 0.0:
		_hit_flash -= delta
		if _hit_flash <= 0.0:
			modulate = Color.WHITE
	if not is_instance_valid(_target):
		return
	_age += delta
	if _mounts.is_mounted():
		_mounts.ride(delta)
		return
	_movement.update(delta)
	if _knockback != Vector2.ZERO:
		global_position = _movement.clamp_to_bounds(global_position + _knockback * delta)
		_knockback = _knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
	if not _movement.update_gravity(delta):
		return
	_abilities.update(delta)
	if is_active:
		_tactics.update(delta)
		_tricks.update(delta)


## True while its field bends the ship's bullets (it may rest now and then).
func is_deflecting() -> bool:
	return data.deflects() and get_deflect_rest_left() <= 0.0


## Seconds until a resting field comes back; 0 while it works.
func get_deflect_rest_left() -> float:
	if data.deflect_off_time <= 0.0:
		return 0.0
	var cycle: float = data.deflect_on_time + data.deflect_off_time
	var at: float = fmod(_age, cycle)
	return cycle - at if at >= data.deflect_on_time else 0.0


## `base` damage times the floor multiplier, rounded (Balance.round_hull); never below one block if `base` hurts.
func get_scaled_damage(base: int) -> int:
	if base <= 0:
		return 0
	return maxi(Balance.HULL_UNIT, Balance.round_hull(float(base) * _damage_scale))


func _draw() -> void:
	_drawer.draw()


func _on_contact(other: Node2D) -> void:
	if not is_active or _is_ghost or data.contact_harmless:
		return
	if other.has_method(&"take_damage"):
		HitSource.mark(data.id)
		other.call(&"take_damage", get_scaled_damage(_contact_damage))
	if not is_active:
		return  # The ship's answer to the hit (Onda de rechazo) killed it already.
	if affix != null and affix.kamikaze:
		_weapons.release_burst(affix.kamikaze_burst_count)  # Explodes on impact.
	_die(false)


func _die(killed_by_player: bool) -> void:
	# Its own death can hurt it again (it rams or blasts the ship and the ship's Onda de
	# rechazo answers): dying twice would put it twice in the spawner's pool, and a later
	# wave would count an enemy that is not there and never end.
	if _is_dying or not is_active:
		return
	_is_dying = true
	if killed_by_player:
		var count: int = data.death_burst_count
		if affix != null:
			count += affix.death_burst_bonus
			if affix.kamikaze:
				count += affix.kamikaze_burst_count
		_weapons.release_burst(count)
	EnemyTactics.on_enemy_down(self, killed_by_player)
	EnemyTricks.on_enemy_down(self)
	if killed_by_player and data.surprise_bomb_chance > 0.0 and not _tricks.is_bomb:
		trick_requested.emit(self, &"scrap", {"position": global_position, "count": data.surprise_scrap})
	if data.cloud_radius > 0.0:
		Sfx.play_variant_at(&"enemy_skill", data.id, global_position)
		zone_requested.emit(self, global_position, 0.0)
	if _tricks.is_armed():
		_blow_up()
	_set_active(false)
	_is_dying = false
	_mounts.on_died(killed_by_player)
	# What a relay brings back gives no reward the second time.
	died.emit(self, killed_by_player and not _tricks.is_echo)


## Hurts the ship here and asks the spawner to hurt the enemies around.
func _blow_up() -> void:
	Sfx.play_variant_at(&"enemy_skill", data.id, global_position)
	NeonFx.ring(global_position, shot_color, data.blast_radius)
	if is_instance_valid(_target) and _target.has_method(&"take_damage") \
			and _target.global_position.distance_to(global_position) <= data.blast_radius + TARGET_RADIUS:
		HitSource.mark(data.id)
		_target.call(&"take_damage", get_scaled_damage(data.blast_damage))
	blast_requested.emit(data, global_position)


## The run closed with this enemy in play (pause menu): nothing may keep pointing at it. The
## shared lists outlive the scene, and a freed enemy in them breaks, or closes, the next run.
func _exit_tree() -> void:
	if is_active:
		_leave_play()


func _set_active(value: bool) -> void:
	is_active = value
	_knockback = Vector2.ZERO
	visible = value
	set_physics_process(value)
	# Deferred: shapes cannot change during a physics callback.
	_collision.set_deferred(&"disabled", not value)
	if value:
		set_deferred(&"collision_layer", ENEMY_LAYER)
		return
	_is_ghost = false
	_ghost_left = 0.0
	_shield_source = null
	_hit_flash = 0.0
	modulate = Color.WHITE
	_leave_play()
	_runes.clear()
	_rune_times.clear()


## Takes the enemy out of every list and link shared with the others.
func _leave_play() -> void:
	_tactics.release()
	_tricks.release()
	if _partner != null:
		_abilities.unlink()
	_linkers.erase(self)
	deflectors.erase(self)
	if _well_id >= 0:
		GravityField.remove_well(_well_id)
		_well_id = -1


## Player damage can be decimal (1.25): health stays whole and the fraction
## carries over to the next hit, so 4 hits of 1.25 remove exactly 5.
func _whole_damage(raw_amount: float) -> int:
	_damage_carry += raw_amount
	var whole: int = floori(_damage_carry + 0.0001)
	_damage_carry -= float(whole)
	return whole


# Shortcuts kept for tests that poke the helpers' logic directly.
func _aim_direction(delay: float) -> Vector2:
	return _weapons.aim_direction(delay)


static func _intercept_time(offset: Vector2, velocity: Vector2, speed: float) -> float:
	return EnemyWeapons.intercept_time(offset, velocity, speed)


func _blink(delta: float) -> void:
	_movement.blink(delta)


func _tick_card_attacks(delta: float) -> void:
	_abilities.tick_card_attacks(delta)


## Turret riding `host` at `offset` (host's local space). Called by EnemyRequests.
func mount_on(host: Enemy, offset: Vector2) -> void:
	_mounts.mount_on(host, offset)


func get_host() -> Enemy:
	return _mounts.host


func get_mounts() -> Array[Enemy]:
	return _mounts.riders
