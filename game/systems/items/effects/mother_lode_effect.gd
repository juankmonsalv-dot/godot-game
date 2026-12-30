class_name MotherLodeEffect
extends ItemEffect
## Veta madre: every floor starts with golden rocks. Shots break them: they
## give minerals and burst into splinters that hurt enemies.

@export var rocks: int = 3
@export var rock_health: float = 240.0
@export var minerals: int = 5
@export var damage: int = 120
@export var blast_radius: float = 190.0
@export var color: Color = Color(1.0, 0.86, 0.1)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	const CLEAR_RADIUS: float = 280.0

	var field: LodeField


	func _setup() -> void:
		if spawner != null:
			spawner.wave_started.connect(_on_wave_started)
			spawner.wave_cleared.connect(_remove.unbind(1))


	func _on_wave_started(_wave: WaveData) -> void:
		_remove()
		# After the floor event has placed its own rocks.
		_place.call_deferred()


	func _place() -> void:
		if not is_fighting():
			return
		_remove()
		var data: MotherLodeEffect = effect as MotherLodeEffect
		field = LodeField.new()
		field.min_radius = 44.0
		field.max_radius = 58.0
		field.edge_color = data.color
		field.rock_health = data.rock_health
		player.get_parent().add_child(field)
		field.rock_broken.connect(_on_rock_broken)
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		# Near the ship: in a big arena rocks at the far end are never seen.
		var near := Rect2(player.global_position, Vector2.ZERO).grow(900.0).intersection(get_arena())
		field.generate(near, data.rocks, rng, player.global_position, CLEAR_RADIUS)


	func _on_rock_broken(at: Vector2) -> void:
		var data: MotherLodeEffect = effect as MotherLodeEffect
		var game_state: Node = get_node_or_null(^"/root/GameState")
		if game_state != null:
			game_state.call(&"add_loot", 0, data.minerals)
		Sfx.play_at(&"item_mother_lode", at)
		show_popup("+%d minerales" % data.minerals, data.color)
		Shockwave.blast(spawner, player.get_parent(), at, data.blast_radius, data.damage, false, data.color)


	func _remove() -> void:
		if is_instance_valid(field):
			field.queue_free()
		field = null


	func _exit_tree() -> void:
		_remove()


## Rocks that shots can break.
class LodeField:
	extends AsteroidField

	signal rock_broken(at: Vector2)

	const NUGGETS: int = 4

	var rock_health: float = 24.0
	var _health := PackedFloat32Array()
	## Veins need their own node: the rock shader would paint them black.
	var _veins := Node2D.new()

	func _ready() -> void:
		super()
		_veins.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_veins)
		_veins.draw.connect(_draw_veins)

	## Called by the player's bullets and laser when they hit a wall.
	func take_bullet(at: Vector2, amount: float) -> void:
		var index: int = find_rock(at, 12.0)
		if index < 0:
			return
		_health[index] -= amount
		if _health[index] <= 0.0:
			break_rock(index)

	func break_rock(index: int) -> void:
		var at: Vector2 = to_global(_centers[index])
		_health.remove_at(index)
		super(index)
		rock_broken.emit(at)

	func clear() -> void:
		super()
		_health.clear()

	func _add_rock(center: Vector2, radius: float, rng: RandomNumberGenerator) -> void:
		super(center, radius, rng)
		_health.append(rock_health)

	func _fits(center: Vector2, radius: float, clear_center: Vector2, clear_radius: float) -> bool:
		return super(center, radius, clear_center, clear_radius) and not AsteroidField.touches_any(to_global(center), radius + 20.0)

	func _draw() -> void:
		super()
		_veins.queue_redraw()

	## Gold nuggets, so they read as loot and not as cover.
	func _draw_veins() -> void:
		var art: PixelShipArt = PropSprites.get_art("item_props", &"gold_nugget")
		for i: int in _centers.size():
			for k: int in NUGGETS:
				var angle: float = TAU * k / NUGGETS + _radii[i]
				var reach: float = _radii[i] * (0.3 if k % 2 == 0 else 0.56)
				art.draw_at(_veins, _centers[i] + Vector2.from_angle(angle) * reach, 0.0, Color.WHITE,
						Vector2(1.0 if k % 2 == 0 else -1.0, 1.0))
