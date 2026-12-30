class_name KingDark
extends Node2D
## The night of El Rey Apagado: a dark sheet over the arena with holes of light,
## and on top of it what must always be seen (bullets, lanterns, the shade and the ship).

const FADE_TIME: float = 0.8
const REACH: float = 4000.0

var _king: EclipseKing
var _shown: float = 0.0
var _sheet := Polygon2D.new()


func setup(king: EclipseKing) -> void:
	_king = king


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sheet_material := ShaderMaterial.new()
	sheet_material.shader = preload("res://entities/bosses/king/king_dark.gdshader")
	_sheet.material = sheet_material
	_sheet.show_behind_parent = true
	_sheet.polygon = PackedVector2Array([Vector2(-REACH, -REACH), Vector2(REACH, -REACH), Vector2(REACH, REACH), Vector2(-REACH, REACH)])
	add_child(_sheet)


func _process(delta: float) -> void:
	_shown = move_toward(_shown, 1.0 if _king.is_fighting else 0.0, delta / FADE_TIME)
	var stats: EclipseKingData = _king.king_data()
	var lights: Array[Vector3] = []
	_add_light(lights, _king.global_position, stats.own_light)
	_add_light(lights, _king.ship_position(), stats.ship_light)
	for lantern: BossPart in _king.lanterns:
		if _king.is_lit(lantern):
			_add_light(lights, lantern.global_position, stats.lantern_light)
	var count: int = lights.size()
	lights.resize(8)
	var sheet_material: ShaderMaterial = _sheet.material as ShaderMaterial
	sheet_material.set_shader_parameter(&"lights", PackedVector3Array(lights))
	sheet_material.set_shader_parameter(&"light_count", count)
	var open: float = 0.45 if _king.is_open() else 1.0
	var flash: float = clampf(_king.flash_shown / 0.35, 0.0, 1.0)
	sheet_material.set_shader_parameter(&"darkness", stats.darkness * _shown * open * (1.0 - flash))
	queue_redraw()


func _add_light(lights: Array[Vector3], place: Vector2, radius: float) -> void:
	if lights.size() < 8:
		lights.append(Vector3(place.x, place.y, radius))


func _draw() -> void:
	if not _king.is_fighting:
		return
	if _king.shade != Vector2.INF:
		var radius: float = _king.king_data().shade_radius
		draw_circle(_king.shade, radius, Color(0.24, 0.18, 0.42, 0.75))
		draw_arc(_king.shade, radius, 0.0, TAU, 48, Color(0.82, 0.74, 1.0), 4.0)
	for lantern: BossPart in _king.lanterns:
		_draw_lantern(lantern)
	for node: Node in _king.get_bullets():
		var bullet: EnemyProjectile = node as EnemyProjectile
		if bullet != null and bullet.is_active:
			draw_circle(bullet.global_position, EnemyProjectile.RADIUS + 2.0, Color.WHITE)
			draw_circle(bullet.global_position, EnemyProjectile.RADIUS - 1.0, Color.BLACK)
	var flash: float = clampf(_king.flash_shown / 0.35, 0.0, 1.0)
	if flash > 0.0:
		draw_circle(_king.global_position, 1600.0, Color(1.0, 0.97, 0.88, 0.5 * flash))


func _draw_lantern(lantern: BossPart) -> void:
	var at: Vector2 = lantern.global_position.round()
	var lit: bool = _king.is_lit(lantern)
	var gold := Color(0.92, 0.82, 0.56) if lit else Color(0.55, 0.44, 0.24)
	draw_rect(Rect2(at + Vector2(-12.0, -18.0), Vector2(24.0, 36.0)), Color(0.07, 0.05, 0.03))
	draw_rect(Rect2(at + Vector2(-8.0, -13.0), Vector2(16.0, 26.0)), Color(1.0, 0.95, 0.78) if lit else Color(0.2, 0.15, 0.08))
	for bar: Rect2 in [Rect2(-14.0, -20.0, 28.0, 4.0), Rect2(-14.0, 16.0, 28.0, 4.0), Rect2(-12.0, -18.0, 3.0, 36.0), Rect2(9.0, -18.0, 3.0, 36.0), Rect2(-5.0, -26.0, 10.0, 6.0)]:
		draw_rect(Rect2(bar.position + at, bar.size), gold)
	if not lit:
		draw_arc(at, 30.0 + 3.0 * sin(_king.age * 5.0), 0.0, TAU, 32, Color(1.0, 0.85, 0.5, 0.55), 2.0)
