class_name CardView
extends Button
## Shows one card. Used by the hand HUD and the reward screen.
## It is a Button so it can be clicked or picked with the keyboard.

const TYPE_COLORS: Array[Color] = [
	Color(0.85, 0.3, 0.25),  # ATTACK
	Color(0.3, 0.6, 0.9),  # DEFENSE
	Color(0.35, 0.8, 0.45),  # MOVEMENT
	Color(0.7, 0.4, 0.9),  # POWER
	Color(0.9, 0.75, 0.3),  # UTILITY
]
const TYPE_NAMES: Array[String] = ["Ataque", "Defensa", "Movimiento", "Poder", "Utilidad"]

var card: CardData

@onready var _key_label: Label = %KeyLabel
@onready var _cost_label: Label = %CostLabel
@onready var _name_label: Label = %NameLabel
@onready var _type_label: Label = %TypeLabel
@onready var _description_label: Label = %DescriptionLabel
@onready var _stripe: ColorRect = %Stripe


## key_hint is shown in the corner (Q, E, R). Pass "" to hide it.
## cost: what the card costs now (items can lower it); -1 = its base cost.
func set_card(new_card: CardData, key_hint: String = "", cost: int = -1) -> void:
	card = new_card
	if not is_node_ready():
		await ready
	_key_label.text = key_hint
	_key_label.visible = key_hint != ""
	if card == null:
		_cost_label.text = ""
		_name_label.text = "—"
		_type_label.text = ""
		_description_label.text = ""
		_stripe.color = Color(0.3, 0.3, 0.3)
		_set_frame(Color(0.3, 0.3, 0.3))
		return
	_cost_label.text = str(card.cost if cost < 0 else cost)
	_name_label.text = card.display_name
	_type_label.text = TYPE_NAMES[card.card_type]
	_description_label.text = card.description
	_stripe.color = TYPE_COLORS[card.card_type]
	_set_frame(TYPE_COLORS[card.card_type])


## Dims the card when there is not enough energy to play it.
func set_playable(playable: bool) -> void:
	modulate.a = 1.0 if playable else 0.45


## Solar storm: the card cannot be played for a while. Shown over the card.
func set_jammed(jammed: bool) -> void:
	if not is_node_ready():
		await ready
	self_modulate = Color(1.0, 0.45, 0.3) if jammed else Color.WHITE
	_type_label.text = "INTERFERENCIA" if jammed else (TYPE_NAMES[card.card_type] if card != null else "")


## Neon frame in the card type's color (NeonUi); brighter on hover.
func _set_frame(edge: Color) -> void:
	var normal: StyleBoxFlat = NeonUi.card_style(edge)
	var hover: StyleBoxFlat = NeonUi.card_style(edge.lightened(0.35))
	hover.shadow_size = 16
	add_theme_stylebox_override(&"normal", normal)
	add_theme_stylebox_override(&"hover", hover)
	add_theme_stylebox_override(&"pressed", hover)
	add_theme_stylebox_override(&"focus", hover)
	add_theme_stylebox_override(&"disabled", normal)
