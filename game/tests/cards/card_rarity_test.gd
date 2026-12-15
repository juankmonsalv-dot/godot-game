extends SceneTree
## Reward odds by floor: rare cards must arrive late, at most one per offer.

const POOL_PATH: String = "res://data/cards/reward_pool.tres"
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
	var flat: Array = pool.pick_random(3, rng)
	_check(flat.size() == 3, "flat draw still works")
	print("card_rarity_test: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", message)
