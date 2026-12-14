extends Node2D
## Enemy sandbox (F6): call any enemy type next to the real ship to try it.
## 1-0 = an enemy of the current page (shown on screen) · Tab = next page
## · Shift + number = a group of 3 · V = next variant (plain, Overcharged,
## Kamikaze, Titan) · C = clear · H = repair the ship.
## Test-only keys, not part of the game controls.

const SPAWN_MARGIN: float = 48.0
const NUMBER_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]

@export var enemies: Array[EnemyData] = []
@export var names: PackedStringArray = PackedStringArray()
## Variants that V cycles through (after "plain").
@export var affixes: Array[EnemyAffix] = []

var _page: int = 0
## -1 = plain, otherwise an index in `affixes`.
var _affix_index: int = -1

@onready var _arena: Arena = $Arena
@onready var _player: Player = $Player
@onready var _spawner: WaveSpawner = $WaveSpawner
@onready var _status: Label = %StatusLabel
@onready var _help: Label = %HelpLabel


func _ready() -> void:
	_spawner.spawn_bounds = _arena.get_bounds().grow(-SPAWN_MARGIN)
	_page = _page_count() - 1  # Newest enemies first.
	_update_help()


func _page_count() -> int:
	return maxi(1, ceili(float(enemies.size()) / float(NUMBER_KEYS.size())))


func _update_help() -> void:
	var lines: PackedStringArray = PackedStringArray()
	var first: int = _page * NUMBER_KEYS.size()
	for k: int in NUMBER_KEYS.size():
		var i: int = first + k
		if i >= enemies.size():
			break
		lines.append("%s %s" % [OS.get_keycode_string(NUMBER_KEYS[k]), names[i] if i < names.size() else String(enemies[i].id)])
	var variant: String = "normal" if _affix_index < 0 else affixes[_affix_index].display_name
	_help.text = "Página %d/%d: " % [_page + 1, _page_count()] + " · ".join(lines) \
			+ "\nTab página · V variante: %s · Shift + número = grupo de 3 · C limpiar · H reparar · WASD + ratón + clic" % variant


func _process(_delta: float) -> void:
	_status.text = "Casco %d/%d · Enemigos vivos: %d · Balas enemigas: %d" % [
		_player.hp, _player.max_hp, _spawner.alive_count, _spawner.get_projectile_count()]


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var index: int = NUMBER_KEYS.find(key.physical_keycode)
	if index >= 0:
		index += _page * NUMBER_KEYS.size()
	if index >= 0 and index < enemies.size():
		_spawn(enemies[index], 3 if key.shift_pressed else 1)
	elif key.physical_keycode == KEY_TAB:
		_page = (_page + 1) % _page_count()
		_update_help()
	elif key.physical_keycode == KEY_V:
		_affix_index = _affix_index + 1 if _affix_index + 1 < affixes.size() else -1
		_update_help()
	elif key.physical_keycode == KEY_C:
		_spawner.stop_wave()
	elif key.physical_keycode == KEY_H:
		_player.heal(_player.max_hp)


## A one-line floor in code: the enemy appears on the usual ring around the ship.
func _spawn(enemy_data: EnemyData, count: int) -> void:
	var member := SquadMember.new()
	member.enemy = enemy_data
	member.count = count
	if _affix_index >= 0:
		member.affix = affixes[_affix_index]
	var squad := SquadData.new()
	squad.members.append(member)
	squad.spread = 80.0
	var spawn := WaveSpawn.new()
	spawn.squad = squad
	var wave := WaveData.new()
	wave.display_name = "Sandbox"
	wave.spawns.append(spawn)
	_spawner.start_wave(wave, _player)
