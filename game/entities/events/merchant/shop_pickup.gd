class_name ShopPickup
extends ItemPickup
## An item for sale: flying into it buys it if the player has the money,
## otherwise it only says so. The price is written under the item.

signal purchase_denied(pickup: ShopPickup)

const AFFORDABLE_COLOR := Color(1.0, 0.85, 0.3)
const TOO_EXPENSIVE_COLOR := Color(1.0, 0.4, 0.4)

@export var price: int = 30

@onready var _price_label: Label = $PriceLabel


func _ready() -> void:
	super._ready()
	_update_price_label()


func can_afford() -> bool:
	var game_state: Node = get_node_or_null(^"/root/GameState")
	return game_state != null and int(game_state.get(&"money")) >= price


func _process(delta: float) -> void:
	super._process(delta)
	_update_price_label()


func _update_price_label() -> void:
	_price_label.text = "%d $" % price
	_price_label.modulate = AFFORDABLE_COLOR if can_afford() else TOO_EXPENSIVE_COLOR


func _on_body_entered(body: Node2D) -> void:
	if _time < ARM_DELAY or not body is Player:
		return
	if can_afford():
		collect()
	else:
		purchase_denied.emit(self)
