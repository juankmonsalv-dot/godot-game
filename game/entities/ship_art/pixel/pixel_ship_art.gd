class_name PixelShipArt
extends RefCounted
## A ship baked to a pixel art texture (PixelBaker + PixelDesigns), ready to draw at its radius.
## Shared and cached like ShipArt: one bake per design, size and outline colour.
##     var art: PixelShipArt = PixelShipArt.get_art(&"chaser", 12.0)
##     art.draw(self, alpha, core_color)   # inside _draw(); the node uses nearest filtering
##
## The texture faces +x (like the node's rotation) and turns freely at full resolution.
## Engines and state-coloured cores are drawn on top as HDR glow (the ShipArt vector pieces),
## so effects shine while the pixel art itself stays crisp.

## Hand-made sprites of playable ships (tools/ship_sprites/export_ship_sprites.py): they face +x,
## have no ring and are 1 texel = PixelArt.TEXEL at the design's base radius.
const SHIP_DIR: String = "res://assets/textures/ships"

static var _cache: Dictionary = {}

var texture: ImageTexture
## Where the texture goes, centred on the ship, in local units.
var rect: Rect2
## Turn that shows it as a portrait (codex, reports): ships lie on their side.
var portrait_angle: float = -PI * 0.5
## Vector pieces for the glowing extras (cores, engine flames).
var vector: ShipArt


## The edge is cool for the player and warm for enemies (PixelArt.edges); `mark` (variant aura)
## replaces that colour.
static func get_art(design_id: StringName, radius: float, mark: Color = Color.TRANSPARENT) -> PixelShipArt:
	var hand_made: bool = has_ship_sprite(design_id)
	var side: Color = PixelArt.PLAYER_EDGE if hand_made or design_id == &"player" else PixelArt.ENEMY_EDGE
	var key: String = "%s|%d|%s|%d" % [design_id, roundi(radius * 10.0), mark.to_html() if mark.a > 0.0 else "", PixelArt.edge_style]
	var art: PixelShipArt = _cache.get(key)
	if art == null:
		if hand_made:
			art = _from_ship_sprite(design_id, radius, mark if mark.a > 0.0 else side)
		else:
			art = PixelShipArt.new()
			art._build(design_id, radius, PixelArt.edges(side, mark))
		_cache[key] = art
	return art


## False for enemies with their own PNG (EnemySprites): the run never shows their vector design,
## so loading screens skip it.
static func needs_bake(design_id: StringName) -> bool:
	return not EnemySprites.has_sprite(design_id)


static func has_ship_sprite(design_id: StringName) -> bool:
	return ResourceLoader.exists("%s/%s.png" % [SHIP_DIR, design_id])


## The PNG of a playable ship with its ring; the engines still glow on top.
static func _from_ship_sprite(design_id: StringName, radius: float, edge: Color) -> PixelShipArt:
	var art: PixelShipArt = from_image(load_ship_image(design_id, edge), radius / float(ShipDesigns.get_shape(design_id)["radius"]))
	art.vector = ShipArt.get_art(design_id, radius)
	return art


## A PNG of SHIP_DIR (ships and their parts, like the drones) with a ring of colour `edge`.
static func load_ship_image(file_name: StringName, edge: Color) -> Image:
	var image: Image = (load("%s/%s.png" % [SHIP_DIR, file_name]) as Texture2D).get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	if PixelArt.edge_style != PixelArt.EdgeStyle.DARK:
		image = PixelBaker.add_ring(image, edge, EnemySprites.SOLID_ALPHA)
	return image


## Bakes every enemy design (and the player's) ahead of time, one per frame, so no bake stalls a
## wave. Call when a run starts; an enemy that shows up before its turn just bakes right away.
static func warm_up(tree: SceneTree) -> void:
	var ids: Array[StringName] = [&"player"]
	ids.append_array(ShipDesigns.ENEMY_IDS)
	for id: StringName in ids:
		if not needs_bake(id):
			continue
		get_art(id, ShipDesigns.get_shape(id)["radius"])
		await tree.process_frame
	await EnemySprites.warm_up(tree)


## A sprite baked from any PixelDesigns-style design (boss parts, props), cached under `key`.
## The texture covers `world_size` units; `vector` stays null (no cores or engines on top).
## `side` is its edge colour (PixelArt.ENEMY_EDGE, NEUTRAL_EDGE...); transparent = dark outline only.
static func get_custom(key: String, design: Dictionary, world_size: float, side: Color = Color.TRANSPARENT) -> PixelShipArt:
	var full_key: String = "custom|%s|%d|%s|%d" % [key, roundi(world_size * 10.0), side.to_html() if side.a > 0.0 else "", PixelArt.edge_style]
	var art: PixelShipArt = _cache.get(full_key)
	if art == null:
		art = PixelShipArt.new()
		art._bake(key, design, PixelArt.texels(world_size), PixelArt.edges(side))
		_cache[full_key] = art
	return art


## A ready-made sprite (EnemySprites' PNGs), drawn `scale` times its 1 texel = PixelArt.TEXEL size.
## Not cached here; `vector` stays null (no cores or engines on top).
static func from_image(image: Image, scale: float = 1.0) -> PixelShipArt:
	var art := PixelShipArt.new()
	art.texture = ImageTexture.create_from_image(image)
	var size: Vector2 = Vector2(image.get_size()) * PixelArt.TEXEL * scale
	art.rect = Rect2(-size * 0.5, size)
	return art


## Drops every baked texture (tests, or after editing designs).
static func clear_cache() -> void:
	_cache.clear()
	BakedSprites.clear_cache()


func _build(design_id: StringName, radius: float, edges: Array[Color]) -> void:
	_bake(design_id, PixelDesigns.get_design(design_id), PixelArt.texels(PixelDesigns.world_size(design_id, radius)), edges)
	vector = ShipArt.get_art(design_id, radius)


func _bake(key: String, design: Dictionary, texels: int, edges: Array[Color]) -> void:
	var image: Image
	if edges[0].a > 0.0:  # coloured outline: only in the edge style comparison
		image = PixelBaker.bake(design, texels, 0.0, edges[0], edges[1])
	else:
		image = BakedSprites.get_image(key, texels, PixelBaker.bake.bind(design, texels, 0.0))
		if edges[1].a > 0.0:
			image = PixelBaker.add_ring(image, edges[1])
	texture = ImageTexture.create_from_image(image)
	var size: float = image.get_width() * PixelArt.TEXEL
	rect = Rect2(Vector2(-size, -size) * 0.5, Vector2(size, size))


## Draws the ship on `canvas` (call from its _draw). `alpha` fades it; `core_color`, if not
## transparent, lights the cores in that colour (charging, hot, linked...).
func draw(canvas: CanvasItem, alpha: float = 1.0, core_color: Color = Color.TRANSPARENT, engines: bool = true) -> void:
	canvas.draw_texture_rect(texture, rect, false, Color(1.0, 1.0, 1.0, alpha))
	if vector == null:
		return
	if core_color.a > 0.0:
		vector.draw_cores(canvas, Color(core_color, core_color.a * alpha))
	if engines:
		vector.draw_engines(canvas, alpha * 0.8)


## Draws the sprite at `offset`, turned by `angle` and scaled by `scale`, tinted by `tint`
## (above 1 glows: hit flash, charging). Resets the canvas transform afterwards.
func draw_at(canvas: CanvasItem, offset: Vector2, angle: float, tint: Color = Color.WHITE, scale: Vector2 = Vector2.ONE) -> void:
	canvas.draw_set_transform(offset, angle, scale)
	canvas.draw_texture_rect(texture, rect, false, tint)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
