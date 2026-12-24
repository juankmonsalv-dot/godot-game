class_name UnknownSourceEffect
extends ItemEffect
## Fuente desconocida: on every floor a random item of the ship counts twice
## until the floor is cleared.
## Only items that can be taken back whole take part: stats (not max hull),
## bullet changes and the effects of BORROWABLE.

## Effects whose node leaves nothing behind when it is freed and does not need
## to hear the start of the floor.
const BORROWABLE: Array[String] = [
	"ability_energy_effect", "bouncy_ball_effect", "cap_shield_effect", "card_money_effect",
	"card_tempo_effect", "crit_blast_effect", "crit_energy_effect", "fruiting_body_effect",
	"hurt_energy_effect", "kill_energy_effect", "lantern_effect", "ore_cart_effect", "own_shadow_effect", "pocket_hole_effect",
	"salvage_drone_effect", "scrap_wave_effect", "shield_burst_effect", "shield_mirror_effect", "shockwave_effect",
	"spiked_bumper_effect", "sticky_charge_effect", "total_eclipse_effect", "volatile_effect", "white_noise_effect",
]

@export var color: Color = Color(1.0, 0.17, 0.94)


func create_node() -> ItemEffectNode:
	return Runtime.new()


static func can_borrow(item: ItemData) -> bool:
	if item.is_cursed() or not item.attachments.is_empty():
		return false
	for modifier: StatModifier in item.stat_modifiers:
		if modifier.stat == &"max_hp":
			return false
	for effect: ItemEffect in item.effects:
		if effect == null or not BORROWABLE.has(effect.get_script().resource_path.get_file().get_basename()):
			return false
	return not (item.stat_modifiers.is_empty() and item.projectile_modifiers.is_empty() and item.effects.is_empty())


class Runtime:
	extends ItemEffectNode

	var borrowed: ItemData
	## stat -> what was added.
	var _added: Dictionary = {}
	var _nodes: Array[Node] = []


	func _setup() -> void:
		if spawner != null:
			spawner.wave_started.connect(borrow.unbind(1))
			spawner.wave_cleared.connect(give_back.unbind(1))


	func borrow() -> void:
		give_back()
		var choices: Array[ItemData] = []
		for item: ItemData in inventory.items:
			if UnknownSourceEffect.can_borrow(item) and not inventory.is_doubled(item.id):
				choices.append(item)
		if choices.is_empty():
			return
		borrowed = choices.pick_random()
		inventory.doubled_ids.append(borrowed.id)
		for modifier: StatModifier in borrowed.stat_modifiers:
			var before: Variant = player.get(modifier.stat)
			modifier.apply(player)
			_added[modifier.stat] = _added.get(modifier.stat, 0) + (player.get(modifier.stat) - before)
		for modifier: ProjectileModifier in borrowed.projectile_modifiers:
			player.add_projectile_modifier(modifier)
		for item_effect: ItemEffect in borrowed.effects:
			var known: Array[Node] = inventory.get_children()
			item_effect.attach(inventory)
			for node: Node in inventory.get_children():
				if not known.has(node):
					_nodes.append(node)
		show_popup("Doble: %s" % borrowed.display_name, (effect as UnknownSourceEffect).color)
		play_item_sound(&"item_unknown_source")


	func give_back() -> void:
		if borrowed == null:
			return
		if is_instance_valid(player):
			for stat: StringName in _added:
				player.set(stat, player.get(stat) - _added[stat])
			for modifier: ProjectileModifier in borrowed.projectile_modifiers:
				player.remove_projectile_modifier(modifier)
		for node: Node in _nodes:
			if is_instance_valid(node):
				node.queue_free()
		if is_instance_valid(inventory):
			inventory.doubled_ids.erase(borrowed.id)
		_added.clear()
		_nodes.clear()
		borrowed = null


	func _exit_tree() -> void:
		give_back()
