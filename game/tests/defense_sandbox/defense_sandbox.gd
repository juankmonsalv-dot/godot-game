extends Node2D
## Manual test (F6) for the defense and card-synergy items. The 7 items lie
## around the ship; fly into them, then press Enter to start a wave (it
## restarts by itself 2 s after being cleared, so the shield recharges and
## the nanobots heal). Q/E/R play cards. K hurts the ship by 1, L by 99
## (lethal, to try the last spark). The ship never stays dead: H heals it.

const PICKUP_SCENE: PackedScene = preload("res://entities/items/item_pickup.tscn")
const RING_RADIUS: float = 340.0
const SPAWN_MARGIN: float = 48.0
const RESTART_DELAY: float = 2.0

@export var items: Array[ItemData] = []
@export var wave: WaveData

var _wave_running: bool = false

@onready var _arena: Arena = $Arena
@onready var _player: Player = $Player
@onready var _spawner: WaveSpawner = $WaveSpawner
@onready var _card_hand: CardHand = $CardHand
@onready var _inventory: ItemInventory = $ItemInventory
@onready var _hud: RunHud = $RunHud


func _ready() -> void:
	GameState.reset()
	_spawner.spawn_bounds = _arena.get_bounds().grow(-SPAWN_MARGIN)
	_spawner.wave_cleared.connect(_on_wave_cleared)
	_hud.bind(_player, _card_hand, _spawner)
	_hud.bind_items(_inventory)
	_hud.show_banner("Enter: oleada · K/L: daño 1/99 · H: curar")
	_card_hand.start_floor()
	for i: int in items.size():
		var pickup: ItemPickup = PICKUP_SCENE.instantiate()
		pickup.item = items[i]
		pickup.position = _player.position + Vector2.from_angle(PI * 0.5 + TAU * i / items.size()) * RING_RADIUS
		pickup.collected.connect(_on_collected)
		add_child(pickup)


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_ENTER, KEY_KP_ENTER:
			_start_wave()
		KEY_K:
			_player.take_damage(1)
		KEY_L:
			_player.take_damage(99)
		KEY_H:
			_player.heal(99)


func _start_wave() -> void:
	if _wave_running or wave == null:
		return
	_wave_running = true
	_hud.hide_banner()
	_card_hand.start_floor()
	_spawner.start_wave(wave, _player)


func _on_wave_cleared(_cleared: WaveData) -> void:
	_wave_running = false
	_card_hand.end_floor()
	_hud.show_banner("Piso limpio")
	await get_tree().create_timer(RESTART_DELAY).timeout
	_start_wave()


func _on_collected(pickup: ItemPickup) -> void:
	_inventory.add_item(pickup.item)
	_hud.show_item_toast(pickup.item)
	pickup.queue_free()
