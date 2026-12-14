class_name DecisionEventData
extends Resource
## A narrative event without action: a text and 2-4 choices whose outcomes
## change the run. Shown between floors by the DecisionDirector. New events
## are a .tres in game/data/decisions/, added to decision_pool.tres.

@export var id: StringName = &""
@export var title: String = "Evento"
@export_multiline var text: String = ""
## Title and frame color (neon).
@export var color: Color = Color(1.0, 0.3, 0.9)
@export var choices: Array[DecisionChoice] = []
## Animated scene shown behind the text (root extends DecisionIllustration,
## see ui/menus/decision/illustrations/). Empty: a generic placeholder.
@export var illustration: PackedScene

@export_group("When it appears")
## Floor about to start (the event shows right before it).
@export_range(1, 99) var min_floor: int = 2
@export_range(0, 99) var max_floor: int = 0
@export_range(0.0, 100.0) var weight: float = 1.0


func can_appear_on(floor_number: int) -> bool:
	if weight <= 0.0 or choices.is_empty() or floor_number < min_floor:
		return false
	return max_floor <= 0 or floor_number <= max_floor
