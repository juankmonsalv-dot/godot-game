class_name MirrorBossData
extends BossData
## Doble Espejo: a glass copy of the player's ship. It flies where the ship was
## a moment ago and shoots the ship's own pattern, slower. From phase 2 it plays
## one of the cards in hand, and in phase 3 it splits in two.

@export_group("Body")
@export_range(8.0, 200.0) var body_radius: float = 26.0
## Radius its copy of the ship is drawn at (the ship itself uses about 14).
@export_range(8.0, 200.0) var skin_radius: float = 34.0
## Seconds behind the ship; the second copy flies this much later again.
@export_range(0.1, 5.0) var delay: float = 1.0
@export_range(10.0, 2000.0) var speed: float = 300.0
## Never closer than this on purpose.
@export_range(0.0, 600.0) var keep_away: float = 190.0

@export_group("Copied weapon")
@export_range(0.1, 5.0) var burst_windup: float = 0.6
@export_range(0.1, 10.0) var burst_time: float = 1.7
@export_range(0.1, 10.0) var burst_pause: float = 1.1
## Part of the ship's fire rate it reaches, and the most volleys per second.
@export_range(0.05, 1.0) var fire_rate_ratio: float = 0.55
@export_range(0.5, 20.0) var max_fire_rate: float = 5.0
@export_range(1, 40) var max_bullets: int = 7

@export_group("Copied card")
@export_range(1.0, 60.0) var card_interval: float = 9.0
@export_range(0.2, 5.0) var card_windup: float = 1.0
## Defense cards heal this part of its health; the rest fire a ring of bullets.
@export_range(0.0, 0.5) var card_heal: float = 0.04
## Heals per fight; after that a defense card is a ring too. Without a limit a
## hand of defense cards could outheal a weak build.
@export_range(0, 20) var max_card_heals: int = 2
@export_range(1, 60) var card_ring: int = 18

@export_group("Shards")
## Every time it loses this part of its health it drops a ring of shards.
@export_range(0.02, 1.0) var shard_step: float = 0.09
@export_range(1, 40) var shard_count: int = 9
