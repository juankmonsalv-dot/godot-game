class_name RockBreakerEffect
extends ItemEffect
## Casco de obra: the ship breaks the rocks it bumps into and each one drops
## scrap. Blasts of rocks ask for BLAST_PROOF before hurting the ship.

const BLAST_PROOF: StringName = &"rock_blast_proof"

@export var scrap_per_rock: int = 1
## How far from the ship's centre a rock counts as touched (its hull is 14).
@export var reach: float = 18.0


func create_node() -> ItemEffectNode:
	return Runtime.new()


class Runtime:
	extends ItemEffectNode

	func _setup() -> void:
		player.set_meta(BLAST_PROOF, true)


	func _physics_process(_delta: float) -> void:
		if player.is_dead or AsteroidField.active_fields.is_empty():
			return
		var data: RockBreakerEffect = effect as RockBreakerEffect
		var broken: int = AsteroidField.break_any(player.global_position, data.reach)
		if broken > 0 and inventory.scrap_field != null:
			inventory.scrap_field.drop(player.global_position, broken * data.scrap_per_rock)
