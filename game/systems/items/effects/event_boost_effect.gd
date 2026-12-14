class_name EventBoostEffect
extends ItemEffect
## Changes how events go for the run (Radar de largo alcance, Seguro).
## run.gd reads the ItemInventory fields every floor.

## Added to the chance that a floor gets a random event (0.25 = +25 points).
@export var event_chance_bonus: float = 0.0
## Money of the floor reward when the floor's event succeeds.
@export var event_money_multiplier: float = 1.0
## Money paid when the floor's event fails.
@export var failed_event_money: int = 0


func attach(inventory: ItemInventory) -> void:
	inventory.event_chance_bonus += event_chance_bonus
	inventory.event_money_multiplier *= event_money_multiplier
	inventory.failed_event_money += failed_event_money
