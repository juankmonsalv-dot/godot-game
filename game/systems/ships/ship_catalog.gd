class_name ShipCatalog
extends Resource
## Every playable ship, in the order of the selection screen.

@export var ships: Array[ShipData] = []


func get_ship(ship_id: StringName) -> ShipData:
	for ship: ShipData in ships:
		if ship != null and ship.id == ship_id:
			return ship
	return null


## Ships the pilot can fly. `profile` = the Profile autoload (null = no meta
## locks); `all_open` (test mode) ignores milestone locks.
func get_unlocked(profile: Node = null, all_open: bool = false) -> Array[ShipData]:
	var result: Array[ShipData] = []
	for ship: ShipData in ships:
		if is_open(ship, profile, all_open):
			result.append(ship)
	return result


## True if the ship can be picked: unlocked_by_default and no milestone still
## has to give "ship:<id>".
static func is_open(ship: ShipData, profile: Node, all_open: bool = false) -> bool:
	if ship == null or not ship.unlocked_by_default:
		return false
	if all_open or profile == null:
		return true
	return not profile.call(&"get_locked_ids", "ship:").has(ship.id)
