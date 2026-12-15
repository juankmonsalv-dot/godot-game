class_name ShipBody
extends Node2D
## Draws one ship design as a pixel art sprite (PixelShipArt). Drawn once: moving or turning
## the node never redraws it. Used for the player's ship.

@export var design: StringName = &"player":
	set(value):
		design = value
		queue_redraw()
## Kept for the neon look and for tools that still read it; the sprite has its own colours.
@export var color: Color = Color(0.35, 0.85, 1.0):
	set(value):
		color = value
		queue_redraw()
@export_range(4.0, 200.0) var radius: float = 14.0:
	set(value):
		radius = value
		queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	PixelShipArt.get_art(design, radius).draw(self)
