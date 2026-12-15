class_name CardRarityPity
extends RefCounted
## Bad-luck protection for card rewards, one per run: once rare cards can
## appear, an offer that comes after OFFERS_WITHOUT_RARE offers with no rare
## card in them always holds one rare card.

## Offers in a row without a rare (after the unlock) before one is guaranteed.
const OFFERS_WITHOUT_RARE: int = 3

## Offers since the last one that showed a rare card, counted after the unlock.
var offers_without_rare: int = 0


## True when the next offer at `progress` must hold a rare card.
func is_due(progress: float) -> bool:
	return CardPool.rares_unlocked(progress) and offers_without_rare >= OFFERS_WITHOUT_RARE


## Counts an offer that was shown to the player.
func record(offer: Array[CardData], progress: float) -> void:
	for card: CardData in offer:
		if card.rarity == CardData.Rarity.RARE:
			offers_without_rare = 0
			return
	if CardPool.rares_unlocked(progress):
		offers_without_rare += 1
