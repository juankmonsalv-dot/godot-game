extends SceneTree
## Reward odds by floor: rare cards must arrive late, at most one per offer;
## the first floors are mostly common; the pity guarantees a rare; the starter
## deck is only common cards.

const POOL_PATH: String = "res://data/cards/reward_pool.tres"
const STARTER_PATH: String = "res://data/cards/starter_deck.tres"
const TRIALS: int = 4000

var _failures: int = 0


func _init() -> void:
	var pool: Variant = load(POOL_PATH)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var rare_share: Dictionary = {}
	for floor_number: int in [1, 3, 5, 8, 11, 14, 17, 20]:
		var progress: float = CardPool.progress_for_floor(floor_number)
		var rares: int = 0
		var offers_with_rare: int = 0
		var max_rares: int = 0
		for t: int in TRIALS:
			var offer: Array = pool.pick_random(3, rng, progress)
			var n: int = 0
			for card: Variant in offer:
				if card.rarity == 2:
					n += 1
			rares += n
			max_rares = maxi(max_rares, n)
			if n > 0:
				offers_with_rare += 1
		rare_share[floor_number] = float(offers_with_rare) / TRIALS
		print("floor %2d  rare/card %5.1f%%  offers with a rare %5.1f%%" % [floor_number,
				100.0 * rares / (TRIALS * 3), 100.0 * rare_share[floor_number]])
		_check(max_rares <= 1, "floor %d: at most 1 rare per offer" % floor_number)
	_check(rare_share[1] == 0.0 and rare_share[3] == 0.0, "no rares in the first floors")
	_check(rare_share[20] > rare_share[8], "rares become likelier later")
	_check_early_floors(pool, rng)
	_check_pity(pool, rng)
	_check_starter_deck()
	var flat: Array = pool.pick_random(3, rng)
	_check(flat.size() == 3, "flat draw still works")
	print("card_rarity_test: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


## Floor 1 offers are mostly commons (uncommons under 1 in 5 cards).
func _check_early_floors(pool: Variant, rng: RandomNumberGenerator) -> void:
	var uncommons: int = 0
	for t: int in TRIALS:
		for card: Variant in pool.pick_random(3, rng, CardPool.progress_for_floor(1)):
			if card.rarity == 1:
				uncommons += 1
	var share: float = float(uncommons) / (TRIALS * 3)
	print("floor  1  uncommon/card %5.1f%%" % (100.0 * share))
	_check(share < 0.2, "floor 1 is mostly common cards")


## A full run of rewards (one per floor): no rare before floor 5, never more
## than CardRarityPity.OFFERS_WITHOUT_RARE offers in a row without one after.
func _check_pity(pool: Variant, rng: RandomNumberGenerator) -> void:
	var longest_gap: int = 0
	var early_rare: bool = false
	for run: int in 500:
		var pity := CardRarityPity.new()
		var gap: int = 0
		for floor_number: int in range(1, 21):
			var progress: float = CardPool.progress_for_floor(floor_number)
			var offer: Array[CardData] = pool.pick_random(3, rng, progress, pity)
			var has_rare: bool = false
			var rares: int = 0
			for card: CardData in offer:
				if card.rarity == CardData.Rarity.RARE:
					rares += 1
			has_rare = rares > 0
			_check(rares <= 1, "pity offer keeps at most 1 rare")
			if has_rare and floor_number < 5:
				early_rare = true
			if CardPool.rares_unlocked(progress):
				gap = 0 if has_rare else gap + 1
				longest_gap = maxi(longest_gap, gap)
	print("pity: longest run of offers without a rare = %d" % longest_gap)
	_check(not early_rare, "pity never brings a rare before floor 5")
	_check(longest_gap <= CardRarityPity.OFFERS_WITHOUT_RARE, "a rare comes after at most 3 offers without one")


func _check_starter_deck() -> void:
	var deck: Variant = load(STARTER_PATH)
	var emp: bool = false
	for card: Variant in deck.cards:
		_check(card.rarity == 0, "starter card %s is common" % card.id)
		if card.id == &"emp_burst":
			emp = true
	_check(emp, "starter deck has the EMP card")


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", message)
