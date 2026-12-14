extends Node2D
## Test target that only counts the damage it receives.

var damage_taken: int = 0


func take_damage(amount: int) -> void:
	damage_taken += amount
