extends Node
## Permanent progress between runs: stats, milestones reached, unlocks and the
## permanent currency. Saved to user://profile.json (with a .bak of the last
## good save); on the web user:// lives in the browser's IndexedDB.
## Milestones come from data/meta/milestone_catalog.tres and are checked every
## time a stat changes. Contract: docs/architecture/contracts/meta.md

signal stat_changed(stat: StringName, value: int)
signal milestone_reached(milestone: MilestoneData)
signal unlocked(unlock_id: String)
signal cores_changed(cores: int)
## After reset(): every listener should read the profile again.
signal profile_reset()

const VERSION: int = 2
const DEFAULT_PATH: String = "user://profile.json"
const CATALOG_PATH: String = "res://data/meta/milestone_catalog.tres"

## Tests point this somewhere else before load_profile().
var file_path: String = DEFAULT_PATH
var catalog: MilestoneCatalog
## Shows a notice on screen when a milestone is reached (off in tests).
var show_notices: bool = true

## stat id (String) -> int
var _stats: Dictionary = {}
## milestone id (String) -> unix time it was reached
var _milestones: Dictionary = {}
## unlock id (String) -> true
var _unlocks: Dictionary = {}
var _cores: int = 0
## Daily missions state (MissionBoard owns the format).
var _missions: Dictionary = {}
## Winning builds waiting to come back as bosses (EchoBuild.to_dict(); EchoVault owns them).
var _echoes: Array = []
var _dirty: bool = false
var _notice: MilestoneNotice


func _ready() -> void:
	if catalog == null and ResourceLoader.exists(CATALOG_PATH):
		catalog = load(CATALOG_PATH) as MilestoneCatalog
	if OS.has_feature("web") and not OS.is_userfs_persistent():
		push_warning("Profile: the browser does not keep files (private mode?); progress is lost on reload")
	load_profile()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		save_if_dirty()


# --- Stats ---------------------------------------------------------------

func get_stat(stat: StringName) -> int:
	return int(_stats.get(String(stat), 0))


## Adds to a counter and checks milestones. Saved later (save_if_dirty), so
## counting every kill costs nothing on disk.
func add_stat(stat: StringName, amount: int = 1) -> void:
	if amount == 0:
		return
	_set_stat(stat, get_stat(stat) + amount)


## Keeps the highest value ("best_" stats).
func set_stat_max(stat: StringName, value: int) -> void:
	if value > get_stat(stat):
		_set_stat(stat, value)


## Copy of every stat (stat id -> int), for menus and the codex.
func get_stats() -> Dictionary:
	return _stats.duplicate()


func _set_stat(stat: StringName, value: int) -> void:
	_stats[String(stat)] = value
	_dirty = true
	stat_changed.emit(stat, value)
	check_milestones()


# --- Milestones ----------------------------------------------------------

func has_milestone(id: StringName) -> bool:
	return _milestones.has(String(id))


## Milestone ids reached (String), oldest first.
func get_reached_milestones() -> Array[String]:
	var ids: Array[String] = []
	for id: Variant in _milestones.keys():
		ids.append(String(id))
	ids.sort_custom(func(a: String, b: String) -> bool: return _milestones[a] < _milestones[b])
	return ids


## Grants every milestone whose condition is now met. Returns them. Also called
## by RunTracker after a boss and at the end of a run with `run` = a snapshot of
## that run (RunTracker.snapshot()), which BuildCondition reads as stats["_run"].
func check_milestones(run: Dictionary = {}) -> Array[MilestoneData]:
	if catalog == null:
		return []
	var stats: Dictionary = _stats
	if not run.is_empty():
		stats = _stats.duplicate()
		stats["_run"] = run
	var reached: Array[MilestoneData] = catalog.evaluate(stats, _milestones)
	for milestone: MilestoneData in reached:
		grant_milestone(milestone)
	if not reached.is_empty():
		save_profile()
	return reached


## Marks a milestone as reached and gives its rewards (once).
func grant_milestone(milestone: MilestoneData) -> void:
	if milestone == null or has_milestone(milestone.id):
		return
	_milestones[String(milestone.id)] = int(Time.get_unix_time_from_system())
	_dirty = true
	for unlock_id: String in milestone.unlocks:
		unlock(unlock_id)
	if milestone.cores > 0:
		add_cores(milestone.cores)
	milestone_reached.emit(milestone)
	if show_notices:
		_show_notice(milestone)


# --- Unlocks and currency ------------------------------------------------

## Ids by prefix: "key:", "stage:", "item:", "ship:", "card:", "codex:".
func is_unlocked(unlock_id: String) -> bool:
	return _unlocks.has(unlock_id)


func unlock(unlock_id: String) -> void:
	if unlock_id.is_empty() or _unlocks.has(unlock_id):
		return
	_unlocks[unlock_id] = true
	_dirty = true
	unlocked.emit(unlock_id)


## Takes an unlock back (talent tree reset). Milestones do not re-grant it.
func relock(unlock_id: String) -> void:
	if not _unlocks.has(unlock_id):
		return
	_unlocks.erase(unlock_id)
	_dirty = true


## Unlock ids that start with `prefix` ("key:" → every boss key), sorted.
func get_unlocks(prefix: String = "") -> Array[String]:
	var ids: Array[String] = []
	for id: Variant in _unlocks.keys():
		if String(id).begins_with(prefix):
			ids.append(String(id))
	ids.sort()
	return ids


## Ids with `prefix` that a milestone of the catalog still has to unlock
## (e.g. "item:" → items not in the run's pool yet). Reached milestones count
## as unlocked even if the save predates their unlocks.
func get_locked(prefix: String) -> Array[String]:
	if catalog == null:
		return []
	return catalog.get_locked(prefix, _milestones, _unlocks)


## get_locked(prefix) without the prefix, as StringName -> true.
func get_locked_ids(prefix: String) -> Dictionary:
	var ids: Dictionary = {}
	for unlock_id: String in get_locked(prefix):
		ids[StringName(unlock_id.substr(prefix.length()))] = true
	return ids


func get_cores() -> int:
	return _cores


func add_cores(amount: int) -> void:
	_cores = maxi(0, _cores + amount)
	_dirty = true
	cores_changed.emit(_cores)


## False (and nothing spent) when there are not enough.
func spend_cores(amount: int) -> bool:
	if amount > _cores:
		return false
	add_cores(-amount)
	return true


## Daily missions state (MissionBoard reads and writes it).
func get_missions() -> Dictionary:
	return _missions.duplicate(true)


func set_missions(data: Dictionary) -> void:
	_missions = data.duplicate(true)
	_dirty = true


## Winning builds of El Eco (EchoVault reads and writes them).
func get_echoes() -> Array:
	return _echoes.duplicate(true)


func set_echoes(data: Array) -> void:
	_echoes = data.duplicate(true)
	_dirty = true


# --- Saving --------------------------------------------------------------

func save_if_dirty() -> void:
	if _dirty:
		save_profile()


## Writes the profile. The previous file is kept as <file>.bak first, so a
## save cut in half still leaves the last good one.
func save_profile() -> bool:
	if FileAccess.file_exists(file_path):
		DirAccess.copy_absolute(file_path, file_path + ".bak")
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		push_warning("Profile: could not save (%s)" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(_to_dict(), "\t"))
	file.close()
	_dirty = false
	return true


## Reads the profile; falls back to the .bak, then to an empty profile.
func load_profile() -> void:
	var data: Dictionary = _read(file_path)
	if data.is_empty() and FileAccess.file_exists(file_path + ".bak"):
		data = _read(file_path + ".bak")
		if not data.is_empty():
			push_warning("Profile: main save unreadable, using the backup")
	_from_dict(data)
	_dirty = false


## Wipes all progress (Options or the debug panel) and saves.
func reset() -> void:
	_from_dict({})
	save_profile()
	profile_reset.emit()
	cores_changed.emit(_cores)


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return {}
	return _migrate(json.data as Dictionary)


## Upgrades an old save to VERSION. Add a step here whenever the format changes.
func _migrate(data: Dictionary) -> Dictionary:
	var version: int = int(data.get("version", 0))
	if version > VERSION:
		push_warning("Profile: save from a newer version (%d), reading what is known" % version)
	# version 0 -> 1: nothing to change (first format).
	if version < 2:
		ProfileRescale.to_v2(data)
	data["version"] = VERSION
	return data


func _to_dict() -> Dictionary:
	return {
		"version": VERSION,
		"stats": _stats,
		"milestones": _milestones,
		"unlocks": get_unlocks(),
		"cores": _cores,
		"missions": _missions,
		"echoes": _echoes,
	}


func _from_dict(data: Dictionary) -> void:
	_stats = {}
	var stats: Variant = data.get("stats", {})
	if stats is Dictionary:
		for key: Variant in stats:
			_stats[String(key)] = int(stats[key])
	_milestones = {}
	var milestones: Variant = data.get("milestones", {})
	if milestones is Dictionary:
		for key: Variant in milestones:
			_milestones[String(key)] = int(milestones[key])
	_unlocks = {}
	var unlocks: Variant = data.get("unlocks", [])
	if unlocks is Array:
		for id: Variant in unlocks:
			_unlocks[String(id)] = true
	_cores = maxi(0, int(data.get("cores", 0)))
	var missions: Variant = data.get("missions", {})
	_missions = (missions as Dictionary).duplicate(true) if missions is Dictionary else {}
	var echoes: Variant = data.get("echoes", [])
	_echoes = (echoes as Array).duplicate(true) if echoes is Array else []


## Shows a milestone-style notice without granting anything.
func announce(notice: MilestoneData) -> void:
	if show_notices:
		_show_notice(notice)


func _show_notice(milestone: MilestoneData) -> void:
	if _notice == null:
		_notice = MilestoneNotice.new()
		add_child(_notice)
	_notice.push(milestone)
