class_name FireTrail
extends MultiMeshInstance2D
## Every ember left by FireTrailBehavior. They live in a ring of fixed size: one
## MultiMesh draws them all in a single call (fire_trail.gdshader animates
## them) and, every fire_tick seconds, each enemy that touches any burns (once
## per tick, by the hottest ember under it).

const OUTER: Color = Color(1.0, 0.3, 0.08)
const INNER: Color = Color(1.0, 0.8, 0.3)
const SHADER: Shader = preload("res://entities/player/bullet_behaviors/fire_trail.gdshader")
## Lit times wrap here: the MultiMesh keeps them as half floats. Must be longer
## than fire_lifetime.
const CLOCK_WRAP: float = 8.0
const HIDDEN := Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)

static var _instance: FireTrail

## Ring of embers: `_count` of them from `_first` on, oldest first.
var _points := PackedVector2Array()
var _births := PackedFloat64Array()
var _damages := PackedFloat32Array()
var _first: int = 0
var _count: int = 0
var _clock: float = 0.0
var _tick_left: float = 0.0
var _material := ShaderMaterial.new()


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
	return _instance._count if is_instance_valid(_instance) else 0


func _init() -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	_points.resize(rules.fire_max_embers)
	_births.resize(rules.fire_max_embers)
	_damages.resize(rules.fire_max_embers)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	multimesh = MultiMesh.new()
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = rules.fire_max_embers
	for i: int in rules.fire_max_embers:
		multimesh.set_instance_transform_2d(i, HIDDEN)
	_material.shader = SHADER
	_material.set_shader_parameter(&"outer", OUTER)
	_material.set_shader_parameter(&"inner", INNER)
	_material.set_shader_parameter(&"clock_wrap", CLOCK_WRAP)
	_material.set_shader_parameter(&"lifetime", rules.fire_lifetime)
	_material.set_shader_parameter(&"radius", rules.fire_radius)
	material = _material
	visible = false


func _exit_tree() -> void:
	if _instance == self:
		_instance = null


func _add(at: Vector2, damage: float) -> void:
	if _count == _points.size():
		_drop_oldest()
	var slot: int = (_first + _count) % _points.size()
	_points[slot] = at
	_births[slot] = _clock
	_damages[slot] = damage
	_count += 1
	multimesh.set_instance_transform_2d(slot, Transform2D(0.0, to_local(at)))
	multimesh.set_instance_custom_data(slot, Color(fmod(_clock, CLOCK_WRAP), fmod(slot * 1.7, TAU), 0.0, 0.0))
	visible = true


func _drop_oldest() -> void:
	multimesh.set_instance_transform_2d(_first, HIDDEN)
	_first = (_first + 1) % _points.size()
	_count -= 1


func _physics_process(delta: float) -> void:
	if _count == 0:
		return
	var rules: BulletSynergies = BulletSynergies.get_rules()
	_clock += delta
	while _count > 0 and _clock - _births[_first] >= rules.fire_lifetime:
		_drop_oldest()
	_material.set_shader_parameter(&"clock", fmod(_clock, CLOCK_WRAP))
	visible = _count > 0
	_tick_left -= delta
	if _tick_left > 0.0 or _count == 0:
		return
	_tick_left = rules.fire_tick
	_burn(rules)


func _burn(rules: BulletSynergies) -> void:
	var points := PackedVector2Array()
	var damages := PackedFloat32Array()
	var hottest: float = 0.0
	var area := Rect2(_points[_first], Vector2.ZERO)
	for i: int in _count:
		var slot: int = (_first + i) % _points.size()
		points.append(_points[slot])
		damages.append(_damages[slot])
		hottest = maxf(hottest, _damages[slot])
		area = area.expand(_points[slot])
	for target: Node2D in BulletArea.in_rect(self, area.grow(rules.fire_radius)):
		var enemy: Enemy = target as Enemy
		var reach: float = rules.fire_radius + (enemy.data.radius if enemy != null and enemy.data != null else 20.0)
		var reach_squared: float = reach * reach
		var at: Vector2 = target.global_position
		var damage: float = 0.0
		for i: int in points.size():
			if damages[i] > damage and points[i].distance_squared_to(at) <= reach_squared:
				damage = damages[i]
				if damage >= hottest:
					break
		if damage > 0.0:
			target.call(&"take_damage", damage)
			NeonFx.hit(at, OUTER)
			Sfx.play_at(&"fire_burn", at)
