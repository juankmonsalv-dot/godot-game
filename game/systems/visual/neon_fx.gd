class_name NeonFx
extends Node2D
## Visual effects and game feel for the run: explosions, impact sparks, engine
## trail, rings, muzzle flashes, damage numbers, screen shake, hit-stop and
## the red flash when the ship is hurt.
##
## One node in run.tscn (Fx). Gameplay code calls the static helpers
## (NeonFx.hit, NeonFx.explosion...); with no NeonFx in the scene they do
## nothing, so no gameplay code depends on it.
##
## Performance: particles are a fixed pool of GPUParticles2D emitters reused
## round-robin; rings, flashes and numbers live in packed arrays drawn by
## this node and its overlay. Nothing creates nodes during play.
## Light mode (phones, PerformanceProfile): half the emitters, particles, rings and flashes.

const EXPLOSION_POOL: int = 14
const SPARK_POOL: int = 18
const EXPLOSION_AMOUNT: int = 36
const SPARK_AMOUNT: int = 8
const MAX_RINGS: int = 48
const MAX_FLASHES: int = 24
const RING_LIFE: float = 0.35
const FLASH_LIFE: float = 0.06
## Enemies at least this big (radius) get a short hit-stop when they die.
const BIG_ENEMY_RADIUS: float = 26.0

## Enough for the renderer not to skip it, too little to be seen.
const WARM_UP_ALPHA: float = 0.01

## Gold of critical hits (numbers, sparks).
const CRIT_COLOR: Color = Color(1.0, 0.8, 0.15)

static var _instance: NeonFx
## True while a critical hit is landing: its damage number is drawn golden.
static var critical_hit: bool = false

@export var player: Player
@export var spawner: WaveSpawner
@export var camera: Camera2D

@export_group("Game feel")
@export var shake_enabled: bool = true
## Max camera offset at full trauma (px).
@export var max_shake: float = 18.0
## Trauma lost per second (1 = a full shake lasts one second).
@export var shake_decay: float = 1.8
@export var hit_stop_enabled: bool = true
@export var damage_numbers_enabled: bool = true
@export var engine_trail_enabled: bool = true

var _palette: NeonPalette
var _explosions: Array[GPUParticles2D] = []
var _sparks: Array[GPUParticles2D] = []
var _next_explosion: int = 0
var _next_spark: int = 0
var _trail: GPUParticles2D

# Rings: center, radius, age, color (expanding shockwaves).
var _ring_pos := PackedVector2Array()
var _ring_radius := PackedFloat32Array()
var _ring_age := PackedFloat32Array()
var _ring_color := PackedColorArray()
# Muzzle and impact flashes: position, size, age, color.
var _flash_pos := PackedVector2Array()
var _flash_size := PackedFloat32Array()
var _flash_age := PackedFloat32Array()
var _flash_color := PackedColorArray()

var _overlay: NeonFxOverlay
var _max_rings: int = MAX_RINGS
var _max_flashes: int = MAX_FLASHES
var _trauma: float = 0.0
var _shake_time: float = 0.0
var _hit_stop_left: float = 0.0
var _saved_time_scale: float = 1.0
var _last_hp: int = -1


# --- Static helpers (safe to call from anywhere, any time) ---

## Sparks and a small flash where something hit. `direction` = where the
## bullet was going (sparks fly back from it); zero = random.
static func hit(at: Vector2, color: Color, direction: Vector2 = Vector2.ZERO) -> void:
	if _instance != null:
		_instance._spawn_sparks(at, color, direction)


## Floating damage number over `source` (merged with recent hits on it).
static func damage_number(source: Node2D, amount: float, color: Color = Color(1.0, 1.0, 1.0)) -> void:
	if _instance != null and _instance.damage_numbers_enabled and is_instance_valid(source):
		_instance._overlay.add_number(source, amount, CRIT_COLOR if critical_hit else color, critical_hit)


## Explosion: sparks, shockwave ring and a ripple on the floor grid.
## `size` ~ radius of what exploded (px).
static func explosion(at: Vector2, color: Color, size: float = 16.0) -> void:
	if _instance != null:
		_instance._spawn_explosion(at, color, size)


## Critical hit: golden sparks, a small ring and a bright flash.
static func critical(at: Vector2) -> void:
	if _instance == null:
		return
	_instance._spawn_sparks(at, CRIT_COLOR, Vector2.ZERO)
	_instance._add_ring(at, _instance._palette.glow(CRIT_COLOR, 1.6), 26.0)
	_instance._add_flash(at, 14.0, _instance._palette.glow(CRIT_COLOR, 2.0))
	shake(0.05)


## Expanding ring (shields, pickups, pulses).
static func ring(at: Vector2, color: Color, radius: float = 60.0) -> void:
	if _instance != null:
		_instance._add_ring(at, color, radius)


## Camera shake: trauma 0-1 (adds up, capped at 1).
static func shake(trauma: float) -> void:
	if _instance != null and _instance.shake_enabled:
		_instance._trauma = minf(1.0, _instance._trauma + trauma)


## Freezes the game for a moment (real seconds) to sell a big hit.
static func hit_stop(seconds: float) -> void:
	if _instance != null and _instance.hit_stop_enabled:
		_instance._start_hit_stop(seconds)


## Shows every kind of effect once, almost transparent, so shaders are compiled and particle
## buffers created now (behind the loading screen) and not on the first shot or kill.
static func warm_up() -> void:
	if _instance != null:
		_instance._warm_up()


static func get_instance() -> NeonFx:
	return _instance


# --- Node ---

func _enter_tree() -> void:
	_instance = self


func _exit_tree() -> void:
	if _instance == self:
		_instance = null
	_end_hit_stop()
	if camera != null:
		camera.offset = Vector2.ZERO


func _ready() -> void:
	_palette = NeonPalette.current()
	z_index = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dot: Texture2D = NeonFxTextures.dot()
	var streak: Texture2D = NeonFxTextures.streak()
	_max_rings = PerformanceProfile.particles(MAX_RINGS)
	_max_flashes = PerformanceProfile.particles(MAX_FLASHES)
	for i: int in PerformanceProfile.particles(EXPLOSION_POOL):
		_explosions.append(_make_emitter(NeonFxTextures.explosion_material(), streak,
				PerformanceProfile.particles(EXPLOSION_AMOUNT), 0.6))
	for i: int in PerformanceProfile.particles(SPARK_POOL):
		_sparks.append(_make_emitter(NeonFxTextures.spark_material(), streak,
				PerformanceProfile.particles(SPARK_AMOUNT, 3), 0.3))
	_overlay = NeonFxOverlay.new()
	add_child(_overlay)
	if player != null:
		player.hp_changed.connect(_on_player_hp_changed)
		player.damage_blocked.connect(_on_player_damage_blocked)
		player.shot_fired.connect(_on_player_shot)
		_last_hp = player.hp
		if engine_trail_enabled:
			_trail = _make_trail(dot)
			player.add_child.call_deferred(_trail)
	if spawner != null:
		spawner.enemy_died.connect(_on_enemy_died)
		spawner.boss_defeated.connect(_on_boss_defeated)
		spawner.wave_started.connect(_on_wave_started)


func _process(delta: float) -> void:
	# Real time: effects keep fading during hit-stop, not during pause.
	var paused: bool = get_tree().paused
	var real_delta: float = delta / maxf(Engine.time_scale, 0.001) if _hit_stop_left > 0.0 else delta
	if _hit_stop_left > 0.0:
		_hit_stop_left -= real_delta
		if _hit_stop_left <= 0.0:
			_end_hit_stop()
	if paused:
		return
	_update_shake(delta)
	_age_arrays(delta)
	_overlay.tick(delta)
	if _trail != null and is_instance_valid(player):
		_trail.emitting = player.velocity.length_squared() > 400.0 and not player.is_dead


func _draw() -> void:
	for i: int in _ring_pos.size():
		var t: float = _ring_age[i] / RING_LIFE
		var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
		var color: Color = _ring_color[i]
		color.a = (1.0 - t) * 0.9
		draw_arc(_ring_pos[i], _ring_radius[i] * (0.25 + 0.75 * ease_t), 0.0, TAU, 32, color, 2.0 + 4.0 * (1.0 - t))
	for i: int in _flash_pos.size():
		var t: float = _flash_age[i] / FLASH_LIFE
		var color: Color = _flash_color[i]
		color.a = 1.0 - t
		draw_circle(_flash_pos[i], _flash_size[i] * (1.0 - 0.5 * t), color)


# --- Particles ---

func _make_emitter(material: ParticleProcessMaterial, texture: Texture2D, amount: int, life: float) -> GPUParticles2D:
	var emitter := GPUParticles2D.new()
	emitter.process_material = material
	emitter.texture = texture
	emitter.amount = amount
	emitter.lifetime = life
	emitter.one_shot = true
	emitter.explosiveness = 1.0
	emitter.local_coords = false
	emitter.emitting = false
	emitter.visibility_rect = Rect2(-400.0, -400.0, 800.0, 800.0)
	add_child(emitter)
	return emitter


func _make_trail(texture: Texture2D) -> GPUParticles2D:
	var trail := GPUParticles2D.new()
	trail.process_material = NeonFxTextures.trail_material()
	trail.texture = texture
	trail.amount = PerformanceProfile.particles(40)
	trail.lifetime = 0.35
	trail.local_coords = false
	trail.position = Vector2(-14.0, 0.0)
	trail.z_index = -1
	trail.show_behind_parent = true
	trail.modulate = _palette.glow(_palette.primary, 2.2)
	trail.emitting = false
	return trail


func _warm_up() -> void:
	var at: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * (get_viewport_rect().size * 0.5)
	for emitter: GPUParticles2D in _explosions + _sparks:
		emitter.global_position = at
		emitter.modulate = Color(1.0, 1.0, 1.0, WARM_UP_ALPHA)
		emitter.restart()
	if _trail != null:
		_trail.restart()
	_add_ring(at, _palette.primary, 20.0)
	_ring_age[-1] = RING_LIFE * 0.95
	_add_flash(at, 4.0, _palette.primary)
	_flash_age[-1] = FLASH_LIFE * 0.95
	NeonGrid.ripple(at, 0.0)


func _spawn_explosion(at: Vector2, color: Color, size: float) -> void:
	var emitter: GPUParticles2D = _explosions[_next_explosion]
	_next_explosion = (_next_explosion + 1) % _explosions.size()
	emitter.global_position = at
	emitter.modulate = _palette.glow(color, 2.4)
	emitter.amount_ratio = clampf(0.35 + size / 40.0, 0.35, 1.0)
	emitter.speed_scale = 1.0
	emitter.scale = Vector2.ONE * clampf(size / 16.0, 0.8, 2.5)
	emitter.restart()
	_add_ring(at, color, size * 3.5)
	_add_flash(at, size * 1.3, _palette.glow(color.lerp(Color.WHITE, 0.6), 2.5))
	NeonGrid.ripple(at, clampf(size / 20.0, 0.4, 2.0))


func _spawn_sparks(at: Vector2, color: Color, direction: Vector2) -> void:
	var emitter: GPUParticles2D = _sparks[_next_spark]
	_next_spark = (_next_spark + 1) % _sparks.size()
	emitter.global_position = at
	emitter.rotation = direction.angle() + PI if direction != Vector2.ZERO else randf() * TAU
	emitter.modulate = _palette.glow(color, 2.2)
	emitter.restart()
	_add_flash(at, 7.0, _palette.glow(color.lerp(Color.WHITE, 0.7), 2.0))


func _add_ring(at: Vector2, color: Color, radius: float) -> void:
	if _ring_pos.size() >= _max_rings:
		_remove_ring(0)
	_ring_pos.append(at)
	_ring_radius.append(radius)
	_ring_age.append(0.0)
	_ring_color.append(_palette.glow(color, 1.6))
	queue_redraw()


func _add_flash(at: Vector2, size: float, color: Color) -> void:
	if _flash_pos.size() >= _max_flashes:
		_remove_flash(0)
	_flash_pos.append(at)
	_flash_size.append(size)
	_flash_age.append(0.0)
	_flash_color.append(color)
	queue_redraw()


func _age_arrays(delta: float) -> void:
	if _ring_pos.is_empty() and _flash_pos.is_empty():
		return
	var i: int = _ring_pos.size() - 1
	while i >= 0:
		_ring_age[i] += delta
		if _ring_age[i] >= RING_LIFE:
			_remove_ring(i)
		i -= 1
	i = _flash_pos.size() - 1
	while i >= 0:
		_flash_age[i] += delta
		if _flash_age[i] >= FLASH_LIFE:
			_remove_flash(i)
		i -= 1
	queue_redraw()


func _remove_ring(i: int) -> void:
	_ring_pos.remove_at(i)
	_ring_radius.remove_at(i)
	_ring_age.remove_at(i)
	_ring_color.remove_at(i)


func _remove_flash(i: int) -> void:
	_flash_pos.remove_at(i)
	_flash_size.remove_at(i)
	_flash_age.remove_at(i)
	_flash_color.remove_at(i)


# --- Shake and hit-stop ---

func _update_shake(delta: float) -> void:
	if camera == null:
		return
	if _trauma <= 0.0:
		if camera.offset != Vector2.ZERO:
			camera.offset = Vector2.ZERO
		return
	_trauma = maxf(0.0, _trauma - shake_decay * delta)
	_shake_time += delta * 60.0
	var amount: float = max_shake * _trauma * _trauma
	# Smooth pseudo-noise: two sines per axis, out of phase.
	camera.offset = Vector2(
		sin(_shake_time * 1.7) + sin(_shake_time * 3.1) * 0.5,
		sin(_shake_time * 2.3 + 1.3) + sin(_shake_time * 3.7) * 0.5) * amount * 0.67


func _start_hit_stop(seconds: float) -> void:
	if _hit_stop_left <= 0.0:
		_saved_time_scale = Engine.time_scale
		Engine.time_scale = _saved_time_scale * 0.05
	_hit_stop_left = maxf(_hit_stop_left, seconds)


func _end_hit_stop() -> void:
	if _hit_stop_left > 0.0 or Engine.time_scale != _saved_time_scale:
		Engine.time_scale = _saved_time_scale
	_hit_stop_left = 0.0


# --- Signals ---

func _on_enemy_died(enemy_data: EnemyData, at: Vector2, killed_by_player: bool) -> void:
	var size: float = enemy_data.radius if enemy_data != null else 16.0
	var color: Color = enemy_data.color if enemy_data != null else _palette.secondary
	if not killed_by_player:
		# Crashed into the ship or retired: a smaller pop.
		size *= 0.6
	_spawn_explosion(at, color, size)
	if killed_by_player and size >= BIG_ENEMY_RADIUS:
		shake(0.25)
		hit_stop(0.035)
	else:
		shake(0.06)


func _on_boss_defeated(boss_data: BossData, at: Vector2) -> void:
	var color: Color = boss_data.color if boss_data != null else _palette.secondary
	for i: int in 4:
		var offset: Vector2 = Vector2.from_angle(TAU * i / 4.0) * 40.0
		_spawn_explosion(at + offset, color, 40.0)
	_spawn_explosion(at, Color.WHITE, 60.0)
	shake(1.0)
	hit_stop(0.25)


func _on_wave_started(wave: WaveData) -> void:
	_trauma = 0.0
	if wave != null:
		NeonGrid.set_stage_all(wave.stage)


func _on_player_hp_changed(hp: int, max_hp: int) -> void:
	if _last_hp >= 0 and hp < _last_hp:
		_overlay.flash_damage(0.55 if hp > 0 else 1.0)
		shake(0.45 if hp > 0 else 1.0)
		hit_stop(0.07 if hp > 0 else 0.3)
		if is_instance_valid(player):
			_spawn_explosion(player.global_position, _palette.danger, 10.0)
	_last_hp = hp
	_overlay.set_low_health(hp > 0 and hp <= maxi(Balance.HULL_UNIT, max_hp / 4))


func _on_player_damage_blocked(_amount: int) -> void:
	if is_instance_valid(player):
		_add_ring(player.global_position, _palette.primary, 70.0)
		shake(0.12)


func _on_player_shot() -> void:
	if not is_instance_valid(player):
		return
	var forward: Vector2 = Vector2.from_angle(player.global_rotation)
	_add_flash(player.global_position + forward * 24.0, 9.0, _palette.glow(_palette.accent.lerp(Color.WHITE, 0.5), 2.0))
