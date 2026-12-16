class_name RepulsorUpgradeEffect
extends ItemEffect
## Upgraded Repulsor: the ship's Repulsor cards become a full EMP. Bullets are
## pushed away (not only slowed) and the blast radius grows. Read by
## RepelBulletsEffect through the ship meta UPGRADE_META.

const UPGRADE_META: StringName = &"repulsor_upgrade"

## Added to the radius of every repel card (px).
@export var radius_bonus: float = 100.0
## true = repelled bullets fly away from the ship.
@export var push: bool = true


func create_node() -> ItemEffectNode:
	return RepulsorUpgradeNode.new()
