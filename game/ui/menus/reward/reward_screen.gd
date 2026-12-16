class_name RewardScreen
extends CanvasLayer
## End-of-floor reward: shows the money and minerals earned and lets the
## player pick 1 of 3 cards for the deck, or skip it for extra money.

## card is null when the player skipped the card.
signal reward_claimed(card: CardData, money: int, minerals: int)

const CARD_VIEW_SCENE: PackedScene = preload("res://ui/cards/card_view.tscn")

@export var choices_count: int = 3
## Extra money when the player skips the card.
@export var skip_money_bonus: int = 15

var _money: int = 0
var _minerals: int = 0

@onready var _loot_label: Label = %LootLabel
@onready var _choices: HBoxContainer = %Choices
@onready var _skip_button: Button = %SkipButton


func _ready() -> void:
	hide()
	_skip_button.pressed.connect(_on_skip_pressed)


func show_reward(pool: CardPool, money: int, minerals: int, rng: RandomNumberGenerator = null,
		progress: float = -1.0, pity: CardRarityPity = null) -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	_money = money
	_minerals = minerals
	_loot_label.text = "+%d de dinero   ·   +%d minerales" % [money, minerals]
	_skip_button.text = "Saltar carta (+%d de dinero)" % skip_money_bonus
	for child: Node in _choices.get_children():
		child.queue_free()
	var picked: Array[CardData] = pool.pick_random(choices_count, rng, progress, pity)
	var first: CardView = null
	for card: CardData in picked:
		var view: CardView = CARD_VIEW_SCENE.instantiate()
		_choices.add_child(view)
		view.set_card(card)
		view.pressed.connect(_on_card_chosen.bind(card))
		if first == null:
			first = view
	show()
	var animated: Array[Control] = []
	for child: Node in _choices.get_children():
		if not child.is_queued_for_deletion():
			animated.append(child as Control)
	animated.append(_skip_button)
	NeonUi.stagger_in.call_deferred(animated, 0.09)
	if first != null:
		first.grab_focus()
	else:
		_skip_button.grab_focus()


func _on_card_chosen(card: CardData) -> void:
	hide()
	reward_claimed.emit(card, _money, _minerals)


func _on_skip_pressed() -> void:
	hide()
	reward_claimed.emit(null, _money + skip_money_bonus, _minerals)
