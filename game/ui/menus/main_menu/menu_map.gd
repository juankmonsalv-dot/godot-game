class_name MenuMap
extends Control
## The main menu drawn as a route map: dotted routes between the menu places,
## the jump portal in the middle (Play), beacons near the edges (Options, Test,
## Quit, Codex) and the player's ship orbiting whichever one has focus. The buttons
## stay plain Buttons laid out in the scene (keyboard, mouse and touch come for
## free): each button's anchor point is the centre of its place on the map.

const MenuStation := preload("res://ui/menus/main_menu/menu_station.gd")
const MenuGate := preload("res://ui/menus/main_menu/menu_gate.gd")
const BRIDGE: Texture2D = preload("res://assets/textures/menu/bridge.png")

## Three looks for Juan to pick from (issue #194).
enum Look { ROUTE, GATE, TABLE }

## Backdrop scene of each look.
const SCENES: Array[StringName] = [&"ocean_world", &"eclipse", &"spiral_galaxy"]
## Place centres (fractions of the screen): play, options, test, quit, codex.
const CENTERS: Array = [
	[Vector2(0.5, 0.52), Vector2(0.13, 0.36), Vector2(0.87, 0.47), Vector2(0.71, 0.78), Vector2(0.29, 0.78)],
	[Vector2(0.09, 0.42), Vector2(0.09, 0.654), Vector2(0.09, 0.771), Vector2(0.09, 0.888), Vector2(0.09, 0.537)],
	[Vector2(0.5, 0.5), Vector2(0.24, 0.545), Vector2(0.76, 0.545), Vector2(0.625, 0.715), Vector2(0.375, 0.715)],
]
const STATION_IDS: Array[StringName] = [&"options", &"test", &"quit", &"codex"]
const GATE_CENTER := Vector2(0.7, 0.54)
## Texel size of the menu art: the same as the backdrop's at 1080p.
const PIXEL: float = 5.0 / 3.0

static var look: Look = Look.ROUTE

const ROUTE_COLOR := Color(0.45, 0.6, 1.0)
## Decorative waypoints (fractions of the screen) that make it read as a map.
const WAYPOINTS: Array[Vector2] = [
	Vector2(0.31, 0.27), Vector2(0.67, 0.3), Vector2(0.3, 0.62),
	Vector2(0.46, 0.86), Vector2(0.78, 0.33),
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

var _gate: Node2D
var _mini: Node2D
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
	_gate = MenuGate.new()
	_gate.name = "PlayGate"
	_gate.tall = look == Look.GATE
	_gate.hologram = look == Look.TABLE
	_gate.color = beacon_colors[0]
	if look == Look.TABLE:
		_gate.pixel = PIXEL * 0.8
	add_child(_gate)
	move_child(_gate, 0)  # under the button texts
	portal_radius = _gate.get_radius()
	for i: int in STATION_IDS.size():
		var station: Node2D = MenuStation.new()
		station.id = STATION_IDS[i]
		station.color = beacon_colors[i + 1]
		station.hologram = look == Look.TABLE
		station.show_ring = look == Look.ROUTE
		if look != Look.ROUTE:
			station.pixel = PIXEL * (0.5 if look == Look.GATE else 0.8)
			station.radius = 40.0 if look == Look.GATE else 84.0
		add_child(station)
		move_child(station, 0)
		_beacons.append(station)
	if look == Look.TABLE:
		var bridge := Sprite2D.new()
		bridge.name = "Bridge"
		bridge.texture = BRIDGE
		add_child(bridge)
		move_child(bridge, 0)
		bridge.show_behind_parent = true
	if look == Look.GATE:
		# The Play row gets a small gate of its own.
		_mini = MenuGate.new()
		_mini.pixel = PIXEL * 0.36
		add_child(_mini)
		move_child(_mini, 0)
	var radius: float = float(ShipDesigns.get_shape(&"player")["radius"])
	_ship_art = PixelShipArt.get_art(&"player", radius)
	_ship = Node2D.new()
	_ship.name = "Ship"
	_ship.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ship.scale = Vector2.ONE * (SHIP_SCALE if look != Look.GATE else 3.0)
	_ship.draw.connect(func() -> void: _ship_art.draw(_ship))
	add_child(_ship)
	for i: int in place_buttons.size():
		var button: Button = place_buttons[i]
		button.focus_entered.connect(_on_place_focused.bind(i))
		button.mouse_entered.connect(button.grab_focus)
	resized.connect(_layout)
	Sfx.play.call_deferred(&"menu_open")
	_layout.call_deferred()


## Centre of place `index` (0 play, 1 options, 2 test, 3 quit, 4 codex) in map space.
func get_place_center(index: int) -> Vector2:
	if index == 0 and look == Look.GATE:
		return GATE_CENTER * size
	return (CENTERS[look][index] as Vector2) * size


func get_ship_position() -> Vector2:
	return _ship.position


## Flies the ship into the portal; awaits until it is inside.
func dive_into_portal() -> void:
	_diving = true
	Sfx.play(&"menu_gate")
	var target: Vector2 = get_place_center(0)
	_gate.focused = true
	var tween: Tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_ship, "position", target, DIVE_TIME)
	tween.tween_property(_ship, "rotation", (target - _ship.position).angle(), DIVE_TIME * 0.4)
	tween.tween_property(_ship, "scale", Vector2.ONE * 0.2, DIVE_TIME)
	tween.tween_property(_ship, "modulate:a", 0.0, DIVE_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_EXPO)
	tween.tween_property(_gate, "surge", 1.0, DIVE_TIME)
	await tween.finished


func _layout() -> void:
	if place_buttons.is_empty():
		return
	_gate.position = get_place_center(0)
	if _mini != null:
		_mini.position = (CENTERS[look][0] as Vector2) * size
	var bridge: Sprite2D = get_node_or_null(^"Bridge")
	if bridge != null:
		bridge.position = size * 0.5
		bridge.scale = Vector2.ONE * maxf(size.x / 1300.0, size.y / 540.0)
	for i: int in _beacons.size():
		_beacons[i].position = get_place_center(i + 1)
	if _ship.position == Vector2.ZERO:
		_ship.position = _orbit_point(_focus_index, _orbit)
	queue_redraw()


func _on_place_focused(index: int) -> void:
	if index != _focus_index and not _diving:
		Sfx.play(&"menu_travel", 0.0, 1.0 + 0.06 * index)
	_focus_index = index
	_gate.focused = index == 0
	for i: int in _beacons.size():
		_beacons[i].set(&"focused", i + 1 == index)


func _place_radius(index: int) -> float:
	return portal_radius * 1.2 if index == 0 else (118.0 if look == Look.ROUTE else 96.0)


func _orbit_point(index: int, angle: float) -> Vector2:
	if look == Look.GATE:
		# The ship waits in front of the gate; the list keeps the focus marks.
		return GATE_CENTER * size + Vector2(-150.0 + cos(angle) * 22.0, 205.0 + sin(angle * 2.0) * 12.0)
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
		if look == Look.GATE:
			_ship.rotation = lerp_angle(_ship.rotation, -PI * 0.33 + sin(_orbit) * 0.06, 1.0 - exp(-delta * 10.0))
		elif step.length() > 0.05:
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
	if look == Look.GATE:
		return
	if look == Look.TABLE:
		_draw_beams()
		return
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
		_draw_freighter(a, control, b, route.x * 7 + route.y * 3)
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
		var r: float = portal_radius * 1.1 if i == 0 else 104.0
		var c: Vector2 = get_place_center(i)
		var d: Vector2 = p - c
		if i == 0:
			d.y /= 0.55
		if d.length() < r:
			return true
	return false


## A small cargo ship going back and forth along a route, with its exhaust behind.
func _draw_freighter(a: Vector2, control: Vector2, b: Vector2, id: int) -> void:
	if id % 2 == 1:
		return
	var t: float = pingpong(_time * 0.045 + id * 0.37, 1.0)
	var ahead: float = 1.0 if fmod(_time * 0.045 + id * 0.37, 2.0) < 1.0 else -1.0
	var p: Vector2 = a.lerp(control, t).lerp(control.lerp(b, t), t)
	if _inside_place(p):
		return
	var dir: Vector2 = (a.lerp(control, t).direction_to(control.lerp(b, t)) * ahead)
	var side: Vector2 = dir.orthogonal()
	for k: int in 6:
		var q: Vector2 = (p - dir * (11.0 + k * 5.0)).floor()
		draw_rect(Rect2(q - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), Color(0.5, 0.85, 1.0, 0.7 - 0.11 * k))
	draw_colored_polygon(PackedVector2Array([p + dir * 12.0, p + side * 6.0 - dir * 2.0, p + side * 5.0 - dir * 9.0,
			p - side * 5.0 - dir * 9.0, p - side * 6.0 - dir * 2.0]), Color(0.12, 0.14, 0.22))
	draw_colored_polygon(PackedVector2Array([p + dir * 9.0, p + side * 3.5 - dir * 2.0, p + side * 3.0 - dir * 7.0,
			p - side * 3.0 - dir * 7.0, p - side * 3.5 - dir * 2.0]), Color(0.66, 0.72, 0.82))


## Cones of light from the holo table up to each hologram.
func _draw_beams() -> void:
	for i: int in place_buttons.size():
		var c: Vector2 = get_place_center(i)
		var color: Color = beacon_colors[i]
		var on: float = 1.0 if i == _focus_index else 0.45
		var foot: Vector2 = c + Vector2(0.0, 190.0 if i == 0 else 128.0)
		var wide: float = 130.0 if i == 0 else 74.0
		draw_polygon(PackedVector2Array([c + Vector2(-wide, 20.0), c + Vector2(wide, 20.0), foot + Vector2(wide * 0.45, 0.0), foot - Vector2(wide * 0.45, 0.0)]),
				PackedColorArray([Color(color, 0.0), Color(color, 0.0), Color(color, 0.38 * on), Color(color, 0.38 * on)]))
		for k: int in 3:
			var r: float = wide * (0.3 + 0.17 * k) + (3.0 * sin(_time * 3.0) if i == _focus_index else 0.0)
			var ring := PackedVector2Array()
			for j: int in 33:
				var a: float = TAU * j / 32.0
				ring.append(foot + Vector2(cos(a) * r, sin(a) * r * 0.26))
			draw_polyline(ring, Color(color, (0.9 - 0.22 * k) * on), 2.5)
