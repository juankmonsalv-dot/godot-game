extends FieldEvent
## "Bóveda sellada": three locks. Each opens after enough enemies die inside
## the vault's circle. All three before the wave ends = a rare item.

const TEXTURES: Array[Texture2D] = [
	preload("res://assets/textures/events/vault_0.png"), preload("res://assets/textures/events/vault_1.png"),
	preload("res://assets/textures/events/vault_2.png"), preload("res://assets/textures/events/vault_3.png"),
]
const LOCKS: int = 3
const COLOR := Color(1.0, 0.85, 0.44)
const OPEN_COLOR := Color(0.35, 0.95, 0.5)

## Juan (2026-12-22) asked for a bigger area than the mock-up.
@export var area_radius: float = 230.0
@export var kills_per_lock: int = 5
## Small waves ask for fewer: the three locks never need more than this part of the floor's enemies.
@export var max_wave_share: float = 0.55
@export var distance_from_ship: float = 420.0

var kills_needed: int = 5
var kills: int = 0
var open_locks: int = 0
var center: Vector2 = Vector2.ZERO

var _pulse: float = 0.0


func _on_event_start() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -1
	if context.wave != null:
		var share: float = float(context.wave.get_total_enemies()) * max_wave_share / float(LOCKS)
		kills_needed = clampi(floori(share), 2, kills_per_lock)
	else:
		kills_needed = kills_per_lock
	center = _pick_center()
	global_position = center
	if context.spawner != null:
		context.spawner.enemy_died.connect(_on_enemy_died)
	point_at(self, "Bóveda", COLOR)
	_update_status()


func _judge() -> bool:
	return open_locks >= LOCKS


func _on_event_process(delta: float) -> void:
	_pulse = maxf(0.0, _pulse - delta * 3.0)
	queue_redraw()


func _on_event_stop() -> void:
	if context.spawner != null and context.spawner.enemy_died.is_connected(_on_enemy_died):
		context.spawner.enemy_died.disconnect(_on_enemy_died)
	super()


## Near the ship but not on top, with the whole circle inside the arena when it fits.
func _pick_center() -> Vector2:
	var point: Vector2 = ship_position() + Vector2.from_angle(context.rng.randf() * TAU) * distance_from_ship
	if context.arena_bounds.has_area():
		var area: Rect2 = context.arena_bounds.grow(-area_radius)
		for attempt: int in 12:
			if area.has_point(point):
				break
			point = ship_position() + Vector2.from_angle(context.rng.randf() * TAU) * distance_from_ship
		point = point.clamp(area.position, area.end)
	return point


func _on_enemy_died(_data: EnemyData, at: Vector2, _killed_by_player: bool) -> void:
	if open_locks >= LOCKS or at.distance_to(center) > area_radius:
		return
	kills += 1
	_pulse = 1.0
	if kills >= kills_needed:
		kills = 0
		open_locks += 1
		play_sound(&"vault_lock", center)
		NeonFx.ring(center, OPEN_COLOR, area_radius * 0.6)
		if open_locks >= LOCKS:
			stop_pointing_at(self)
			NeonFx.explosion(center, COLOR, 40.0)
	_update_status()


func _update_status() -> void:
	if open_locks >= LOCKS:
		set_status("¡Bóveda abierta! Objeto raro asegurado")
	else:
		set_status("Cerrojos %d/%d · Destruye %d más dentro del círculo" % [open_locks, LOCKS, kills_needed - kills])


func _draw() -> void:
	var color: Color = OPEN_COLOR if open_locks >= LOCKS else COLOR
	draw_circle(Vector2.ZERO, area_radius, Color(color, 0.04 + 0.08 * _pulse))
	for i: int in 36:
		var from: float = TAU * float(i) / 36.0 + elapsed * 0.08
		draw_arc(Vector2.ZERO, area_radius, from, from + TAU / 60.0, 4, Color(color, 0.75), 2.5)
	if open_locks < LOCKS:
		draw_arc(Vector2.ZERO, 54.0, -PI * 0.5, -PI * 0.5 + TAU * float(kills) / float(kills_needed), 40, OPEN_COLOR, 4.0)
	var size: Vector2 = TEXTURES[open_locks].get_size() * PixelArt.TEXEL * (1.0 + 0.06 * _pulse)
	draw_texture_rect(TEXTURES[open_locks], Rect2(-size * 0.5, size), false)
