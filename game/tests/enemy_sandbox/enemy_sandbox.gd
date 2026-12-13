extends Node2D
## Enemy sandbox (F6): call any enemy type next to the real ship to try it.
## 1-0 = the new enemies (shown on screen) · Shift + number = a group of 3
## · C = clear · H = repair the ship. Test-only keys, not part of the game controls.

const SPAWN_MARGIN: float = 48.0
const NUMBER_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]

@export var enemies: Array[EnemyData] = []
@export var names: PackedStringArray = PackedStringArray()

@onready var _arena: Arena = $Arena
@onready var _player: Player = $Player
@onready var _spawner: WaveSpawner = $WaveSpawner
@onready var _status: Label = %StatusLabel
@onready var _help: Label = %HelpLabel


func _ready() -> void:
	_spawner.spawn_bounds = _arena.get_bounds().grow(-SPAWN_MARGIN)
	var lines: PackedStringArray = PackedStringArray()
	for i: int in enemies.size():
		lines.append("%s %s" % [OS.get_keycode_string(NUMBER_KEYS[i]), names[i] if i < names.size() else String(enemies[i].id)])
	_help.text = " · ".join(lines) + "\nShift + número = grupo de 3 · C limpiar · H reparar · WASD + ratón + clic"


func _process(_delta: float) -> void:
	_status.text = "Casco %d/%d · Enemigos vivos: %d · Balas enemigas: %d" % [
		_player.hp, _player.max_hp, _spawner.alive_count, _spawner.get_projectile_count()]


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var index: int = NUMBER_KEYS.find(key.physical_keycode)
	if index >= 0 and index < enemies.size():
		_spawn(enemies[index], 3 if key.shift_pressed else 1)
	elif key.physical_keycode == KEY_C:
		_spawner.stop_wave()
	elif key.physical_keycode == KEY_H:
		_player.heal(_player.max_hp)


## A one-line floor in code: the enemy appears on the usual ring around the ship.
func _spawn(enemy_data: EnemyData, count: int) -> void:
	var member := SquadMember.new()
	member.enemy = enemy_data
	member.count = count
	var squad := SquadData.new()
	squad.members.append(member)
	squad.spread = 80.0
	var spawn := WaveSpawn.new()
	spawn.squad = squad
	var wave := WaveData.new()
	wave.display_name = "Sandbox"
	wave.spawns.append(spawn)
	_spawner.start_wave(wave, _player)
