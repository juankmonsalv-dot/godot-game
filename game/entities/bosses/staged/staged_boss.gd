class_name StagedBoss
extends Boss
## Base of the theme bosses of issue 308: one body with a sprite, a slow drift
## toward the ship and attacks written as steps in time.
## A subclass overrides _next_attack(): it schedules its steps with after() and
## returns how long the attack lasts. Everything stops when the boss falls.

var body: BossPart
var art: PixelShipArt
var age: float = 0.0
## Attacks started so far. Subclasses use it to take turns.
var attacks: int = 0
## Direction the sprite faces (radians, 0 = as drawn).
var sprite_angle: float = 0.0
var charging: bool = false

## {left, call}
var _steps: Array[Dictionary] = []
var _cooldown: float = 0.0


func staged() -> StagedBossData:
	return data as StagedBossData


## Calls `step` in `seconds`.
func after(seconds: float, step: Callable) -> void:
	_steps.append({left = seconds, call = step})


## The next attack starts right away and what was scheduled never happens.
func interrupt() -> void:
	_steps.clear()
	_cooldown = 0.0


func new_part(radius: float, contact: int, on_hit: Callable) -> BossPart:
	var part := BossPart.new()
	part.radius = radius
	part.contact_damage = contact
	part.color = data.color
	part.hit.connect(on_hit)
	add_child(part)
	return part


func ship_position() -> Vector2:
	var target: Node2D = get_target()
	return target.global_position if target != null else global_position


func to_ship() -> Vector2:
	var way: Vector2 = global_position.direction_to(ship_position())
	return way if way != Vector2.ZERO else Vector2.DOWN


## Moves the ship without dealing damage. Rocks and walls still hold it.
func push_ship(motion: Vector2) -> void:
	var target: Node2D = get_target()
	var physics: PhysicsBody2D = target as PhysicsBody2D
	if physics != null:
		physics.move_and_collide(motion)
	elif target != null:
		target.global_position += motion


## Like fire_bullet(), but the bullet waits frozen `seconds` first. Null if the pool is locked.
func fire_held(from: Vector2, direction: Vector2, seconds: float, speed_multiplier: float = 1.0) -> EnemyProjectile:
	if _projectiles == null:
		return null
	var bullet: EnemyProjectile = _projectiles.fire(from, direction, data.projectile_speed * speed_multiplier, data.projectile_damage,
			data.projectile_lifetime, data.projectile_color, false, data.id)
	if bullet != null:
		bullet.hold(seconds)
	return bullet


## Points the front of the sprite (drawn looking down) along `direction`.
func face(direction: Vector2) -> void:
	sprite_angle = direction.angle() - PI * 0.5


func _get_intro_radius() -> float:
	return staged().body_radius * 1.6


func _build() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art = BossSprites.get_art(data.id, data.edge_color)
	body = new_part(staged().body_radius, data.contact_damage, _on_body_hit)


func _on_fight_started() -> void:
	body.set_active(true)
	_cooldown = staged().attack_pause


func _on_body_hit(_part: BossPart, amount: int) -> void:
	apply_damage(amount)


func _fight(delta: float) -> void:
	age += delta
	for i: int in range(_steps.size() - 1, -1, -1):
		_steps[i].left -= delta
	# Due steps run in the order they were scheduled; one may schedule more or clear them all.
	var due: Array = _steps.filter(func(step: Dictionary) -> bool: return step.left <= 0.0)
	for step: Dictionary in due:
		if is_fighting and _steps.has(step):
			_steps.erase(step)
			(step.call as Callable).call()
	_cooldown -= delta
	if is_fighting and _cooldown <= 0.0:
		attacks += 1
		_cooldown = _next_attack() + staged().attack_pause / get_tempo()
	_move(delta)
	queue_redraw()


## Starts an attack and returns its seconds.
func _next_attack() -> float:
	return 1.0


func _move(delta: float) -> void:
	var gap: float = global_position.distance_to(ship_position()) - staged().keep_distance
	if gap > 0.0:
		global_position = clamp_to_arena(global_position + to_ship() * minf(staged().move_speed * get_tempo() * delta, gap), data.arena_margin)


func _on_defeated() -> void:
	_steps.clear()
	for child: Node in get_children():
		if child is BossPart:
			(child as BossPart).set_active(false)


func _draw() -> void:
	if is_fighting:
		_draw_under()
		if art != null:
			art.draw_at(self, Vector2.ZERO, sprite_angle, _get_tint())
		_draw_over()
	super()


func _get_tint() -> Color:
	return BossSprites.tint(body.is_flashing(), charging)


## Under and over the sprite, in local coordinates.
func _draw_under() -> void:
	pass


func _draw_over() -> void:
	pass
