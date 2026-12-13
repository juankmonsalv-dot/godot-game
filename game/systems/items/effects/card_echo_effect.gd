class_name CardEchoEffect
extends ItemEffect
## Every `every_n`-th card played is played a second time for free.

@export var every_n: int = 3
@export var color: Color = Color(0.85, 0.5, 1.0, 1.0)


func create_node() -> ItemEffectNode:
	return CardEchoNode.new()
