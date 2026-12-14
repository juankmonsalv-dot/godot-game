class_name ShockwaveNode
extends ItemEffectNode
## Runtime of ShockwaveEffect.

var _last_hp: int = 0


func _setup() -> void:
	var data: ShockwaveEffect = effect as ShockwaveEffect
	match data.trigger:
		ShockwaveEffect.Trigger.CARD_PLAYED:
			if card_hand != null:
				card_hand.card_played.connect(_on_card_played)
		ShockwaveEffect.Trigger.DAMAGE_TAKEN:
			_last_hp = player.hp
			player.hp_changed.connect(_on_hp_changed)


func _on_card_played(card: CardData, _slot: int) -> void:
	var data: ShockwaveEffect = effect as ShockwaveEffect
	# The base cost counts, so Pacto de sangre does not weaken the wave.
	_blast(data.damage + data.damage_per_card_cost * card.cost)


func _on_hp_changed(hp: int, _max_hp: int) -> void:
	var lost: bool = hp < _last_hp
	_last_hp = hp
	if lost and hp > 0:
		_blast((effect as ShockwaveEffect).damage)


func _blast(damage: int) -> void:
	var data: ShockwaveEffect = effect as ShockwaveEffect
	if player.is_dead or not player.is_inside_tree():
		return
	Shockwave.blast(spawner, player.get_parent(), player.global_position, data.radius,
			damage, data.clears_bullets, data.color)
