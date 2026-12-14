extends Node2D
## Neon look sandbox (F6): glow, particles, game feel, grid and background.
## 1 / 2 / 3 = a looping floor of that stage (colors change) · Space = blow
## up every enemy · X = explosion at the mouse · H = hurt the ship (the ship
## heals back) · G = glow on/off · WASD + mouse + click as in the game.
## Test-only keys, not part of the game controls.

const SPAWN_MARGIN: float = 48.0

@export var stage_floors: Array[WaveData] = []

@onready var _arena: Arena = $Arena
@onready var _player: Player = $Player
@onready var _spawner: WaveSpawner = $WaveSpawner
@onready var _glow: WorldEnvironment = $Glow
@onready var _status: Label = %StatusLabel


func _ready() -> void:
	_spawner.spawn_bounds = _arena.get_bounds().grow(-SPAWN_MARGIN)
	_player.max_hp = 8
	start_stage(1)


## Starts the stage's floor in a loop (stage 1-3).
func start_stage(stage: int) -> void:
	if stage_floors.is_empty():
		return
	_spawner.stop_wave()
	var wave: WaveData = stage_floors[clampi(stage - 1, 0, stage_floors.size() - 1)]
	_spawner.start_wave(wave, _player, WaveSpawner.TimelineMode.LOOP)


func _process(_delta: float) -> void:
	_status.text = "Enemigos: %d · Balas enemigas: %d · FPS: %d · Glow: %s" % [
		_spawner.alive_count, _spawner.get_projectile_count(), Engine.get_frames_per_second(),
		"sí" if _glow.environment != null and _glow.environment.glow_enabled else "no"]


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_1, KEY_2, KEY_3:
			start_stage(key.physical_keycode - KEY_0)
		KEY_SPACE:
			_spawner.damage_all_enemies(9999, true, true)
		KEY_X:
			NeonFx.explosion(get_global_mouse_position(), NeonPalette.current().secondary, 30.0)
			NeonFx.shake(0.3)
		KEY_H:
			_player.take_damage(1)
			get_tree().create_timer(0.8).timeout.connect(func() -> void: _player.heal(1))
		KEY_G:
			if _glow.environment != null:
				_glow.environment.glow_enabled = not _glow.environment.glow_enabled
