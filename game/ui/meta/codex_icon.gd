class_name CodexIcon
extends Control
## Draws one codex entry (CodexCatalog dictionary) centred in its rect: the
## sprite of an enemy (with its theme's ring, as in the run), boss or player ship, or an item's icon in its rarity
## mount, or a card. `seen = false` turns it into a dark silhouette.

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
	if not entry.is_empty():
		draw_entry(self, entry, size * 0.5, minf(size.x, size.y))


## Draws an entry on any canvas, fitted in a square of side `fit`.
static func draw_entry(canvas: CanvasItem, entry: Dictionary, center: Vector2, fit: float, tint: Color = Color.WHITE) -> void:
	if entry["kind"] == CodexCatalog.ITEM:
		var item: ItemData = entry["resource"] as ItemData
		ItemFrame.draw_slot(canvas, center, fit * 0.4, item.rarity, 0.0, tint.a, 1.0, false)
		ItemIcon.draw_item(canvas, item, center, fit * 0.3)
		return
	if entry["kind"] == CodexCatalog.CARD:
		_draw_card(canvas, entry["resource"] as CardData, center, fit)
		return
	var design: StringName = entry["design"]
	if design == &"" or not ShipDesigns.has_design(design):
		return
	MetaInk.sprite(canvas, get_ship_art(entry), center, fit * 0.86, tint)


## A small punch card: clipped corner, cost pips and its own hole pattern.
static func _draw_card(canvas: CanvasItem, card: CardData, center: Vector2, fit: float) -> void:
	var color: Color = CardView.type_color(card)
	var half := Vector2(fit * 0.3, fit * 0.4)
	var cut: float = fit * 0.14
	var points := PackedVector2Array([center + Vector2(-half.x + cut, -half.y), center + Vector2(half.x, -half.y),
			center + half, center + Vector2(-half.x, half.y), center + Vector2(-half.x, -half.y + cut)])
	canvas.draw_colored_polygon(points, color.darkened(0.8))
	points.append(points[0])
	canvas.draw_polyline(points, color, maxf(1.5, fit * 0.025))
	var hole := Vector2(fit * 0.05, fit * 0.075)
	var seed_value: int = String(card.id).hash()
	for column: int in 5:
		for row: int in 4:
			var punched: bool = (seed_value >> (column * 4 + row)) & 1 == 1
			var at: Vector2 = center + Vector2((float(column) - 2.0) * fit * 0.095, (float(row) - 0.9) * fit * 0.13)
			canvas.draw_rect(Rect2(at - hole * 0.5, hole), Color(color, 1.0 if punched else 0.18))
	for pip: int in card.cost:
		canvas.draw_circle(center + Vector2(half.x - fit * 0.08 - float(pip) * fit * 0.09, -half.y + fit * 0.08), fit * 0.03, NeonPalette.current().accent)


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
	var boss: BossData = from["resource"] as BossData
	if boss != null and ship_design == &"mirror":
		return MirrorSkin.get_art(&"player", 34.0, boss.edge_color)
	if boss is EchoBossData:
		return EchoSkin.get_art(&"interceptor", 34.0, boss.edge_color, (boss as EchoBossData).look)
	if boss != null and BossSprites.has_sprite(ship_design):
		var boss_art: PixelShipArt = BossSprites.get_art(ship_design, boss.edge_color)
		# Only the ships lie on their side; the others already face the viewer.
		boss_art.portrait_angle = PI * 0.5 if ship_design == &"corsair" else 0.0
		return boss_art
	return PixelShipArt.get_art(ship_design, float(ShipDesigns.get_shape(ship_design)["radius"]))
