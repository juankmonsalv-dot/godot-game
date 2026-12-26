class_name BulletWell
extends Node2D
## Small gravity well left by SingularityBehavior: for a moment it drags the
## enemies around it to its center (bosses do not move) without hurting them,
## so the next shots hit the whole group. It never pulls the ship or bullets.

const COLOR: Color = Color(0.7, 0.4, 1.0)
const ARMS: int = 3
const ARM_POINTS: int = 14

## Wells open right now, and when the last one opened (physics frame).
static var _count: int = 0
static var _last_open: int = -100000

var _age: float = 0.0
## Set when the well ends in a supernova (synergy).
var _nova_stats: ProjectileStats


## Opens a well unless there are too many or one just opened. With `stats` it
## also starts the synergies of that bullet (supernova, pulsar).
static func open(parent: Node, at: Vector2, stats: ProjectileStats = null) -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var now: int = Engine.get_physics_frames()
	if parent == null or _count >= rules.well_max or now - _last_open < int(rules.well_cooldown * Engine.physics_ticks_per_second):
		return
	_last_open = now
	_count += 1
	var well := BulletWell.new()
	well.position = at
	well.z_index = -1
	# Deferred: bullets hit in the middle of a physics query.
	parent.add_child.call_deferred(well)
	Sfx.play_at(&"bullet_well", at)
	if stats == null:
		return
	if stats.synergies.has(&"supernova"):
		well._nova_stats = stats.copy()
	if stats.synergies.has(&"pulsar"):
		Pulsar.open(parent, at, stats)


static func get_count() -> int:
	return _count


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_count -= 1


func _physics_process(delta: float) -> void:
	_age += delta
	var rules: BulletSynergies = BulletSynergies.get_rules()
	if _age >= rules.well_lifetime:
		NeonFx.ring(global_position, COLOR, rules.well_radius * 0.5)
		if _nova_stats != null:
			Supernova.open(get_parent(), position, _nova_stats)
		queue_free()
		return
	for target: Node2D in BulletArea.in_circle(self, global_position, rules.well_radius):
		var enemy: Enemy = target as Enemy
		if enemy == null:
			continue
		var offset: Vector2 = global_position - enemy.global_position
		# Softer near the center, so enemies settle there instead of shaking.
		var strength: float = clampf(offset.length() / 40.0, 0.0, 1.0)
		enemy.push(offset.normalized() * rules.well_pull * strength * delta)
	queue_redraw()


func _draw() -> void:
	var rules: BulletSynergies = BulletSynergies.get_rules()
	var life: float = _age / rules.well_lifetime
	var alpha: float = minf(1.0, minf(life * 8.0, (1.0 - life) * 4.0))
	draw_circle(Vector2.ZERO, rules.well_radius, Color(COLOR, 0.07 * alpha))
	# Rings that shrink into the center.
	for i: int in 3:
		var t: float = fposmod(1.0 - _age * 1.6 + i / 3.0, 1.0)
		draw_arc(Vector2.ZERO, rules.well_radius * t, 0.0, TAU, 40, Color(COLOR, 0.4 * alpha * (1.0 - t)), 1.5)
	for arm: int in ARMS:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for i: int in ARM_POINTS:
			var t: float = float(i) / (ARM_POINTS - 1)
			var angle: float = TAU * arm / ARMS - _age * 9.0 + t * 2.6
			points.append(Vector2.from_angle(angle) * lerpf(9.0, rules.well_radius * 0.75, t))
			colors.append(Color(COLOR.lightened(0.4 * (1.0 - t)), alpha * (1.0 - t)))
		draw_polyline_colors(points, colors, 3.0)
	draw_circle(Vector2.ZERO, 11.0, Color(0.02, 0.0, 0.05, alpha))
	draw_arc(Vector2.ZERO, 11.0, 0.0, TAU, 24, Color(0.95, 0.8, 1.0, alpha), 2.0)
