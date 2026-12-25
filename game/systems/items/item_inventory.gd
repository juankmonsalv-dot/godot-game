class_name ItemInventory
extends Node
## Items the player owns this run. Adding one applies it to the player at once.

signal item_added(item: ItemData)
## Duplicador: the run should let the player choose one of `choices` to double.
signal duplicate_requested(choices: Array[ItemData])
## An owned item now counts twice.
signal item_doubled(item: ItemData)

@export var player: Player
## Optional: item effects that touch cards (energy, replays) need it.
@export var card_hand: CardHand
## Optional: item effects that react to floors and kills need it.
@export var spawner: WaveSpawner
## Optional: economy effects (magnet, bounties, scrap value) need it.
@export var scrap_field: ScrapField

## Floor rewards are multiplied by these (run.gd reads them). Items change them.
var money_multiplier: float = 1.0
var minerals_multiplier: float = 1.0
## Extra random items given for free after beating a boss.
var boss_bonus_items: int = 0
## Events (run.gd reads them): added to the chance of a random event per floor,
## money multiplier when an event succeeds, money paid when one fails.
var event_chance_bonus: float = 0.0
var event_money_multiplier: float = 1.0
var failed_event_money: int = 0
## Route and shop (RouteEffect). Shop prices are multiplied by this.
var shop_price_multiplier: float = 1.0
## Shop items that cost nothing, once per stage each (Socio del mercader).
var free_shop_items_per_stage: int = 0
## Extra items to choose from on treasure nodes (run.gd reads it).
var treasure_bonus_items: int = 0
## Extra items offered after an elite node (run.gd reads it).
var elite_bonus_items: int = 0
## Extra items in every item choice after a wave (ADN titánico; run.gd reads it).
var offer_bonus_items: int = 0
## Free filler/upgrade items waiting for the end of the floor (Forja estelar;
## run_floor_end.gd gives them out).
var forged_items: int = 0

var items: Array[ItemData] = []
## Ids of items whose effect counts twice (Duplicador).
var doubled_ids: Array[StringName] = []


func add_item(item: ItemData) -> void:
	if item == null:
		return
	if player == null:
		push_error("ItemInventory: no player assigned")
		return
	items.append(item)
	_apply_unbuffed(item)
	for effect: ItemEffect in item.effects:
		if effect != null:
			effect.attach(self)
	item_added.emit(item)


## Applies an owned item a second time: stats, bullets, attachments and
## effects all count twice. It stays one item in the list.
func duplicate_item(item: ItemData) -> void:
	if item == null or player == null or not items.has(item) or doubled_ids.has(item.id):
		return
	doubled_ids.append(item.id)
	_apply_unbuffed(item)
	for effect: ItemEffect in item.effects:
		if effect != null:
			effect.attach(self)
	item_doubled.emit(item)


func is_doubled(id: StringName) -> bool:
	return doubled_ids.has(id)


## Items that can be doubled, best first: highest rarity, then the newest.
## Skips items that duplicate (no copies of the Duplicador) and doubled ones.
func get_duplicable_items(count: int) -> Array[ItemData]:
	var candidates: Array[ItemData] = []
	for i: int in range(items.size() - 1, -1, -1):
		var item: ItemData = items[i]
		if doubled_ids.has(item.id) or _duplicates(item):
			continue
		candidates.append(item)
	candidates.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.rarity > b.rarity)
	return candidates.slice(0, count)


## Called by DuplicatorEffect. Nothing happens if there is nothing to double.
func request_duplicate(count: int) -> void:
	var choices: Array[ItemData] = get_duplicable_items(count)
	if not choices.is_empty():
		duplicate_requested.emit(choices)


func _duplicates(item: ItemData) -> bool:
	for effect: ItemEffect in item.effects:
		if effect is DuplicatorEffect:
			return true
	return false


func has_item(id: StringName) -> bool:
	for item: ItemData in items:
		if item.id == id:
			return true
	return false


func get_owned_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item: ItemData in items:
		ids.append(item.id)
	return ids


## Card buffs step aside while the item applies, so its percent uses the real value.
func _apply_unbuffed(item: ItemData) -> void:
	var buffs: StatBuffs = card_hand.get_buffs() if card_hand != null else null
	if buffs != null:
		buffs.suspend()
	item.apply_to(player)
	if buffs != null:
		buffs.resume()
