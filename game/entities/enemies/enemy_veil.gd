class_name EnemyVeil
extends Node2D
## The night that an umbra carries (issue 242): a dark circle over the arena that hides the enemies
## inside. Their crowns, the bullets and a ring around the ship still show. Created by EnemyRequests.

const EDGE_RINGS: int = 6
const DARK_ALPHA: float = 0.93
const FADE_TIME: float = 0.6

var _owner_enemy: Enemy
var _owner_life: int = 0
var _spawner: WaveSpawner
var _shown: float = 0.0


func setup(owner_enemy: Enemy, spawner: WaveSpawner) -> void:
	_owner_enemy = owner_enemy
	_owner_life = owner_enemy.life_id
	_spawner = spawner
	z_index = 1


func _process(delta: float) -> void:
	var alive: bool = _owner_enemy.is_active and _owner_enemy.life_id == _owner_life
	_shown = move_toward(_shown, 1.0 if alive else 0.0, delta / FADE_TIME)
	if not alive and _shown <= 0.0:
		queue_free()
		return
	if alive:
		global_position = _owner_enemy.global_position
	queue_redraw()


func _draw() -> void:
	if _owner_enemy.data == null or _owner_enemy.data.dark_radius <= 0.0:
		return
	var radius: float = _owner_enemy.data.dark_radius
	draw_circle(Vector2.ZERO, radius * 0.86, Color(0.0, 0.0, 0.01, DARK_ALPHA * _shown))
	for i: int in EDGE_RINGS:
		var share: float = (float(i) + 0.5) / float(EDGE_RINGS)
		var width: float = radius * 0.14 / float(EDGE_RINGS)
		draw_arc(Vector2.ZERO, radius * (0.86 + 0.14 * share), 0.0, TAU, 56, Color(0.0, 0.0, 0.01, DARK_ALPHA * (1.0 - share) * _shown), width + 0.5)
	var crown: Color = Color(_owner_enemy.accent_color, 0.85 * _shown)
	for enemy: Enemy in _spawner.get_active_enemies():
		var place: Vector2 = enemy.global_position - global_position
		if place.length() < radius:
			draw_arc(place, enemy._radius * 1.2, 0.0, TAU, 28, crown, 2.0)
	for child: Node in _spawner.get_projectile_pool().get_children():
		var bullet: EnemyProjectile = child as EnemyProjectile
		if bullet != null and bullet.is_active:
			var place: Vector2 = bullet.global_position - global_position
			if place.length() < radius:
				draw_circle(place, EnemyProjectile.RADIUS + 1.0, Color(_owner_enemy.shot_color, _shown))
				draw_circle(place, EnemyProjectile.RADIUS * 0.5, Color(0.0, 0.0, 0.0, _shown))
	var target: Node2D = _spawner.get_target()
	if target != null and target.global_position.distance_to(global_position) < radius:
		draw_arc(target.global_position - global_position, 20.0, 0.0, TAU, 28, Color(0.4, 0.9, 1.0, 0.9 * _shown), 2.5)
