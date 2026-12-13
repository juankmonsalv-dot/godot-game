extends Node2D
## MVP run: the ship fights one wave per floor, plays cards with Q/E/R,
## picks a reward after each wave and moves on. Floors loop when the list ends.
## Main scene (F5).

const SPAWN_MARGIN: float = 48.0

@export var floors: Array[WaveData] = []
@export var reward_pool: CardPool
## Seconds between picking a reward and the next wave.
@export var floor_start_delay: float = 1.5

var _rng := RandomNumberGenerator.new()
var _is_game_over: bool = false

@onready var _arena: Arena = $Arena
@onready var _player: Player = $Player
@onready var _spawner: WaveSpawner = $WaveSpawner
@onready var _card_hand: CardHand = $CardHand
@onready var _hud: RunHud = $RunHud
@onready var _reward_screen: RewardScreen = $RewardScreen


func _ready() -> void:
	_rng.randomize()
	GameState.reset()
	_spawner.spawn_bounds = _arena.get_bounds().grow(-SPAWN_MARGIN)
	_spawner.wave_started.connect(_on_wave_started)
	_spawner.wave_cleared.connect(_on_wave_cleared)
	_player.died.connect(_on_player_died)
	_reward_screen.reward_claimed.connect(_on_reward_claimed)
	_hud.bind(_player, _card_hand, _spawner)
	_start_floor()


func _unhandled_input(event: InputEvent) -> void:
	if _is_game_over and event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		get_tree().reload_current_scene()


func _start_floor() -> void:
	if floors.is_empty():
		push_error("Run: no floors assigned")
		return
	_hud.show_banner("Piso %d" % GameState.floor_number)
	await get_tree().create_timer(floor_start_delay).timeout
	if _is_game_over:
		return
	var wave: WaveData = floors[(GameState.floor_number - 1) % floors.size()]
	_card_hand.start_floor()
	_spawner.start_wave(wave, _player)


func _on_wave_started(_wave: WaveData) -> void:
	_hud.hide_banner()


func _on_wave_cleared(_wave: WaveData) -> void:
	if _is_game_over:
		return
	_card_hand.end_floor()
	var floor_number: int = GameState.floor_number
	get_tree().paused = true
	_reward_screen.show_reward(reward_pool, 10 + 5 * floor_number, 2 + floor_number, _rng)


func _on_reward_claimed(card: CardData, money: int, minerals: int) -> void:
	get_tree().paused = false
	_card_hand.add_card_to_collection(card)
	GameState.add_loot(money, minerals)
	GameState.advance_floor()
	_start_floor()


func _on_player_died() -> void:
	_is_game_over = true
	_spawner.stop_wave()
	_card_hand.end_floor()
	_hud.show_game_over(GameState.floor_number)
