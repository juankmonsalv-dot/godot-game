class_name EnemyProjectilePool
extends Node2D
## Creates enemy bullets once and reuses them, so shooting never allocates
## nodes during play. The WaveSpawner owns one and hands it to every enemy.

const PROJECTILE_SCENE: PackedScene = preload("res://entities/enemies/enemy_projectile.tscn")

## Bullets created up front so the first volley does not stutter.
@export var prewarm_count: int = 48

var active_count: int = 0
## Every bullet flies this much faster (items can slow them, e.g. 0.8).
var speed_factor: float = 1.0

var _free: Array[EnemyProjectile] = []


func _ready() -> void:
	for i: int in prewarm_count:
		_free.append(_create())


## Makes sure at least `count` bullets exist, so a dense pattern (a boss)
## never creates nodes mid-fight.
func reserve(count: int) -> void:
	while _free.size() + active_count < count:
		_free.append(_create())


func fire(start_position: Vector2, direction: Vector2, speed: float, damage: int, lifetime: float, color: Color) -> void:
	var projectile: EnemyProjectile = _free.pop_back() if not _free.is_empty() else _create()
	active_count += 1
	projectile.launch(start_position, direction, speed * speed_factor, damage, lifetime, color)


## Removes every bullet in flight (end of a wave, game over).
func clear() -> void:
	for child: Node in get_children():
		var projectile: EnemyProjectile = child as EnemyProjectile
		if projectile != null:
			projectile.expire()


func _create() -> EnemyProjectile:
	var projectile: EnemyProjectile = PROJECTILE_SCENE.instantiate() as EnemyProjectile
	add_child(projectile)
	projectile.expired.connect(_on_expired)
	return projectile


func _on_expired(projectile: EnemyProjectile) -> void:
	active_count -= 1
	_free.append(projectile)
