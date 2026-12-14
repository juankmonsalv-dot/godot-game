class_name DecisionPool
extends Resource
## Every decision event the director may pick (game/data/decisions/decision_pool.tres).

@export var events: Array[DecisionEventData] = []


## Weighted pick among the events allowed before this floor, skipping the ones
## already seen this run. Null if nothing fits.
func pick(floor_number: int, rng: RandomNumberGenerator,
		seen_ids: Array[StringName] = []) -> DecisionEventData:
	var candidates: Array[DecisionEventData] = []
	var total: float = 0.0
	for event: DecisionEventData in events:
		if event != null and not seen_ids.has(event.id) and event.can_appear_on(floor_number):
			candidates.append(event)
			total += event.weight
	if candidates.is_empty():
		return null
	var roll: float = rng.randf() * total
	for event: DecisionEventData in candidates:
		roll -= event.weight
		if roll <= 0.0:
			return event
	return candidates.back()


func find(id: StringName) -> DecisionEventData:
	for event: DecisionEventData in events:
		if event != null and event.id == id:
			return event
	return null
