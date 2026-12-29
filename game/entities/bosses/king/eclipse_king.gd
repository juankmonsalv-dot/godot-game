class_name EclipseKing
extends StagedBoss
## El Rey Apagado. Lanterns are parts that any shot lights. The dark is a layer
## over the arena (KingDark) that never hides his bullets, the lanterns or the shade.

## The flash comes this long after its sound starts.
const FLASH_SOUND_LEAD: float = 1.05

var lanterns: Array[BossPart] = []
var open_left: float = 0.0
## Where the flash does not reach, while one is coming.
var shade: Vector2 = Vector2.INF
## Seconds the white of the last flash still shows.
var flash_shown: float = 0.0

var _lit: Dictionary = {}
var _leak: float = 0.0
var _dark: KingDark
var _shade_speed: Vector2 = Vector2.ZERO


func king_data() -> EclipseKingData:
	return data as EclipseKingData


func is_open() -> bool:
	return open_left > 0.0


func is_lit(lantern: BossPart) -> bool:
	return _lit.has(lantern)


func get_bullets() -> Array[Node]:
	return _projectiles.get_children() if _projectiles != null else ([] as Array[Node])


func _build() -> void:
	super()
	for i: int in king_data().lanterns:
		lanterns.append(new_part(24.0, 0, _on_lantern_hit))
	_dark = KingDark.new()
	_dark.setup(self)
	add_child(_dark)


func _on_fight_started() -> void:
	super()
	_place_lanterns()
	for lantern: BossPart in lanterns:
		lantern.set_active(true)


## Around the ship, always inside the arena.
func _place_lanterns() -> void:
	var center: Vector2 = clamp_to_arena(ship_position(), king_data().lantern_distance + 60.0)
	for i: int in lanterns.size():
		var angle: float = PI * 0.25 + TAU * float(i) / float(lanterns.size())
		lanterns[i].top_level = true
		lanterns[i].global_position = clamp_to_arena(center + Vector2.from_angle(angle) * king_data().lantern_distance, 60.0)


func _on_lantern_hit(lantern: BossPart, _amount: int) -> void:
	if is_open() or _lit.has(lantern) or not is_fighting:
		return
	_lit[lantern] = true
	NeonFx.ring(lantern.global_position, Color(1.0, 0.85, 0.5), 60.0)
	Sfx.play_at(&"king_lantern", lantern.global_position)
	if _lit.size() >= king_data().lit_to_open:
		open_left = king_data().open_time
		NeonFx.ring(global_position, Color.WHITE, 140.0)


func _on_body_hit(_part: BossPart, amount: int) -> void:
	if is_open():
		apply_damage(amount)
		return
	_leak += float(amount) * king_data().shield_leak
	var whole: int = floori(_leak)
	_leak -= float(whole)
	apply_damage(whole)


func _fight(delta: float) -> void:
	flash_shown -= delta
	if shade != Vector2.INF:
		shade = clamp_to_arena(shade + _shade_speed * delta, 60.0)
	if is_open():
		open_left -= delta
		if open_left <= 0.0:
			_lit.clear()
			_place_lanterns()
	super(delta)


func _next_attack() -> float:
	if phase == 0 or attacks % 2 == 1:
		return _rings()
	var windup: float = _flash_windup()
	_start_flash()
	if phase >= 2:
		after(windup + 0.35, _start_flash)
		return windup * 2.0 + 0.7
	return windup + 0.4


## White rings; each one covers the gaps of the one before.
func _rings() -> float:
	var stats: EclipseKingData = king_data()
	var count: int = 3 + phase
	var aim: float = to_ship().angle()
	charging = true
	get_telegraph().warn_circle(global_position, stats.body_radius + 40.0, 0.7, data.color)
	for i: int in count:
		after(0.7 + float(i) * 0.55, func() -> void:
			charging = false
			fire_ring(global_position, stats.ring_bullets, aim + PI / float(stats.ring_bullets) * float(i % 2)))
	return 0.7 + float(count) * 0.55


func _flash_windup() -> float:
	return king_data().flash_windup / sqrt(get_tempo())


## The shade shows first and near the ship: there is always time to get there.
func _start_flash() -> void:
	var windup: float = _flash_windup()
	# Never over him: of several spots, the one farthest from his body.
	shade = global_position
	var turn: float = randf() * TAU
	for i: int in 6:
		var spot: Vector2 = clamp_to_arena(ship_position() + Vector2.from_angle(turn + TAU * float(i) / 6.0) * 190.0, 120.0)
		if spot.distance_to(global_position) > shade.distance_to(global_position):
			shade = spot
		if shade.distance_to(global_position) > king_data().shade_radius + body.radius + 60.0:
			break
	_shade_speed = Vector2.from_angle(randf() * TAU) * (55.0 if phase >= 2 else 0.0)
	Sfx.play(&"king_bell")
	after(windup - FLASH_SOUND_LEAD, func() -> void: Sfx.play(&"king_flash"))
	after(windup, _flash)


func _flash() -> void:
	flash_shown = 0.35
	if ship_position().distance_to(shade) > king_data().shade_radius:
		hurt_target(king_data().flash_damage)
	shade = Vector2.INF


func _draw_over() -> void:
	if not is_open():
		draw_arc(Vector2.ZERO, body.radius + 22.0, 0.0, TAU, 56, Color(1.0, 0.92, 0.7, 0.7), 4.0)
	else:
		var left: float = open_left / king_data().open_time
		draw_arc(Vector2.ZERO, body.radius + 22.0, -PI * 0.5, -PI * 0.5 + TAU * left, 56, Color(1.0, 0.85, 0.5, 0.35), 2.0)
