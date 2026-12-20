class_name EnemySprites
extends RefCounted
## Hand-picked enemy sprites (Juan, 2026-12-20, theme catalog): PNGs in
## assets/textures/enemies/, made by tools/enemy_sprites/export_enemy_sprites.py.
##     <enemy_id>.png          the enemy's own sprite (its EnemyData.theme)
##     <enemy_id>_<theme>.png  the look it takes on floors of that theme (sniper_pirates)
## The PNGs face +x, have a dark outline and no ring, and are 1 texel = PixelArt.TEXEL at the
## enemy's base radius (same size on screen as the vector design they replace; hitboxes unchanged).
## The ring is added here in the theme's (or the variant's) colour.
##     var art: PixelShipArt = EnemySprites.get_art(&"turret", &"", 1.0, theme.edge_color)

const DIR: String = "res://assets/textures/enemies"
## Pixels at least this opaque get the ring around them (soft nebula halos sit under it).
const SOLID_ALPHA: float = 0.99

static var _cache: Dictionary = {}


## Path of the sprite of `enemy_id` (`skin` = a theme id for its alternative look, or empty).
static func path_for(enemy_id: StringName, skin: StringName = &"") -> String:
	if skin == &"":
		return "%s/%s.png" % [DIR, enemy_id]
	return "%s/%s_%s.png" % [DIR, enemy_id, skin]


static func has_sprite(enemy_id: StringName, skin: StringName = &"") -> bool:
	return ResourceLoader.exists(path_for(enemy_id, skin))


## The sprite of `enemy_id` drawn `scale` times its base size (variants are bigger), with a ring
## of colour `edge` (transparent = outline only). Null when the enemy has no hand-picked sprite.
static func get_art(enemy_id: StringName, skin: StringName, scale: float, edge: Color) -> PixelShipArt:
	var key: String = "%s|%s|%d|%s|%d" % [enemy_id, skin, roundi(scale * 100.0), edge.to_html(), PixelArt.edge_style]
	var art: PixelShipArt = _cache.get(key)
	if art != null:
		return art
	var path: String = path_for(enemy_id, skin)
	if not ResourceLoader.exists(path):
		return null
	var image: Image = (load(path) as Texture2D).get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	if edge.a > 0.0 and PixelArt.edge_style != PixelArt.EdgeStyle.DARK:
		image = PixelBaker.add_ring(image, edge, SOLID_ALPHA)
	art = PixelShipArt.from_image(image, scale)
	_cache[key] = art
	return art


## Every sprite file with the ring of its theme, a few per frame (start of a run).
static func warm_up(tree: SceneTree) -> void:
	for stem: String in _stems():
		var enemy_id: StringName = StringName(stem)
		var skin: StringName = &""
		var data_path: String = "res://data/enemies/%s.tres" % stem
		if not ResourceLoader.exists(data_path) and stem.contains("_"):
			var cut: int = stem.rfind("_")
			enemy_id = StringName(stem.left(cut))
			skin = StringName(stem.substr(cut + 1))
			data_path = "res://data/enemies/%s.tres" % enemy_id
		if not ResourceLoader.exists(data_path):
			continue
		var data: EnemyData = load(data_path) as EnemyData
		var theme: EnemyTheme = ThemeCatalog.get_theme(skin if skin != &"" else data.theme)
		get_art(enemy_id, skin, 1.0, theme.edge_color if theme != null else PixelArt.ENEMY_EDGE)
		if tree != null:
			await tree.process_frame


## File names (no extension) of the sprites; exports only list the .import files.
static func _stems() -> PackedStringArray:
	var stems := PackedStringArray()
	for file: String in DirAccess.get_files_at(DIR):
		var name: String = file.trim_suffix(".import")
		if name.ends_with(".png") and not stems.has(name.get_basename()):
			stems.append(name.get_basename())
	return stems


static func clear_cache() -> void:
	_cache.clear()
