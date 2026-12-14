class_name ItemView
extends Button
## Shows one passive item as a card-sized button (pre-boss hangar).

const RARITY_NAMES: Array[String] = ["Común", "Poco común", "Raro"]
const RARITY_COLORS: Array[Color] = [
	Color(0.75, 0.8, 0.85),  # COMMON
	Color(0.35, 0.75, 1.0),  # UNCOMMON
	Color(1.0, 0.7, 0.25),  # RARE
]

var item: ItemData

@onready var _name_label: Label = %NameLabel
@onready var _rarity_label: Label = %RarityLabel
@onready var _description_label: Label = %DescriptionLabel
@onready var _stripe: ColorRect = %Stripe


func set_item(new_item: ItemData) -> void:
	item = new_item
	if not is_node_ready():
		await ready
	if item == null:
		_name_label.text = "—"
		_rarity_label.text = ""
		_description_label.text = ""
		_stripe.color = Color(0.3, 0.3, 0.3)
		return
	_name_label.text = item.display_name
	_rarity_label.text = RARITY_NAMES[item.rarity]
	_rarity_label.modulate = RARITY_COLORS[item.rarity]
	_description_label.text = item.description
	_stripe.color = item.color
