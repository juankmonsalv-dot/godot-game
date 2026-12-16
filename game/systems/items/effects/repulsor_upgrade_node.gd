class_name RepulsorUpgradeNode
extends ItemEffectNode
## Runtime of RepulsorUpgradeEffect: marks the ship so repel cards read the upgrade.


func _setup() -> void:
	var upgrade: RepulsorUpgradeEffect = effect as RepulsorUpgradeEffect
	if upgrade == null:
		return
	player.set_meta(RepulsorUpgradeEffect.UPGRADE_META,
			{"radius_bonus": upgrade.radius_bonus, "push": upgrade.push})
