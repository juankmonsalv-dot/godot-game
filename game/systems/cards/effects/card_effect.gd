class_name CardEffect
extends Resource
## Base class for what a card does. Subclasses override apply().


func apply(_target: Node, _buffs: StatBuffs) -> void:
	push_warning("CardEffect.apply() not implemented in %s" % resource_path)
