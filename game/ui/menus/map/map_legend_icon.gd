class_name MapLegendIcon
extends Control
## One map node icon for the legend (same drawing as MapView).

var type: MapNode.Type = MapNode.Type.COMBAT


func _ready() -> void:
	custom_minimum_size = Vector2(28.0, 28.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var color: Color = MapView.TYPE_COLORS.get(type, Color.WHITE)
	var center: Vector2 = size * 0.5
	draw_circle(center, 13.0, NeonPalette.current().panel)
	draw_arc(center, 13.0, 0.0, TAU, 32, color, 1.5, true)
	MapView.draw_icon(self, type, center, 8.0, color.lightened(0.2))
