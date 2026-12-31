class_name ShipLoadout
extends RefCounted
## Puts a ShipData on the run's pieces: Player stats and look, hull bullet
## modifiers, starting items, starting deck, energy regen and the ability.
## Call it before the first floor starts (the CardHand must not have dealt yet).


static func apply(ship: ShipData, player: Player, card_hand: CardHand = null,
		inventory: ItemInventory = null, spawner: WaveSpawner = null) -> ShipAbilityController:
	if ship == null or player == null:
		return null
	player.max_hp = ship.max_hp
	player.move_speed = ship.move_speed
	player.acceleration = ship.acceleration
	player.damage = ship.damage
	player.attack_speed = ship.attack_speed
	player.projectile_speed = ship.projectile_speed
	player.projectile_lifetime = ship.projectile_lifetime
	player.projectile_size = ship.projectile_size
	player.set_shot_sound(ship.id)
	player.invulnerability_time = ship.invulnerability_time
	player.crit_chance = ship.crit_chance
	player.crit_multiplier = ship.crit_multiplier
	player.refresh_base_stats()
	var body: ShipBody = player.get_node_or_null(^"Body") as ShipBody
	if body != null:
		body.design = ship.design
		body.color = ship.color
	for modifier: ProjectileModifier in ship.projectile_modifiers:
		player.add_projectile_modifier(modifier)
	for scene: PackedScene in ship.attachments:
		if scene != null:
			var attachment: Node = scene.instantiate()
			ShipTalents.tweak_attachment(attachment, ship.attachment_talents)
			player.add_child(attachment)
	for item: ItemData in ship.starting_items:
		if item == null:
			continue
		if inventory != null:
			if not inventory.has_item(item.id):
				inventory.add_item(item)
		else:
			item.apply_to(player)
	if card_hand != null:
		if ship.starter_deck != null:
			card_hand.collection = ship.starter_deck.cards.duplicate()
		card_hand.seconds_per_energy /= maxf(ship.energy_regen_multiplier, 0.01)
	if ship.ability == null:
		return null
	var controller := ShipAbilityController.new()
	controller.name = "ShipAbility"
	controller.ability = ship.ability
	controller.player = player
	controller.card_hand = card_hand
	controller.spawner = spawner
	player.add_child(controller)
	return controller
