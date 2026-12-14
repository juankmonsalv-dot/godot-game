extends FloorEvent
## "Mercader errante": no enemies (wave_mode NONE). A neutral merchant flies in
## and lays out items for money. Fly into an item to buy it; fly through the
## exit gate to move on. Shooting the merchant by accident gives warnings; once
## its patience runs out it is offended: the shop closes, it leaves, and a
## squad of its escorts attacks. The floor ends at the exit gate.

const MERCHANT_SCRIPT: GDScript = preload("res://entities/events/merchant/merchant.gd")
const GATE_SCRIPT: GDScript = preload("res://entities/events/portal/event_gate.gd")
const INDICATOR_SCRIPT: GDScript = preload("res://ui/hud/offscreen_indicator.gd")
const SHOP_PICKUP_SCENE: PackedScene = preload("res://entities/events/merchant/shop_pickup.tscn")

@export var items_for_sale: int = 3
## Price by rarity (COMMON, UNCOMMON, RARE, LEGENDARY), plus price_per_floor × floor.
@export var prices: PackedInt32Array = PackedInt32Array([20, 40, 65, 110])
@export var price_per_floor: int = 2
## Seconds the merchant stays before leaving on its own.
@export var stay_time: float = 45.0
## Escorts that come when it is offended.
@export var escort_squad: SquadData

var merchant: Merchant
var exit_gate: EventGate
var _stands: Array[ShopPickup] = []
var _indicator: OffscreenIndicator
var _shop_open: bool = false
var _message: String = ""
var _message_left: float = 0.0


func _on_event_start() -> void:
	var player_position: Vector2 = context.player.global_position if context.player != null else Vector2.ZERO
	var spot: Vector2 = _clamp(player_position + Vector2(0.0, -320.0), 200.0)
	merchant = MERCHANT_SCRIPT.new() as Merchant
	merchant.name = &"Merchant"
	add_child(merchant)
	merchant.arrived.connect(_open_shop)
	merchant.warned.connect(_on_warned)
	merchant.offended.connect(_on_offended)
	merchant.arrive(_edge_point_near(spot), spot)
	exit_gate = GATE_SCRIPT.new() as EventGate
	exit_gate.name = &"ExitGate"
	exit_gate.style = EventGate.Style.EXIT
	exit_gate.caption = "Seguir viaje"
	add_child(exit_gate)
	exit_gate.entered.connect(_on_exit_entered)
	exit_gate.open(_clamp(player_position + Vector2(0.0, 300.0), 120.0))
	if context.hud != null:
		_indicator = INDICATOR_SCRIPT.new() as OffscreenIndicator
		_indicator.target = merchant
		_indicator.color = Merchant.COLOR
		_indicator.label = "Mercader"
		context.hud.add_child(_indicator)
	_say("Un mercader se acerca…", 3.0)


func _on_event_process(delta: float) -> void:
	_message_left -= delta
	if _shop_open and elapsed >= stay_time:
		_close_shop()
		merchant.leave(_edge_point_near(merchant.global_position))
		_say("El mercader se marcha", 3.0)
	_update_status()


func _on_event_stop() -> void:
	if is_instance_valid(_indicator):
		_indicator.queue_free()


## Price of an item on this floor.
func get_price(item: ItemData) -> int:
	var index: int = clampi(item.rarity, 0, prices.size() - 1)
	return prices[index] + price_per_floor * context.floor_number


func _open_shop() -> void:
	if merchant.is_offended or context.item_pool == null:
		return
	var owned: Array[StringName] = []
	if context.inventory != null:
		owned = context.inventory.get_owned_ids()
	var items: Array[ItemData] = context.item_pool.pick_random(items_for_sale, context.rng, owned,
			ItemData.Rarity.COMMON, context.wave.stage if context.wave != null else 0)
	var spacing: float = 260.0
	var start: Vector2 = merchant.global_position + Vector2(-spacing * float(items.size() - 1) * 0.5, 130.0)
	for i: int in items.size():
		var stand: ShopPickup = SHOP_PICKUP_SCENE.instantiate() as ShopPickup
		stand.item = items[i]
		stand.price = get_price(items[i])
		stand.position = _clamp(start + Vector2(spacing * float(i), 0.0), 80.0)
		stand.collected.connect(_on_bought)
		stand.purchase_denied.connect(_on_denied)
		add_child(stand)
		_stands.append(stand)
	_shop_open = true
	_say("Vuela hacia un objeto para comprarlo", 4.0)


func _close_shop() -> void:
	_shop_open = false
	for stand: ShopPickup in _stands:
		if is_instance_valid(stand):
			stand.queue_free()
	_stands.clear()


func _on_bought(pickup: ItemPickup) -> void:
	var stand: ShopPickup = pickup as ShopPickup
	if not _shop_open or stand == null:
		return
	var state: Node = get_node_or_null(^"/root/GameState")
	if state != null:
		state.call(&"add_loot", -stand.price, 0)
	if context.inventory != null:
		context.inventory.add_item(stand.item)
	if context.hud != null and context.hud.has_method(&"show_item_toast"):
		context.hud.call(&"show_item_toast", stand.item)
	_stands.erase(stand)
	stand.queue_free()
	_say("¡Gracias por tu compra!", 2.5)


func _on_denied(stand: ShopPickup) -> void:
	_say("No te alcanza: cuesta %d $" % stand.price, 2.0)


func _on_warned(hits_left: int) -> void:
	_say("Mercader: «¡Eh, cuidado con eso!»" if hits_left > 1 else "Mercader: «¡Un disparo más y me voy!»", 3.0)


func _on_offended() -> void:
	_close_shop()
	merchant.leave(_edge_point_near(merchant.global_position))
	_say("¡El mercader se ofendió! Sus escoltas atacan", 4.0)
	if escort_squad != null and context.spawner != null:
		context.spawner.spawn_squad.call_deferred(escort_squad)


func _on_exit_entered() -> void:
	_close_shop()
	if merchant.state != Merchant.State.GONE:
		merchant.leave(_edge_point_near(merchant.global_position))
	finish(not merchant.is_offended)


func _say(text: String, seconds: float) -> void:
	_message = text
	_message_left = seconds
	_update_status()


func _update_status() -> void:
	var lines: PackedStringArray = PackedStringArray()
	if _message_left > 0.0:
		lines.append(_message)
	if _shop_open:
		lines.append("Se va en %d s" % ceili(maxf(0.0, stay_time - elapsed)))
	set_status("\n".join(lines))


func _clamp(point: Vector2, margin: float) -> Vector2:
	if not context.arena_bounds.has_area():
		return point
	var area: Rect2 = context.arena_bounds.grow(-margin)
	return point.clamp(area.position, area.end)


## Just outside the arena wall closest to `point`.
func _edge_point_near(point: Vector2) -> Vector2:
	var area: Rect2 = context.arena_bounds if context.arena_bounds.has_area() else Rect2(-1200, -1200, 2400, 2400)
	var margin: float = 200.0
	var options: Array[Vector2] = [
		Vector2(area.position.x - margin, point.y), Vector2(area.end.x + margin, point.y),
		Vector2(point.x, area.position.y - margin), Vector2(point.x, area.end.y + margin),
	]
	var best: Vector2 = options[0]
	for option: Vector2 in options:
		if point.distance_squared_to(option) < point.distance_squared_to(best):
			best = option
	return best
