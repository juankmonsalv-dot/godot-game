class_name CodexIcon
extends Control
## Draws one codex entry (CodexCatalog dictionary) centred in its rect: the
## sprite of an enemy (with its theme's ring, as in the run), boss or player ship, or an item's icon in its rarity
## mount. `seen = false` turns it into a dark silhouette.

const SILHOUETTE := Color(0.36, 0.44, 0.7, 1.0)

var entry: Dictionary = {}:
	set(value):
		entry = value
		queue_redraw()
var seen: bool = true:
	set(value):
		seen = value
		modulate = Color.WHITE if seen else SILHOUETTE
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	if entry.is_empty():
		return
	var center: Vector2 = size * 0.5
	var fit: float = minf(size.x, size.y)
	if entry["kind"] == CodexCatalog.ITEM:
		var item: ItemData = entry["resource"] as ItemData
		ItemFrame.draw_slot(self, center, fit * 0.4, item.rarity, 0.0, 1.0, 1.0, false)
		ItemIcon.draw_item(self, item, center, fit * 0.3)
		return
	var design: StringName = entry["design"]
	if design == &"" or not ShipDesigns.has_design(design):
		return
	var art: PixelShipArt = get_ship_art(entry)
	var longest: float = maxf(art.rect.size.x, art.rect.size.y)
	var scale: float = fit * 0.82 / longest if longest > 0.0 else 1.0
	art.draw_at(self, center, -PI * 0.5, Color.WHITE, Vector2(scale, scale))


## Art of an enemy, boss or ship entry, the same one the run shows.
static func get_ship_art(from: Dictionary) -> PixelShipArt:
	var enemy: EnemyData = from["resource"] as EnemyData
	if enemy != null:
		var enemy_theme: EnemyTheme = ThemeCatalog.get_theme(enemy.theme)
		var edge: Color = enemy_theme.edge_color if enemy_theme != null else PixelArt.ENEMY_EDGE
		var sprite: PixelShipArt = EnemySprites.get_art(enemy.id, &"", 1.0, edge)
		if sprite != null:
			return sprite
	var ship_design: StringName = from["design"]
	return PixelShipArt.get_art(ship_design, float(ShipDesigns.get_shape(ship_design)["radius"]))
