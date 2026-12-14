class_name ItemInventory
extends Node
## Items the player owns this run. Adding one applies it to the player at once.

signal item_added(item: ItemData)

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

var items: Array[ItemData] = []


func add_item(item: ItemData) -> void:
	if item == null:
		return
	if player == null:
		push_error("ItemInventory: no player assigned")
		return
	items.append(item)
	item.apply_to(player)
	for effect: ItemEffect in item.effects:
		if effect != null:
			effect.attach(self)
	item_added.emit(item)


func has_item(id: StringName) -> bool:
	for item: ItemData in items:
		if item.id == id:
			return true
	return false


## The first copy held of the item, or null.
func get_item(id: StringName) -> ItemData:
	for item: ItemData in items:
		if item.id == id:
			return item
	return null


## Copies of the item the player holds.
func count_item(id: StringName) -> int:
	var count: int = 0
	for item: ItemData in items:
		if item.id == id:
			count += 1
	return count


## Ids that cannot be offered again: items at their max_stacks.
func get_maxed_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item: ItemData in items:
		if item.max_stacks > 0 and not ids.has(item.id) and count_item(item.id) >= item.max_stacks:
			ids.append(item.id)
	return ids


## Every id held at least once (no repeats).
func get_owned_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for item: ItemData in items:
		if not ids.has(item.id):
			ids.append(item.id)
	return ids
