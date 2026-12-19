extends Node
## Global run state: floor, money and minerals.
## Contract: docs/architecture/contracts/core.md

signal state_reset()
signal floor_changed(floor_number: int)
signal loot_changed(money: int, minerals: int)

## 1-based floor the player is on (or has just cleared).
var floor_number: int = 1
## Spent inside the run (shop, future).
var money: int = 0
## Kept for meta progression between runs (future).
var minerals: int = 0


## `first_floor` > 1 starts the run on a later stage.
func reset(first_floor: int = 1) -> void:
	floor_number = maxi(1, first_floor)
	money = 0
	minerals = 0
	state_reset.emit()
	floor_changed.emit(floor_number)
	loot_changed.emit(money, minerals)


func add_loot(money_amount: int, minerals_amount: int) -> void:
	money += money_amount
	minerals += minerals_amount
	loot_changed.emit(money, minerals)


func advance_floor() -> void:
	floor_number += 1
	floor_changed.emit(floor_number)
