class_name CodexCatalog
extends RefCounted
## What the codex can show: every enemy, boss, item and ship of the game, and
## which ones the profile has seen (unlock "codex:<kind>:<id>", set by RunTracker).
## Entries are plain dictionaries: { "kind", "id", "name", "resource", "design" }.
## Contract: docs/architecture/contracts/meta.md

const ENEMY: StringName = &"enemy"
const BOSS: StringName = &"boss"
const ITEM: StringName = &"item"
const SHIP: StringName = &"ship"
const KINDS: Array[StringName] = [ENEMY, BOSS, ITEM, SHIP]
const ITEMS_DIR: String = "res://data/items"
const SHIPS_PATH: String = "res://data/ships/ship_catalog.tres"

static var _entries: Dictionary = {}


## Unlock id that marks an entry as seen.
static func seen_id(kind: StringName, id: StringName) -> String:
	return "codex:%s:%s" % [kind, id]


## Marks an entry as seen in the profile (no-op when it already is).
static func mark_seen(profile: Node, kind: StringName, id: StringName) -> void:
	if profile != null and id != &"":
		profile.unlock(seen_id(kind, id))


## Ships are always known; the rest only once seen.
static func is_seen(profile: Node, kind: StringName, id: StringName) -> bool:
	if kind == SHIP:
		return true
	return profile != null and profile.is_unlocked(seen_id(kind, id))


## Every entry of one kind, in display order (cached).
static func get_entries(kind: StringName) -> Array[Dictionary]:
	if not _entries.has(kind):
		_entries[kind] = _build(kind)
	var list: Array[Dictionary] = []
	list.assign(_entries[kind])
	return list


## Seen entries of one kind, as Vector2i(seen, total).
static func progress(profile: Node, kind: StringName) -> Vector2i:
	var entries: Array[Dictionary] = get_entries(kind)
	var seen: int = 0
	for entry: Dictionary in entries:
		if is_seen(profile, kind, entry["id"]):
			seen += 1
	return Vector2i(seen, entries.size())


static func _build(kind: StringName) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	match kind:
		ENEMY:
			for id: StringName in ShipDesigns.ENEMY_IDS:
				var data: EnemyData = load("res://data/enemies/%s.tres" % id) as EnemyData
				if data == null:
					continue
				var design: StringName = ShipDesigns.for_enemy(data.id, data.look)
				list.append(_entry(kind, data.id, ShipDesigns.get_shape(design)["name"], data, design))
		BOSS:
			for id: StringName in ShipDesigns.BOSS_IDS:
				var boss: BossData = load("res://data/bosses/%s.tres" % id) as BossData
				if boss != null:
					list.append(_entry(kind, boss.id, boss.display_name, boss, id))
		ITEM:
			var items: Array[ItemData] = []
			for path: String in _resource_paths(ITEMS_DIR):
				var item: ItemData = load(path) as ItemData
				if item != null and item.id != &"":
					items.append(item)
			items.sort_custom(func(a: ItemData, b: ItemData) -> bool:
				return a.display_name < b.display_name if a.rarity == b.rarity else a.rarity < b.rarity)
			for item: ItemData in items:
				list.append(_entry(kind, item.id, item.display_name, item, &""))
		SHIP:
			var ships: ShipCatalog = load(SHIPS_PATH) as ShipCatalog
			if ships != null:
				for ship: ShipData in ships.ships:
					list.append(_entry(kind, ship.id, ship.display_name, ship, ship.design))
	return list


static func _entry(kind: StringName, id: StringName, name: String, resource: Resource, design: StringName) -> Dictionary:
	return {"kind": kind, "id": id, "name": name, "resource": resource, "design": design}


## .tres files in `dir` (exported games list them as .remap).
static func _resource_paths(dir: String) -> PackedStringArray:
	var paths: PackedStringArray = []
	var access: DirAccess = DirAccess.open(dir)
	if access == null:
		return paths
	for file: String in access.get_files():
		var name: String = file.trim_suffix(".remap")
		if name.ends_with(".tres"):
			paths.append(dir.path_join(name))
	paths.sort()
	return paths
