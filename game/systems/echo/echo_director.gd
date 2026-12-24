class_name EchoDirector
extends Node
## El Eco in a run: keeps the build when the run is won, puts a saved one among
## the bosses of its floor, and changes the loot of a beaten Echo for its items.
## The run creates it and calls setup().

## Floors whose boss can be an Echo. Not the last one: winning there ends the
## run and its item would be lost.
const FLOORS: Array[int] = [14]
## Most items to choose from after beating an Echo.
const LOOT_CHOICES: int = 4

var _profile: Node
var _tracker: RunTracker
var _player: Player
var _inventory: ItemInventory
var _item_offer: ItemOffer
var _rng: RandomNumberGenerator
## Build of the Echo on the field (or just beaten).
var _build: EchoBuild


func setup(tracker: RunTracker, player: Player, inventory: ItemInventory, spawner: WaveSpawner, item_offer: ItemOffer,
		rng: RandomNumberGenerator) -> void:
	_profile = get_node_or_null(^"/root/Profile")
	_tracker = tracker
	_player = player
	_inventory = inventory
	_item_offer = item_offer
	_rng = rng
	if tracker != null:
		tracker.run_won.connect(_on_run_won)
	spawner.boss_spawned.connect(_on_boss_spawned)
	spawner.boss_defeated.connect(_on_boss_defeated)


## `floors` with a saved Echo among the bosses of FLOORS (copies: the floor
## resources are shared). The same list when no Echo is waiting.
func add_to_floors(floors: Array[WaveData]) -> Array[WaveData]:
	var echo: EchoBossData = EchoVault.roll_boss(_profile, _rng)
	if echo == null:
		return floors
	var result: Array[WaveData] = floors.duplicate()
	for number: int in FLOORS:
		if number > result.size() or not result[number - 1].has_boss():
			continue
		var wave: WaveData = result[number - 1].duplicate() as WaveData
		wave.boss_options = wave.boss_options.duplicate()
		wave.boss_options.append(echo)
		result[number - 1] = wave
	return result


func _on_run_won() -> void:
	var game: Node = get_node_or_null(^"/root/Game")
	var ship: ShipData = game.get(&"selected_ship") as ShipData if game != null else null
	var build: EchoBuild = EchoBuild.capture(ship, _player, _inventory.get_owned_ids())
	if ship == null or not EchoVault.save_echo(_profile, build):
		return
	var notice := MilestoneData.new()
	notice.title = "Eco guardado: %s" % build.ship_name
	notice.description = "Tu nave volverá como jefe en otra partida. Potencia %d de %d." % [build.get_level(), EchoBuild.MAX_LEVEL]
	_profile.call(&"announce", notice)


func _on_boss_spawned(boss: Boss) -> void:
	if boss is EchoBoss:  # its partner (WaveData.partner_boss) may come after it
		_build = (boss as EchoBoss).build


func _on_boss_defeated(data: BossData, _position: Vector2) -> void:
	var echo: EchoBossData = data as EchoBossData
	if echo == null or _build == null:
		return
	if echo.build != null:  # the Test panel's Echo is a copy of the current ship
		EchoVault.remove_echo(_profile, _build.ship_id)
	_item_offer.replace_next(_pick_loot, "Eco vencido: quédate con uno de sus objetos")


## Its rarest items the ship does not have yet.
func _pick_loot() -> Array[ItemData]:
	var owned: Array[StringName] = _inventory.get_owned_ids()
	var items: Array[ItemData] = _build.get_items().filter(func(item: ItemData) -> bool: return not owned.has(item.id))
	return items.slice(0, LOOT_CHOICES)
