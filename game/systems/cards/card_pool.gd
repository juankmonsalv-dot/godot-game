class_name CardPool
extends Resource
## A list of cards: the starter deck, or the cards that can show up as rewards.
## Reward weights follow run progress, so rare cards arrive late and power
## grows gradually (the OP peak lands around 75 % of the run).

## Floors in a full run; progress = (floor - 1) / (RUN_FLOORS - 1).
const RUN_FLOORS: int = 20
## Flat weights per rarity (COMMON, UNCOMMON, RARE), used when no progress is given.
const RARITY_WEIGHTS: Array[float] = [6.0, 3.0, 1.0]
## Weight anchors by run progress: [progress, common, uncommon, rare]. Linear between anchors.
const PROGRESS_ANCHORS: Array[Array] = [
	[0.0, 6.0, 3.0, 0.0],
	[0.2, 6.0, 3.2, 0.0],
	[0.45, 5.0, 3.5, 0.4],
	[0.75, 4.0, 3.5, 1.5],
	[1.0, 3.5, 3.0, 2.0],
]
## At most this many rare cards in one offer (when other cards can fill it).
const MAX_RARES_PER_OFFER: int = 1

@export var cards: Array[CardData] = []


## Run progress (0..1) of a 1-based floor number.
static func progress_for_floor(floor_number: int) -> float:
	return clampf(float(floor_number - 1) / float(RUN_FLOORS - 1), 0.0, 1.0)


## Weights [common, uncommon, rare] at a run progress (negative = flat weights).
static func get_weights(progress: float) -> Array[float]:
	if progress < 0.0:
		return RARITY_WEIGHTS
	progress = clampf(progress, 0.0, 1.0)
	for i: int in range(1, PROGRESS_ANCHORS.size()):
		var a: Array = PROGRESS_ANCHORS[i - 1]
		var b: Array = PROGRESS_ANCHORS[i]
		if progress <= float(b[0]):
			var t: float = (progress - float(a[0])) / (float(b[0]) - float(a[0]))
			return [lerpf(float(a[1]), float(b[1]), t), lerpf(float(a[2]), float(b[2]), t),
					lerpf(float(a[3]), float(b[3]), t)]
	var last: Array = PROGRESS_ANCHORS[PROGRESS_ANCHORS.size() - 1]
	return [float(last[1]), float(last[2]), float(last[3])]


## Picks up to `count` different cards, weighted by rarity (and by run progress if >= 0).
func pick_random(count: int, rng: RandomNumberGenerator, progress: float = -1.0) -> Array[CardData]:
	var weights: Array[float] = get_weights(progress)
	var candidates: Array[CardData] = []
	for card: CardData in cards:
		if card != null and not candidates.has(card):
			candidates.append(card)
	var picked: Array[CardData] = []
	var rares: int = 0
	while picked.size() < count and not candidates.is_empty():
		var total: float = 0.0
		for card: CardData in candidates:
			total += weights[card.rarity]
		if total <= 0.0:
			# Only zero-weight cards left (e.g. only rares early on): fall back to flat weights.
			weights = RARITY_WEIGHTS
			continue
		var roll: float = rng.randf() * total
		var index: int = candidates.size() - 1
		for i: int in candidates.size():
			roll -= weights[candidates[i].rarity]
			if roll < 0.0:
				index = i
				break
		var chosen: CardData = candidates[index]
		picked.append(chosen)
		candidates.remove_at(index)
		if chosen.rarity == CardData.Rarity.RARE:
			rares += 1
			if progress >= 0.0 and rares >= MAX_RARES_PER_OFFER:
				_drop_rares_if_enough(candidates, count - picked.size())
	return picked


## Removes rare cards from `candidates` while enough other cards remain to fill the offer.
static func _drop_rares_if_enough(candidates: Array[CardData], needed: int) -> void:
	var others: Array[CardData] = []
	for card: CardData in candidates:
		if card.rarity != CardData.Rarity.RARE:
			others.append(card)
	if others.size() >= needed:
		candidates.assign(others)
