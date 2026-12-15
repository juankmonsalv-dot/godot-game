class_name RoutePortal
extends Node2D
## Jump portal at the end of a floor: fly into it to go to its place. Shows
## the place's icon and name when it is known (beacon captured, star map,
## quest), "?" otherwise. A quest step makes it glow gold with the quest text.
## Plain drawing, no physics: it checks the ship's distance each frame.

signal entered(portal: RoutePortal)

const UNKNOWN_COLOR := Color(0.6, 0.65, 0.85)
const QUEST_COLOR := Color(1.0, 0.8, 0.3)
## Seconds after opening before it can be entered (no accidental jumps).
const ARM_DELAY: float = 0.8

@export var radius: float = 48.0

var node: MapNode
var target: Node2D
var revealed: bool = false
var is_armed: bool = false

var _time: float = 0.0
var _appear: float = 0.0
var _used: bool = false
var _label: Label


func _ready() -> void:
	_label = Label.new()
	_label.add_theme_font_size_override(&"font_size", 18)
	_label.add_theme_constant_override(&"outline_size", 5)
	_label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.size = Vector2(320.0, 48.0)
	_label.position = Vector2(-160.0, radius + 14.0)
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
	_label.modulate = _color()


func get_color() -> Color:
	return _color()


func _process(delta: float) -> void:
	_time += delta
	_appear = minf(1.0, _appear + delta * 2.0)
	is_armed = _time >= ARM_DELAY
	if is_armed and not _used and is_instance_valid(target) \
			and target.global_position.distance_to(global_position) <= radius:
		_used = true
		entered.emit(self)
	queue_redraw()


func _color() -> Color:
	if node != null and node.quest_tag != &"":
		return QUEST_COLOR
	if revealed and node != null:
		return MapView.TYPE_COLORS.get(node.type, UNKNOWN_COLOR)
	return UNKNOWN_COLOR


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	var color: Color = _color()
	var r: float = radius * _appear
	var spin: float = _time * 1.6
	draw_circle(Vector2.ZERO, r, Color(palette.background, 0.85))
	# Swirl: arcs turning in opposite directions.
	for i: int in 3:
		var start: float = spin + TAU * float(i) / 3.0
		draw_arc(Vector2.ZERO, r * 0.75, start, start + 1.3, 16, Color(color, 0.55), 2.0, true)
		draw_arc(Vector2.ZERO, r * 0.45, -start * 1.4, -start * 1.4 + 1.0, 12, Color(color, 0.4), 2.0, true)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 56, palette.glow(color), 3.0 if is_armed else 1.5, true)
	if node != null and node.quest_tag != &"":
		var pulse: float = 0.5 + 0.5 * sin(_time * 4.0)
		draw_arc(Vector2.ZERO, r + 10.0 + 4.0 * pulse, 0.0, TAU, 56, Color(QUEST_COLOR, 0.6), 2.0, true)
	if revealed and node != null:
		MapView.draw_icon(self, node.type, Vector2.ZERO, r * 0.4, palette.glow(color))
	else:
		var font: Font = ThemeDB.fallback_font
		var size: int = int(r * 0.9)
		var width: float = font.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
		draw_string(font, Vector2(-width * 0.5, font.get_ascent(size) * 0.38), "?",
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, palette.glow(color))
