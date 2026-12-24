class_name RingmasterEffect
extends ItemEffect
## Chistera del maestro: every floor a random act changes the ship until the
## floor ends. Never the same act twice in a row.

enum Act { KNIVES, FIRE, TRAPEZE }

const NAMES: Array[String] = ["¡Cuchillos! Tus balas atraviesan", "¡Fuego! Tus balas dejan brasas", "¡Trapecio! Más rápido"]

@export var pierce: int = 2
@export var speed_bonus: float = 0.3
@export var color: Color = Color(1.0, 0.18, 0.42)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	var act: int = -1
	var _modifier: ProjectileModifier
	var _move_added: float = 0.0
	var _attack_added: float = 0.0
	var _last: int = -1


	func _setup() -> void:
		if spawner != null:
			spawner.wave_started.connect(func(_wave: WaveData) -> void: start_act(_pick()))
			spawner.wave_cleared.connect(end_act.unbind(1))


	func _pick() -> int:
		var next: int = randi() % NAMES.size()
		return next if next != _last else (next + 1 + randi() % (NAMES.size() - 1)) % NAMES.size()


	func start_act(next: int) -> void:
		end_act()
		var data: RingmasterEffect = effect as RingmasterEffect
		act = next
		_last = next
		match act:
			Act.KNIVES:
				_modifier = ProjectileModifier.new()
				_modifier.extra_pierce = data.pierce
			Act.FIRE:
				_modifier = ProjectileModifier.new()
				_modifier.behaviors.append(FireTrailBehavior.new())
			Act.TRAPEZE:
				_move_added = player.move_speed * data.speed_bonus
				_attack_added = player.attack_speed * data.speed_bonus
				player.move_speed += _move_added
				player.attack_speed += _attack_added
		player.add_projectile_modifier(_modifier)
		show_popup(NAMES[act], data.color)
		play_item_sound(&"item_ringmaster_hat")


	func end_act() -> void:
		if act < 0 or not is_instance_valid(player):
			return
		act = -1
		if _modifier != null:
			player.remove_projectile_modifier(_modifier)
			_modifier = null
		player.move_speed -= _move_added
		player.attack_speed -= _attack_added
		_move_added = 0.0
		_attack_added = 0.0


	func _exit_tree() -> void:
		end_act()
