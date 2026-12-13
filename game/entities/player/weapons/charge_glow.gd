class_name ChargeGlow
extends Node2D
## Visual for "Carga": a pulsing glow at the ship's nose while the next shot
## is charged (Player.is_shot_charged). Add it as a child of the Player.

const COLOR: Color = Color(1.0, 0.85, 0.3)
const RADIUS: float = 7.0

var _player: Player
var _was_charged: bool = false


func _ready() -> void:
	_player = get_parent() as Player
	position = Vector2(24.0, 0.0)
	var muzzle: Node2D = get_parent().get_node_or_null(^"Muzzle") as Node2D
	if muzzle != null:
		position = muzzle.position


func _process(_delta: float) -> void:
	var charged: bool = _player != null and _player.is_shot_charged()
	if charged or charged != _was_charged:
		queue_redraw()
	_was_charged = charged


func _draw() -> void:
	if not _was_charged:
		return
	var pulse: float = 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.012)
	draw_circle(Vector2.ZERO, RADIUS * 1.8 * pulse, Color(COLOR, 0.3))
	draw_circle(Vector2.ZERO, RADIUS * pulse, COLOR)
