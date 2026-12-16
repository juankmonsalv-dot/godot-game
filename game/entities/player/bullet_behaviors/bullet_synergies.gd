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
]

## Motion owners, strongest first, for bullets with more than one.
const MOTION_PRIORITY: Array[StringName] = [&"boomerang", &"orbit"]

static var _rules: BulletSynergies

## Synergy ids switched off (for testing balance or while one is broken).
@export var disabled_synergies: Array[StringName] = []

@export_group("Orbit")
## Distance from the ship where bullets start to circle, in px.
@export var orbit_radius: float = 90.0
@export var orbit_speed_degrees: float = 300.0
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
