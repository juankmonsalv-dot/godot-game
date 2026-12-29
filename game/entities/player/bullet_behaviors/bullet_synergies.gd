class_name BulletSynergies
extends Resource
## THE place for bullet synergies. Two jobs:
##
## 1. Balance: every number of every BulletBehavior lives here, in one
##    resource (res://data/bullets/bullet_synergies.tres). Tune it there.
## 2. Rules: TABLE lists every combination that does something special, what it
##    needs and what it does. A behaviour only asks bullet.has_synergy(&"id").
##    If one is too strong or misbehaves, find its id here, read what it does,
##    and switch it off with `disabled_synergies` while it gets fixed.
##
## Movement: only ONE behaviour moves a bullet (the motion owner). When several
## could, MOTION_PRIORITY picks it; a synergy (boomerang_orbit) can hand the
## movement over later.
##
## Add a behaviour: subclass BulletBehavior, put its numbers here, and add a row
## to TABLE for every combination that should do something special.

const PATH: String = "res://data/bullets/bullet_synergies.tres"

## Tags a synergy can need besides behaviour kinds: existing bullet stats.
const STAT_TAGS: Array[StringName] = [&"pierce", &"fragments", &"bounces", &"chain", &"homing"]

## Every synergy. id · needs (behaviour kinds or STAT_TAGS) · what it does.
const TABLE: Array[Dictionary] = [
	{
		"id": &"boomerang_orbit", "needs": [&"boomerang", &"orbit"],
		"text": "El bumerán vuelve a la nave y, en vez de desaparecer, se queda orbitando.",
	},
	{
		"id": &"boomerang_mine", "needs": [&"boomerang", &"mine"],
		"text": "En su punto más lejano el bumerán suelta una mina y sigue volviendo.",
	},
	{
		"id": &"orbit_mine", "needs": [&"orbit", &"mine"],
		"text": "Al acabar su órbita, cada bala se queda quieta como mina: un anillo de minas.",
	},
	{
		"id": &"orbit_shield", "needs": [&"orbit", &"lead_shield"],
		"text": "Las balas en órbita borran balas enemigas en un radio mucho mayor: un escudo de verdad.",
	},
	{
		"id": &"mine_shield", "needs": [&"mine", &"lead_shield"],
		"text": "La explosión de la mina borra las balas enemigas que alcanza.",
	},
	{
		"id": &"mine_fragments", "needs": [&"mine", &"fragments"],
		"text": "La mina estalla en metralla hacia todos lados (3 por cada fragmento).",
	},
	{
		"id": &"mine_chain", "needs": [&"mine", &"chain"],
		"text": "La explosión de la mina lanza arcos eléctricos.",
	},
	{
		"id": &"snowball_mine", "needs": [&"snowball", &"mine"],
		"text": "Cuanto más creció la bala, más grande es la explosión de su mina.",
	},
	{
		"id": &"singularity_mine", "needs": [&"singularity", &"mine"],
		"text": "La singularidad se abre cuando estalla la mina, no antes.",
	},
	{
		"id": &"mine_fire", "needs": [&"mine", &"fire_trail"],
		"text": "La explosión de la mina deja un anillo de fuego.",
	},
	{
		"id": &"helix_orbit", "needs": [&"helix", &"orbit"],
		"text": "Las balas en órbita ondulan hacia dentro y hacia fuera: cubren el doble de ancho.",
	},
	{
		"id": &"web_orbit", "needs": [&"laser_web", &"orbit"],
		"text": "La red une las balas en órbita y se cierra en un anillo láser.",
	},
	{
		"id": &"supernova", "needs": [&"snowball", &"singularity"],
		"text": "Al cerrarse, el pozo revienta en una supernova que alcanza a todo lo que juntó.",
	},
	{
		"id": &"pulsar", "needs": [&"laser_web", &"singularity"],
		"text": "En el pozo nace un púlsar: rayos que giran y barren la arena.",
	},
	{
		"id": &"fire_tornado", "needs": [&"helix", &"fire_trail"],
		"text": "Los impactos levantan un tornado de fuego que camina de enemigo en enemigo.",
	},
	{
		"id": &"storm", "needs": [&"mitosis", &"chain"],
		"text": "Al dividirse la bala, o si impacta antes, caen rayos del cielo sobre los enemigos cercanos.",
	},
	{
		"id": &"saw", "needs": [&"boomerang", &"fragments"],
		"text": "El bumerán es una sierra gigante: atraviesa todo, corta sin parar y suelta metralla al dar la vuelta.",
	},
	{
		"id": &"planet_meteor", "needs": [&"snowball", &"orbit"],
		"text": "Las bolas en órbita son planetas; al acabar su órbita caen como meteoros.",
	},
]

## Motion owners, strongest first, for bullets with more than one.
const MOTION_PRIORITY: Array[StringName] = [&"midnight", &"boomerang", &"orbit", &"helix"]

## Behaviours whose hooks run before the rest (a portal takes the bullet
## before a mine sticks it to the wall).
const FIRST_KINDS: Array[StringName] = [&"wall_portal"]

static var _rules: BulletSynergies

## Synergy ids switched off (for testing balance or while one is broken).
@export var disabled_synergies: Array[StringName] = []

@export_group("Orbit")
## Distance from the ship where bullets start to circle, in px.
@export var orbit_radius: float = 90.0
## Turning speed where the orbit starts; it eases off as the spiral opens.
@export var orbit_speed_degrees: float = 300.0
## Px per second an orbiting bullet drifts away from the ship.
@export var orbit_growth: float = 80.0
## Seconds a bullet keeps circling.
@export var orbit_lifetime: float = 3.0
## Bullets circling at once; the rest fly straight.
@export var orbit_max_bullets: int = 24
## An orbiting bullet may hit the same enemy again after this long.
@export var orbit_rehit_time: float = 0.35

@export_group("Boomerang")
## Share of the bullet's lifetime spent flying out.
@export var boomerang_turn_ratio: float = 0.45
## Speed left right before turning (the bullet slows down on the way out).
@export var boomerang_min_speed_ratio: float = 0.35
@export var boomerang_return_speed_ratio: float = 1.1
@export var boomerang_return_turn_degrees: float = 900.0
## The ship catches it this close.
@export var boomerang_catch_radius: float = 26.0
## Safety: seconds the way back may last.
@export var boomerang_return_lifetime: float = 3.0

@export_group("Lead shield")
## Extra reach around each bullet for erasing enemy bullets, in px.
@export var shield_extra_radius: float = 6.0
## Reach of an orbiting bullet with orbit_shield, in px.
@export var orbit_shield_radius: float = 26.0

@export_group("Mine")
@export var mine_lifetime: float = 6.0
## Seconds before a new mine can go off.
@export var mine_arm_time: float = 0.25
## An enemy this close sets it off, in px.
@export var mine_trigger_radius: float = 60.0
@export var mine_blast_radius: float = 95.0
## Blast damage relative to the bullet's damage.
@export var mine_damage_ratio: float = 2.0
## Mines at once; one more sets off the oldest.
@export var mine_max: int = 8
## Fragments per fragment point with mine_fragments.
@export var mine_fragments_per_point: int = 3

@export_group("Snowball")
## Seconds of flight until fully grown.
@export var snowball_grow_time: float = 0.7
@export var snowball_max_size: float = 5.0
@export var snowball_max_damage: float = 2.2
## Blast radius multiplier of a fully grown mine (snowball_mine).
@export var snowball_mine_radius: float = 1.6

@export_group("Helix")
## How far it weaves to each side, in px.
@export var helix_width: float = 26.0
@export var helix_turns_per_second: float = 2.6
## How far orbiting bullets weave in and out with helix_orbit, in px.
@export var helix_orbit_width: float = 32.0

@export_group("Singularity")
@export var well_radius: float = 150.0
## Acceleration toward the center, in px per second squared. Pushes fade at
## Enemy.KNOCKBACK_DECAY, so it must stay above that to move anything.
@export var well_pull: float = 6500.0
@export var well_lifetime: float = 0.9
## Wells at once, and seconds between two openings.
@export var well_max: int = 3
@export var well_cooldown: float = 0.7

@export_group("Wall portal")
## Times a bullet can go through a wall.
@export var portal_uses: int = 2
## Lifetime after a portal, relative to the bullet's whole lifetime.
@export var portal_lifetime_ratio: float = 0.8

@export_group("Mitosis")
## Moment of the flight when it divides (0-1 of the lifetime).
@export var mitosis_at_ratio: float = 0.25
@export var mitosis_copies: int = 2
@export var mitosis_angle_degrees: float = 16.0
## Damage of the bullet and of each copy after dividing.
@export var mitosis_damage_ratio: float = 0.6

@export_group("Laser web")
## Longest beam between two bullets, in px.
@export var web_max_length: float = 260.0
@export var web_max_beams: int = 14
@export var web_tick: float = 0.15
## Damage of each tick relative to the bullet's damage.
@export var web_damage_ratio: float = 0.35

@export_group("Fire trail")
@export var fire_spacing: float = 16.0
@export var fire_radius: float = 12.0
@export var fire_lifetime: float = 1.3
@export var fire_tick: float = 0.25
## Damage of each tick relative to the bullet's damage.
@export var fire_damage_ratio: float = 0.3
@export var fire_max_embers: int = 300
## Embers of the ring left by a mine (mine_fire).
@export var mine_fire_embers: int = 14


@export_group("Midnight")
## Seconds a new bullet flies before it hangs still in the air.
@export var midnight_brake_time: float = 0.3
## Waiting bullets at once; one more removes the oldest.
@export var midnight_max_bullets: int = 90
## Safety: seconds a bullet waits if no bell rings.
@export var midnight_wait_limit: float = 5.0

# Big synergies: damage ratios are relative to the bullet's damage, and ticks
# are the seconds before the same enemy can be hurt again.
@export_group("Supernova")
@export var nova_radius: float = 200.0
@export var nova_damage_ratio: float = 6.0

@export_group("Pulsar")
@export var pulsar_max: int = 2
@export var pulsar_lifetime: float = 1.8
@export var pulsar_beams: int = 4
@export var pulsar_length: float = 280.0
@export var pulsar_width: float = 16.0
@export var pulsar_spin_degrees: float = 200.0
@export var pulsar_damage_ratio: float = 1.2
@export var pulsar_tick: float = 0.15

@export_group("Fire tornado")
@export var tornado_max: int = 3
## Seconds between two tornadoes.
@export var tornado_pause: float = 0.5
@export var tornado_lifetime: float = 2.4
@export var tornado_speed: float = 170.0
@export var tornado_radius: float = 58.0
@export var tornado_damage_ratio: float = 1.2
@export var tornado_tick: float = 0.2

@export_group("Storm")
## Strikes alive at once, and seconds between two.
@export var storm_max: int = 4
@export var storm_pause: float = 0.2
## Bolts per strike, and how far from the bullet they look for enemies.
@export var storm_bolts: int = 3
@export var storm_range: float = 380.0
@export var storm_radius: float = 55.0
@export var storm_damage_ratio: float = 3.0

@export_group("Saw")
## Saws at once; the rest are normal boomerangs.
@export var saw_max: int = 6
## Radius of the blade, in px.
@export var saw_radius: float = 30.0
@export var saw_rehit_time: float = 0.1
## Damage of each cut relative to the bullet's damage.
@export var saw_damage_ratio: float = 2.5
## Shards per fragment point thrown when it turns around.
@export var saw_shards_per_point: int = 4

@export_group("Planet meteor")
@export var meteor_max: int = 8
@export var meteor_range: float = 700.0
@export var meteor_speed: float = 850.0
@export var meteor_radius: float = 110.0
@export var meteor_damage_ratio: float = 4.0

# The continuous laser fires no bullets: seconds between two saws, or two
# planets, launched while it burns enemies (BeamSynergies).
@export_group("Continuous laser")
@export var beam_saw_pause: float = 0.5
@export var beam_planet_pause: float = 0.5


## The balance resource, loaded once.
static func get_rules() -> BulletSynergies:
	if _rules == null:
		_rules = load(PATH) as BulletSynergies
		if _rules == null:
			_rules = BulletSynergies.new()
	return _rules


## Picks the motion owner and the synergies that are on. The Player calls it
## at the end of get_projectile_stats(); costs nothing without behaviours.
static func resolve(stats: ProjectileStats) -> void:
	stats.motion = null
	stats.synergies = []
	if stats.behaviors.is_empty():
		return
	var tags: Array[StringName] = get_tags(stats)
	var disabled: Array[StringName] = get_rules().disabled_synergies
	for entry: Dictionary in TABLE:
		var id: StringName = entry["id"]
		if disabled.has(id):
			continue
		var ok: bool = true
		for need: StringName in entry["needs"]:
			if not tags.has(need):
				ok = false
				break
		if ok:
			stats.synergies.append(id)
	for kind: StringName in FIRST_KINDS:
		var first: BulletBehavior = stats.find_behavior(kind)
		if first != null and stats.behaviors[0] != first:
			var sorted: Array[BulletBehavior] = stats.behaviors.duplicate()
			sorted.erase(first)
			sorted.push_front(first)
			stats.behaviors = sorted
	for kind: StringName in MOTION_PRIORITY:
		var behavior: BulletBehavior = stats.find_behavior(kind)
		if behavior != null:
			stats.motion = behavior
			return
	for behavior: BulletBehavior in stats.behaviors:
		if behavior.get_role() == BulletBehavior.Role.MOTION:
			stats.motion = behavior
			return


## Behaviour kinds plus STAT_TAGS that apply to these stats.
static func get_tags(stats: ProjectileStats) -> Array[StringName]:
	var tags: Array[StringName] = []
	for behavior: BulletBehavior in stats.behaviors:
		tags.append(behavior.get_kind())
	if stats.pierce > 0:
		tags.append(&"pierce")
	if stats.fragments > 0:
		tags.append(&"fragments")
	if stats.bounces > 0:
		tags.append(&"bounces")
	if stats.chain_jumps > 0:
		tags.append(&"chain")
	if stats.homing_turn_rate > 0.0:
		tags.append(&"homing")
	return tags


## What a synergy does, in Spanish (debug panel, sandbox). "" if unknown.
static func describe(id: StringName) -> String:
	for entry: Dictionary in TABLE:
		if entry["id"] == id:
			return entry["text"]
	return ""
