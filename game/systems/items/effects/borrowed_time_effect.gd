class_name BorrowedTimeEffect
extends ItemEffect
## Minuto prestado: a hit lands some seconds later, or never if the ship
## destroys enough enemies (or clears the floor) before that.

@export var delay: float = 5.0
@export var kills: int = 6
@export var color: Color = Color(1.0, 0.94, 0.69)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Debt:
	var amount: int = 0
	var time_left: float = 0.0
	var kills_left: int = 0
	var source: StringName = &""


class Runtime:
	extends ItemEffectNode

	## Oldest first. Kills pay the oldest one.
	var debts: Array[Debt] = []
	var _collecting: bool = false


	func _setup() -> void:
		if spawner == null:
			return
		player.damage_filters.append(_filter)
		spawner.enemy_died.connect(_on_enemy_died)
		spawner.wave_cleared.connect(_forgive_all.unbind(1))
		add_sketch(_paint, 6)


	func _filter(amount: int) -> int:
		if _collecting or not spawner.is_running:
			return amount
		var data: BorrowedTimeEffect = effect as BorrowedTimeEffect
		var debt := Debt.new()
		debt.amount = amount
		debt.time_left = data.delay
		debt.kills_left = data.kills
		debt.source = HitSource.current()
		debts.append(debt)
		play_item_sound(&"item_borrowed_minute")
		return 0


	func _physics_process(delta: float) -> void:
		for debt: Debt in debts:
			debt.time_left -= delta
		# A hit during the invulnerable moment would be lost: it waits.
		if debts.is_empty() or debts[0].time_left > 0.0 or player.is_invulnerable():
			return
		var due: Debt = debts.pop_front()
		_collecting = true
		HitSource.mark(due.source)
		player.take_damage(due.amount)
		_collecting = false


	func _on_enemy_died(_enemy_data: EnemyData, _at: Vector2, killed_by_player: bool) -> void:
		if not killed_by_player or debts.is_empty():
			return
		debts[0].kills_left -= 1
		if debts[0].kills_left <= 0:
			debts.pop_front()
			show_popup("¡Golpe evitado!", (effect as BorrowedTimeEffect).color)


	func _forgive_all() -> void:
		debts.clear()


	func _exit_tree() -> void:
		if is_instance_valid(player):
			player.damage_filters.erase(_filter)


	func _paint(canvas: CanvasItem) -> void:
		if debts.is_empty() or player.is_dead:
			return
		var data: BorrowedTimeEffect = effect as BorrowedTimeEffect
		var red := Color(1.0, 0.3, 0.25)
		for i: int in debts.size():
			var at: Vector2 = player.global_position + Vector2((i - (debts.size() - 1) * 0.5) * 44.0, -62.0)
			var share: float = clampf(debts[i].time_left / data.delay, 0.0, 1.0)
			var tone: Color = red.lerp(data.color, share)
			canvas.draw_circle(at, 19.0, Color(0.05, 0.04, 0.1, 0.85))
			canvas.draw_arc(at, 17.0, -PI * 0.5, -PI * 0.5 + TAU * share, 32, tone, 4.0)
			canvas.draw_string(ThemeDB.fallback_font, at + Vector2(-18.0, 7.0), str(debts[i].kills_left),
					HORIZONTAL_ALIGNMENT_CENTER, 36.0, 20, Color.WHITE)
