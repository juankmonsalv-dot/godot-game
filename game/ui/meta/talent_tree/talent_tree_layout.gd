class_name TalentTreeLayout
extends RefCounted
## Where everything of the talent tree goes on the 1600×900 board, and its
## colours: a circuit fed by the ship, one lane per branch, rows from left to
## right. Every colour comes from the ship, so each tree looks like its ship.

const BOARD: Vector2 = Vector2(1600.0, 900.0)
const SHIP_CENTER: Vector2 = Vector2(155.0, 300.0)
const LANE_TOP: float = 104.0
const LANE_SIZE: Vector2 = Vector2(860.0, 244.0)
const LANE_LEFT: float = 330.0
## Hue, saturation and value of each lane next to the ship's colour: three
## tones of one paint.
const LANE_HUES: Array[float] = [0.035, 0.0, -0.045]
const LANE_SATURATIONS: Array[float] = [0.72, 1.0, 1.08]
const LANE_VALUES: Array[float] = [1.0, 1.0, 0.86]


static func lane_rect(branch: int) -> Rect2:
	return Rect2(Vector2(LANE_LEFT, LANE_TOP + branch * 256.0), LANE_SIZE)


static func node_side(tier: int) -> float:
	return 64.0 if tier == ShipTalents.ROWS else 54.0


## Centre of a node on the board.
static func node_center(branch: int, tier: int, column: int) -> Vector2:
	return lane_rect(branch).position + Vector2(110.0 + (tier - 1) * 160.0,
			124.0 + float(column - 1) * (76.0 if tier < ShipTalents.ROWS else 58.0))


## The lane's tone of the ship's colour.
static func lane_color(ship_color: Color, branch: int) -> Color:
	return Color.from_hsv(fposmod(ship_color.h + LANE_HUES[branch], 1.0),
			clampf(ship_color.s * LANE_SATURATIONS[branch], 0.0, 1.0), ship_color.v * LANE_VALUES[branch])


## The current that runs through what is owned: the lane at full power.
static func live_color(color: Color) -> Color:
	return color.lerp(Color.WHITE, 0.55)
