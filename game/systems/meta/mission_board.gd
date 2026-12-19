class_name MissionBoard
extends RefCounted
## Daily missions: each real day (device clock) picks MissionCatalog.active_count
## missions, the same ones all day (seeded by the date). Progress = how much the
## mission's stat grew since it was handed out; done = its Núcleos are paid once.
## State lives in Profile.get_missions():
##   {"day": "2026-12-18", "active": [{"id", "base", "done"}...]}
## Contract: docs/architecture/contracts/meta.md

const CATALOG_PATH: String = "res://data/meta/mission_catalog.tres"


## Today's date as the profile stores it (local time).
static func today() -> String:
	return Time.get_date_string_from_system()


## Makes sure the profile holds `day`'s missions (new ones when the day changed).
## Returns the active list.
static func refresh(profile: Node, catalog: MissionCatalog, day: String = "") -> Array:
	if profile == null or catalog == null:
		return []
	if day == "":
		day = today()
	var state: Dictionary = profile.call(&"get_missions")
	if str(state.get("day", "")) == day and state.get("active") is Array:
		return state["active"]
	var pool: Array[MissionData] = []
	for mission: MissionData in catalog.missions:
		if mission != null:
			pool.append(mission)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(day)
	var active: Array = []
	while active.size() < catalog.active_count and not pool.is_empty():
		var mission: MissionData = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		active.append({"id": String(mission.id), "base": int(profile.call(&"get_stat", mission.stat)),
				"done": false})
	profile.call(&"set_missions", {"day": day, "active": active})
	return active


## Pays every mission of today that is complete and not paid yet. Returns them.
static func check(profile: Node, catalog: MissionCatalog) -> Array[MissionData]:
	var paid: Array[MissionData] = []
	if profile == null or catalog == null:
		return paid
	var active: Array = refresh(profile, catalog)
	for entry: Variant in active:
		var mission: MissionData = catalog.get_mission(StringName(str(entry.get("id", ""))))
		if mission == null or bool(entry.get("done", false)):
			continue
		if progress(profile, mission, entry) >= mission.amount:
			entry["done"] = true
			profile.call(&"add_cores", mission.cores)
			paid.append(mission)
	if not paid.is_empty():
		var state: Dictionary = profile.call(&"get_missions")
		state["active"] = active
		profile.call(&"set_missions", state)
	return paid


## How far one active mission is (capped at its amount).
static func progress(profile: Node, mission: MissionData, entry: Dictionary) -> int:
	var grown: int = int(profile.call(&"get_stat", mission.stat)) - int(entry.get("base", 0))
	return clampi(grown, 0, mission.amount)
