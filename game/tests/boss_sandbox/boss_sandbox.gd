extends Node2D
## Boss sandbox (F6): fight one boss at a time with the real ship.
## 1 = Sanguijuela madre · 2 = Fortaleza torreta · 3 = Forja Titán · 4 = Corsario Ancla
## · 5 = Oráculo del Vacío · 6 = Doble Espejo · 7 = El Eco (of this ship) · 8 = Núcleo Singular
## Shift + 1 Draga Carroñera · 2 La Tuneladora · 3 El Maestro de Pista · 4 Medusa de Nebulosa
## · 5 Medianoche · 6 Sierpe Orbital · 7 El Rey Apagado · 8 Fuente Desconocida · K = 10 % damage to the boss
## · H = repair the ship. Test-only keys, not part of the game controls.

## Index of the first boss reached with Shift.
const FIRST_SHIFTED: int = 8
const SPAWN_MARGIN: float = 48.0

@export var bosses: Array[WaveData] = []
## Bosses fought alone (no squads), on the keys after `bosses`.
@export var extra_bosses: Array[BossData] = []

@onready var _arena: Arena = $Arena
@onready var _player: Player = $Player
@onready var _spawner: WaveSpawner = $WaveSpawner
@onready var _boss_bar: BossBar = %BossBar
@onready var _status: Label = %StatusLabel


func _ready() -> void:
	for boss: BossData in extra_bosses:
		var wave := WaveData.new()
		wave.boss = boss
		wave.display_name = boss.display_name
		bosses.append(wave)
	_spawner.spawn_bounds = _arena.get_bounds().grow(-SPAWN_MARGIN)
	_spawner.boss_spawned.connect(_boss_bar.show_boss)
	_spawner.wave_cleared.connect(func(_w: WaveData) -> void: _status.text = "¡Jefe derrotado! Pulsa un número para otro.")
	_player.hp_changed.connect(_on_hp_changed)
	_start(0)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			_start(key.physical_keycode - KEY_1 + (FIRST_SHIFTED if key.shift_pressed else 0))
		KEY_K:
			_hurt_boss()
		KEY_H:
			_player.heal(_player.max_hp)


func _start(index: int) -> void:
	if index >= bosses.size():
		return
	_spawner.start_wave(bosses[index], _player)
	_status.text = bosses[index].display_name


## Hits the first part that can take damage (a body, a turret or the bare core).
func _hurt_boss() -> void:
	var boss: Boss = _spawner.current_boss
	if boss == null or not boss.is_fighting:
		return
	for child: Node in boss.get_children():
		var part: BossPart = child as BossPart
		if part != null and part.is_active and not part.shielded:
			part.take_damage(ceili(boss.max_health * 0.1))
			return


func _on_hp_changed(hp: int, max_hp: int) -> void:
	if hp <= 0:
		_status.text = "Nave destruida: pulsa H para reparar y un número para reintentar."
	else:
		_status.text = "Casco %d/%d" % [hp, max_hp]
