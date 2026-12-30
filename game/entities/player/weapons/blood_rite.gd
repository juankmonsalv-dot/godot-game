class_name BloodRite
extends Node2D
## Cultista (ShipData.attachments): every block of hull missing (Balance.HULL_UNIT) makes the ship
## hit harder. start_pact() (BloodPactAbility) adds the healing kills and the
## red aura while the pact lasts.

const AURA_RADIUS: float = 30.0
const COLOR: Color = Color(1.0, 0.14, 0.28)

## Extra damage per missing block of hull (0.15 = +15 %).
@export var damage_per_missing: float = 0.15
## Missing blocks that count at most, so big hulls do not run away.
@export var max_missing: int = 6

var _player: Player
var _modifier := ProjectileModifier.new()
var _spawner: WaveSpawner
var _pact_left: float = 0.0
var _kills_per_heal: int = 8
var _kills: int = 0
var _time: float = 0.0


func _ready() -> void:
	_player = get_parent() as Player
	if _player == null:
		return
	z_index = -1
	_player.add_projectile_modifier(_modifier)
	_player.hp_changed.connect(_on_hp_changed)
	_on_hp_changed(_player.hp, _player.max_hp)


func _exit_tree() -> void:
	if _player != null:
		_player.remove_projectile_modifier(_modifier)


func is_pact_active() -> bool:
	return _pact_left > 0.0


func get_damage_multiplier() -> float:
	return _modifier.damage_multiplier


## Kills heal while the pact lasts: 1 point every `kills_per_heal`.
func start_pact(seconds: float, kills_per_heal: int, spawner: WaveSpawner) -> void:
	_pact_left = seconds
	_kills_per_heal = maxi(1, kills_per_heal)
	_kills = 0
	if spawner != null and spawner != _spawner:
		_spawner = spawner
		_spawner.enemy_died.connect(_on_enemy_died)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _pact_left <= 0.0:
		return
	_pact_left -= delta
	_time += delta
	queue_redraw()


func _on_hp_changed(hp: int, max_hp: int) -> void:
	_modifier.damage_multiplier = 1.0 + damage_per_missing * clampf(float(max_hp - hp) / float(Balance.HULL_UNIT), 0.0, float(max_missing))


func _on_enemy_died(_enemy_data: EnemyData, _at: Vector2, killed_by_player: bool) -> void:
	if _pact_left <= 0.0 or not killed_by_player or _player == null:
		return
	_kills += 1
	if _kills >= _kills_per_heal:
		_kills = 0
		_player.heal(Balance.HULL_UNIT)
		Sfx.play(&"blood_heal")


func _draw() -> void:
	if _pact_left <= 0.0:
		return
	var pulse: float = 0.5 + 0.5 * sin(_time * 12.0)
	draw_circle(Vector2.ZERO, AURA_RADIUS + 3.0 * pulse, Color(COLOR, 0.16 + 0.08 * pulse))
	draw_arc(Vector2.ZERO, AURA_RADIUS + 3.0 * pulse, 0.0, TAU, 40, Color(COLOR * 1.4, 0.8), 2.0)
	# One mark per kill towards the next heal.
	for i: int in _kills_per_heal:
		var at: Vector2 = Vector2.from_angle(TAU * i / _kills_per_heal) * (AURA_RADIUS + 9.0)
		draw_circle(at, 2.5, Color(COLOR * 1.6, 1.0) if i < _kills else Color(COLOR, 0.3))
