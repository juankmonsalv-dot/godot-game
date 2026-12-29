class_name DefenseCore
extends Node2D
## Energy core that the thieves try to drag out of the arena. It cannot be
## damaged and touches nothing: the only way to lose it is to let it be taken.

const TEXTURE: Texture2D = preload("res://assets/textures/events/energy_core.png")
const COLOR := Color(0.35, 1.0, 0.8)
const DANGER_COLOR := Color(1.0, 0.3, 0.35)
const RADIUS: float = 54.0

## True while at least one thief pulls: it blinks red.
var is_dragged: bool = false:
	set(value):
		is_dragged = value
		queue_redraw()
## Where the thieves are taking it (global), only while dragged.
var exit_point: Vector2 = Vector2.ZERO

var _time: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -1  # Under the ships and the thieves.


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var beat: float = 0.5 + 0.5 * sin(_time * (12.0 if is_dragged else 3.0))
	var color: Color = DANGER_COLOR if is_dragged else COLOR
	if is_dragged:
		_draw_route(color)
	draw_circle(Vector2.ZERO, RADIUS * 1.35, Color(color, 0.08 + 0.06 * beat))
	draw_arc(Vector2.ZERO, RADIUS * 1.35, 0.0, TAU, 40, Color(color, 0.35 + 0.35 * beat), 2.0)
	var size: Vector2 = TEXTURE.get_size() * PixelArt.TEXEL
	draw_texture_rect(TEXTURE, Rect2(-size * 0.5, size), false,
			Color.WHITE.lerp(Color(1.5, 0.75, 0.75), beat) if is_dragged else Color.WHITE)


## Arrows running from the core to the wall it is being taken to.
func _draw_route(color: Color) -> void:
	var goal: Vector2 = to_local(exit_point)
	var direction: Vector2 = goal.normalized()
	var side: Vector2 = direction.orthogonal() * 7.0
	var along: float = RADIUS * 1.6 + fposmod(_time * 60.0, 40.0)
	while along < goal.length():
		var tip: Vector2 = direction * along
		draw_polyline(PackedVector2Array([tip - direction * 8.0 + side, tip, tip - direction * 8.0 - side]),
				Color(color, 0.5), 2.0)
		along += 40.0
