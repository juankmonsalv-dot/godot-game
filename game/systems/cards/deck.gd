class_name Deck
extends RefCounted
## Draw pile and discard pile. When the draw pile runs out,
## the discard pile is shuffled back into it.

var draw_pile: Array[CardData] = []
var discard_pile: Array[CardData] = []
var _rng: RandomNumberGenerator


func _init(cards: Array[CardData], rng: RandomNumberGenerator) -> void:
	_rng = rng
	draw_pile = cards.duplicate()
	_shuffle(draw_pile)


## Returns null only when both piles are empty.
func draw() -> CardData:
	if draw_pile.is_empty():
		if discard_pile.is_empty():
			return null
		draw_pile = discard_pile
		discard_pile = []
		_shuffle(draw_pile)
	return draw_pile.pop_back()


func discard(card: CardData) -> void:
	discard_pile.append(card)


## Adds a new card (for example a reward) to the discard pile.
func add_card(card: CardData) -> void:
	discard_pile.append(card)


func size() -> int:
	return draw_pile.size() + discard_pile.size()


func _shuffle(cards: Array[CardData]) -> void:
	# Fisher-Yates with our own RNG so runs can be seeded.
	for i: int in range(cards.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: CardData = cards[i]
		cards[i] = cards[j]
		cards[j] = tmp
