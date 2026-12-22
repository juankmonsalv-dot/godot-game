class_name CodexCatalog
extends RefCounted
## What the codex can show: every enemy, boss, item, card and ship of the game, and
## which ones the profile has seen (unlock "codex:<kind>:<id>", set by RunTracker).
## Entries are plain dictionaries: { "kind", "id", "name", "resource", "design" }.
## Contract: docs/architecture/contracts/meta.md

const ENEMY: StringName = &"enemy"
const BOSS: StringName = &"boss"
const ITEM: StringName = &"item"
const CARD: StringName = &"card"
const SHIP: StringName = &"ship"
const KINDS: Array[StringName] = [ENEMY, BOSS, ITEM, CARD, SHIP]
const ITEMS_DIR: String = "res://data/items"
const CARDS_DIR: String = "res://data/cards"
## Kills, wins, pick-ups or plays that light each of the three mastery marks.
const MASTERY: Dictionary = {
	ENEMY: [5, 20, 50],
	BOSS: [1, 3, 6],
	ITEM: [1, 5, 10],
	CARD: [5, 25, 75],
	SHIP: [1, 5, 15],
}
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


## The enemy or boss entry with this id ({} if none).
static func find(id: StringName) -> Dictionary:
	for kind: StringName in [ENEMY, BOSS]:
		for entry: Dictionary in get_entries(kind):
			if entry["id"] == id:
				return entry
	return {}


## The colour an entry is shown in: theme, rarity, card type or its own.
static func color_of(entry: Dictionary) -> Color:
	var resource: Resource = entry["resource"]
	if resource is ItemData:
		return (resource as ItemData).get_rarity_color()
	if resource is CardData:
		return CardView.type_color(resource as CardData)
	if resource is EnemyData:
		var enemy_theme: EnemyTheme = ThemeCatalog.get_theme((resource as EnemyData).theme)
		return enemy_theme.edge_color if enemy_theme != null else PixelArt.ENEMY_EDGE
	var color: Variant = resource.get(&"color")
	return color if color is Color else NeonPalette.current().primary


## How often the player beat, took, played or flew an entry.
static func uses(profile: Node, entry: Dictionary) -> int:
	if profile == null:
		return 0
	var id: StringName = entry["id"]
	match entry["kind"]:
		ENEMY:
			return int(profile.get_stat(ProfileStats.enemy_kills(id)))
		BOSS:
			return int(profile.get_stat(ProfileStats.boss(id)))
		ITEM:
			return int(profile.get_stat(ProfileStats.item_taken(id)))
		CARD:
			return int(profile.get_stat(ProfileStats.card_played(id)))
	return int(profile.get_stat(ProfileStats.ship_runs(id)))


## Mastery marks lit (0-3) for that many uses.
static func mastery(kind: StringName, count: int) -> int:
	var level: int = 0
	for goal: int in MASTERY[kind]:
		if count >= goal:
			level += 1
	return level


## A seen entry whose page has not been opened yet ("viewed:<kind>:<id>").
static func is_new(profile: Node, kind: StringName, id: StringName) -> bool:
	return profile != null and kind != SHIP and is_seen(profile, kind, id) \
			and not profile.is_unlocked("viewed:%s:%s" % [kind, id])


static func mark_viewed(profile: Node, kind: StringName, id: StringName) -> void:
	if profile != null:
		profile.unlock("viewed:%s:%s" % [kind, id])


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
		CARD:
			var cards: Array[CardData] = []
			for path: String in _resource_paths(CARDS_DIR):
				var card: CardData = load(path) as CardData
				if card != null and card.id != &"":
					cards.append(card)
			cards.sort_custom(func(a: CardData, b: CardData) -> bool:
				if a.card_type != b.card_type:
					return a.card_type < b.card_type
				return a.display_name < b.display_name if a.rarity == b.rarity else a.rarity < b.rarity)
			for card: CardData in cards:
				list.append(_entry(kind, card.id, card.display_name, card, &""))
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
