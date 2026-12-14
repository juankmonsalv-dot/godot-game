class_name ShipBody
extends Node2D
## Draws one ShipDesigns design in the neon style. Drawn once: moving or
## turning the node never redraws it. Used for the player's ship.

@export var design: StringName = &"player":
	set(value):
		design = value
		queue_redraw()
@export var color: Color = Color(0.35, 0.85, 1.0):
	set(value):
		color = value
		queue_redraw()
@export_range(4.0, 200.0) var radius: float = 14.0:
	set(value):
		radius = value
		queue_redraw()


func _draw() -> void:
	ShipArt.get_art(design, radius).draw(self, color)
