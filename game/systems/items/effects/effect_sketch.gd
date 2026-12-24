class_name EffectSketch
extends Node2D
## Canvas in global coordinates for item effects: calls `painter(self)` every
## frame. ItemEffectNode.add_sketch() makes one and frees it with the effect.

var painter: Callable


func _init() -> void:
	top_level = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if painter.is_valid():
		painter.call(self)
