class_name ReportPanel
extends PanelContainer
## A screen of the cockpit report: dark glass, corner brackets, a title tab on
## the top edge and faint scanlines. Children go inside (content margins).

const TAB_HEIGHT: float = 24.0
const BRACKET: float = 16.0
const SCANLINE_STEP: float = 4.0

var title: String = ""
var edge: Color = Color(0.2, 0.9, 1.0)
var _font: Font


func _init(panel_title: String = "", edge_color: Color = Color(0.2, 0.9, 1.0)) -> void:
	title = panel_title
	edge = edge_color
	var style := StyleBoxEmpty.new()
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = TAB_HEIGHT + 10.0
	style.content_margin_bottom = 12.0
	add_theme_stylebox_override(&"panel", style)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_font = get_theme_default_font()
	resized.connect(queue_redraw)


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	var top: float = TAB_HEIGHT * 0.5
	var body := Rect2(0.0, top, size.x, size.y - top)
	draw_rect(body, Color(0.02, 0.05, 0.11, 0.9))
	var y: float = body.position.y + 2.0
	var line := Color(edge, 0.035)
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), line, 1.0)
		y += SCANLINE_STEP
	draw_rect(body, Color(edge, 0.22), false, 1.0)
	# Corner brackets, brighter than the frame.
	var b: float = BRACKET
	var c := Color(edge, 0.9)
	var corners: Array[Vector2] = [body.position, Vector2(body.end.x, body.position.y), body.end, Vector2(body.position.x, body.end.y)]
	var dirs: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for i: int in 4:
		var p: Vector2 = corners[i]
		draw_line(p, p + Vector2(dirs[i].x * b, 0.0), c, 2.0)
		draw_line(p, p + Vector2(0.0, dirs[i].y * b), c, 2.0)
	if title == "" or _font == null:
		return
	var text_size: Vector2 = _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	var tab := Rect2(BRACKET + 8.0, 0.0, text_size.x + 34.0, TAB_HEIGHT)
	draw_rect(tab, Color(palette.background, 0.95))
	draw_rect(tab, Color(edge, 0.8), false, 1.0)
	draw_rect(Rect2(tab.position + Vector2(7.0, 8.0), Vector2(8.0, 8.0)), edge)
	draw_string(_font, tab.position + Vector2(22.0, 18.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(edge, 0.95))
