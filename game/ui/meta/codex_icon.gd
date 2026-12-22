class_name CodexIcon
extends Control
## Draws one codex entry (CodexCatalog dictionary) centred in its rect: the
## pixel ship of an enemy, boss or player ship, or an item's icon in its rarity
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
	var art: PixelShipArt = PixelShipArt.get_art(design, float(ShipDesigns.get_shape(design)["radius"]))
	var boss: BossData = entry["resource"] as BossData
	var turn: float = -PI * 0.5
	if boss != null and design == &"mirror":
		art = MirrorSkin.get_art(&"player", 34.0, boss.edge_color)
	elif boss != null and BossSprites.has_sprite(design):
		art = BossSprites.get_art(design, boss.edge_color)
		# Only the ships lie on their side; the others already face the viewer.
		turn = PI * 0.5 if design == &"corsair" else 0.0
	var longest: float = maxf(art.rect.size.x, art.rect.size.y)
	var scale: float = fit * 0.82 / longest if longest > 0.0 else 1.0
	art.draw_at(self, center, turn, Color.WHITE, Vector2(scale, scale))
