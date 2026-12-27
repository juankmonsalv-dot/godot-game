class_name Minimap
extends Control
## Radar in the top right corner: the arena as a square, the ship, every enemy
## as a dot and the route portals. One node that draws arrays; refreshed a few
## times per second so it costs almost nothing.

const REFRESH_TIME: float = 0.1
const MAP_SIZE: float = 168.0
const ENEMY_COLOR := Color(1.0, 0.25, 0.25)

## Elite floor: enemies with a variant are drawn as skulls.
var elite_floor: bool = false

var _player: Node2D
var _spawner: WaveSpawner
var _arena: Arena
var _route: RouteDirector
var _timer: float = 0.0


func bind(player: Node2D, spawner: WaveSpawner, arena: Arena, route: RouteDirector) -> void:
	_player = player
	_spawner = spawner
	_arena = arena
	_route = route
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -MAP_SIZE - 16.0
	offset_right = -16.0
	offset_top = 16.0
	offset_bottom = 16.0 + MAP_SIZE


func _process(delta: float) -> void:
	_timer += delta
	if _timer >= REFRESH_TIME:
		_timer = 0.0
		queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, Vector2(MAP_SIZE, MAP_SIZE))
	draw_rect(rect, Color(0.02, 0.04, 0.08, 0.6))
	draw_rect(rect, Color(0.4, 0.8, 1.0, 0.5), false, 1.5)
	if _arena == null or _spawner == null:
		return
	var bounds: Rect2 = _arena.get_bounds()
	for indicator: Node in get_tree().get_nodes_in_group(OffscreenIndicator.GROUP):
		var poi := indicator as OffscreenIndicator
		if poi != null and is_instance_valid(poi.target):
			_draw_poi(_to_map(poi.target.global_position, bounds), poi.color, poi.label)
	for enemy: Enemy in _spawner.get_active_enemies():
		var p: Vector2 = _to_map(enemy.global_position, bounds)
		if enemy.affix == null:
			NeonFxTextures.draw_disc(self, p, 2.0, ENEMY_COLOR)
		elif elite_floor:
			_draw_skull(p, enemy.affix.aura_color)
		else:
			var c: Color = enemy.affix.aura_color
			draw_colored_polygon(PackedVector2Array([
				p + Vector2(0.0, -3.5), p + Vector2(3.5, 0.0), p + Vector2(0.0, 3.5), p + Vector2(-3.5, 0.0),
			]), c)
	for boss: Boss in _spawner.get_bosses():
		for point: Vector2 in boss.get_map_positions():
			_draw_skull(_to_map(point, bounds), Color(1.0, 0.8, 0.2), 1.6)
	if _player != null:
		NeonFxTextures.draw_disc(self, _to_map(_player.global_position, bounds), 3.0, Color.WHITE)


## Special things: portal = square, signal = ring, item = star, others = triangle.
func _draw_poi(p: Vector2, color: Color, kind: String) -> void:
	match kind:
		"Portal":
			draw_rect(Rect2(p - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), color, false, 2.0)
			draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), color)
		"Señal":
			draw_arc(p, 4.0, 0.0, TAU, 12, color, 1.5)
			NeonFxTextures.draw_disc(self, p, 1.2, color)
		"Objeto":
			draw_line(p + Vector2(-4.5, 0.0), p + Vector2(4.5, 0.0), color, 1.5)
			draw_line(p + Vector2(0.0, -4.5), p + Vector2(0.0, 4.5), color, 1.5)
			NeonFxTextures.draw_disc(self, p, 2.0, color)
		_:
			draw_colored_polygon(PackedVector2Array([
				p + Vector2(0.0, -5.0), p + Vector2(4.5, 3.5), p + Vector2(-4.5, 3.5)]), color)


## Skull: round head, two dark eyes and a jaw.
func _draw_skull(p: Vector2, color: Color, scale_factor: float = 1.0) -> void:
	var s: float = scale_factor
	NeonFxTextures.draw_disc(self, p + Vector2(0.0, -1.0) * s, 3.5 * s, color)
	draw_rect(Rect2(p + Vector2(-2.0, 1.5) * s, Vector2(4.0, 3.0) * s), color)
	NeonFxTextures.draw_disc(self, p + Vector2(-1.4, -1.2) * s, 0.9 * s, Color.BLACK)
	NeonFxTextures.draw_disc(self, p + Vector2(1.4, -1.2) * s, 0.9 * s, Color.BLACK)


func _to_map(world: Vector2, bounds: Rect2) -> Vector2:
	var t: Vector2 = (world - bounds.position) / bounds.size
	return t.clamp(Vector2.ZERO, Vector2.ONE) * MAP_SIZE
