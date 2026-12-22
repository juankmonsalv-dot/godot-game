class_name FireTrail
extends Node2D
## Every ember left by FireTrailBehavior, in packed arrays: one node draws
## them and, every fire_tick seconds, burns each enemy that touches any (once
## per tick, by the hottest ember under it).

const OUTER: Color = Color(1.0, 0.3, 0.08)
const INNER: Color = Color(1.0, 0.8, 0.3)

static var _instance: FireTrail

var _points := PackedVector2Array()
var _ages := PackedFloat32Array()
var _damages := PackedFloat32Array()
var _tick_left: float = 0.0


## Makes sure one trail runs, as a child of `parent` (the bullets' parent).
static func ensure(parent: Node) -> void:
	if is_instance_valid(_instance) or parent == null:
		return
	_instance = FireTrail.new()
	_instance.name = "FireTrail"
	_instance.z_index = -1
	parent.add_child.call_deferred(_instance)


static func add_ember(at: Vector2, damage: float) -> void:
	if is_instance_valid(_instance):
		_instance._add(at, damage)


static func get_ember_count() -> int:
	return _instance._points.size() if is_instance_valid(_instance) else 0


func _exit_tree() -> void:
	if _instance == self:
		_instance = null


func _add(at: Vector2, damage: float) -> void:
	while _points.size() >= BulletSynergies.get_rules().fire_max_embers:
		_remove(0)
	_points.append(at)
	_ages.append(0.0)
	_damages.append(damage)


func _remove(i: int) -> void:
	_points.remove_at(i)
	_ages.remove_at(i)
	_damages.remove_at(i)


func _physics_process(delta: float) -> void:
	if _points.is_empty():
		return
	var rules: BulletSynergies = BulletSynergies.get_rules()
	for i: int in range(_points.size() - 1, -1, -1):
		_ages[i] += delta
		if _ages[i] >= rules.fire_lifetime:
			_remove(i)
	queue_redraw()
	_tick_left -= delta
	if _tick_left > 0.0 or _points.is_empty():
		return
	_tick_left = rules.fire_tick
	_burn(rules)


func _burn(rules: BulletSynergies) -> void:
	var area := Rect2(_points[0], Vector2.ZERO)
	for point: Vector2 in _points:
		area = area.expand(point)
	for target: Node2D in BulletArea.in_rect(self, area.grow(rules.fire_radius)):
		var enemy: Enemy = target as Enemy
		var reach: float = rules.fire_radius + (enemy.data.radius if enemy != null and enemy.data != null else 20.0)
		var damage: float = 0.0
		for i: int in _points.size():
			if _damages[i] > damage and _points[i].distance_squared_to(target.global_position) <= reach * reach:
				damage = _damages[i]
		if damage > 0.0:
			target.call(&"take_damage", damage)
			NeonFx.hit(target.global_position, OUTER)
			Sfx.play_at(&"fire_burn", target.global_position)


func _draw() -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	for i: int in _points.size():
		var left: float = 1.0 - _ages[i] / rules.fire_lifetime
		# Each ember wavers on its own and rises a little as it cools.
		var wave: float = sin(_ages[i] * 14.0 + i * 1.7)
		var at: Vector2 = to_local(_points[i]) + Vector2(wave * 2.0, -10.0 * (1.0 - left))
		var radius: float = rules.fire_radius * (0.45 + 0.55 * left) * (1.0 + 0.12 * wave)
		draw_circle(at, radius, Color(OUTER, 0.22 * left))
		draw_circle(at, radius * 0.6, Color(OUTER, 0.6 * left))
		draw_circle(at + Vector2(0.0, 1.5), radius * 0.3, Color(INNER, 0.9 * left))
