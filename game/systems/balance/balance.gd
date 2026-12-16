class_name Balance
## Central balance numbers. Since issue #117 the game counts damage in bigger
## units: the starting ship deals 3 per shot (it was 1) and everything measured
## in "damage the player deals" (enemy and boss health, enemy shields and heals,
## item and card damage, things the player shoots in events) was multiplied by
## DAMAGE_UNIT in the data. The ship's hull and the damage enemies deal were
## not touched (5 hull, hits of 1-3).

## Damage of one basic shot of the starting ship. Data written before #117 was
## in units of 1: multiply old numbers by this to compare.
const DAMAGE_UNIT: float = 3.0
## Smallest hit of split damage (fragments, arcs, drones, laser arcs): the
## old "at least 1" floor, now in the new units.
const MIN_SPLIT_DAMAGE: float = 1.0 * DAMAGE_UNIT
## Global knob on the health of every enemy and boss, on top of the data and
## the floor multipliers. 1.0 = the data as written; 1.15 = 15 % tougher.
const ENEMY_HEALTH_TUNING: float = 1.0
