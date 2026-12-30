class_name Ringmaster
extends StagedBoss
## El Maestro de Pista. Juggling: balls whose whole path, bounces included, is
## drawn first. Balloons: prizes, and bombs that shake. Spotlights: if one
## catches the ship, the cannon fires there.

const BALL_COLORS: Array[Color] = [Color(1.0, 0.18, 0.42), Color(1.0, 0.86, 0.35), Color(0.95, 0.92, 0.85)]
const WALLS: int = 1 << 4

## Balls: {path, along, left (seconds until it leaves), hit}. Global.
var balls: Array[Dictionary] = []
var balloons: Array[BossPart] = []
## Spotlights: {place, blind (seconds until it can catch again)}. Global.
var spotlights: Array[Dictionary] = []

var _bombs: Dictionary = {}
var _balloon_left: Dictionary = {}
var _spot_left: float = 0.0


func ringmaster_data() -> RingmasterData:
	return data as RingmasterData


func get_balloons() -> Array[BossPart]:
	return balloons.filter(func(part: BossPart) -> bool: return part.is_active)


func is_bomb(balloon: BossPart) -> bool:
	return _bombs.has(balloon)


func _build() -> void:
	super()
	for i: int in ringmaster_data().balloons * 2:
		var part: BossPart = new_part(22.0, 0, _on_balloon_hit)
		part.top_level = true
		balloons.append(part)


## One more act every phase.
func _next_attack() -> float:
	match attacks % (phase + 1):
		1:
			return _balloons()
		2:
			return _spotlights()
	return _juggle()


func _juggle() -> float:
	var stats: RingmasterData = ringmaster_data()
	var count: int = stats.balls + phase
	var aim: Vector2 = to_ship()
	charging = true
	Sfx.play_at(&"ringmaster_juggle", global_position)
	for i: int in count:
		var way: Vector2 = aim.rotated((float(i) - float(count - 1) * 0.5) * 0.5)
		balls.append({path = _bounce_path(global_position, way), along = 0.0, left = stats.ball_windup + float(i) * 0.16, hit = false})
	after(stats.ball_windup, func() -> void: charging = false)
	return stats.ball_windup + 1.2


## The corners of the path against the real walls and rocks.
func _bounce_path(from: Vector2, way: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array([from])
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	for i: int in ringmaster_data().ball_bounces + 1:
		var query := PhysicsRayQueryParameters2D.create(from, from + way * 3000.0, WALLS)
		var wall: Dictionary = space.intersect_ray(query)
		var normal: Vector2 = wall.get("normal", Vector2.ZERO)
		var end: Vector2 = wall.get("position", from + way * 900.0)
		if normal == Vector2.ZERO:
			path.append(end)
			break
		end += normal * ringmaster_data().ball_radius
		path.append(end)
		from = end
		way = way.bounce(normal)
	return path


func _balloons() -> float:
	var stats: RingmasterData = ringmaster_data()
	var turn: float = randf() * TAU
	for i: int in stats.balloons:
		var free: Array[BossPart] = balloons.filter(func(part: BossPart) -> bool: return not part.is_active)
		if free.is_empty():
			break
		var part: BossPart = free[0]
		part.global_position = clamp_to_arena(ship_position() + Vector2.from_angle(turn + TAU * float(i) / float(stats.balloons)) * 260.0, 50.0)
		part.health = 1
		part.set_active(true)
		_balloon_left[part] = stats.balloon_time
		if i < stats.bombs:
			_bombs[part] = true
	Sfx.play_at(&"ringmaster_balloon", global_position)
	return 1.5


func _on_balloon_hit(part: BossPart, _amount: int) -> void:
	if not part.is_active:
		return
	var bomb: bool = is_bomb(part)
	_remove_balloon(part)
	if bomb:
		get_hazards().add_blast(part.global_position, ringmaster_data().bomb_radius, 0.45, Balance.HULL_UNIT, data.color)
		return
	NeonFx.ring(part.global_position, Color(1.0, 0.86, 0.35), 46.0)
	var hand: CardHand = get_tree().get_first_node_in_group(&"card_hand") as CardHand
	if hand != null:
		hand.add_energy(ringmaster_data().prize_energy)


func _remove_balloon(part: BossPart) -> void:
	part.set_active(false)
	_bombs.erase(part)
	_balloon_left.erase(part)


func _spotlights() -> float:
	var stats: RingmasterData = ringmaster_data()
	_spot_left = stats.spotlight_time
	spotlights.clear()
	var side: Vector2 = to_ship().orthogonal()
	for i: int in stats.spotlights:
		# They start far enough to be seen coming; the first second they are blind.
		spotlights.append({place = clamp_to_arena(ship_position() + side * (330.0 if i % 2 == 0 else -330.0), 40.0), blind = 1.0})
	return 1.5


func _fight(delta: float) -> void:
	super(delta)
	if not is_fighting:
		return
	_update_balls(delta)
	_update_spotlights(delta)
	for part: BossPart in _balloon_left.keys():
		_balloon_left[part] -= delta
		part.global_position.y -= 14.0 * delta
		# Bombs go off on their own when the ship comes near; prizes just leave.
		if is_bomb(part) and part.global_position.distance_to(ship_position()) < 48.0:
			_on_balloon_hit(part, 1)
		elif _balloon_left[part] <= 0.0:
			_remove_balloon(part)


func _update_balls(delta: float) -> void:
	for i: int in range(balls.size() - 1, -1, -1):
		var ball: Dictionary = balls[i]
		if ball.left > 0.0:
			ball.left -= delta
			continue
		ball.along += ringmaster_data().ball_speed * delta
		var place: Vector2 = place_on(ball.path, ball.along)
		if not ball.hit and place.distance_to(ship_position()) < ringmaster_data().ball_radius + 14.0:
			ball.hit = true
			hurt_target(Balance.HULL_UNIT)
		if place == (ball.path as PackedVector2Array)[-1]:
			NeonFx.hit(place, data.color, Vector2.UP)
			balls.remove_at(i)


## Point at `along` pixels from the start of the path.
static func place_on(path: PackedVector2Array, along: float) -> Vector2:
	for i: int in path.size() - 1:
		var length: float = path[i].distance_to(path[i + 1])
		if along < length:
			return path[i].move_toward(path[i + 1], along)
		along -= length
	return path[-1]


func _update_spotlights(delta: float) -> void:
	_spot_left -= delta
	if _spot_left <= 0.0:
		spotlights.clear()
	for i: int in spotlights.size():
		var light: Dictionary = spotlights[i]
		light.blind -= delta
		var goal: Vector2 = ship_position() + Vector2.from_angle(age * 0.9 + PI * float(i)) * 70.0
		light.place = (light.place as Vector2).move_toward(goal, ringmaster_data().spotlight_speed * delta)
		if light.blind <= 0.0 and (light.place as Vector2).distance_to(ship_position()) < ringmaster_data().spotlight_radius:
			light.blind = 2.2
			Sfx.play_at(&"ringmaster_cannon", global_position)
			get_hazards().add_blast(ship_position(), 95.0, 0.85, Balance.HULL_UNIT, data.color)


func _on_defeated() -> void:
	balls.clear()
	spotlights.clear()
	super()


func _draw_under() -> void:
	for light: Dictionary in spotlights:
		var at: Vector2 = (light.place as Vector2) - global_position
		var radius: float = ringmaster_data().spotlight_radius
		var side: Vector2 = at.orthogonal().normalized() * radius
		var seen := Color(1.0, 0.92, 0.6, 0.10 if light.blind > 0.0 else 0.2)
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, at + side, at - side]), Color(seen, seen.a * 0.45))
		draw_circle(at, radius, seen)
		draw_arc(at, radius, 0.0, TAU, 40, Color(1.0, 0.92, 0.6, 0.35 if light.blind > 0.0 else 0.95), 4.0)
	for ball: Dictionary in balls:
		if ball.left > 0.0:
			var line := PackedVector2Array()
			for point: Vector2 in ball.path:
				line.append(point - global_position)
			draw_polyline(line, Color(1.0, 0.22, 0.25, 0.4), 4.0)


func _draw_over() -> void:
	for i: int in balls.size():
		var ball: Dictionary = balls[i]
		var at: Vector2 = place_on(ball.path, ball.along) - global_position
		if ball.left > 0.0:
			# Juggled over the hat until it leaves.
			at = Vector2.from_angle(age * 5.0 + TAU * float(i) / float(balls.size())) * (staged().body_radius + 34.0)
		var radius: float = ringmaster_data().ball_radius
		draw_circle(at, radius + 3.0, Color(0.07, 0.01, 0.04))
		draw_circle(at, radius, BALL_COLORS[i % BALL_COLORS.size()])
		draw_circle(at + Vector2(-5.0, -5.0), radius * 0.3, Color(1.0, 1.0, 1.0, 0.85))
	for balloon: BossPart in get_balloons():
		_draw_balloon(balloon)


func _draw_balloon(balloon: BossPart) -> void:
	var at: Vector2 = balloon.global_position - global_position
	var bomb: bool = is_bomb(balloon)
	if bomb:
		at += Vector2(randf_range(-3.0, 3.0), randf_range(-2.0, 2.0))
	draw_line(at + Vector2(0.0, 22.0), at + Vector2(4.0, 48.0), Color(0.9, 0.85, 0.75, 0.8), 2.0)
	draw_circle(at, 24.0, Color(0.07, 0.01, 0.04))
	draw_circle(at, 21.0, Color(0.85, 0.1, 0.2) if bomb else Color(1.0, 0.82, 0.3))
	draw_circle(at + Vector2(-7.0, -8.0), 5.0, Color(1.0, 1.0, 1.0, 0.8))
	if bomb:
		# Danger stripes, so it does not depend on color.
		for x: float in [-9.0, 0.0, 9.0]:
			draw_line(at + Vector2(x - 5.0, 9.0), at + Vector2(x + 5.0, -7.0), Color(0.12, 0.02, 0.05), 4.0)
