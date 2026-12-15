class_name EventPool
extends Resource
## Every event the director may pick at random (game/data/events/event_pool.tres).

@export var events: Array[EventData] = []


## Weighted pick among the events allowed on this floor; never `excluded_id`
## when something else fits. Null if nothing fits.
func pick(floor_number: int, wave: WaveData, rng: RandomNumberGenerator,
		excluded_id: StringName = &"") -> EventData:
	var candidates: Array[EventData] = []
	var total: float = 0.0
	for event: EventData in events:
		if event != null and event.id != excluded_id and event.can_appear_on(floor_number, wave):
			candidates.append(event)
			total += event.weight
	if candidates.is_empty():
		for event: EventData in events:
			if event != null and event.id == excluded_id and event.can_appear_on(floor_number, wave):
				return event
		return null
	var roll: float = rng.randf() * total
	for event: EventData in candidates:
		roll -= event.weight
		if roll <= 0.0:
			return event
	return candidates.back()


## Weighted pick that never returns an event in `excluded_ids` (the run map's
## event node leaves the merchant to the shop node). `avoid_id` is only skipped
## when something else fits. Null if nothing fits.
func pick_excluding(floor_number: int, wave: WaveData, rng: RandomNumberGenerator,
		excluded_ids: Array[StringName], avoid_id: StringName = &"") -> EventData:
	var allowed := EventPool.new()
	for event: EventData in events:
		if event != null and not excluded_ids.has(event.id):
			allowed.events.append(event)
	return allowed.pick(floor_number, wave, rng, avoid_id)


func find(id: StringName) -> EventData:
	for event: EventData in events:
		if event != null and event.id == id:
			return event
	return null
