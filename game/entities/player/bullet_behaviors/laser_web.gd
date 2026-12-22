class_name LaserWeb
extends Node2D
## The beams of LaserWebBehavior. Bullets report() during their physics frame;
## this node runs after them, links each bullet to the previous one when they
## are close enough, and burns enemies on the beams. It checks every frame, so a
## fast beam never skips over an enemy, but each enemy burns at most once every
## web_tick seconds.

const COLOR: Color = Color(1.0, 0.25, 0.75)
const CORE: Color = Color(1.0, 0.85, 1.0)
const HIT_WIDTH: float = 8.0

static var _instance: LaserWeb
static var _bullets: Array[PlayerProjectile] = []

var _lines := PackedVector2Array()
## Enemy instance id -> time (of _time) it can burn again.
var _burn_at: Dictionary = {}
var _time: float = 0.0


## Makes sure one web runs, as a child of `parent` (the bullets' parent).
static func ensure(parent: Node) -> void:
	if is_instance_valid(_instance) or parent == null:
		return
	_instance = LaserWeb.new()
	_instance.name = "LaserWeb"
	_instance.process_physics_priority = 100
	parent.add_child.call_deferred(_instance)


static func report(bullet: PlayerProjectile) -> void:
	_bullets.append(bullet)


## Beams drawn right now.
static func get_beam_count() -> int:
	return _instance._lines.size() / 2 if is_instance_valid(_instance) else 0


func _exit_tree() -> void:
	if _instance == self:
		_instance = null
	_bullets.clear()


func _physics_process(delta: float) -> void:
	_time += delta
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var had_lines: bool = not _lines.is_empty()
	_lines.clear()
	var alive: Array[PlayerProjectile] = []
	for bullet: PlayerProjectile in _bullets:
		if is_instance_valid(bullet) and not bullet.is_queued_for_deletion():
			alive.append(bullet)
	_bullets.clear()
	for i: int in range(alive.size() - 1, 0, -1):
		if _lines.size() >= rules.web_max_beams * 2:
			break
		_link(alive[i], alive[i - 1], rules)
	if alive.size() > 2 and alive[0].has_synergy(&"web_orbit") \
			and OrbitBehavior.is_orbiting(alive[0]) and OrbitBehavior.is_orbiting(alive[-1]):
		_link(alive[0], alive[-1], rules)
	if _lines.is_empty():
		_burn_at.clear()
	if had_lines or not _lines.is_empty():
		queue_redraw()


func _link(a: PlayerProjectile, b: PlayerProjectile, rules: BulletSynergies) -> void:
	var from: Vector2 = a.global_position
	var to: Vector2 = b.global_position
	if from.distance_squared_to(to) > rules.web_max_length * rules.web_max_length:
		return
	_lines.append(to_local(from))
	_lines.append(to_local(to))
	var damage: float = a.get_stats().damage * rules.web_damage_ratio
	for target: Node2D in BulletArea.on_segment(self, from, to, HIT_WIDTH):
		var id: int = target.get_instance_id()
		if _burn_at.get(id, 0.0) > _time:
			continue
		_burn_at[id] = _time + rules.web_tick
		target.call(&"take_damage", damage)
		NeonFx.hit(target.global_position, COLOR)
		Sfx.play_at(&"web_burn", target.global_position)


func _draw() -> void:
	var flicker: float = 0.85 + 0.15 * sin(_time * 40.0)
	for i: int in range(0, _lines.size(), 2):
		draw_line(_lines[i], _lines[i + 1], Color(COLOR, 0.18 * flicker), 11.0)
		draw_line(_lines[i], _lines[i + 1], Color(COLOR, 0.8 * flicker), 4.0)
		draw_line(_lines[i], _lines[i + 1], CORE, 1.4)
