extends SceneTree
## Repulsor mejorado: with the item, Repulsor cards push bullets away and reach
## farther; without it they only slow bullets inside 200 px. Item is common.
## Run: godot --headless --path game -s res://tests/items/upgraded_repulsor_test.gd

const REPULSOR: CardData = preload("res://data/cards/repulsor.tres")
const ITEM: ItemData = preload("res://data/items/upgraded_repulsor.tres")

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check(ITEM.rarity == ItemData.Rarity.FILLER, "item is common")
	var pool_items: Array[ItemData] = (load("res://data/items/item_pool.tres") as ItemPool).items
	_check(pool_items.has(ITEM), "item is in the pool")
	_check(ItemIconDesigns.has_design(ITEM.id), "item has its own icon")
	var plain: float = await _bullet_dx(false, 250.0)
	_check(plain < 0.0, "without the item a bullet at 250 px keeps coming (dx %.1f)" % plain)
	var near_plain: float = await _bullet_dx(false, 150.0)
	_check(near_plain < 0.0, "without the item a bullet at 150 px is only slowed (dx %.1f)" % near_plain)
	var upgraded: float = await _bullet_dx(true, 250.0)
	_check(upgraded > 0.0, "with the item a bullet at 250 px is pushed away (dx %.1f)" % upgraded)
	print("upgraded_repulsor_test: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## Horizontal displacement of a bullet flying at the ship after a Repulsor play.
func _bullet_dx(with_item: bool, distance: float) -> float:
	var world := Node2D.new()
	root.add_child(world)
	var pool := EnemyProjectilePool.new()
	pool.prewarm_count = 2
	world.add_child(pool)
	var ship := Node2D.new()
	world.add_child(ship)
	ship.global_position = Vector2(500.0, 500.0)
	if with_item:
		# Same data the item's runtime node writes on the ship.
		ship.set_meta(RepulsorUpgradeEffect.UPGRADE_META, {"radius_bonus": 100.0, "push": true})
	pool.fire(Vector2(500.0 + distance, 500.0), Vector2.LEFT, 200.0, 1, 5.0, Color.RED)
	await physics_frame
	var bullet: EnemyProjectile = null
	for child: Node in pool.get_children():
		var p: EnemyProjectile = child as EnemyProjectile
		if p != null and p.is_active:
			bullet = p
	var buffs := StatBuffs.new()
	world.add_child(buffs)
	REPULSOR.play(ship, buffs)
	var x0: float = bullet.global_position.x
	for i: int in 10:
		await physics_frame
	var dx: float = bullet.global_position.x - x0
	world.queue_free()
	return dx


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", message)
