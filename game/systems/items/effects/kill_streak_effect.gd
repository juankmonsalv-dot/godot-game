class_name KillStreakEffect
extends ItemEffect
## Contador de racha: attack speed for killing without getting hurt. Keeps
## exactly how much it added (like FrenzyNode), so buffs can change it too.

@export var kills_per_step: int = 10
@export var bonus_per_step: float = 0.05
@export var max_steps: int = 5
@export var color: Color = Color(1.0, 0.48, 0.2)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var kills: int = 0
	var steps: int = 0
	var bonus: float = 0.0
	var _last_hp: int = 0


	func _setup() -> void:
		if spawner == null:
			return
		_last_hp = player.hp
		player.hp_changed.connect(_on_hp_changed)
		spawner.enemy_died.connect(_on_enemy_died)


	func _on_enemy_died(_enemy_data: EnemyData, _at: Vector2, killed_by_player: bool) -> void:
		var data: KillStreakEffect = effect as KillStreakEffect
		if not killed_by_player or steps >= data.max_steps:
			return
		kills += 1
		if kills < data.kills_per_step:
			return
		kills = 0
		_set_steps(steps + 1)
		show_popup("Racha +%d %%" % roundi(steps * data.bonus_per_step * 100.0), data.color)
		play_item_sound(&"item_streak_counter")


	func _on_hp_changed(hp: int, _max_hp: int) -> void:
		if hp < _last_hp:
			if steps > 0:
				show_popup("Racha perdida", (effect as KillStreakEffect).color)
			kills = 0
			_set_steps(0)
		_last_hp = hp


	func _set_steps(value: int) -> void:
		steps = value
		var base: float = player.attack_speed - bonus
		bonus = base * (effect as KillStreakEffect).bonus_per_step * steps
		player.attack_speed = base + bonus
