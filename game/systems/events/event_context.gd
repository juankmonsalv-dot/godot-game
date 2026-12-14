class_name EventContext
extends RefCounted
## Everything a FloorEvent may touch, handed over by the EventDirector before
## the event starts. Fields can be null in test scenes: check what you use.

var player: Player
var spawner: WaveSpawner
var card_hand: CardHand
var inventory: ItemInventory
var item_pool: ItemPool
var reward_pool: CardPool
var scrap_field: ScrapField
## RunHud (typed loosely: scripts run by tests compile before the autoloads exist).
var hud: CanvasLayer
var arena: Arena
## Play area in global coordinates.
var arena_bounds: Rect2 = Rect2()
var camera: Camera2D
## Size of the visible screen in world pixels (stripes are 1/12 of its height).
var screen_size: Vector2 = Vector2(1600.0, 900.0)
var wave: WaveData
var floor_number: int = 1
var rng: RandomNumberGenerator


## Point inside the arena at least `margin` px from its walls.
func random_point(margin: float = 0.0) -> Vector2:
	var area: Rect2 = arena_bounds.grow(-margin)
	return Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
