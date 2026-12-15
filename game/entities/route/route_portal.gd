class_name RoutePortal
extends Node2D
## Jump portal at the end of a floor: fly into it to go to its place. Shows
## the place's icon and name when it is known (beacon captured, star map,
## quest), "?" otherwise. A quest step makes it glow gold with the quest text.
## Plain drawing, no physics: it checks the ship's distance each frame.
## It sits ON the arena wall like a door to another map: the gate is an oval
## lying flat along the wall, with a frame and light spilling into the arena.
## `inward` points from the wall into the arena.

signal entered(portal: RoutePortal)

const UNKNOWN_COLOR := Color(0.6, 0.65, 0.85)
## Quest mark: a white ring and caption on top of the place's own color.
const QUEST_COLOR := Color(1.0, 1.0, 1.0)
## Seconds after opening before it can be entered (no accidental jumps).
const ARM_DELAY: float = 0.8
## How flat the gate is across the wall (1 = round).
const FLATTEN: float = 0.45

## Half-width of the gate along the wall; the ship enters within this distance.
@export var radius: float = 64.0
## From the wall into the arena (set before adding it to the tree).
@export var inward: Vector2 = Vector2.DOWN

var node: MapNode
var target: Node2D
var revealed: bool = false
var is_armed: bool = false
## False while the ship is still inside the gate since it opened: it must
## leave the gate once before it can jump (it never forces a jump).
var is_clear: bool = false

var _time: float = 0.0
var _appear: float = 0.0
var _used: bool = false
var _label: Label


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 18)
	_label.add_theme_constant_override(&"outline_size", 5)
	_label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_label.size = Vector2(320.0, 48.0)
	# The caption sits inside the arena, in front of the gate.
	var front: Vector2 = inward * (radius * FLATTEN + 26.0)
	if absf(inward.x) > 0.5:
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if inward.x > 0.0 else HORIZONTAL_ALIGNMENT_RIGHT
		_label.position = front + Vector2(0.0 if inward.x > 0.0 else -320.0, -24.0)
	else:
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.position = front + Vector2(-160.0, 0.0 if inward.y > 0.0 else -48.0)
	add_child(_label)
	refresh()


## Updates the caption (call after revealing the node).
func refresh() -> void:
	if _label == null:
		return
	var text: String = node.get_display_name() if revealed and node != null else "Desconocido"
	if node != null and node.quest_tag != &"" and node.quest_text != "":
		text = "%s\n%s" % [text, node.quest_text]
	_label.text = text
	_label.modulate = QUEST_COLOR if node != null and node.quest_tag != &"" else _color()


func get_color() -> Color:
	return _color()


func _process(delta: float) -> void:
	_time += delta
	_appear = minf(1.0, _appear + delta * 2.0)
	is_armed = _time >= ARM_DELAY
	if not _used and is_instance_valid(target):
		var inside: bool = target.global_position.distance_to(global_position) <= radius
		if not inside:
			is_clear = true
		elif is_armed and is_clear:
			_used = true
			entered.emit(self)
	queue_redraw()


func _color() -> Color:
	if revealed and node != null:
		return MapView.TYPE_COLORS.get(node.type, UNKNOWN_COLOR)
	return UNKNOWN_COLOR


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	var color: Color = _color()
	var r: float = radius * _appear
	var spin: float = _time * 1.6
	var along: Vector2 = Vector2(-inward.y, inward.x)
	# draw_set_transform scales after rotating: squash across the wall directly.
	var flat: Vector2 = Vector2(FLATTEN, 1.0) if absf(inward.x) > 0.5 else Vector2(1.0, FLATTEN)
	var depth: float = r * FLATTEN
	# Light spilling from the door into the arena.
	var spill: float = 0.10 + 0.04 * sin(_time * 3.0)
	draw_colored_polygon(PackedVector2Array([along * r, -along * r,
			-along * r * 1.5 + inward * depth * 4.0, along * r * 1.5 + inward * depth * 4.0]),
			Color(color, spill * _appear))
	# The gate: an oval lying flat along the wall, swirling.
	draw_set_transform(Vector2.ZERO, 0.0, flat)
	draw_circle(Vector2.ZERO, r, Color(palette.background, 0.9))
	for i: int in 3:
		var start: float = spin + TAU * float(i) / 3.0
		draw_arc(Vector2.ZERO, r * 0.75, start, start + 1.3, 16, Color(color, 0.55), 2.0, true)
		draw_arc(Vector2.ZERO, r * 0.45, -start * 1.4, -start * 1.4 + 1.0, 12, Color(color, 0.4), 2.0, true)
	draw_arc(Vector2.ZERO, r * 0.9, 0.0, TAU, 56, palette.glow(color), 3.0 if is_armed else 1.5, true)
	if node != null and node.quest_tag != &"":
		var pulse: float = 0.5 + 0.5 * sin(_time * 4.0)
		draw_arc(Vector2.ZERO, r + 8.0 + 4.0 * pulse, 0.0, TAU, 56, Color(QUEST_COLOR, 0.7), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if r > 1.0:
		var ring: Dictionary = PixelDesigns.portal_ring()
		PixelShipArt.get_custom("portal_ring", ring, radius * float(ring.span)) \
				.draw_at(self, Vector2.ZERO, 0.0, Color.WHITE, flat * _appear)
	# Door frame: two pillars set into the wall and a lit sill.
	var frame_color: Color = palette.glow(color)
	for side: float in [-1.0, 1.0]:
		var base: Vector2 = along * side * (r + 6.0)
		draw_line(base - inward * 18.0, base + inward * (depth + 14.0), frame_color, 5.0, true)
		draw_circle(base + inward * (depth + 14.0), 4.0, frame_color)
	draw_line(along * (r + 6.0), -along * (r + 6.0), Color(frame_color, 0.8), 2.0, true)
	# What lies behind it, in front of the gate.
	var mark: Vector2 = inward * depth * 0.35
	if revealed and node != null:
		MapView.draw_icon(self, node.type, mark, r * 0.3, frame_color)
	else:
		var font: Font = ThemeDB.fallback_font
		var size: int = maxi(8, int(r * 0.6))
		var width: float = font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
		draw_string(font, mark + Vector2(-width * 0.5, font.get_ascent(size) * 0.38), "?",
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, frame_color)
