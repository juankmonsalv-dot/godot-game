class_name ThreatLevels
extends RefCounted
## Threat levels ("Amenaza", issue #247): each level adds one rule to the run
## and keeps the ones below. Every ship climbs on its own: winning opens level
## 1, winning on a level opens the next. Only runs from stage 1 count.
## The level being played is DifficultyModifiers.threat_level; the one picked
## on the selection screen is Game.threat_level.
## Contract: docs/architecture/contracts/meta.md

## The level where each rule starts.
const FLOOR_CURVE: int = 1
const MORE_AFFIXES: int = 2
const PREDICTIVE_AIM: int = 3
const PRICES: int = 4
const BOSS_ATTACK: int = 5

## The new rule of each level (index = level - 1). Add one here for a new level.
const RULES: Array[String] = [
	"Las balas y la cadencia enemigas suben con cada piso",
	"Más enemigos con variante, desde el piso 2",
	"Los tiradores apuntan a donde vas a estar",
	"La tienda y sus reparaciones cuestan un 25 % más",
	"Los jefes estrenan un ataque en su última fase",
]
const COLORS: Array[Color] = [
	Color(0.35, 0.95, 0.7),
	Color(0.95, 0.85, 0.3),
	Color(1.0, 0.6, 0.2),
	Color(1.0, 0.32, 0.28),
	Color(0.95, 0.35, 1.0),
]
const NEUTRAL_COLOR := Color(0.6, 0.72, 0.85)

const AFFIX_FROM_FLOOR: int = 2
const AFFIX_CHANCE_ADD: float = 0.12
const PRICE_MULTIPLIER: float = 1.25
## Unlock that opens every level for every ship (debug panel).
const ALL_OPEN: String = "threat:all"


static func max_level() -> int:
	return RULES.size()


## True when the run being played has the rule that starts at `level`.
static func is_active(level: int) -> bool:
	return DifficultyModifiers.threat_level >= level


static func color_of(level: int) -> Color:
	return COLORS[mini(level, COLORS.size()) - 1] if level > 0 else NEUTRAL_COLOR


# --- Progress per ship ----------------------------------------------------------

## Highest level this ship has won (0 = none).
static func highest_won(profile: Node, ship: ShipData) -> int:
	if profile == null or ship == null:
		return 0
	return mini(int(profile.call(&"get_stat", ProfileStats.ship_threat(ship.id))), max_level())


## Highest level this ship can play: 0 until its first win.
static func highest_open(profile: Node, ship: ShipData) -> int:
	if profile == null or ship == null:
		return 0
	if bool(profile.call(&"is_unlocked", ALL_OPEN)):
		return max_level()
	if int(profile.call(&"get_stat", ProfileStats.ship_wins(ship.id))) <= 0:
		return 0
	return mini(highest_won(profile, ship) + 1, max_level())


## The level a run really plays: open for the ship, and only from stage 1.
static func playable(profile: Node, ship: ShipData, wanted: int, start_stage: int) -> int:
	if start_stage > 1:
		return 0
	return clampi(wanted, 0, highest_open(profile, ship))


# --- Rules ----------------------------------------------------------------------

## The floor's wave with the variants of MORE_AFFIXES (a copy), or the same wave.
## Boss floors keep their own numbers.
static func apply_to_wave(wave: WaveData, floor_number: int, affixes: Array[EnemyAffix]) -> WaveData:
	if not is_active(MORE_AFFIXES) or floor_number < AFFIX_FROM_FLOOR or wave.has_boss():
		return wave
	var harder: WaveData = wave.duplicate() as WaveData
	harder.affix_chance = minf(1.0, wave.affix_chance + AFFIX_CHANCE_ADD)
	if harder.affixes.is_empty():
		harder.affixes = affixes.duplicate()
	return harder


static func price_multiplier() -> float:
	return PRICE_MULTIPLIER if is_active(PRICES) else 1.0
