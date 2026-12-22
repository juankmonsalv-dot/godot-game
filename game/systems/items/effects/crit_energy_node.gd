class_name CritEnergyNode
extends ItemEffectNode
## Runtime of CritEnergyEffect.

var _wait: float = 0.0


func _setup() -> void:
	player.hit_dealt.connect(_on_hit_dealt)


func _physics_process(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)


func _on_hit_dealt(_target: Node2D, _at: Vector2, _amount: float, critical: bool) -> void:
	if not critical or _wait > 0.0 or card_hand == null or card_hand.energy >= card_hand.max_energy:
		return
	var data: CritEnergyEffect = effect as CritEnergyEffect
	_wait = data.cooldown
	card_hand.add_energy(data.energy)
	NeonFx.ring(player.global_position, data.color, 30.0)
