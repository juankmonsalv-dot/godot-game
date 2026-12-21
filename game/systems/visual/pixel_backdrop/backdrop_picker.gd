extends RefCounted
## Chooses the backdrop of each arena by the floor's enemy theme (issue #190): the theme's own
## scenes come up more often, the general ones fit any theme. Names are keys of
## backdrop_scenes.gd; CLASSIC is the stage's built-in scenery (Art.sector_look).

const CLASSIC := &"classic"
const OWN := {
	&"creatures": [&"hive_planet", &"ocean_world"],
	&"pirates": [&"split_moon", &"far_belt", &"raided_planet"],
	&"derelict": [&"ship_graveyard", &"broken_station", &"dead_city", &"dyson_sphere"],
	&"titans": [&"volcanic_world", &"ring_world"],
	&"nebula": [&"pulsar", &"spiral_galaxy"],
	&"order": [&"star_gate", &"order_fleet", &"shielded_world", &"imperial_route", &"imperial_route_violet"],
	&"cult": [&"eclipse", &"menhirs", &"void_rift", &"crumbling_world"],
	&"machines": [&"circuit_world", &"assembly_cube", &"solar_swarm"],
}
const GENERAL := [&"ocean_world", &"far_belt", &"pulsar", &"spiral_galaxy", CLASSIC]
const OWN_WEIGHT: float = 2.0
const GENERAL_WEIGHT: float = 1.0
## The last scenes shown do not come back.
const MEMORY: int = 2

var _rng := RandomNumberGenerator.new()
var _recent: Array[StringName] = []


func pick(theme_id: StringName) -> StringName:
	var weights: Dictionary = get_weights(theme_id)
	for scene: StringName in _recent:
		weights.erase(scene)
	var total: float = 0.0
	for weight: float in weights.values():
		total += weight
	var roll: float = _rng.randf() * total
	var picked: StringName = weights.keys()[0]
	for scene: StringName in weights:
		picked = scene
		roll -= weights[scene]
		if roll < 0.0:
			break
	_recent.append(picked)
	if _recent.size() > MEMORY:
		_recent.pop_front()
	return picked


## Scene -> weight for a theme (themes without scenes of their own get the general ones).
static func get_weights(theme_id: StringName) -> Dictionary:
	var weights: Dictionary = {}
	for scene: StringName in OWN.get(theme_id, []):
		weights[scene] = OWN_WEIGHT
	for scene: StringName in GENERAL:
		if not weights.has(scene):
			weights[scene] = GENERAL_WEIGHT
	return weights
