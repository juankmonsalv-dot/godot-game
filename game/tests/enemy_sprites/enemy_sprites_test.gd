extends SceneTree
## Hand-picked enemy sprites (issue #180): every PNG belongs to an enemy with a theme, the
## enemy shows it with the theme's ring and shoots in the theme's colour, the sniper turns
## into the Corsario on pirate floors, variants keep their aura ring and no ring is cyan.
## Run: godot --headless --path game -s res://tests/enemy_sprites/enemy_sprites_test.gd

## Hue range of the player's cyan-blue (rings and shots must stay out of it).
const PLAYER_HUES := Vector2(0.45, 0.56)

var _failed: bool = false


func _initialize() -> void:
	var scene: PackedScene = load("res://entities/enemies/enemy.tscn")
	var enemy: Enemy = scene.instantiate()
	root.add_child(enemy)
	await process_frame
	for theme: EnemyTheme in ThemeCatalog.get_themes():
		_check(not _is_cyan(theme.edge_color), "%s: cyan ring" % theme.id)
		_check(not _is_cyan(theme.projectile_color), "%s: cyan shots" % theme.id)
		_check(EnemyProjectile.warm(theme.projectile_color) == theme.projectile_color, "%s: shots get recoloured" % theme.id)
	var count: int = 0
	for stem: String in EnemySprites._stems():
		if stem.contains("_pirates"):
			continue
		count += 1
		var data: EnemyData = load("res://data/enemies/%s.tres" % stem)
		_check(data != null, "%s: no enemy for the sprite" % stem)
		if data == null:
			continue
		var theme: EnemyTheme = ThemeCatalog.get_theme(data.theme)
		_check(theme != null, "%s: no theme" % stem)
		enemy.activate(data, null, Vector2.ZERO)
		_check(enemy._art.vector == null and enemy._art.texture != null, "%s: not using its sprite" % stem)
		_check(enemy.theme == theme and enemy.shot_color == theme.projectile_color, "%s: theme colours" % stem)
		_check(_same(_ring_colour(enemy._art), theme.edge_color), "%s: ring is not the theme's" % stem)
		_check(absf(enemy._art.rect.size.x - enemy._radius * 2.0) < enemy._radius * 2.5, "%s: size off" % stem)
	_check(count >= 21, "only %d sprites" % count)
	var sniper: EnemyData = load("res://data/enemies/sniper.tres")
	var pirates: EnemyTheme = ThemeCatalog.get_theme(&"pirates")
	enemy.activate(sniper, null, Vector2.ZERO, null, 1.0, 1.0, 1.0, null, pirates)
	var corsair: Texture2D = enemy._art.texture
	_check(enemy.theme == pirates and enemy.shot_color == pirates.projectile_color, "corsair: pirate colours")
	enemy.activate(sniper, null, Vector2.ZERO, null, 1.0, 1.0, 1.0, null, ThemeCatalog.get_theme(&"titans"))
	_check(enemy.theme.id == &"order" and enemy._art.texture != corsair, "sniper: order look outside pirate floors")
	var overcharged: EnemyAffix = load("res://data/enemies/affixes/overcharged.tres")
	enemy.activate(load("res://data/enemies/turret.tres"), null, Vector2.ZERO, null, 1.0, 1.0, 1.0, overcharged)
	_check(_same(_ring_colour(enemy._art), overcharged.aura_color), "variant: aura ring")
	var titan: EnemyAffix = load("res://data/enemies/affixes/titan.tres")
	enemy.activate(load("res://data/enemies/turret.tres"), null, Vector2.ZERO, null, 1.0, 1.0, 1.0, titan)
	_check(enemy._art.rect.size.x > enemy._radius * 2.0, "titan variant: sprite grows")
	enemy.activate(load("res://data/enemies/chaser.tres"), null, Vector2.ZERO)
	_check(enemy.theme == null and enemy._art.vector != null, "chaser: still the vector design")
	print("enemy_sprites_test: ", "FAILED" if _failed else "OK")
	quit(1 if _failed else 0)


## Same colour once stored in 8 bits.
func _same(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.02


func _is_cyan(colour: Color) -> bool:
	return colour.s > 0.25 and colour.h > PLAYER_HUES.x and colour.h < PLAYER_HUES.y


## Colour of the outermost ring: first opaque pixel along the middle row.
func _ring_colour(art: PixelShipArt) -> Color:
	var image: Image = art.texture.get_image()
	var y: int = image.get_height() / 2
	for x: int in image.get_width():
		var c: Color = image.get_pixel(x, y)
		if c.a > 0.99:
			return c
	return Color.TRANSPARENT


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		print("  FAIL ", what)
