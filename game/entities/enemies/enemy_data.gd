class_name EnemyData
extends Resource
## Balance data for one enemy type. Create new types as .tres files in game/data/enemies/.

enum Behavior {
	CHASE,   ## Flies straight at the target (optionally weaving side to side).
	ORBIT,   ## Circles the target while slowly closing in.
	RANGED,  ## Keeps its distance, strafes and shoots at the target.
	DASH,    ## Closes in, stops to mark a line, then charges along it.
	BLINK,   ## Drifts closer and teleports next to the target (warned on the floor).
	TRACE,   ## Runs in straight lines and turns 90° towards the target (tracers).
	BROADSIDE, ## Sails around the target and fires from both sides, never ahead.
	BOUNCE,  ## Straight ahead, bouncing off the edges of the arena.
}

## Placeholder art, independent of the behavior.
enum Look {
	DART,     ## Triangle pointing forward.
	DIAMOND,  ## Rhombus.
	BLOB,     ## Soft elongated blob (leeches).
	TURRET,   ## Hexagon with a barrel; glows while charging a shot.
	RAM,      ## Arrowhead (chargers).
	BOMB,     ## Round shell with a hot core.
	MINE,     ## Spiky star that pulses.
	CARRIER,  ## Big octagon with a hangar.
	MEDIC,    ## Cross.
	LINKER,   ## Pentagon with a bright node.
	PHASER,   ## Hollow diamond (ghost).
	BULWARK,  ## Heavy wedge behind a frontal shield.
	POD,      ## Square launcher with two tubes.
	MISSILE,  ## Thin elongated dart.
	TRACER,   ## Thin chevron.
	MAGNET,   ## Ring with a dark core.
}

@export var id: StringName = &"enemy"
@export var behavior: Behavior = Behavior.CHASE
@export var look: Look = Look.DART
@export_range(10, 30000) var max_health: int = 30
@export_range(0.0, 1000.0) var speed: float = 120.0
@export_range(0, 6000) var contact_damage: int = 60
@export_range(4.0, 128.0) var radius: float = 14.0
@export var color: Color = Color(1.0, 0.3, 0.3)
## Theme it belongs to (matches EnemyTheme.id; empty = generic). Only a label.
@export var theme: StringName = &""
## How much of a floor's threat budget one of these costs (see ThemeCatalog).
@export_range(1, 50) var threat: int = 1
## Ships of this type in a squad at 100 % size. Each floor uses a percentage of
## it (WaveData.squad_size): light enemies come in swarms, heavy ones alone.
@export_range(1, 30) var max_squad_size: int = 4

@export_group("Chase")
## Side-to-side sway in pixels while chasing (0 = straight line). Harder to hit.
@export_range(0.0, 200.0) var weave_amplitude: float = 0.0
## Sways per second.
@export_range(0.0, 10.0) var weave_frequency: float = 2.0

@export_group("Steering")
## Most it can turn per second (radians) while chasing or tracing. 0 = turns
## instantly. Low values make it dodgeable with a sharp sidestep (missiles)
## or let the player get behind it (bulwarks).
@export_range(0.0, 20.0) var turn_rate: float = 0.0

@export_group("Orbit")
## Angular speed in radians per second (ORBIT only).
@export var orbit_angular_speed: float = 1.5
## How fast the orbit radius shrinks, in pixels per second (ORBIT only).
@export var orbit_close_in_speed: float = 25.0
## Also shoots (Ranged group: interval, windup, bullets) while circling (rotor drones).
@export var orbit_fires: bool = false

@export_group("Ranged")
## Distance to the target it tries to hold (pixels).
@export_range(0.0, 2000.0) var preferred_distance: float = 400.0
## Inside preferred_distance ± this it stops approaching or retreating and only strafes.
@export_range(0.0, 500.0) var distance_tolerance: float = 60.0
## Sideways speed around the target (pixels per second).
@export_range(0.0, 1000.0) var strafe_speed: float = 50.0
## Only shoots when the target is closer than this (pixels).
@export_range(0.0, 3000.0) var fire_range: float = 700.0
## Seconds between shots.
@export_range(0.1, 30.0) var fire_interval: float = 2.0
## Seconds it glows before each shot, so the player can react.
@export_range(0.0, 5.0) var fire_windup: float = 0.4
## Bullets per shot, fanned out over burst_spread_degrees.
@export_range(1, 16) var burst_count: int = 1
@export_range(0.0, 180.0) var burst_spread_degrees: float = 0.0
@export_range(10.0, 3000.0) var projectile_speed: float = 320.0
@export_range(0, 6000) var projectile_damage: int = 60
@export_range(0.1, 10.0) var projectile_lifetime: float = 3.0
@export var projectile_color: Color = Color(1.0, 0.55, 0.2)

## Fires along the line it locked when the windup started, and draws that
## line while charging (snipers). Off = aims at the target when it fires.
@export var aim_line: bool = false
## Bullets go out evenly in every direction instead of at the target.
@export var ring_pattern: bool = false
## Ring pattern only: each shot turns by this much (spirals).
@export_range(-180.0, 180.0) var spin_degrees_per_shot: float = 0.0

@export_group("Dash")
## Starts the windup when the target is closer than this (pixels).
@export_range(0.0, 2000.0) var dash_range: float = 320.0
## Seconds it stands still showing the line before charging.
@export_range(0.0, 5.0) var dash_windup: float = 0.6
@export_range(0.0, 3000.0) var dash_speed: float = 900.0
## Length of the charge (pixels). It also stops at the arena edge.
@export_range(0.0, 3000.0) var dash_distance: float = 420.0
## Seconds it drifts slowly after a charge.
@export_range(0.0, 10.0) var dash_recover: float = 0.8

@export_group("Blink")
## Seconds between teleports (the windup is part of it).
@export_range(0.5, 30.0) var blink_interval: float = 3.0
## Seconds the destination is marked before it appears there.
@export_range(0.0, 5.0) var blink_windup: float = 0.6
## It appears this far from the target (pixels).
@export_range(0.0, 2000.0) var blink_distance: float = 160.0
## Shoots (Ranged group: windup, bullets) right after each teleport (ghosts).
@export var blink_fires: bool = false

@export_group("Beam")
## Seconds a continuous laser lasts instead of firing bullets (RANGED only;
## sweepers). The windup draws where it starts. 0 = bullets.
@export_range(0.0, 10.0) var beam_duration: float = 0.0
@export_range(0.0, 3000.0) var beam_length: float = 600.0
## Hit width (pixels). Damage per touch is projectile_damage.
@export_range(1.0, 64.0) var beam_width: float = 10.0
## How fast the beam turns while it is on (degrees per second).
@export_range(0.0, 360.0) var beam_sweep_degrees: float = 40.0
## The laser comes out of both ends, front and back, like a spinning blade (laser spars).
@export var beam_both_ends: bool = false

@export_group("Link")
## Links to the nearest free enemy of the same type within this distance
## with a laser fence that hurts the ship. 0 = no link.
@export_range(0.0, 2000.0) var link_range: float = 0.0
## Linked partners push apart until they are this far (so the fence is long).
@export_range(0.0, 2000.0) var link_spacing: float = 220.0
@export_range(0, 6000) var link_damage: int = 60

@export_group("Phase")
## Seconds solid, then seconds as a ghost (no damage taken, no contact,
## bullets pass through). 0 = never phases.
@export_range(0.0, 30.0) var phase_solid_time: float = 0.0
@export_range(0.0, 30.0) var phase_ghost_time: float = 0.0
## Speed multiplier while it is a ghost.
@export_range(0.0, 5.0) var phase_ghost_speed: float = 1.5

@export_group("Front guard")
## Damage is blocked while the ship is within this angle of its front
## (half angle in degrees; bulwarks). 0 = no guard.
@export_range(0.0, 180.0) var guard_degrees: float = 0.0
## Damage the front guard takes before it breaks, as a share of max health.
## 0 = never breaks.
@export_range(0.0, 10.0) var guard_strength: float = 1.0
## Seconds a broken guard needs to come back. A damaged one that is not hit for
## this long also goes back to full.
@export_range(0.1, 60.0) var guard_recharge_time: float = 6.0

@export_group("Trail")
## Seconds each piece of its neon trail stays and hurts the ship. 0 = no trail.
@export_range(0.0, 20.0) var trail_duration: float = 0.0
@export_range(0, 6000) var trail_damage: int = 60
## TRACE: seconds between 90° turns towards the target.
@export_range(0.1, 10.0) var trace_turn_interval: float = 1.2

@export_group("Pull")
## Pulls the ship, bullets and other enemies like a small gravity well:
## pull speed = pull_strength / distance, capped at pull_max. 0 = no pull.
@export_range(0.0, 1000000.0) var pull_strength: float = 0.0
@export_range(0.0, 1000.0) var pull_max: float = 120.0

@export_group("Shield")
## Shield points absorb damage before health. 0 = no shield.
@export_range(0, 30000) var shield_max: int = 0
## Seconds without being hit before the shield starts to recharge.
@export_range(0.0, 30.0) var shield_regen_delay: float = 2.0
## Shield points recovered per second while recharging.
@export_range(0.0, 3000.0) var shield_regen_rate: float = 120.0

@export_group("Spawn")
## Every spawn_interval it drops spawn_count of these where it is (mines,
## escorts). They count for the wave. Empty = none.
@export var spawn_enemy: EnemyData
@export_range(0.1, 60.0) var spawn_interval: float = 4.0
@export_range(1, 16) var spawn_count: int = 1
## Most it drops in its whole life (0 = no limit).
@export_range(0, 200) var spawn_limit: int = 0
## When it dies (any way), the enemies it dropped shut down too (node stations).
@export var spawned_die_with_it: bool = false

@export_group("Heal")
## Every heal_interval it heals other enemies within heal_radius. 0 = never.
@export_range(0, 3000) var heal_amount: int = 0
@export_range(0.1, 30.0) var heal_interval: float = 2.5
@export_range(0.0, 2000.0) var heal_radius: float = 220.0
## Gives heal_amount shield points instead of health (shieldbearers), up to
## shield_grant_cap on each ally. Granted shield does not recharge.
@export var heal_as_shield: bool = false
@export_range(10, 3000) var shield_grant_cap: int = 120

@export_group("Boost")
## Instead of bullets, each shot (after its windup, aimed at the target) makes the
## enemies of its theme within boost_radius fire boost_fire_rate times as fast for
## boost_seconds (dish antennas). 0 = no boost.
@export_range(0.0, 3000.0) var boost_radius: float = 0.0
@export_range(1.0, 5.0) var boost_fire_rate: float = 1.5
@export_range(0.0, 30.0) var boost_seconds: float = 4.0

@export_group("Card jam")
## Every jam_interval seconds, while the target is within jam_range, one of
## the player's cards cannot be played for jam_seconds. 0 = never.
@export_range(0.0, 60.0) var jam_interval: float = 0.0
@export_range(0.0, 30.0) var jam_seconds: float = 3.0
@export_range(0.0, 3000.0) var jam_range: float = 500.0

@export_group("Energy drain")
## Energy taken per second while the target is within drain_range. 0 = never.
@export_range(0.0, 10.0) var drain_rate: float = 0.0
@export_range(0.0, 3000.0) var drain_range: float = 220.0

@export_group("Death burst")
## Bullets it releases in a ring when the player kills it. 0 = none.
@export_range(0, 64) var death_burst_count: int = 0
@export_range(10.0, 3000.0) var death_burst_speed: float = 240.0

@export_group("Lifetime")
## Seconds until it vanishes on its own (not a kill). 0 = forever.
@export_range(0.0, 300.0) var lifetime: float = 0.0

@export_group("Split")
## When the player kills it, these appear where it died. Empty = no split.
## Must be a different type (a type that splits into itself is ignored).
@export var split_into: EnemyData
@export_range(0, 16) var split_count: int = 2

@export_group("Escort")
## Heal-as-shield only: the shield it grants vanishes when it dies (centurions).
@export var escort_shield_bound: bool = false
## Heal only: instead of healing, allies turn intangible for this many seconds
## (acolytes; heal_amount must still be above 0). 0 = heals normally.
@export_range(0.0, 10.0) var heal_as_phase_seconds: float = 0.0

@export_group("Cloak")
## Opacity while cloaked (veiled). It shows fully while charging a shot and a
## moment after. 0 = never cloaks.
@export_range(0.0, 1.0) var cloak_alpha: float = 0.0

@export_group("Runes")
## RANGED: each shot draws a rune circle of this radius under the target that
## explodes after rune_delay (projectile_damage). 0 = shoots bullets.
@export_range(0.0, 500.0) var rune_radius: float = 0.0
@export_range(0.1, 10.0) var rune_delay: float = 1.5
## Most circles it can have at once.
@export_range(1, 8) var rune_max: int = 2

@export_group("Ring guard")
## Two arcs of a spinning ring (front and back) block damage while the ship is
## within this half angle of either (ringed stars). 0 = no ring.
@export_range(0.0, 90.0) var ring_guard_degrees: float = 0.0
## How fast the ring spins (degrees per second).
@export_range(-360.0, 360.0) var ring_spin_degrees: float = 60.0

@export_group("Slow zone")
## The ship moves slow_factor times as fast within slow_radius. 0 = no zone.
@export_range(0.0, 2000.0) var slow_radius: float = 0.0
@export_range(0.05, 1.0) var slow_factor: float = 0.6

@export_group("Swallow")
## Pulls only the player's bullets (like pull_strength, capped at pull_max).
@export_range(0.0, 1000000.0) var bullet_pull_strength: float = 0.0
## Every swallow_interval it returns the hits it took as a ring of orbs
## (death_burst_speed), at most swallow_max. 0 = never.
@export_range(0.0, 60.0) var swallow_interval: float = 0.0
@export_range(1, 64) var swallow_max: int = 16

@export_group("Retaliate")
## Each hit it takes throws a shard (bullet) at the target, at most once every
## retaliate_cooldown seconds (geodes). Off = never.
@export var retaliate: bool = false
@export_range(0.0, 5.0) var retaliate_cooldown: float = 0.12
@export_group("Bullet line")
## Bullets of a burst leave side by side, this far apart, all in the aim
## direction (a wall with gaps, mantas) instead of fanning out. 0 = fan.
@export_range(0.0, 200.0) var burst_line_spacing: float = 0.0
## Its bullets fly through rocks and walls (lancers).
@export var projectile_pierces_rocks: bool = false

@export_group("Impact")
## DASH: bullets it releases in a ring when a charge ends against the arena
## edge or a rock (wallbreakers). 0 = none.
@export_range(0, 64) var impact_burst_count: int = 0
@export_range(10.0, 3000.0) var impact_burst_speed: float = 260.0
## Breaks every rock it touches, leaving the ship without cover (drills).
@export var breaks_rocks: bool = false

@export_group("Deflect")
## Curves the player's bullets away while they are between deflect_inner_radius
## and deflect_radius of it (degrees per second). Up close it is exposed. 0 = off.
@export_range(0.0, 2000.0) var deflect_turn_degrees: float = 0.0
@export_range(0.0, 2000.0) var deflect_radius: float = 260.0
@export_range(0.0, 2000.0) var deflect_inner_radius: float = 110.0
## The field works for deflect_on_time seconds and rests for deflect_off_time.
## Resting 0 = always on.
@export_range(0.1, 60.0) var deflect_on_time: float = 3.0
@export_range(0.0, 60.0) var deflect_off_time: float = 0.0

@export_group("Mounts")
## Enemies of this type ride on it (dreadnought turrets): they move with it,
## are shot down one by one and die with it. Empty = none.
@export var mount_enemy: EnemyData
@export_range(0, 8) var mount_count: int = 0
## Distance from its centre to each mount, spread along its length.
@export_range(0.0, 500.0) var mount_spacing: float = 24.0
## When a mount is destroyed, the others fire this much more often (×).
@export_range(1.0, 5.0) var mount_enrage_fire_rate: float = 1.8


@export_group("Hook")
## Throws a hook that drags the ship towards it (boarders). 0 = no hook. A hit cuts the cable.
@export_range(0.0, 2000.0) var hook_range: float = 0.0
@export_range(0.0, 5.0) var hook_windup: float = 0.7
@export_range(10.0, 3000.0) var hook_speed: float = 900.0
@export_range(0.0, 2000.0) var hook_drag_speed: float = 260.0
@export_range(0.0, 10.0) var hook_seconds: float = 1.0
@export_range(0.1, 30.0) var hook_interval: float = 4.0

@export_group("Broadside")
## BROADSIDE: it fires while the target is within this angle of straight to its side.
@export_range(1.0, 89.0) var broadside_degrees: float = 35.0

@export_group("Blast")
## Blows up when it dies: hurts the ship and also the enemies within this radius. 0 = no blast.
@export_range(0.0, 1000.0) var blast_radius: float = 0.0
@export_range(0, 6000) var blast_damage: int = 120
## Damage to enemies, before the floor's health multiplier.
@export_range(0, 30000) var blast_enemy_damage: int = 120

@export_group("Bounce")
## BOUNCE: speed gained on each bounce (0.12 = 12 %), its limit (×) and how fast it spins.
@export_range(0.0, 1.0) var bounce_speed_gain: float = 0.0
@export_range(1.0, 5.0) var bounce_max_speed: float = 1.8
@export_range(-1440.0, 1440.0) var bounce_spin_degrees: float = 200.0

@export_group("Cover")
## Stops enemy bullets too, so the ship can hide behind it.
@export var blocks_bullets: bool = false
## Touching it neither hurts the ship nor destroys it.
@export var contact_harmless: bool = false

@export_group("Death cloud")
## Leaves a cloud when it dies that slows the ship inside. 0 = no cloud.
@export_range(0.0, 1000.0) var cloud_radius: float = 0.0
@export_range(0.0, 30.0) var cloud_seconds: float = 4.0
@export_range(0.05, 1.0) var cloud_slow: float = 0.5

@export_group("Revive")
## Welds the last enemies the player destroyed back to life for this long. 0 = it does not.
@export_range(0.0, 20.0) var revive_seconds: float = 0.0
## Share of its health the welded enemy returns with.
@export_range(0.05, 1.0) var revive_health: float = 0.5

@export_group("Scrap")
## Every enemy that dies within this radius gives it a plate and a gun, up to scrap_max. 0 = no.
@export_range(0.0, 2000.0) var scrap_radius: float = 0.0
@export_range(0, 4) var scrap_max: int = 4

@export_group("Spotlight")
## Turning light: if it touches the ship, every enemy shoots at once. 0 = no light.
@export_range(0.0, 2000.0) var search_range: float = 0.0
@export_range(1.0, 90.0) var search_half_degrees: float = 13.0
@export_range(-360.0, 360.0) var search_spin_degrees: float = 55.0
@export_range(0.1, 60.0) var search_cooldown: float = 4.0

@export_group("Formation")
## Flies in groups of this many behind a leader and they shoot together. 0 = alone.
@export_range(0, 3) var formation_size: int = 0
@export_range(0.0, 300.0) var formation_spacing: float = 46.0

@export_group("Zone")
## Every zone_interval, a burning circle under the target or a wall of light. 0 = none.
@export_range(0.0, 60.0) var zone_interval: float = 0.0
@export var zone_kind: EnemyZone.Kind = EnemyZone.Kind.BURN
## Radius of the circle, or half the length of the wall.
@export_range(0.0, 1500.0) var zone_radius: float = 70.0
@export_range(0.0, 10.0) var zone_warn: float = 1.2
@export_range(0.0, 60.0) var zone_seconds: float = 5.0
@export_range(0.0, 3000.0) var zone_range: float = 900.0



@export_group("Rocks")
## Drops a rock where it is every rock_interval seconds (rock haulers). 0 = never.
@export_range(0.0, 60.0) var rock_interval: float = 0.0
@export_range(8.0, 120.0) var rock_radius: float = 28.0
## Its front guard is drawn as the rocks it pushes (excavators).
@export var rock_guard: bool = false
## DASH: the warning is a mine rail instead of a strip.
@export var rail_look: bool = false

@export_group("Charge")
## Every charge_interval a charge sticks to the rock nearest to the ship (within charge_reach of
## it), or to the floor under the ship, and blows up after charge_fuse. 0 = never.
@export_range(0.0, 60.0) var charge_interval: float = 0.0
@export_range(0.1, 10.0) var charge_fuse: float = 1.5
@export_range(0.0, 2000.0) var charge_reach: float = 260.0
@export_range(0, 32) var charge_shards: int = 8
## Enemies within charge_radius take charge_enemy_damage (before the floor's multiplier).
@export_range(0.0, 1000.0) var charge_radius: float = 95.0
@export_range(0, 30000) var charge_enemy_damage: int = 120

@export_group("Carnival")
## Chance that it hides a bomb (its Blast group); otherwise it drops surprise_scrap. 0 = no surprise.
@export_range(0.0, 1.0) var surprise_bomb_chance: float = 0.0
@export_range(0, 20) var surprise_scrap: int = 2
## Times its bullets bounce off walls and rocks.
@export_range(0, 10) var projectile_bounces: int = 0
## Balls it juggles: each shot throws one; without balls it waits juggle_reload. 0 = does not juggle.
@export_range(0, 8) var juggle_balls: int = 0
@export_range(0.0, 30.0) var juggle_reload: float = 2.0
## Each shot launches one of these along the aim line instead of bullets.
@export var launch_enemy: EnemyData
## BOUNCE: after this many bounces it chases the target. 0 = keeps bouncing.
@export_range(0, 20) var bounces_then_chase: int = 0

@export_group("Clock")
## Every needle_interval leaves a needle in the air, aimed at the target, that waits for the
## chime shared by every clockmaker (EnemyTricks.CHIME_PERIOD). 0 = none.
@export_range(0.0, 30.0) var needle_interval: float = 0.0
## Every this many chimes, every enemy shoots and it releases burst_count bullets. 0 = never.
@export_range(0, 12) var chime_volley: int = 0
## Hangs from a pivot this far and swings swing_degrees to each side. 0 = no pendulum.
@export_range(0.0, 1000.0) var swing_length: float = 0.0
@export_range(0.0, 90.0) var swing_degrees: float = 55.0
@export_range(0.2, 20.0) var swing_seconds: float = 3.2
## The first time it is destroyed it goes back to where it was this long ago. 0 = never.
@export_range(0.0, 10.0) var rewind_seconds: float = 0.0
@export_range(0.05, 1.0) var rewind_health: float = 0.5

@export_group("Eclipse")
## A thin crown always shows, even cloaked.
@export var cloak_ring: bool = false
## Every flash_interval announces a flash for flash_windup seconds that burns the ship
## (projectile_damage) unless a rock shades it. 0 = never.
@export_range(0.0, 60.0) var flash_interval: float = 0.0
@export_range(0.1, 10.0) var flash_windup: float = 3.0
@export_range(0.0, 3000.0) var flash_range: float = 1000.0
## Carries a dark circle of this radius. 0 = none.
@export_range(0.0, 1000.0) var dark_radius: float = 0.0
## DASH: appears this far from the target before marking its line. 0 = flies there.
@export_range(0.0, 1000.0) var dash_blink_distance: float = 0.0

@export_group("Signal")
## Returns this long after it is destroyed while a relay lives. 0 = stays dead.
@export_range(0.0, 30.0) var echo_seconds: float = 0.0
@export var is_relay: bool = false
## Moves only in hops of hop_distance. 0 = flies.
@export_range(0.0, 30.0) var hop_interval: float = 0.0
@export_range(0.0, 1000.0) var hop_distance: float = 120.0
## Flies on the opposite side of the arena and shoots when the ship shoots (at most every fire_interval).
@export var mirrors_target: bool = false


func splits() -> bool:
	return split_into != null and split_into != self and split_count > 0


func has_mounts() -> bool:
	return mount_enemy != null and mount_enemy != self and mount_count > 0


func deflects() -> bool:
	return deflect_turn_degrees > 0.0 and deflect_radius > deflect_inner_radius


func is_ranged() -> bool:
	return behavior == Behavior.RANGED


func spawns_enemies() -> bool:
	return spawn_enemy != null and spawn_enemy != self


func heals() -> bool:
	return heal_amount > 0 and heal_radius > 0.0


func has_beam() -> bool:
	return beam_duration > 0.0 and beam_length > 0.0


func boosts_allies() -> bool:
	return boost_radius > 0.0 and boost_seconds > 0.0 and boost_fire_rate > 1.0


func jams_cards() -> bool:
	return jam_interval > 0.0 and jam_seconds > 0.0


func drains_energy() -> bool:
	return drain_rate > 0.0 and drain_range > 0.0


func phases() -> bool:
	return phase_solid_time > 0.0 and phase_ghost_time > 0.0


func links() -> bool:
	return link_range > 0.0


func pulls() -> bool:
	return pull_strength > 0.0


func leaves_trail() -> bool:
	return trail_duration > 0.0


func has_well() -> bool:
	return pull_strength > 0.0 or bullet_pull_strength > 0.0


func swallows() -> bool:
	return swallow_interval > 0.0


func has_guard() -> bool:
	return guard_degrees > 0.0 or ring_guard_degrees > 0.0
