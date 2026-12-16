class_name LeadShieldSweeper
extends Node
## Erases the enemy bullets that touch a lead shield bullet. Shield bullets
## report() where they are during their physics frame; this node runs after
## them (higher process priority) and checks each enemy bullet once against a
## grid of those points, so the cost grows with enemy bullets, not with
## enemy bullets x shield bullets.

const CELL: float = 64.0
const COLOR: Color = Color(0.85, 0.9, 1.0)

static var _instance: LeadShieldSweeper
static var _points: PackedVector2Array = PackedVector2Array()
static var _radii: PackedFloat32Array = PackedFloat32Array()

var _grid: Dictionary = {}


## Makes sure one sweeper runs, as a child of `parent` (the bullets' parent).
static func ensure(parent: Node) -> void:
	if is_instance_valid(_instance) or parent == null:
		return
	_instance = LeadShieldSweeper.new()
	_instance.name = "LeadShieldSweeper"
	_instance.process_physics_priority = 100
	parent.add_child.call_deferred(_instance)


static func report(point: Vector2, radius: float) -> void:
	_points.append(point)
	_radii.append(radius)


func _exit_tree() -> void:
	if _instance == self:
		_instance = null
	_points.clear()
	_radii.clear()


func _physics_process(_delta: float) -> void:
	if _points.is_empty():
		return
	_grid.clear()
	for i: int in _points.size():
		var cell := Vector2i((_points[i] / CELL).floor())
		if _grid.has(cell):
			(_grid[cell] as PackedInt32Array).append(i)
		else:
			_grid[cell] = PackedInt32Array([i])
	for pool: Node in get_tree().get_nodes_in_group(EnemyProjectilePool.GROUP):
		for child: Node in pool.get_children():
			var projectile: EnemyProjectile = child as EnemyProjectile
			if projectile != null and projectile.is_active and _touches(projectile.global_position):
				NeonFx.hit(projectile.global_position, COLOR)
				projectile.expire()
	_points.clear()
	_radii.clear()


## Shield radii are smaller than a cell, so the 3x3 cells around are enough.
func _touches(point: Vector2) -> bool:
	var center := Vector2i((point / CELL).floor())
	for dx: int in range(-1, 2):
		for dy: int in range(-1, 2):
			var cell := Vector2i(center.x + dx, center.y + dy)
			if not _grid.has(cell):
				continue
			for i: int in _grid[cell]:
				if point.distance_squared_to(_points[i]) <= _radii[i] * _radii[i]:
					return true
	return false
