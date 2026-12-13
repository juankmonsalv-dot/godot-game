extends Node2D
## Manual test (F6): every item of the catalog lies around the ship. Fly into
## them to stack effects and shoot the dummies to see what each one does.
## Dummies in a row show piercing; the ones off to the side show homing.

const PICKUP_SCENE: PackedScene = preload("res://entities/items/item_pickup.tscn")
const RING_RADIUS: float = 330.0

@export var item_pool: ItemPool

@onready var _player: Player = $Player
@onready var _inventory: ItemInventory = $ItemInventory
@onready var _label: Label = %InfoLabel


func _ready() -> void:
	_inventory.item_added.connect(_on_item_added.unbind(1))
	var count: int = item_pool.items.size()
	for i: int in count:
		var pickup: ItemPickup = PICKUP_SCENE.instantiate()
		pickup.item = item_pool.items[i]
		pickup.position = _player.position + Vector2.from_angle(PI * 0.5 + TAU * i / count) * RING_RADIUS
		pickup.collected.connect(_on_collected)
		add_child(pickup)
	_on_item_added()


func _on_collected(pickup: ItemPickup) -> void:
	_inventory.add_item(pickup.item)
	pickup.queue_free()


func _on_item_added() -> void:
	var stats: ProjectileStats = _player.get_projectile_stats()
	_label.text = "Objetos: %d   ·   balas %d   ·   daño %d   ·   perfora %d   ·   rastreo %.0f°/s   ·   fragmentos %d   ·   tamaño x%.1f   ·   cadencia %.2f/s" % [
		_inventory.items.size(), stats.count, stats.damage, stats.pierce, stats.homing_turn_rate,
		stats.fragments, stats.size, _player.attack_speed,
	]
