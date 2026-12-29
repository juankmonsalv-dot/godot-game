class_name FireTrail
extends MultiMeshInstance2D
## Every ember left by FireTrailBehavior. They live in a ring of fixed size: one
## MultiMesh draws them all in a single call (fire_trail.gdshader animates
## them) and, every fire_tick seconds, each enemy that touches any burns (once
## per tick, by the hottest ember under it). The enemies of a tick burn spread
## over its frames, so a crowd on fire never piles up in one frame.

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
## Enemies near the fire at the start of this tick; burnt up to `_next_target`.
## Untyped: any of them may be freed while it waits.
var _targets: Array = []
var _next_target: int = 0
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
	_damages[_first] = 0.0
	_first = (_first + 1) % _points.size()
	_count -= 1


func _physics_process(delta: float) -> void:
	if _count == 0:
		_targets.clear()
		_next_target = 0
		return
	var rules: BulletSynergies = BulletSynergies.get_rules()
	_clock += delta
	while _count > 0 and _clock - _births[_first] >= rules.fire_lifetime:
		_drop_oldest()
	_material.set_shader_parameter(&"clock", fmod(_clock, CLOCK_WRAP))
	visible = _count > 0
	_tick_left -= delta
	if _tick_left <= 0.0:
		_burn_until(_targets.size(), rules)
		_tick_left = rules.fire_tick
		_next_target = 0
		_targets = _find_targets(rules)
	var progress: float = clampf(1.0 - (_tick_left - delta) / rules.fire_tick, 0.0, 1.0)
	_burn_until(ceili(_targets.size() * progress), rules)


func _find_targets(rules: BulletSynergies) -> Array:
	if _count == 0:
		return []
	var area := Rect2(_points[_first], Vector2.ZERO)
	for i: int in _count:
		area = area.expand(_points[(_first + i) % _points.size()])
	return BulletArea.in_rect(self, area.grow(rules.fire_radius))


## Burns the waiting targets up to index `end`.
func _burn_until(end: int, rules: BulletSynergies) -> void:
	while _next_target < end:
		var target: Variant = _targets[_next_target]
		_next_target += 1
		if is_instance_valid(target):
			_burn(target, rules)


func _burn(target: Node2D, rules: BulletSynergies) -> void:
	var enemy: Enemy = target as Enemy
	var reach: float = rules.fire_radius + (enemy.data.radius if enemy != null and enemy.data != null else 20.0)
	var reach_squared: float = reach * reach
	var at: Vector2 = target.global_position
	var damage: float = 0.0
	# Embers that went out keep damage 0, so the whole ring can be scanned.
	for i: int in _points.size():
		if _damages[i] > damage and _points[i].distance_squared_to(at) <= reach_squared:
			damage = _damages[i]
	if damage > 0.0:
		target.call(&"take_damage", damage)
		NeonFx.hit(at, OUTER)
		Sfx.play_at(&"fire_burn", at)
