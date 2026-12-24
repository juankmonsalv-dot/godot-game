class_name MainspringEffect
extends ItemEffect
## Cuerda extra: now and then the ship fires faster for a moment. The ticking
## starts `warning` seconds before.

@export var interval: float = 12.0
@export var duration: float = 2.0
@export var warning: float = 1.0
@export var attack_bonus: float = 0.3
@export var color: Color = Color(1.0, 0.94, 0.69)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var time: float = 0.0
	var _added: float = 0.0
	var _warned: bool = false


	func _setup() -> void:
		add_sketch(_paint, 1)
		if spawner != null:
			spawner.wave_cleared.connect(_restart.unbind(1))


	func _physics_process(delta: float) -> void:
		if not is_fighting():
			return
		var data: MainspringEffect = effect as MainspringEffect
		time += delta
		if not _warned and time >= data.interval - data.warning:
			_warned = true
			play_item_sound(&"item_spare_mainspring")
		if _added == 0.0 and time >= data.interval:
			_added = player.attack_speed * data.attack_bonus
			player.attack_speed += _added
		if time >= data.interval + data.duration:
			_restart()


	func _restart() -> void:
		time = 0.0
		_warned = false
		if is_instance_valid(player):
			player.attack_speed -= _added
		_added = 0.0


	func _exit_tree() -> void:
		_restart()


	func _paint(canvas: CanvasItem) -> void:
		if not _warned or not is_fighting():
			return
		var data: MainspringEffect = effect as MainspringEffect
		var wound: bool = _added != 0.0
		var share: float = (data.interval + data.duration - time) / data.duration if wound \
				else (time - data.interval + data.warning) / data.warning
		canvas.draw_arc(player.global_position, 38.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(share, 0.0, 1.0), 40,
				Color(data.color, 0.9 if wound else 0.45), 4.0 if wound else 2.0)
