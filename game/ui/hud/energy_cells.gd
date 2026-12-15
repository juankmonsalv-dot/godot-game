class_name EnergyCells
extends Control
## Ship energy as whole cells: a full cell is one point a card can spend.
## The cell that is recharging fills up little by little, and the number on
## the right is the whole points available right now.

const CELL_SIZE := Vector2(34, 22)
const GAP: float = 6.0

var _energy: float = 0.0
var _max_energy: float = 3.0


func _ready() -> void:
	custom_minimum_size = Vector2(_cells_width() + 40.0, CELL_SIZE.y + 4.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_energy(energy: float, max_energy: float) -> void:
	_energy = energy
	_max_energy = max_energy
	custom_minimum_size = Vector2(_cells_width() + 40.0, CELL_SIZE.y + 4.0)
	queue_redraw()


## Whole points available (what a card can pay with).
func whole_energy() -> int:
	return int(floorf(_energy + 0.0001))


func _cells_width() -> float:
	var count: int = ceili(_max_energy)
	return count * CELL_SIZE.x + maxi(count - 1, 0) * GAP


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	var whole: int = whole_energy()
	var count: int = ceili(_max_energy)
	for i: int in count:
		var rect := Rect2(Vector2(i * (CELL_SIZE.x + GAP), 2.0), CELL_SIZE)
		draw_rect(rect, Color(palette.background, 0.8))
		var fill: float = clampf(_energy - float(i), 0.0, 1.0)
		if fill > 0.0:
			var full: bool = i < whole
			var color: Color = palette.primary if full else Color(palette.primary, 0.45)
			var inner := Rect2(rect.position, Vector2(rect.size.x * fill, rect.size.y))
			if full:
				draw_rect(rect.grow(2.0), Color(color, 0.25))
			draw_rect(inner, color)
		var edge: Color = palette.primary if i < whole else Color(palette.primary, 0.5)
		draw_rect(rect, edge, false, 2.0)
	var font: Font = get_theme_default_font()
	var pos := Vector2(_cells_width() + 8.0, CELL_SIZE.y)
	draw_string_outline(font, pos, str(whole), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, Color(palette.background, 0.9))
	draw_string(font, pos, str(whole), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, palette.text)
