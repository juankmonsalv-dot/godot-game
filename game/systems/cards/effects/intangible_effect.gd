class_name IntangibleEffect
extends CardEffect
## The ship turns intangible for a few seconds: enemy bullets and bodies go
## through it and no hit lands (Player.make_intangible).

@export var seconds: float = 1.2


func apply(target: Node, buffs: StatBuffs) -> void:
	if target.has_method(&"make_intangible"):
		target.call(&"make_intangible", buffs.scaled_duration(seconds) if buffs != null else seconds)
	else:
		push_warning("IntangibleEffect: target has no make_intangible(seconds: float) method")


func get_duration() -> float:
	return seconds
