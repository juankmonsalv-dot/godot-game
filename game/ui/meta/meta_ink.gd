class_name MetaInk
extends RefCounted
## Shared drawing for the codex and the end-of-run report: pixel text, LED
## bars, sprites fitted to a size, light cones and backdrop scenes. Static; the
## canvas is whatever Control is drawing.

const Scenes = preload("res://systems/visual/pixel_backdrop/backdrop_scenes.gd")
const BackdropArt = preload("res://systems/visual/pixel_backdrop/pixel_backdrop_art.gd")
const LED_STEP: float = 9.0
const STAR_COUNT: int = 380

## Threats that are not in the codex (HitSource): their name and sprite.
const HAZARD_NAMES: Dictionary = {
	HitSource.METEOR: "Meteorito", HitSource.CARGO_TRAIN: "Tren de carga", HitSource.FRIGATE: "Fragata",
	HitSource.BLACK_HOLE: "Agujero negro",
}
const HAZARD_SPRITES: Dictionary = {
	HitSource.CARGO_TRAIN: preload("res://assets/textures/events/locomotive.png"),
	HitSource.FRIGATE: preload("res://assets/textures/events/frigate_hull.png"),
}

static var _textures: Dictionary = {}


## Draws one line at the baseline `at`; returns its width.
static func text(canvas: Control, at: Vector2, line: String, font_size: int, color: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var font: Font = canvas.get_theme_default_font()
	var width: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var x: float = at.x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		x -= width * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		x -= width
	canvas.draw_string(font, Vector2(x, at.y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	return width


## Like text(), but shrinks the font until the line fits in `max_width`.
static func text_fit(canvas: Control, at: Vector2, line: String, font_size: int, color: Color, max_width: float,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var font: Font = canvas.get_theme_default_font()
	var width: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	if width > max_width:
		font_size = maxi(12, floori(font_size * max_width / width))
	return text(canvas, at, line, font_size, color, align)


## Wrapped text; returns its height.
static func paragraph(canvas: Control, at: Vector2, body: String, font_size: int, color: Color, width: float,
		max_lines: int = -1) -> float:
	var font: Font = canvas.get_theme_default_font()
	canvas.draw_multiline_string(font, at, body, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, max_lines, color)
	return font.get_multiline_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, max_lines).y


## A row of LED blocks lit up to `ratio` (0..1).
static func leds(canvas: CanvasItem, rect: Rect2, ratio: float, color: Color, step: float = LED_STEP) -> void:
	var count: int = maxi(1, floori(rect.size.x / step))
	var lit: int = roundi(float(count) * clampf(ratio, 0.0, 1.0))
	for i: int in count:
		canvas.draw_rect(Rect2(rect.position.x + float(i) * step, rect.position.y, step - 3.0, rect.size.y),
				Color(color, 0.9 if i < lit else 0.12))


## Draws `art` centred on `at` so its longest side measures `pixels`.
static func sprite(canvas: CanvasItem, art: PixelShipArt, at: Vector2, pixels: float, tint: Color = Color.WHITE,
		angle: float = NAN) -> void:
	if art == null:
		return
	if is_nan(angle):
		angle = art.portrait_angle
	var longest: float = maxf(art.rect.size.x, art.rect.size.y)
	var scale: float = pixels / longest if longest > 0.0 else 1.0
	art.draw_at(canvas, at, angle, tint, Vector2(scale, scale))


## A projector's light: `base` is the emitter on the floor.
static func cone(canvas: CanvasItem, base: Vector2, width: float, height: float, color: Color) -> void:
	for i: int in 8:
		var k: float = 1.0 - float(i) * 0.1
		canvas.draw_colored_polygon(PackedVector2Array([
			base + Vector2(-width * 0.28 * k, 0.0), base + Vector2(width * 0.28 * k, 0.0),
			base + Vector2(width * 0.5 * k, -height), base + Vector2(-width * 0.5 * k, -height),
		]), Color(color, 0.022))
	for i: int in 3:
		var radius: float = width * (0.3 - float(i) * 0.07)
		var points := PackedVector2Array()
		for p: int in 41:
			var a: float = TAU * float(p) / 40.0
			points.append(base + Vector2(cos(a) * radius, sin(a) * radius * 0.22))
		canvas.draw_polyline(points, Color(color, 0.8 - float(i) * 0.2), 2.0)


## A still backdrop scene (BackdropScenes) filling `area`, darkened by `dim`.
static func backdrop(canvas: CanvasItem, area: Rect2, scene: StringName, zoom: float = 2.0, dim: float = 0.6) -> void:
	var data: Dictionary = Scenes.SCENES[scene]
	canvas.draw_rect(area, Color(data["sky"][1]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in STAR_COUNT:
		var at := (area.position + Vector2(rng.randf(), rng.randf()) * area.size).snapped(Vector2(2.0, 2.0))
		var side: float = 2.0 if rng.randf() < 0.85 else 4.0
		canvas.draw_rect(Rect2(at, Vector2(side, side)), Color(0.8, 0.88, 1.0, rng.randf_range(0.1, 0.6)))
	for layer: Dictionary in data["layers"]:
		var path: String = "res://assets/textures/backdrops/%s.png" % layer["texture"]
		if not _textures.has(path):
			_textures[path] = load(path)  # kept: a texture freed right after _draw() shows white
		var texture: Texture2D = _textures[path]
		var size: Vector2 = Vector2(texture.get_size()) * zoom
		var at: Vector2 = (area.get_center() + Vector2(layer["at"]) * zoom - size * 0.5).round()
		canvas.draw_texture_rect(texture, Rect2(at, size), false, Color(dim, dim, dim))


## 48320 -> "48 320".
static func number(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	while digits.length() > 3:
		out = " " + digits.right(3) + out
		digits = digits.left(-3)
	return ("-" if value < 0 else "") + digits + out


## Seconds -> "1:42".
static func clock(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]


## Name, art and colour of an enemy, boss or hazard id (see HitSource).
static func threat_name(id: StringName) -> String:
	if HAZARD_NAMES.has(id):
		return HAZARD_NAMES[id]
	var entry: Dictionary = CodexCatalog.find(id)
	return entry["name"] if not entry.is_empty() else "Causa desconocida"


static func threat_art(id: StringName) -> PixelShipArt:
	if id == HitSource.METEOR:
		if not _textures.has(id):
			_textures[id] = PixelShipArt.from_image(meteor_image())
		return _textures[id]
	if id == HitSource.BLACK_HOLE:
		if not _textures.has(id):
			_textures[id] = PixelShipArt.from_image(_black_hole_image())
		return _textures[id]
	if HAZARD_SPRITES.has(id):
		if not _textures.has(id):
			_textures[id] = PixelShipArt.from_image((HAZARD_SPRITES[id] as Texture2D).get_image())
		return _textures[id]
	var entry: Dictionary = CodexCatalog.find(id)
	return CodexIcon.get_ship_art(entry) if not entry.is_empty() else null


## The big burning rock of the report (from its PNG: baking it takes 0.1 s).
static func meteor_image() -> Image:
	return BakedSprites.get_image("report_meteor", 64, BackdropArt.rock.bind(BackdropArt.ROCK_EMBER, 64, 5))


## A black disc in a violet ring, with a tilted band of light across it.
static func _black_hole_image() -> Image:
	const SIZE: int = 64
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y: int in SIZE:
		for x: int in SIZE:
			var at := Vector2(float(x) + 0.5, float(y) + 0.5) - Vector2(SIZE, SIZE) * 0.5
			var distance: float = at.length()
			var tilted: Vector2 = at.rotated(0.35)
			var disc: float = Vector2(tilted.x, tilted.y * 4.0).length()
			var in_front: bool = tilted.y > 0.0
			if disc > 18.0 and disc < 31.0 and (in_front or distance > 17.0):
				image.set_pixel(x, y, Color("#fff0ff") if disc < 23.0 else (Color("#d987ff") if disc < 27.0 else Color("#7a2fc0")))
			elif distance < 14.0:
				image.set_pixel(x, y, Color("#05020a"))
			elif distance < 17.0:
				image.set_pixel(x, y, Color("#f0c8ff") if distance < 15.5 else Color("#a24be8"))
	return image


static func threat_color(id: StringName) -> Color:
	var entry: Dictionary = CodexCatalog.find(id)
	return CodexCatalog.color_of(entry) if not entry.is_empty() else NeonPalette.current().danger


## Colour of a floor of the telemetry: its theme, a boss, or a stop without fights.
static func floor_color(theme_id: StringName) -> Color:
	if String(theme_id).begins_with("boss:"):
		return NeonPalette.current().secondary
	var enemy_theme: EnemyTheme = ThemeCatalog.get_theme(theme_id)
	return enemy_theme.edge_color if enemy_theme != null else NeonPalette.current().primary
