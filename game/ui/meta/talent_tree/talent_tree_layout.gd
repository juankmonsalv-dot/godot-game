class_name TalentTreeLayout
extends RefCounted
## Where everything of the talent tree goes on the 1600×900 board, for each of
## the looks Juan can choose from. TalentTreeScreen builds the controls.

enum Look { PANELS, STAR_MAP, CIRCUIT }

const BOARD: Vector2 = Vector2(1600.0, 900.0)

# PANELS: three columns, one per branch, rows from top to bottom.
const PANEL_SIZE: Vector2 = Vector2(496.0, 590.0)
const PANEL_TOP: float = 100.0
# STAR_MAP: the ship in the middle, a third of the sky per branch.
const CENTER: Vector2 = Vector2(800.0, 462.0)
const ORBITS: Array[float] = [108.0, 176.0, 242.0, 308.0, 374.0]
const STRETCH: float = 1.32
const BRANCH_ANGLES: Array[float] = [210.0, 330.0, 90.0]
const ORBIT_SPREAD: Array[float] = [38.0, 34.0, 29.0, 27.0, 13.0]
# CIRCUIT: three lanes, rows from left to right.
const LANE_TOP: float = 104.0
const LANE_SIZE: Vector2 = Vector2(860.0, 244.0)
const LANE_LEFT: float = 330.0


static func panel_rect(branch: int) -> Rect2:
	return Rect2(Vector2(40.0 + branch * 512.0, PANEL_TOP), PANEL_SIZE)


static func lane_rect(branch: int) -> Rect2:
	return Rect2(Vector2(LANE_LEFT, LANE_TOP + branch * 256.0), LANE_SIZE)


static func node_side(look: Look, tier: int) -> float:
	if look == Look.CIRCUIT:
		return 64.0 if tier == 5 else 54.0
	if look == Look.STAR_MAP:
		return 64.0 if tier == 5 else 52.0
	return 76.0 if tier == 5 else 64.0


static func node_frame(look: Look, tier: int) -> TalentNodeButton.Frame:
	if look == Look.STAR_MAP:
		return TalentNodeButton.Frame.CIRCLE
	if look == Look.CIRCUIT or tier == 5:
		return TalentNodeButton.Frame.HEXAGON
	return TalentNodeButton.Frame.SQUARE


## Centre of a node on the board.
static func node_center(look: Look, branch: int, tier: int, column: int) -> Vector2:
	var side: float = float(column - 1)
	match look:
		Look.STAR_MAP:
			var angle: float = deg_to_rad(BRANCH_ANGLES[branch] + side * ORBIT_SPREAD[tier - 1])
			var direction: Vector2 = Vector2.from_angle(angle)
			return CENTER + Vector2(direction.x * STRETCH, direction.y) * ORBITS[tier - 1]
		Look.CIRCUIT:
			var lane: Rect2 = lane_rect(branch)
			return lane.position + Vector2(110.0 + (tier - 1) * 160.0, 124.0 + side * (76.0 if tier < 5 else 58.0))
		_:
			var panel: Rect2 = panel_rect(branch)
			return panel.position + Vector2(PANEL_SIZE.x * 0.5 + 12.0 + side * (132.0 if tier < 5 else 92.0),
					92.0 + (tier - 1) * 108.0)
