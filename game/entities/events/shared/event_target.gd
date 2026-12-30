class_name EventTarget
extends Area2D
## Piece of an event the player can shoot (train wagon, nest, frigate cannon).
## Layer 2 like the enemies, so every weapon reaches it; it touches nothing.
## `armored` pieces stop bullets, take no damage and are never auto-targeted.

signal destroyed(target: EventTarget)

const ENEMY_LAYER: int = 1 << 1
const FLASH_TIME: float = 0.08

var max_health: int = 100
var health: int = 100
var is_destroyed: bool = false
var armored: bool = false
var texture: Texture2D
## Collision: a box of this size, or a circle when `radius` > 0.
var box_size: Vector2 = Vector2(32.0, 32.0)
var radius: float = 0.0
## Extra size of the drawing (pulses); the collision does not change.
var pulse: float = 1.0
var bar_offset: float = -30.0

var _damage_carry: float = 0.0
var _flash: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	collision_layer = ENEMY_LAYER
	collision_mask = 0
	monitoring = false
	health = max_health
	if armored:
		add_to_group(&"neutral")
	var collision := CollisionShape2D.new()
	if radius > 0.0:
		var circle := CircleShape2D.new()
		circle.radius = radius
		collision.shape = circle
	else:
		var box := RectangleShape2D.new()
		box.size = box_size
		collision.shape = box
	add_child(collision)


## Player damage can be decimal: health stays whole and the fraction carries over.
func take_damage(raw_amount: float) -> void:
	if is_destroyed or armored or raw_amount <= 0.0:
		return
	_damage_carry += raw_amount
	var whole: int = floori(_damage_carry + 0.0001)
	_damage_carry -= float(whole)
	health = maxi(0, health - whole)
	_flash = FLASH_TIME
	if health == 0:
		is_destroyed = true
		# Deferred: this may run inside a physics callback.
		set_deferred(&"collision_layer", 0)
		hide()
		destroyed.emit(self)
	queue_redraw()


func _process(delta: float) -> void:
	if _flash > 0.0:
		_flash -= delta
		queue_redraw()


func _draw() -> void:
	if texture == null:
		return
	var size: Vector2 = texture.get_size() * PixelArt.TEXEL * pulse
	draw_texture_rect(texture, Rect2(-size * 0.5, size), false, Color(2.4, 2.4, 2.4) if _flash > 0.0 else Color.WHITE)
	if health < max_health and not is_destroyed:
		draw_set_transform(Vector2.ZERO, -global_rotation)
		draw_rect(Rect2(-18.0, bar_offset, 36.0, 4.0), Color(0.08, 0.08, 0.12, 0.85))
		draw_rect(Rect2(-18.0, bar_offset, 36.0 * float(health) / float(max_health), 4.0), Color(1.0, 0.7, 0.3))
