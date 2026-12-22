class_name TalentTreeLinks
extends Control
## What is behind the talents of the tree: the circuit board, cables between
## rows (dark, lit when the row is open, gold with running sparks when both
## ends are owned) and the gates with the cores each row asks for.

## Grey: it is painted with the ship's colour.
const BACKDROP: Texture2D = preload("res://assets/textures/talents/backdrops/circuit.png")

var screen: TalentTreeScreen

var _time: float = 0.0
## [from TalentNode, to TalentNode, from point, to point]
var _links: Array[Array] = []


func setup(owner_screen: TalentTreeScreen) -> void:
	screen = owner_screen
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for branch: int in 3:
		for tier: int in range(1, ShipTalents.ROWS):
			for from: TalentNode in ShipTalents.get_row(screen.ship, branch, tier):
				for to: TalentNode in ShipTalents.get_row(screen.ship, branch, tier + 1):
					# Straight down; the middle column also feeds both capstones.
					if from.column == to.column or (tier == ShipTalents.ROWS - 1 and from.column == 1):
						_links.append([from, to, _center(from), _center(to)])


func _center(node: TalentNode) -> Vector2:
	return TalentTreeLayout.node_center(node.branch, node.tier, node.column)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if screen == null:
		return
	_draw_circuit()
	for link: Array in _links:
		_draw_link(link)


func _draw_link(link: Array) -> void:
	var from: TalentNode = link[0]
	var to: TalentNode = link[1]
	var color: Color = screen.lane_color(from.branch)
	var owned_from: bool = ShipTalents.is_owned(screen.profile, screen.ship, from)
	var owned_to: bool = ShipTalents.is_owned(screen.profile, screen.ship, to)
	var open: bool = ShipTalents.is_reachable(screen.profile, screen.ship, to)
	var path := PackedVector2Array([link[2], link[3]])
	if not is_equal_approx(path[0].y, path[1].y):
		var bend: float = (path[0].x + path[1].x) * 0.5 - 10.0
		path = PackedVector2Array([path[0], Vector2(bend, path[0].y), Vector2(bend + 20.0, path[1].y), path[1]])
	var width: float = 5.0
	var live: Color = TalentTreeLayout.live_color(color)
	draw_polyline(path, Color(0.0, 0.0, 0.02, 0.9), width + 5.0)
	if owned_from and owned_to:
		draw_polyline(path, Color(color, 0.4), width + 9.0)
		draw_polyline(path, live, width)
		var spot: Vector2 = _along(path, fposmod(_time * 0.7 + from.tier * 0.21 + from.column * 0.13, 1.0))
		draw_circle(spot, width + 2.0, Color(live, 0.6))
		draw_circle(spot, width * 0.8, Color.WHITE)
	elif open:
		draw_polyline(path, Color(color, 0.85 if owned_from else 0.45), width)
	else:
		draw_polyline(path, Color(color.darkened(0.7), 0.95), width - 1.0)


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
	var color: Color = screen.lane_color(branch) if open else screen.lane_color(branch).darkened(0.45)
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


func _draw_circuit() -> void:
	draw_texture_rect(BACKDROP, Rect2(Vector2.ZERO, TalentTreeLayout.BOARD), false,
			screen.ship.color.lerp(Color.WHITE, 0.1))
	for branch: int in 3:
		var rect: Rect2 = TalentTreeLayout.lane_rect(branch)
		var color: Color = screen.lane_color(branch)
		# Main cable from the ship to the lane.
		var plug := PackedVector2Array([TalentTreeLayout.SHIP_CENTER, Vector2(296.0, 300.0), Vector2(296.0, rect.get_center().y),
				Vector2(rect.position.x, rect.get_center().y)])
		draw_polyline(plug, Color(0.0, 0.0, 0.02), 12.0)
		draw_polyline(plug, color if _spent(branch) > 0 else color.darkened(0.6), 5.0)
		draw_rect(rect, Color(color.darkened(0.88), 0.9))
		for tier: int in range(1, ShipTalents.ROWS + 1):
			var x: float = TalentTreeLayout.node_center(branch, tier, 1).x
			var open: bool = _spent(branch) >= ShipTalents.row_requirement(tier)
			var cell := Rect2(Vector2(x - 72.0, rect.position.y + 6.0), Vector2(144.0, rect.size.y - 12.0))
			draw_rect(cell, Color(color, 0.10 if open else 0.03))
			if tier > 1:
				_gate(Vector2(x - 78.0, rect.position.y + 24.0), branch, tier)
			for node: TalentNode in ShipTalents.get_row(screen.ship, branch, 1) if tier == 1 else []:
				var to: Vector2 = _center(node)
				draw_line(Vector2(rect.position.x + 50.0, to.y), to, TalentTreeLayout.live_color(color) if ShipTalents.is_owned(screen.profile, screen.ship, node)
						else Color(color, 0.6), 5.0)
			if tier == ShipTalents.ROWS:
				_text(Vector2(x, rect.position.y + 131.0), "ELIGE", 18, Color(1, 1, 1, 0.75))
		_frame(rect, color)
		draw_set_transform(Vector2(rect.position.x + 28.0, rect.get_center().y), -PI * 0.5)
		_text(Vector2(0.0, 8.0), "%s · %d" % [TalentTreeScreen.BRANCH_NAMES[branch], _spent(branch)], 26, color)
		draw_set_transform(Vector2.ZERO)
	# Socket the ship is plugged into.
	var paint: Color = screen.ship.color
	for ring: int in 5:
		draw_circle(TalentTreeLayout.SHIP_CENTER, 122.0 - ring * 5.0, Color(paint, 0.05))
	draw_circle(TalentTreeLayout.SHIP_CENTER, 96.0, paint.darkened(0.9))
	draw_arc(TalentTreeLayout.SHIP_CENTER, 98.0, 0.0, TAU, 64, paint.darkened(0.3), 4.0)
	for pin: int in 12:
		var out: Vector2 = Vector2.from_angle(TAU * pin / 12.0 + _time * 0.1)
		draw_line(TalentTreeLayout.SHIP_CENTER + out * 102.0, TalentTreeLayout.SHIP_CENTER + out * 112.0, paint, 5.0)
