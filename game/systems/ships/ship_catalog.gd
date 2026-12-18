class_name ShipCatalog
extends Resource
## Every playable ship, in the order of the selection screen.

@export var ships: Array[ShipData] = []


func get_ship(ship_id: StringName) -> ShipData:
	for ship: ShipData in ships:
		if ship != null and ship.id == ship_id:
			return ship
	return null


func get_unlocked() -> Array[ShipData]:
	var result: Array[ShipData] = []
	for ship: ShipData in ships:
		if ship != null and ship.unlocked_by_default:
			result.append(ship)
	return result
