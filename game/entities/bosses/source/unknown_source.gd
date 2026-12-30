class_name UnknownSource
extends StagedBoss
## Fuente Desconocida. Replays: hammer (Forja), anchor (Corsario), litany
## (Oráculo) and blades (Doble Espejo), as magenta pictures cut in lines.

enum Replay { HAMMER, ANCHOR, LITANY, BLADES }

const GHOST := Color(1.0, 0.25, 0.94)

var antennas: Array[BossPart] = []

## Pictures on show: {art, place, angle, left, total}, global.
var _ghosts: Array[Dictionary] = []
var _ghost_arts: Dictionary = {}
var _antenna_art: PixelShipArt
var _heal: float = 0.0
var _return_left: float = 0.0
var _last: int = -1


func source_data() -> UnknownSourceData:
	return data as UnknownSourceData


func get_antennas() -> Array[BossPart]:
	return antennas.filter(func(part: BossPart) -> bool: return part.is_active)


func _build() -> void:
	super()
	_antenna_art = BossSprites.get_art(&"source_antenna", data.edge_color)
	_ghost_arts = {Replay.HAMMER: BossSprites.get_art(&"source_ghost_hammer", GHOST), Replay.ANCHOR: BossSprites.get_art(&"source_ghost_anchor", GHOST),
			Replay.LITANY: BossSprites.get_art(&"source_ghost_litany", GHOST), Replay.BLADES: BossSprites.get_art(&"source_ghost_blades", GHOST)}
	for i: int in 2:
		antennas.append(new_part(24.0, 0, _on_antenna_hit))


func _on_fight_started() -> void:
	super()
	_raise_antennas()


func _raise_antennas() -> void:
	_return_left = source_data().antenna_return
	var side: Vector2 = to_ship().orthogonal()
	for i: int in antennas.size():
		if antennas[i].is_active:
			continue
		antennas[i].top_level = true
		antennas[i].global_position = clamp_to_arena(global_position + side * source_data().antenna_distance * (1.0 if i == 0 else -1.0), 70.0)
		antennas[i].health = source_data().antenna_health
		antennas[i].set_active(true)
		NeonFx.ring(antennas[i].global_position, data.color, 50.0)


func _on_antenna_hit(antenna: BossPart, amount: int) -> void:
	antenna.health -= amount
	if antenna.health <= 0 and antenna.is_active:
		antenna.set_active(false)
		_return_left = source_data().antenna_return
		NeonFx.explosion(antenna.global_position, data.color, 34.0)


func _fight(delta: float) -> void:
	_heal_from_antennas(delta)
	for i: int in range(_ghosts.size() - 1, -1, -1):
		_ghosts[i].left -= delta
		if _ghosts[i].left <= 0.0:
			_ghosts.remove_at(i)
	if get_antennas().is_empty():
		_return_left -= delta
		if _return_left <= 0.0:
			_raise_antennas()
	super(delta)


func _heal_from_antennas(delta: float) -> void:
	_heal += source_data().antenna_heal * float(get_antennas().size()) * delta
	var whole: int = floori(_heal)
	_heal -= float(whole)
	var ceiling: int = max_health if phase == 0 else floori(float(max_health) * data.phase_thresholds[phase - 1])
	if whole > 0 and health < ceiling:
		health = mini(ceiling, health + whole)
		health_changed.emit(health, max_health)


func _next_attack() -> float:
	var length: float = _replay(_pick())
	if phase >= 2:
		after(0.45, func() -> void: _replay(_pick()))
		length += 0.45
	return length + (source_data().repeat_delay if phase >= 1 else 0.0)


## Never the same one twice in a row.
func _pick() -> int:
	var kind: int = randi() % Replay.size()
	if kind == _last:
		kind = (kind + 1) % Replay.size()
	_last = kind
	return kind


## Plays it, and from phase 2 again on the same spot, weaker.
func _replay(kind: int) -> float:
	var from: Vector2 = global_position
	var spot: Vector2 = ship_position()
	var length: float = _play(kind, from, spot, false)
	if phase >= 1:
		after(source_data().repeat_delay, func() -> void: _play(kind, from, spot, true))
	return length


func _show_ghost(kind: int, place: Vector2, angle: float, seconds: float) -> void:
	_ghosts.append({art = _ghost_arts[kind], place = place, angle = angle, left = seconds, total = seconds})


func _play(kind: int, from: Vector2, spot: Vector2, is_repeat: bool) -> float:
	var stats: UnknownSourceData = source_data()
	var way: Vector2 = from.direction_to(spot) if from != spot else Vector2.DOWN
	if not is_repeat:
		Sfx.play_at(&"source_replay", from)
	match kind:
		Replay.HAMMER:
			_show_ghost(kind, spot + Vector2(0.0, -70.0), 0.0, stats.hammer_windup)
			var radius: float = stats.hammer_radius * (0.7 if is_repeat else 1.0)
			get_hazards().add_blast(spot, radius, stats.hammer_windup, Balance.HULL_UNIT if is_repeat else 2 * Balance.HULL_UNIT, data.color,
					func(center: Vector2) -> void: fire_ring(center, 6 if is_repeat else 12, 0.0, 0.8))
			return stats.hammer_windup
		Replay.ANCHOR:
			_show_ghost(kind, from + way * 130.0, way.angle(), stats.anchor_windup)
			get_hazards().add_beam(from, from + way * 1300.0, 34.0 if is_repeat else 56.0, stats.anchor_windup, Balance.HULL_UNIT, data.color)
			return stats.anchor_windup
		Replay.LITANY:
			_show_ghost(kind, from + way * 120.0, way.angle(), 1.3)
			get_telegraph().warn_cone(from, way, 120.0, 260.0, 0.8, data.color)
			var count: int = stats.litany_count / (2 if is_repeat else 1)
			for i: int in count:
				var turn: float = (float(i) / float(count - 1) - 0.5) * deg_to_rad(120.0)
				after(0.8 + float(i) * 0.06, func() -> void: fire_bullet(global_position, way.rotated(turn)))
			return 0.8 + float(count) * 0.06
		_:
			_show_ghost(kind, from + way * 130.0, 0.0, 1.1)
			for i: int in 3:
				var blade: Vector2 = Vector2.from_angle(way.angle() + PI * 0.5 + PI * float(i) / 3.0) * 420.0
				get_hazards().add_beam(spot - blade, spot + blade, 24.0 if is_repeat else 40.0, 1.1, Balance.HULL_UNIT, data.color)
			return 1.1


func _draw_under() -> void:
	for antenna: BossPart in get_antennas():
		var at: Vector2 = antenna.global_position - global_position
		# Rings that travel to the boss: that antenna is healing it.
		draw_line(at, Vector2.ZERO, Color(data.color, 0.22), 2.0)
		draw_circle(at.lerp(Vector2.ZERO, fposmod(age * 0.7, 1.0)), 5.0, Color(1.0, 0.8, 1.0, 0.8))
		_antenna_art.draw_at(self, at, 0.0, BossSprites.tint(antenna.is_flashing()))


func _draw_over() -> void:
	for ghost: Dictionary in _ghosts:
		var t: float = ghost.left / ghost.total
		var jump: float = 7.0 if fposmod(ghost.left * 9.0, 1.0) < 0.25 else 0.0
		(ghost.art as PixelShipArt).draw_at(self, ghost.place - global_position + Vector2(jump, 0.0), ghost.angle, Color(1.0, 1.0, 1.0, 0.55 + 0.45 * (1.0 - t)))
