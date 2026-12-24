extends RefCounted
## Chooses the backdrop of each arena by the floor's enemy theme (issues #190 and #240): every
## scene belongs to one theme, and brings more of the squads that suit it. Names are keys of
## backdrop_scenes.gd or of STAGE_SCENES.

## The stage's built-in scenery, for floors without a theme (Art.sector_look).
const CLASSIC := &"classic"
## Built-in scenery with a theme of its own -> the stage it is drawn as.
const STAGE_SCENES := {&"ice_belt": 1, &"magenta_nebula": 2, &"star_side": 3}
## Theme -> scene -> squads of the theme that come more often there (WaveSpawner.favored_squads).
const PLACES := {
	&"creatures": {
		&"hive_planet": [&"swarm_brood", &"chaser_swarm", &"spore_larva_brood"],
		&"ocean_world": [&"leech_nest", &"leech_pair", &"urchin_roll"],
	},
	&"pirates": {
		&"split_moon": [&"mine_field", &"powder_keg_convoy"],
		&"far_belt": [&"scrapper_gang", &"mine_field"],
		&"raided_planet": [&"boarder_raid", &"broadsider_solo", &"bomber_pack"],
		&"ice_belt": [&"sniper_pair", &"scrapper_gang"],
	},
	&"derelict": {
		&"ship_graveyard": [&"salvager_crew", &"assembler_scrapyard"],
		&"broken_station": [&"alarm_buoy_post", &"missile_battery"],
		&"dead_city": [&"dead_turret_field", &"turret_pair"],
		&"dyson_sphere": [&"spiral_turret_solo", &"assembler_scrapyard"],
	},
	&"order": {
		&"star_gate": [&"custodian_gate", &"centurion_escort"],
		&"order_fleet": [&"centurion_escort", &"patroller_wing"],
		&"shielded_world": [&"shieldbearer_escort", &"bulwark_line"],
		&"imperial_route": [&"patroller_wing", &"sniper_pair"],
		&"imperial_route_violet": [&"inquisitor_trial", &"patroller_wing"],
	},
	&"nebula": {
		&"pulsar": [&"ringed_star_pair", &"jammer_pair", &"comet_shower"],
		&"spiral_galaxy": [&"living_hole", &"siphon_trio", &"plasma_sail_fleet"],
		&"magenta_nebula": [&"anemone_bed", &"phaser_pack", &"wraith_pair", &"geode_cluster"],
	},
	&"cult": {
		&"eclipse": [&"acolyte_coven", &"veiled_pair"],
		&"menhirs": [&"monolith_shrine", &"acolyte_coven"],
		&"void_rift": [&"blinker_ambush", &"veiled_pair"],
		&"crumbling_world": [&"kamikaze_wing", &"monolith_shrine"],
	},
	&"machines": {
		&"circuit_world": [&"tracer_trio", &"linker_fence", &"node_station_solo"],
		&"assembly_cube": [&"rotor_drone_trio", &"node_station_solo", &"sweeper_cover"],
		&"solar_swarm": [&"arrow_satellite_pair", &"dish_antenna_relay", &"laser_spar_solo"],
	},
	&"titans": {
		&"volcanic_world": [&"ironclad_charge", &"ark_breach"],
		&"ring_world": [&"manta_wall", &"dreadnought_fleet"],
		&"star_side": [&"titan_battery", &"magnet_anchor", &"warden_wall"],
	},
	&"miners": {
		&"quarry_moon": [&"quarry_front", &"mine_cart_run"],
		&"cut_asteroid": [&"rock_hauler_pair", &"blast_crew"],
	},
	&"carnival": {
		&"ferris_wheel": [&"balloon_bunch", &"stunt_show"],
		&"tent_moon": [&"juggler_act", &"big_top_show"],
	},
	&"clockmakers": {
		&"armillary": [&"pendulum_sweep", &"hourglass_pair"],
		&"dial_world": [&"second_hand_trio", &"great_dial_hour"],
	},
	&"eclipse": {
		&"black_crown": [&"herald_dawn", &"umbra_night"],
		&"obsidian_palace": [&"page_disc_court", &"duelist_challenge"],
	},
	&"signal": {
		&"antenna_moon": [&"repeater_network", &"repeater_mix"],
		&"broken_image": [&"echo_trio", &"glitcher_burst", &"mirror_feed_duo"],
	},
}
## The last scenes shown do not come back (themes with few scenes forget sooner).
const MEMORY: int = 2

var _rng := RandomNumberGenerator.new()
var _recent: Array[StringName] = []


func pick(theme_id: StringName) -> StringName:
	var scenes: Array[StringName] = get_scenes(theme_id)
	for i: int in range(_recent.size() - 1, -1, -1):
		if scenes.size() > 1:
			scenes.erase(_recent[i])
	var picked: StringName = scenes[_rng.randi() % scenes.size()]
	_recent.append(picked)
	if _recent.size() > MEMORY:
		_recent.pop_front()
	return picked


## Scenes of a theme (a theme without any gets the stage's built-in scenery).
static func get_scenes(theme_id: StringName) -> Array[StringName]:
	var scenes: Array[StringName] = []
	scenes.assign(PLACES.get(theme_id, {CLASSIC: []}).keys())
	return scenes


## Ids of the squads that suit a scene.
static func get_squads(theme_id: StringName, scene: StringName) -> Array[StringName]:
	var squads: Array[StringName] = []
	squads.assign(PLACES.get(theme_id, {}).get(scene, []))
	return squads
