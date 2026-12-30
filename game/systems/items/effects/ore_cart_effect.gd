class_name OreCartEffect
extends ItemEffect
## Vagoneta: a cart rides along the edge of the arena, picks up the scrap it
## touches and runs over enemies.

@export var speed: float = 460.0
@export var damage: int = 150
@export var radius: float = 34.0
@export var pickup_radius: float = 60.0
## Seconds before the same cart can hit again.
@export var hit_interval: float = 0.5
@export var color: Color = Color(1.0, 0.86, 0.1)


func create_node() -> ItemEffectNode:
	return Runtime.new()


## Point of the border of `area` after `distance` px, clockwise from the top left.
static func point_on_border(area: Rect2, distance: float) -> Vector2:
	var left: float = fposmod(distance, 2.0 * (area.size.x + area.size.y))
	if left < area.size.x:
		return area.position + Vector2(left, 0.0)
	left -= area.size.x
	if left < area.size.y:
		return area.position + Vector2(area.size.x, left)
	left -= area.size.y
	if left < area.size.x:
		return area.end - Vector2(left, 0.0)
	return Vector2(area.position.x, area.end.y - (left - area.size.x))


class Runtime:
	extends ItemEffectNode

	var travelled: float = 0.0
	var at: Vector2 = Vector2.ZERO
	var _hit_wait: float = 0.0


	func _setup() -> void:
		add_sketch(_paint, 2)


	func _physics_process(delta: float) -> void:
		if not is_fighting():
			return
		var data: OreCartEffect = effect as OreCartEffect
		travelled += data.speed * delta
		at = OreCartEffect.point_on_border(get_arena(), travelled)
		if inventory.scrap_field != null:
			inventory.scrap_field.collect_near(at, data.pickup_radius)
		_hit_wait -= delta
		if _hit_wait <= 0.0 and hurt_near(at, data.radius, data.damage) > 0:
			_hit_wait = data.hit_interval
			Sfx.play_at(&"item_ore_cart", at)


	func _paint(canvas: CanvasItem) -> void:
		if not is_fighting():
			return
		var data: OreCartEffect = effect as OreCartEffect
		canvas.draw_rect(get_arena(), Color(data.color, 0.16), false, 3.0)
		PropSprites.get_art("item_props", &"ore_cart").draw_at(canvas, at, 0.0)
