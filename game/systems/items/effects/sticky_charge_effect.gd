class_name StickyChargeEffect
extends ItemEffect
## Carga adhesiva: every few shots, the next hit sticks a charge to the enemy
## that blows up a moment later.

@export var shots: int = 8
@export var fuse: float = 1.5
@export var damage: int = 180
@export var radius: float = 120.0
@export var color: Color = Color(1.0, 0.86, 0.1)


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Charge:
	var target: Node2D
	## Pooled enemies come back as another one: life_id tells them apart.
	var life: int = 0
	var offset: Vector2 = Vector2.ZERO
	var at: Vector2 = Vector2.ZERO
	var time_left: float = 0.0


class Runtime:
	extends ItemEffectNode

	var count: int = 0
	var charges: Array[Charge] = []


	func _setup() -> void:
		# The laser never emits shot_fired: its hits count as shots.
		player.hit_dealt.connect(_on_hit_dealt)
		player.shot_fired.connect(func() -> void: count += 1)
		add_sketch(_paint, 4)
		if spawner != null:
			spawner.wave_cleared.connect(_clear.unbind(1))


	func _on_hit_dealt(target: Node2D, at: Vector2, _amount: float, _critical: bool) -> void:
		var data: StickyChargeEffect = effect as StickyChargeEffect
		if not player.bullet_weapon_enabled:
			count += 1
		if count < data.shots or target == null or not is_fighting():
			return
		count = 0
		var charge := Charge.new()
		charge.target = target
		charge.life = (target as Enemy).life_id if target is Enemy else 0
		charge.offset = (at - target.global_position).limit_length(24.0)
		charge.at = at
		charge.time_left = data.fuse
		charges.append(charge)
		Sfx.play_at(&"item_sticky_charge", at)


	func _physics_process(delta: float) -> void:
		var data: StickyChargeEffect = effect as StickyChargeEffect
		for i: int in range(charges.size() - 1, -1, -1):
			var charge: Charge = charges[i]
			charge.time_left -= delta
			if _is_attached(charge):
				charge.at = charge.target.global_position + charge.offset
			if charge.time_left > 0.0:
				continue
			charges.remove_at(i)
			NeonFx.explosion(charge.at, data.color, 34.0)
			Shockwave.blast(spawner, player.get_parent(), charge.at, data.radius, data.damage, false, data.color)
			if charges.is_empty():
				return  # The blast may have cleared the wave (and the list).


	func _is_attached(charge: Charge) -> bool:
		if not is_instance_valid(charge.target):
			return false
		var enemy: Enemy = charge.target as Enemy
		return enemy == null or (enemy.is_active and enemy.life_id == charge.life)


	func _paint(canvas: CanvasItem) -> void:
		var data: StickyChargeEffect = effect as StickyChargeEffect
		for charge: Charge in charges:
			PropSprites.get_art("item_props", &"sticky_charge").draw_at(canvas, charge.at, 0.0)
			# The blink speeds up as the fuse burns.
			var pulse: float = 0.5 + 0.5 * sin(40.0 / (charge.time_left + 0.35))
			canvas.draw_arc(charge.at, 18.0, 0.0, TAU * charge.time_left / data.fuse, 24, Color(data.color, 0.4 + 0.6 * pulse), 3.0)


	func _clear() -> void:
		charges.clear()
