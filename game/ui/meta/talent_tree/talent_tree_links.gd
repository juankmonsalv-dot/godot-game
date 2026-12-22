class_name TalentTreeLinks
extends Control
## What is behind the talents of the tree: backdrop of the look, cables between
## rows (dark, lit when the row is open, gold with running sparks when both
## ends are owned) and the gates with the cores each row asks for.

const BACKDROP_PATH: String = "res://assets/textures/talents/backdrops/%s.png"
const BRANCH_ART: PackedStringArray = ["hull", "arsenal", "logistics"]
const GOLD: Color = Color(1.0, 0.82, 0.32)

var screen: TalentTreeScreen

## Kept here: a texture only loaded inside _draw() is freed before it shows.
var _backdrops: Dictionary = {}
var _time: float = 0.0
## [from TalentNode, to TalentNode, from point, to point]
var _links: Array[Array] = []


func setup(owner_screen: TalentTreeScreen) -> void:
	screen = owner_screen
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for art: String in ["hull", "arsenal", "logistics", "star_map", "circuit"]:
		_backdrops[art] = load(BACKDROP_PATH % art)
	for branch: int in 3:
		for tier: int in range(1, ShipTalents.ROWS):
			for from: TalentNode in ShipTalents.get_row(screen.ship, branch, tier):
				for to: TalentNode in ShipTalents.get_row(screen.ship, branch, tier + 1):
					# Straight down; the middle column also feeds both capstones.
					if from.column == to.column or (tier == ShipTalents.ROWS - 1 and from.column == 1):
						_links.append([from, to, _center(from), _center(to)])


func _center(node: TalentNode) -> Vector2:
	return TalentTreeLayout.node_center(screen.look, node.branch, node.tier, node.column)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if screen == null:
		return
	match screen.look:
		TalentTreeLayout.Look.STAR_MAP:
			_draw_star_map()
		TalentTreeLayout.Look.CIRCUIT:
			_draw_circuit()
		_:
			_draw_panels()
	for link: Array in _links:
		_draw_link(link)


func _draw_link(link: Array) -> void:
	var from: TalentNode = link[0]
	var to: TalentNode = link[1]
	var color: Color = TalentTreeScreen.BRANCH_COLORS[from.branch]
	var owned_from: bool = ShipTalents.is_owned(screen.profile, screen.ship, from)
	var owned_to: bool = ShipTalents.is_owned(screen.profile, screen.ship, to)
	var open: bool = ShipTalents.is_reachable(screen.profile, screen.ship, to)
	var path := PackedVector2Array([link[2], link[3]])
	if screen.look == TalentTreeLayout.Look.CIRCUIT and not is_equal_approx(path[0].y, path[1].y):
		var bend: float = (path[0].x + path[1].x) * 0.5 - 10.0
		path = PackedVector2Array([path[0], Vector2(bend, path[0].y), Vector2(bend + 20.0, path[1].y), path[1]])
	var width: float = 3.0 if screen.look == TalentTreeLayout.Look.STAR_MAP else 5.0
	draw_polyline(path, Color(0.0, 0.0, 0.02, 0.9), width + 5.0)
	if owned_from and owned_to:
		draw_polyline(path, Color(GOLD, 0.25), width + 9.0)
		draw_polyline(path, GOLD, width)
		var spot: Vector2 = _along(path, fposmod(_time * 0.7 + from.tier * 0.21 + from.column * 0.13, 1.0))
		draw_circle(spot, width + 2.0, Color(1.0, 0.95, 0.75, 0.5))
		draw_circle(spot, width * 0.8, Color.WHITE)
	elif open:
		draw_polyline(path, Color(color, 0.85 if owned_from else 0.45), width)
	else:
		draw_polyline(path, Color(0.28, 0.3, 0.38, 0.9), width - 1.0)


func _along(path: PackedVector2Array, share: float) -> Vector2:
	var total: float = 0.0
	for i: int in path.size() - 1:
		total += path[i].distance_to(path[i + 1])
	var left: float = total * share
	for i: int in path.size() - 1:
		var part: float = path[i].distance_to(path[i + 1])
		if left <= part:
			return path[i].lerp(path[i + 1], left / maxf(part, 0.001))
		left -= part
	return path[-1]


func _spent(branch: int) -> int:
	return ShipTalents.get_spent(screen.profile, screen.ship, branch)


func _text(at: Vector2, text: String, font_size: int, color: Color, centered: bool = true) -> void:
	var width: float = NeonUi.PIXEL_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var start: Vector2 = at - Vector2(width * 0.5 if centered else 0.0, 0.0)
	draw_string_outline(NeonUi.PIXEL_FONT, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0.0, 0.0, 0.02))
	draw_string(NeonUi.PIXEL_FONT, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## Cores the row asks for: a small plate, lit when the row is open.
func _gate(center: Vector2, branch: int, tier: int) -> void:
	var open: bool = _spent(branch) >= ShipTalents.row_requirement(tier)
	var color: Color = TalentTreeScreen.BRANCH_COLORS[branch] if open else Color(0.5, 0.52, 0.6)
	var box := Rect2(center - Vector2(18.0, 12.0), Vector2(36.0, 24.0))
	draw_rect(box.grow(2.0), color.darkened(0.2))
	draw_rect(box, Color(0.02, 0.02, 0.05))
	_text(center + Vector2(0.0, 7.0), str(ShipTalents.row_requirement(tier)), 22, color)


func _frame(rect: Rect2, color: Color) -> void:
	for ring: int in 4:
		draw_rect(rect.grow(3.0 + ring * 2.0), Color(color, 0.13 - ring * 0.03), false, 2.0)
	draw_rect(rect, Color(0.01, 0.01, 0.03), false, 6.0)
	draw_rect(rect, color, false, 2.0)
	# Riveted corners.
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var inward: Vector2 = (rect.get_center() - corner).sign()
		var box := Rect2(corner - Vector2(3.0, 3.0), Vector2.ZERO).expand(corner + inward * 19.0)
		draw_rect(box, Color(0.01, 0.01, 0.03))
		draw_rect(box.grow(-2.0), color.darkened(0.35))
		draw_rect(Rect2(corner + inward * 8.0 - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), color.lightened(0.5))


func _draw_panels() -> void:
	for branch: int in 3:
		var rect: Rect2 = TalentTreeLayout.panel_rect(branch)
		var color: Color = TalentTreeScreen.BRANCH_COLORS[branch]
		draw_texture_rect(_backdrops[BRANCH_ART[branch]] as Texture2D, rect, false)
		var middle: float = TalentTreeLayout.node_center(screen.look, branch, 1, 1).x
		for tier: int in range(2, ShipTalents.ROWS + 1):
			var y: float = TalentTreeLayout.node_center(screen.look, branch, tier, 1).y
			var open: bool = _spent(branch) >= ShipTalents.row_requirement(tier)
			draw_dashed_line(Vector2(rect.position.x + 60.0, y - 49.0), Vector2(rect.end.x - 20.0, y - 49.0),
					Color(color, 0.5) if open else Color(0.5, 0.52, 0.6, 0.35), 2.0, 8.0)
			_gate(Vector2(rect.position.x + 36.0, y), branch, tier)
		_text(Vector2(middle, TalentTreeLayout.node_center(screen.look, branch, 5, 1).y + 8.0), "ELIGE", 20, Color(1, 1, 1, 0.75))
		_frame(rect, color)
		_text(Vector2(rect.get_center().x, rect.position.y + 32.0),
				"%s · %d" % [TalentTreeScreen.BRANCH_NAMES[branch], _spent(branch)], 32, color)


func _draw_star_map() -> void:
	draw_texture_rect(_backdrops["star_map"] as Texture2D, Rect2(Vector2.ZERO, TalentTreeLayout.BOARD), false)
	var center: Vector2 = TalentTreeLayout.CENTER
	for tier: int in range(1, ShipTalents.ROWS + 1):
		var radius: float = TalentTreeLayout.ORBITS[tier - 1]
		for branch: int in 3:
			var open: bool = _spent(branch) >= ShipTalents.row_requirement(tier)
			var color: Color = TalentTreeScreen.BRANCH_COLORS[branch]
			var middle: float = TalentTreeLayout.BRANCH_ANGLES[branch]
			var arc := PackedVector2Array()
			for i: int in 41:
				var direction: Vector2 = Vector2.from_angle(deg_to_rad(middle - 56.0 + 112.0 * i / 40.0))
				arc.append(center + Vector2(direction.x * TalentTreeLayout.STRETCH, direction.y) * radius)
			draw_polyline(arc, Color(color, 0.55) if open else Color(0.5, 0.52, 0.62, 0.22), 2.0)
			if tier > 1:
				_gate(arc[0], branch, tier)
	# The ship's own glow and the beams that feed the first row.
	for ring: int in 6:
		draw_circle(center, 74.0 - ring * 9.0, Color(screen.ship.color, 0.05))
	for branch: int in 3:
		var color: Color = TalentTreeScreen.BRANCH_COLORS[branch]
		for node: TalentNode in ShipTalents.get_row(screen.ship, branch, 1):
			var owned: bool = ShipTalents.is_owned(screen.profile, screen.ship, node)
			var to: Vector2 = _center(node)
			draw_line(center + (to - center) * 0.45, to, GOLD if owned else Color(color, 0.4), 3.0)
	var labels: Array[Vector2] = [Vector2(300.0, 200.0), Vector2(1300.0, 200.0), Vector2(1090.0, 850.0)]
	for branch: int in 3:
		_text(labels[branch], "%s · %d" % [TalentTreeScreen.BRANCH_NAMES[branch], _spent(branch)], 34,
				TalentTreeScreen.BRANCH_COLORS[branch])


func _draw_circuit() -> void:
	draw_texture_rect(_backdrops["circuit"] as Texture2D, Rect2(Vector2.ZERO, TalentTreeLayout.BOARD), false)
	for branch: int in 3:
		var rect: Rect2 = TalentTreeLayout.lane_rect(branch)
		var color: Color = TalentTreeScreen.BRANCH_COLORS[branch]
		# Main cable from the ship to the lane.
		var plug := PackedVector2Array([Vector2(170.0, 300.0), Vector2(296.0, 300.0), Vector2(296.0, rect.get_center().y),
				Vector2(rect.position.x, rect.get_center().y)])
		draw_polyline(plug, Color(0.0, 0.0, 0.02), 12.0)
		draw_polyline(plug, color if _spent(branch) > 0 else color.darkened(0.6), 5.0)
		draw_rect(rect, Color(color.darkened(0.9), 0.88))
		for tier: int in range(1, ShipTalents.ROWS + 1):
			var x: float = TalentTreeLayout.node_center(screen.look, branch, tier, 1).x
			var open: bool = _spent(branch) >= ShipTalents.row_requirement(tier)
			var cell := Rect2(Vector2(x - 72.0, rect.position.y + 6.0), Vector2(144.0, rect.size.y - 12.0))
			draw_rect(cell, Color(color, 0.10 if open else 0.03))
			if tier > 1:
				_gate(Vector2(x - 78.0, rect.position.y + 24.0), branch, tier)
			for node: TalentNode in ShipTalents.get_row(screen.ship, branch, 1) if tier == 1 else []:
				var to: Vector2 = _center(node)
				draw_line(Vector2(rect.position.x, to.y), to, GOLD if ShipTalents.is_owned(screen.profile, screen.ship, node)
						else Color(color, 0.6), 5.0)
			if tier == ShipTalents.ROWS:
				_text(Vector2(x, rect.position.y + 131.0), "ELIGE", 18, Color(1, 1, 1, 0.75))
		_frame(rect, color)
		draw_set_transform(Vector2(rect.position.x + 28.0, rect.get_center().y), -PI * 0.5)
		_text(Vector2(0.0, 8.0), "%s · %d" % [TalentTreeScreen.BRANCH_NAMES[branch], _spent(branch)], 26, color)
		draw_set_transform(Vector2.ZERO)
