class_name Balance
## Central balance numbers. The game has two separate scales
## (docs/decisions/0004-hull-300-damage-30.md):
## - Damage the player deals, enemy and boss health, enemy shields and heals:
##   DAMAGE_UNIT is one basic shot of the starting ship.
## - Hull of the ship, its shield, repairs and the damage enemies deal:
##   HULL_UNIT is the weakest enemy hit.

## Damage of one basic shot of the starting ship.
const DAMAGE_UNIT: float = 30.0
## Smallest hit of split damage (fragments, arcs, drones, laser arcs).
const MIN_SPLIT_DAMAGE: float = 1.0 * DAMAGE_UNIT
## Global knob on the health of every enemy and boss, on top of the data and
## the floor multipliers. 1.0 = the data as written; 1.15 = 15 % tougher.
const ENEMY_HEALTH_TUNING: float = 1.0
## Hull taken by the weakest enemy hit, and size of one shield cell.
const HULL_UNIT: int = 60


## Hull amounts still move in whole blocks of HULL_UNIT, so the balance is the
## same as before the rescale (a hit of 60 on a x1.25 floor is still 60, not 75).
## To let hull grow smoothly, change only these two functions.
static func round_hull(amount: float) -> int:
	return roundi(amount / float(HULL_UNIT)) * HULL_UNIT


static func ceil_hull(amount: float) -> int:
	return ceili(amount / float(HULL_UNIT) - 0.0001) * HULL_UNIT
