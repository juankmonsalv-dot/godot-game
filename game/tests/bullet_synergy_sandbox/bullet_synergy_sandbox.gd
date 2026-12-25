extends Node2D
## Manual test (F6): the bullet behaviour items (Anillo orbital, Escudo de
## plomo, Bumerán, Minador, Bola de nieve...) plus the items they combine with lie around the
## ship. Fly into them to stack them; the panel lists the synergies that are on
## (BulletSynergies.TABLE). Turrets on the right fire at the ship so the lead
## shield has something to erase. T toggles the turrets.

const PICKUP_SCENE: PackedScene = preload("res://entities/items/item_pickup.tscn")
const DUMMY_SCRIPT: Script = preload("res://tests/player_test/test_dummy.gd")
const RING_RADIUS: float = 260.0
const TURRETS: Array[Vector2] = [Vector2(700, -300), Vector2(760, 0), Vector2(700, 300)]
const TURRET_INTERVAL: float = 0.6
const DUMMIES: Array[Vector2] = [
	Vector2(420, -140), Vector2(480, -60), Vector2(540, 20), Vector2(480, 120),
	Vector2(-480, -200), Vector2(-520, 160), Vector2(0, -420), Vector2(60, 420),
]

@export var items: Array[ItemData] = []

var _turrets_on: bool = true
var _turret_left: float = 0.0

@onready var _player: Player = $Player
@onready var _inventory: ItemInventory = $ItemInventory
@onready var _pool: EnemyProjectilePool = $EnemyProjectilePool
@onready var _label: Label = %InfoLabel


func _ready() -> void:
	_inventory.item_added.connect(_on_item_added.unbind(1))
	for i: int in items.size():
		var pickup: ItemPickup = PICKUP_SCENE.instantiate()
		pickup.item = items[i]
		pickup.position = _player.position + Vector2.from_angle(PI * 0.5 + TAU * i / items.size()) * RING_RADIUS
		pickup.collected.connect(_on_collected)
		add_child(pickup)
	for at: Vector2 in DUMMIES:
		_add_dummy(at)
	_on_item_added()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_T:
		_turrets_on = not _turrets_on
		_on_item_added()


func _physics_process(delta: float) -> void:
	if not _turrets_on:
		return
	_turret_left -= delta
	if _turret_left > 0.0:
		return
	_turret_left = TURRET_INTERVAL
	for at: Vector2 in TURRETS:
		_pool.fire(at, (_player.global_position - at).normalized(), 260.0, 0, 5.0, Color(1.0, 0.3, 0.3))


func _on_collected(pickup: ItemPickup) -> void:
	_inventory.add_item(pickup.item)
	pickup.queue_free()


func _on_item_added() -> void:
	var stats: ProjectileStats = _player.get_projectile_stats()
	var lines: PackedStringArray = PackedStringArray()
	var names: PackedStringArray = PackedStringArray()
	for item: ItemData in _inventory.items:
		names.append(item.display_name)
	lines.append("Objetos: %s" % (", ".join(names) if not names.is_empty() else "ninguno"))
	lines.append("Movimiento: %s   ·   torretas %s (T)" % [
		stats.motion.get_kind() if stats.motion != null else "recto", "sí" if _turrets_on else "no"])
	for id: StringName in stats.synergies:
		lines.append("· %s: %s" % [id, BulletSynergies.describe(id)])
	_label.text = "\n".join(lines)


## Test dummies take no damage from turrets (0 damage bullets ignore them).
func _add_dummy(at: Vector2) -> void:
	var dummy := CharacterBody2D.new()
	dummy.name = "Dummy"
	dummy.position = at
	dummy.collision_layer = 1 << 1
	dummy.collision_mask = 0
	var body := Polygon2D.new()
	body.name = "Body"
	body.color = Color(1, 0.35, 0.35)
	body.polygon = PackedVector2Array([Vector2(-20, -20), Vector2(20, -20), Vector2(20, 20), Vector2(-20, 20)])
	dummy.add_child(body)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 20.0
	shape.shape = circle
	dummy.add_child(shape)
	var label := Label.new()
	label.name = "Label"
	label.position = Vector2(-20, -48)
	label.text = "0"
	dummy.add_child(label)
	dummy.set_script(DUMMY_SCRIPT)
	add_child(dummy)
