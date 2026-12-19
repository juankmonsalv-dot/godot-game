class_name MenuMap
extends Control
## The main menu drawn as a route map: dotted routes between the menu places,
## the jump portal in the middle (Play), beacons near the edges (Options, Test,
## Quit, Codex) and the player's ship orbiting whichever one has focus. The buttons
## stay plain Buttons laid out in the scene (keyboard, mouse and touch come for
## free): each button's anchor point is the centre of its place on the map.

const MenuBeacon := preload("res://ui/menus/main_menu/menu_beacon.gd")

const ROUTE_COLOR := Color(0.45, 0.6, 1.0)
## Decorative waypoints (fractions of the screen) that make it read as a map.
const WAYPOINTS: Array[Vector2] = [
	Vector2(0.31, 0.27), Vector2(0.67, 0.3), Vector2(0.3, 0.62),
	Vector2(0.46, 0.86), Vector2(0.9, 0.2),
]
## Routes as pairs of indices: 0..4 = places (play, options, test, quit, codex),
## 5.. = waypoints.
const ROUTES: Array[Vector2i] = [
	Vector2i(1, 5), Vector2i(5, 0), Vector2i(1, 7), Vector2i(7, 0), Vector2i(0, 6),
	Vector2i(6, 2), Vector2i(0, 3), Vector2i(7, 4), Vector2i(8, 3), Vector2i(6, 9),
	Vector2i(9, 2), Vector2i(4, 8),
]
const DOT_STEP: float = 18.0
const SHIP_SCALE: float = 1.6
## Seconds the ship takes to dive into the portal before the run starts.
const DIVE_TIME: float = 0.55

## Colours of [play, options, test, quit, codex].
@export var beacon_colors: Array[Color] = [
	Color(1.0, 0.3, 0.9), Color(0.3, 0.9, 1.0), Color(1.0, 0.78, 0.3), Color(0.7, 0.72, 0.9),
	Color(0.4, 1.0, 0.6),
]
@export var portal_radius: float = 100.0

## Child buttons, play first: [play, options, test, quit, codex].
var place_buttons: Array[Button] = []

var _portal: RoutePortal
var _beacons: Array[Node2D] = []
var _ship: Node2D
var _ship_art: PixelShipArt
var _focus_index: int = 0
var _orbit: float = 0.0
var _time: float = 0.0
var _diving: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for button_name: String in ["PlayButton", "OptionsButton", "TestButton", "QuitButton", "CodexButton"]:
		place_buttons.append(get_node(button_name) as Button)
	_portal = RoutePortal.new()
	_portal.name = "PlayPortal"
	_portal.decorative = true
	_portal.radius = portal_radius
	_portal.inward = Vector2.DOWN
	var place := MapNode.new()
	place.type = MapNode.Type.DECISION
	_portal.node = place
	_portal.revealed = true
	add_child(_portal)
	move_child(_portal, 0)  # under the button texts
	for i: int in range(1, place_buttons.size()):
		var beacon: Node2D = MenuBeacon.new()
		beacon.color = beacon_colors[i] if i < beacon_colors.size() else ROUTE_COLOR
		add_child(beacon)
		move_child(beacon, 0)
		_beacons.append(beacon)
	var radius: float = float(ShipDesigns.get_shape(&"player")["radius"])
	_ship_art = PixelShipArt.get_art(&"player", radius)
	_ship = Node2D.new()
	_ship.name = "Ship"
	_ship.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ship.scale = Vector2.ONE * SHIP_SCALE
	_ship.draw.connect(func() -> void: _ship_art.draw(_ship))
	add_child(_ship)
	for i: int in place_buttons.size():
		var button: Button = place_buttons[i]
		button.focus_entered.connect(_on_place_focused.bind(i))
		button.mouse_entered.connect(button.grab_focus)
	resized.connect(_layout)
	_layout.call_deferred()


## Centre of place `index` (0 play, 1 options, 2 test, 3 quit, 4 codex) in map space.
func get_place_center(index: int) -> Vector2:
	var button: Button = place_buttons[index]
	return button.position - Vector2(button.offset_left, button.offset_top)


func get_ship_position() -> Vector2:
	return _ship.position


## Flies the ship into the portal; awaits until it is inside.
func dive_into_portal() -> void:
	_diving = true
	var target: Vector2 = get_place_center(0)
	var tween: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_ship, "position", target, DIVE_TIME)
	tween.tween_property(_ship, "rotation", (target - _ship.position).angle(), DIVE_TIME * 0.4)
	tween.tween_property(_ship, "scale", Vector2.ONE * 0.2, DIVE_TIME)
	tween.tween_property(_ship, "modulate:a", 0.0, DIVE_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_EXPO)
	await tween.finished


func _layout() -> void:
	if place_buttons.is_empty():
		return
	_portal.position = get_place_center(0)
	for i: int in _beacons.size():
		_beacons[i].position = get_place_center(i + 1)
	if _ship.position == Vector2.ZERO:
		_ship.position = _orbit_point(_focus_index, _orbit)
	queue_redraw()


func _on_place_focused(index: int) -> void:
	_focus_index = index
	for i: int in _beacons.size():
		_beacons[i].set(&"focused", i + 1 == index)


func _place_radius(index: int) -> float:
	return portal_radius * 1.45 if index == 0 else 92.0


func _orbit_point(index: int, angle: float) -> Vector2:
	var r: float = _place_radius(index)
	# Flattened orbit so it reads as flying around the place, not over it.
	return get_place_center(index) + Vector2(cos(angle) * r, sin(angle) * r * 0.45)


func _process(delta: float) -> void:
	_time += delta
	if not _diving and not place_buttons.is_empty():
		_orbit = fmod(_orbit + delta * 0.9, TAU)
		var goal: Vector2 = _orbit_point(_focus_index, _orbit)
		var before: Vector2 = _ship.position
		_ship.position = before.lerp(goal, 1.0 - exp(-delta * 6.0))
		var step: Vector2 = _ship.position - before
		if step.length() > 0.05:
			_ship.rotation = lerp_angle(_ship.rotation, step.angle(), 1.0 - exp(-delta * 10.0))
		_ship.queue_redraw()
	queue_redraw()


func _point(index: int) -> Vector2:
	if index < place_buttons.size():
		return get_place_center(index)
	return WAYPOINTS[index - place_buttons.size()] * size


func _draw() -> void:
	if place_buttons.is_empty():
		return
	var palette: NeonPalette = NeonPalette.current()
	var focus: Vector2 = get_place_center(_focus_index)
	for route: Vector2i in ROUTES:
		var a: Vector2 = _point(route.x)
		var b: Vector2 = _point(route.y)
		# A gentle bend: control point pushed off the middle, sideways.
		var bend: Vector2 = (b - a).orthogonal() * 0.12
		var control: Vector2 = (a + b) * 0.5 + bend
		var count: int = maxi(2, int(a.distance_to(b) / DOT_STEP))
		for k: int in range(1, count):
			var t: float = float(k) / count
			var p: Vector2 = a.lerp(control, t).lerp(control.lerp(b, t), t)
			# Skip dots inside the places themselves.
			if _inside_place(p):
				continue
			# A light pulse runs out from the focused place.
			var wave: float = 0.5 + 0.5 * sin(p.distance_to(focus) * 0.03 - _time * 4.0)
			var color := palette.glow(Color(ROUTE_COLOR, 0.3 + 0.5 * wave), 1.0 + 0.6 * wave)
			draw_rect(Rect2(p.floor() - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), color)
	if _focus_index == 0:
		_draw_portal_brackets(palette)
	for w: Vector2 in WAYPOINTS:
		var p: Vector2 = (w * size).floor()
		var d: float = 9.0
		var diamond := PackedVector2Array([p + Vector2(0, -d), p + Vector2(d, 0), p + Vector2(0, d), p + Vector2(-d, 0)])
		draw_colored_polygon(diamond, Color(0.04, 0.05, 0.12, 0.9))
		diamond.append(diamond[0])
		draw_polyline(diamond, Color(ROUTE_COLOR, 0.7), 2.0)
		draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3.0, 3.0)), palette.glow(Color(ROUTE_COLOR, 0.8)))


func _inside_place(p: Vector2) -> bool:
	for i: int in place_buttons.size():
		var r: float = portal_radius * 1.2 if i == 0 else 64.0
		var c: Vector2 = get_place_center(i)
		var d: Vector2 = p - c
		if i == 0:
			d.y /= RoutePortal.FLATTEN
		if d.length() < r:
			return true
	return false


## Four turning brackets on an oval around the portal while Play has focus.
func _draw_portal_brackets(palette: NeonPalette) -> void:
	var center: Vector2 = get_place_center(0)
	var rx: float = portal_radius * 1.4
	var color: Color = palette.glow(beacon_colors[0])
	for k: int in 4:
		var from: float = _time * 1.2 + TAU * float(k) / 4.0
		var arc := PackedVector2Array()
		for j: int in 9:
			var a: float = from + 0.7 * float(j) / 8.0
			arc.append(center + Vector2(cos(a) * rx, sin(a) * rx * RoutePortal.FLATTEN))
		draw_polyline(arc, color, 3.0, true)
