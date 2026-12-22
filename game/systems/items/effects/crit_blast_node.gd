class_name CritBlastNode
extends ItemEffectNode
## Runtime of CritBlastEffect.

var _wait: float = 0.0


func _setup() -> void:
	player.hit_dealt.connect(_on_hit_dealt)


func _physics_process(delta: float) -> void:
	_wait = maxf(0.0, _wait - delta)


func _on_hit_dealt(_target: Node2D, at: Vector2, amount: float, critical: bool) -> void:
	if not critical or _wait > 0.0:
		return
	var data: CritBlastEffect = effect as CritBlastEffect
	_wait = data.cooldown
	# Deferred: bullets hit in the middle of a physics query.
	_blast.call_deferred(at, maxi(1, roundi(amount * data.damage_ratio)), data)


func _blast(at: Vector2, damage: int, data: CritBlastEffect) -> void:
	if player == null or not player.is_inside_tree():
		return
	Shockwave.blast(spawner, player.get_parent(), at, data.radius, damage, false, data.color)
	NeonFx.explosion(at, data.color, data.radius * 0.3)
