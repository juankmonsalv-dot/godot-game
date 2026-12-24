class_name MapView
extends Control
## Draws a RunMapData as a neon route chart, bottom (first floor) to top
## (boss): dotted links, one icon per node type, the path already flown lit
## up and the reachable nodes pulsing. Mouse or arrows + Enter pick a node.
## Knows nothing of the run: MapScreen feeds it and listens to node_picked.

signal node_picked(node: MapNode)
signal focus_node_changed(node: MapNode)

const NODE_RADIUS: float = 22.0
const BOSS_RADIUS: float = 40.0
const MARGIN := Vector2(150.0, 60.0)
## Nodes shift a little from the grid so the map does not look like a table.
const JITTER: float = 14.0
## Seconds for the map to draw itself in when opened.
const REVEAL_TIME: float = 0.8

const TYPE_COLORS: Dictionary = {
	MapNode.Type.COMBAT: Color(0.2, 0.9, 1.0),
	MapNode.Type.ELITE: Color(1.0, 0.3, 0.35),
	MapNode.Type.EVENT: Color(1.0, 0.6, 0.2),
	MapNode.Type.DECISION: Color(1.0, 0.3, 0.9),
	MapNode.Type.SHOP: Color(1.0, 0.85, 0.3),
	MapNode.Type.BOSS: Color(1.0, 0.2, 0.3),
	MapNode.Type.WORKSHOP: Color(0.35, 1.0, 0.55),
	MapNode.Type.TREASURE: Color(0.55, 0.75, 1.0),
	MapNode.Type.HOME: Color(0.5, 1.0, 0.6),
	MapNode.Type.ENDLESS: Color(0.85, 0.4, 1.0),
}

var map: RunMapData
var available: Array[MapNode] = []
## Node under the mouse or chosen with the arrows (null = none).
var focused: MapNode
## False = the map is only shown (no picking).
var interactive: bool = true

var _positions: Dictionary = {}
var _time: float = 0.0
var _reveal: float = 1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	resized.connect(_layout)


func show_map(new_map: RunMapData, reachable: Array[MapNode], animate: bool = true) -> void:
	map = new_map
	available = reachable.duplicate()
	focused = available[0] if interactive and not available.is_empty() else null
	_reveal = 0.0 if animate else 1.0
	_layout()
	focus_node_changed.emit(focused)
	queue_redraw()


func get_node_position(node: MapNode) -> Vector2:
	return _positions.get(node, Vector2.ZERO)


## Picks `node` if it is reachable. Returns false otherwise.
func pick(node: MapNode) -> bool:
	if node == null or not available.has(node):
		return false
	node_picked.emit(node)
	return true


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	if _reveal < 1.0:
		_reveal = minf(1.0, _reveal + delta / REVEAL_TIME)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if map == null or not interactive:
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		var hovered: MapNode = _node_at(motion.position)
		if hovered != null and hovered != focused:
			_set_focus(hovered)
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var node: MapNode = _node_at(click.position)
		if node != null and pick(node):
			accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if map == null or not interactive or available.is_empty() or not is_visible_in_tree():
		return
	var index: int = available.find(focused)
	if event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		_set_focus(available[posmod(index - 1, available.size())])
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right"):
		_set_focus(available[posmod(index + 1, available.size())])
	elif event.is_action_pressed(&"ui_accept"):
		pick(focused if focused != null else available[0])
	else:
		return
	get_viewport().set_input_as_handled()


func _set_focus(node: MapNode) -> void:
	focused = node
	if available.has(node):
		Sfx.play(&"ui_hover")
	focus_node_changed.emit(node)


func _node_at(point: Vector2) -> MapNode:
	var best: MapNode = null
	var best_distance: float = INF
	for node: MapNode in _positions:
		var radius: float = (BOSS_RADIUS if node.type == MapNode.Type.BOSS else NODE_RADIUS) + 10.0
		var distance: float = point.distance_to(_positions[node])
		if distance <= radius and distance < best_distance:
			best = node
			best_distance = distance
	return best


func _layout() -> void:
	_positions.clear()
	if map == null:
		return
	var rows: int = map.get_row_count()
	var area := Rect2(MARGIN, size - MARGIN * 2.0)
	var row_gap: float = area.size.y / float(maxi(1, rows - 1))
	var column_gap: float = area.size.x / float(maxi(1, map.columns - 1))
	for node: MapNode in map.get_all_nodes():
		var x: float = area.position.x + column_gap * float(node.column)
		var y: float = area.end.y - row_gap * float(node.row)
		if node.type == MapNode.Type.BOSS:
			x = area.position.x + area.size.x * 0.5
		else:
			# Same node, same offset: stable between redraws and openings.
			var h: int = absi(hash(Vector3i(map.first_floor, node.row, node.column)))
			x += (float(h % 1000) / 1000.0 - 0.5) * JITTER * 2.0
			y += (float((h / 1000) % 1000) / 1000.0 - 0.5) * JITTER * 2.0
		_positions[node] = Vector2(x, y)


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	if map == null:
		return
	var palette: NeonPalette = NeonPalette.current()
	var shown_rows: float = _reveal * float(map.get_row_count() + 1)
	_draw_floor_labels(palette, shown_rows)
	var current: MapNode = map.get_current()
	for node: MapNode in map.get_all_nodes():
		if float(node.row) + 1.0 > shown_rows:
			continue
		for target: MapNode in node.next:
			_draw_link(palette, node, target, current)
	for node: MapNode in map.get_all_nodes():
		var appear: float = clampf(shown_rows - float(node.row), 0.0, 1.0)
		if appear > 0.0:
			_draw_node(palette, node, current, appear)


func _draw_floor_labels(palette: NeonPalette, shown_rows: float) -> void:
	var font: Font = get_theme_default_font()
	for row: int in map.get_row_count():
		if float(row) + 1.0 > shown_rows:
			continue
		var nodes: Array[MapNode] = map.get_row(row)
		if nodes.is_empty():
			continue
		var y: float = size.y - MARGIN.y - (size.y - MARGIN.y * 2.0) / float(maxi(1, map.get_row_count() - 1)) * float(row)
		var text: String = "Piso %d" % (map.first_floor + row)
		draw_string(font, Vector2(16.0, y + 6.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16,
				Color(palette.text_dim, 0.8))


func _draw_link(palette: NeonPalette, from: MapNode, to: MapNode, current: MapNode) -> void:
	var a: Vector2 = _positions[from]
	var b: Vector2 = _positions[to]
	var direction: Vector2 = (b - a).normalized()
	a += direction * _radius(from)
	b -= direction * _radius(to)
	if from.visited and to.visited:
		draw_line(a, b, palette.glow(palette.primary), 3.0, true)
	elif from == current and available.has(to):
		var pulse: float = 0.6 + 0.4 * sin(_time * 5.0)
		var color: Color = palette.glow(palette.accent) if to == focused else Color(palette.accent, pulse)
		draw_dashed_line(a, b, color, 3.0 if to == focused else 2.0, 9.0, true)
	else:
		var dim: float = 0.15 if _is_past(from) else 0.35
		draw_dashed_line(a, b, Color(palette.text_dim, dim), 2.0, 7.0, true)


func _draw_node(palette: NeonPalette, node: MapNode, current: MapNode, appear: float) -> void:
	var center: Vector2 = _positions[node]
	var color: Color = TYPE_COLORS.get(node.type, palette.primary)
	var radius: float = _radius(node) * (0.6 + 0.4 * appear)
	var reachable: bool = available.has(node)
	var alpha: float = appear
	if _is_past(node) and not node.visited:
		alpha *= 0.3
	elif not reachable and not node.visited:
		alpha *= 0.75
	if reachable:
		var pulse: float = 0.5 + 0.5 * sin(_time * 4.0 + float(node.column))
		radius *= 1.0 + 0.06 * pulse
		draw_arc(center, radius + 7.0 + 3.0 * pulse, 0.0, TAU, 40, Color(color, 0.35 + 0.35 * pulse), 2.0, true)
	if node == focused:
		radius *= 1.15
		draw_arc(center, radius + 12.0, 0.0, TAU, 48, palette.glow(palette.accent), 3.0, true)
	var fill: Color = Color(palette.panel, 0.95 * alpha)
	if node.visited:
		fill = Color(color.darkened(0.6), 0.95 * alpha)
	draw_circle(center, radius, fill)
	var edge: Color = Color(palette.glow(color) if reachable or node == focused else color, alpha)
	draw_arc(center, radius, 0.0, TAU, 40, edge, 2.5, true)
	draw_icon(self, node.type, center, radius * 0.62, Color(color.lightened(0.2), alpha))
	if node == current:
		_draw_here_marker(palette, center + Vector2(radius + 14.0, 0.0))


func _draw_here_marker(palette: NeonPalette, at: Vector2) -> void:
	var bob: float = sin(_time * 3.0) * 3.0
	var tip := at + Vector2(bob, 0.0)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(12.0, -8.0), tip + Vector2(12.0, 8.0)]),
			palette.glow(palette.heal))


## Small neon glyph for each type, drawn with lines (no textures).
static func draw_icon(canvas: CanvasItem, type: MapNode.Type, c: Vector2, s: float, color: Color) -> void:
	match type:
		MapNode.Type.COMBAT:
			# Crosshair.
			canvas.draw_arc(c, s * 0.62, 0.0, TAU, 24, color, 2.0, true)
			for angle: float in [0.0, PI * 0.5, PI, PI * 1.5]:
				var d := Vector2.from_angle(angle)
				canvas.draw_line(c + d * s * 0.3, c + d * s, color, 2.0, true)
		MapNode.Type.ELITE:
			# Spiked star.
			var points := PackedVector2Array()
			for i: int in 16:
				var r: float = s if i % 2 == 0 else s * 0.45
				points.append(c + Vector2.from_angle(TAU * float(i) / 16.0 - PI * 0.5) * r)
			points.append(points[0])
			canvas.draw_polyline(points, color, 2.0, true)
			canvas.draw_circle(c, s * 0.2, color)
		MapNode.Type.EVENT:
			# Warning triangle with "!".
			var tri := PackedVector2Array([c + Vector2(0.0, -s), c + Vector2(s * 0.92, s * 0.7),
					c + Vector2(-s * 0.92, s * 0.7), c + Vector2(0.0, -s)])
			canvas.draw_polyline(tri, color, 2.0, true)
			canvas.draw_line(c + Vector2(0.0, -s * 0.4), c + Vector2(0.0, s * 0.2), color, 2.5, true)
			canvas.draw_circle(c + Vector2(0.0, s * 0.45), 2.0, color)
		MapNode.Type.DECISION:
			_draw_glyph(canvas, "?", c, s, color)
		MapNode.Type.SHOP:
			_draw_glyph(canvas, "$", c, s, color)
		MapNode.Type.WORKSHOP:
			# Wrench.
			var a: Vector2 = c + Vector2(-s * 0.6, s * 0.6)
			var b: Vector2 = c + Vector2(s * 0.35, -s * 0.35)
			canvas.draw_line(a, b, color, 3.0, true)
			canvas.draw_arc(b + Vector2(s * 0.2, -s * 0.2), s * 0.38, PI * 0.25, PI * 1.85, 16, color, 2.5, true)
			canvas.draw_circle(a, s * 0.12, color)
		MapNode.Type.TREASURE:
			# Cut gem.
			var gem := PackedVector2Array([c + Vector2(-s * 0.9, -s * 0.25), c + Vector2(-s * 0.45, -s * 0.75),
					c + Vector2(s * 0.45, -s * 0.75), c + Vector2(s * 0.9, -s * 0.25), c + Vector2(0.0, s * 0.9),
					c + Vector2(-s * 0.9, -s * 0.25), c + Vector2(s * 0.9, -s * 0.25)])
			canvas.draw_polyline(gem, color, 2.0, true)
			canvas.draw_line(c + Vector2(-s * 0.3, -s * 0.25), c + Vector2(0.0, s * 0.9), color, 1.5, true)
			canvas.draw_line(c + Vector2(s * 0.3, -s * 0.25), c + Vector2(0.0, s * 0.9), color, 1.5, true)
		MapNode.Type.HOME:
			# House.
			var house := PackedVector2Array([c + Vector2(-s, 0.0), c + Vector2(0.0, -s), c + Vector2(s, 0.0),
					c + Vector2(s * 0.7, 0.0), c + Vector2(s * 0.7, s * 0.85), c + Vector2(-s * 0.7, s * 0.85),
					c + Vector2(-s * 0.7, 0.0), c + Vector2(-s, 0.0)])
			canvas.draw_polyline(house, color, 2.0, true)
		MapNode.Type.ENDLESS:
			# Infinity sign.
			var loop := PackedVector2Array()
			for i: int in 33:
				var t: float = TAU * float(i) / 32.0
				loop.append(c + Vector2(cos(t), sin(t) * cos(t)) * s * 1.2 / (1.0 + sin(t) * sin(t)))
			canvas.draw_polyline(loop, color, 2.5, true)
		MapNode.Type.BOSS:
			# Horned crest with an eye.
			var crest := PackedVector2Array([
				c + Vector2(-s, -s * 0.9), c + Vector2(-s * 0.45, -s * 0.2), c + Vector2(0.0, -s * 0.55),
				c + Vector2(s * 0.45, -s * 0.2), c + Vector2(s, -s * 0.9), c + Vector2(s * 0.8, s * 0.5),
				c + Vector2(0.0, s), c + Vector2(-s * 0.8, s * 0.5), c + Vector2(-s, -s * 0.9)])
			canvas.draw_polyline(crest, color, 2.5, true)
			canvas.draw_arc(c + Vector2(0.0, s * 0.15), s * 0.28, 0.0, TAU, 20, color, 2.0, true)
			canvas.draw_circle(c + Vector2(0.0, s * 0.15), s * 0.1, color)


static func _draw_glyph(canvas: CanvasItem, text: String, c: Vector2, s: float, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var font_size: int = maxi(8, int(s * 2.0))
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var ascent: float = font.get_ascent(font_size)
	canvas.draw_string(font, c + Vector2(-width * 0.5, ascent * 0.38), text, HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, font_size, color)


func _radius(node: MapNode) -> float:
	return BOSS_RADIUS if node.type == MapNode.Type.BOSS else NODE_RADIUS


## Rows already behind the player (nodes there can no longer be picked).
func _is_past(node: MapNode) -> bool:
	var current: MapNode = map.get_current()
	return current != null and node.row <= current.row and not available.has(node)
