class_name DecisionChoice
extends Resource
## One button of a decision event. The costs are paid before the outcome and
## the button is disabled when the player cannot pay them.

@export var label: String = "Irse"
## What the player knows before choosing (risks, prices). Spanish.
@export var hint: String = ""
@export var money_cost: int = 0
## The ship must keep at least 1 max hull after paying.
@export var max_hull_cost: int = 0
## Disabled below this much money (gambling everything needs something to bet).
@export var min_money: int = 0
@export var outcomes: Array[DecisionOutcome] = []


func pick_outcome(rng: RandomNumberGenerator) -> DecisionOutcome:
	var total: float = 0.0
	for outcome: DecisionOutcome in outcomes:
		if outcome != null:
			total += outcome.weight
	if total <= 0.0:
		return null
	var roll: float = rng.randf() * total
	for outcome: DecisionOutcome in outcomes:
		if outcome == null:
			continue
		roll -= outcome.weight
		if roll <= 0.0:
			return outcome
	return outcomes.back()


## Empty when the player can take it, otherwise why not (shown on the button).
func get_block_reason(money: int, max_hull: int) -> String:
	if money < maxi(money_cost, min_money):
		return "Dinero insuficiente"
	if max_hull_cost > 0 and max_hull <= max_hull_cost:
		return "Casco insuficiente"
	return ""
