class_name CardPool
extends Resource
## A list of cards: the starter deck, or the cards that can show up as rewards.

## Weight of each rarity when drawing reward choices.
const RARITY_WEIGHTS: Array[float] = [6.0, 3.0, 1.0]

@export var cards: Array[CardData] = []


## Picks up to `count` different cards, weighted by rarity.
func pick_random(count: int, rng: RandomNumberGenerator) -> Array[CardData]:
	var candidates: Array[CardData] = []
	for card: CardData in cards:
		if card != null and not candidates.has(card):
			candidates.append(card)
	var picked: Array[CardData] = []
	while picked.size() < count and not candidates.is_empty():
		var total: float = 0.0
		for card: CardData in candidates:
			total += RARITY_WEIGHTS[card.rarity]
		var roll: float = rng.randf() * total
		var index: int = candidates.size() - 1
		for i: int in candidates.size():
			roll -= RARITY_WEIGHTS[candidates[i].rarity]
			if roll < 0.0:
				index = i
				break
		picked.append(candidates[index])
		candidates.remove_at(index)
	return picked
