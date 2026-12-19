class_name DecisionPool
extends Resource
## Every decision event the director may pick (game/data/decisions/decision_pool.tres).

@export var events: Array[DecisionEventData] = []
## Event ids the profile has not unlocked yet ("event:<id>"), as StringName ->
## true: they never show up. run.gd fills it at the start of a run and empties
## it on exit; test mode leaves it empty.
var locked_ids: Dictionary = {}


## Weighted pick among the events allowed before this floor, skipping the ones
## already seen this run. Null if nothing fits. `cursed_only` keeps only
## events with a choice that can bring a curse (Ecos del abismo).
func pick(floor_number: int, rng: RandomNumberGenerator,
		seen_ids: Array[StringName] = [], cursed_only: bool = false) -> DecisionEventData:
	var candidates: Array[DecisionEventData] = []
	var total: float = 0.0
	for event: DecisionEventData in events:
		if event != null and not seen_ids.has(event.id) and not locked_ids.has(event.id) and event.can_appear_on(floor_number) \
				and (not cursed_only or has_curse_option(event)):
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


## True if some outcome of some choice gives a curse.
static func has_curse_option(event: DecisionEventData) -> bool:
	if event == null:
		return false
	for choice: DecisionChoice in event.choices:
		for outcome: DecisionOutcome in choice.outcomes:
			for condition: RunCondition in outcome.conditions:
				if condition != null and condition.is_curse:
					return true
	return false


func find(id: StringName) -> DecisionEventData:
	for event: DecisionEventData in events:
		if event != null and event.id == id:
			return event
	return null
