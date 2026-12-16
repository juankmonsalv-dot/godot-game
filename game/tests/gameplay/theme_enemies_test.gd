extends SceneTree
## Theme enemies, batch 2 (swarmling, scrapper, dead turret, shieldbearer,
## wraith): each has art, a sound-ready id and a squad in its theme; the
## shieldbearer grants shield, the wraith readies a shot after each teleport
## and the dead turret never moves.
## Run: godot --headless --path game -s res://tests/gameplay/theme_enemies_test.gd

const NEW_ENEMIES: Dictionary = {
	&"swarmling": &"creatures", &"scrapper": &"pirates", &"dead_turret": &"derelict",
	&"shieldbearer": &"order", &"wraith": &"nebula",
}

var _failed: bool = false


func _initialize() -> void:
	var budget: int = ThemeCatalog.budget_for(1, 1)
	for id: StringName in NEW_ENEMIES:
		var data: EnemyData = load("res://data/enemies/%s.tres" % id)
		_check(data != null and data.id == id, "%s: data" % id)
		_check(data.theme == NEW_ENEMIES[id], "%s: theme" % id)
		_check(ShipDesigns.has_design(id) and ShipDesigns.ENEMY_IDS.has(id), "%s: no design" % id)
		_check(_theme_has(NEW_ENEMIES[id], id), "%s: no squad in its theme" % id)
	for theme: EnemyTheme in ThemeCatalog.get_themes():
		if theme.stage == 1:
			_check(ThemeCatalog.pick_squad(theme, budget, RandomNumberGenerator.new()) != null,
					"%s: nothing fits floor 1" % theme.id)
	await process_frame
	_check_abilities()
	print("theme_enemies_test: ", "FAILED" if _failed else "OK")
	quit(1 if _failed else 0)


func _theme_has(theme_id: StringName, enemy_id: StringName) -> bool:
	for theme: EnemyTheme in ThemeCatalog.get_themes():
		if theme.id == theme_id:
			for squad: SquadData in theme.squads:
				for member: SquadMember in squad.members:
					if member.enemy != null and member.enemy.id == enemy_id:
						return true
	return false


func _check_abilities() -> void:
	var scene: PackedScene = load("res://entities/enemies/enemy.tscn")
	var ship := Node2D.new()
	root.add_child(ship)
	# Shieldbearer: an ally with no shield of its own gets some and it absorbs damage.
	var bearer_data: EnemyData = load("res://data/enemies/shieldbearer.tres")
	_check(bearer_data.heals() and bearer_data.heal_as_shield, "shieldbearer data")
	var ally: Enemy = _spawn(scene, load("res://data/enemies/chaser.tres"), ship, Vector2(200, 0))
	ally.grant_shield(bearer_data.heal_amount, bearer_data.shield_grant_cap)
	ally.grant_shield(99, bearer_data.shield_grant_cap)
	_check(ally.shield == bearer_data.shield_grant_cap, "shield over cap: %d" % ally.shield)
	var health: int = ally.health
	ally.take_damage(1.0)
	_check(ally.health == health and ally.shield == bearer_data.shield_grant_cap - 1, "granted shield did not absorb")
	# Wraith: teleports, then charges a shot right away.
	var wraith: Enemy = _spawn(scene, load("res://data/enemies/wraith.tres"), ship, Vector2(600, 0))
	wraith._blink_timer = 0.01
	wraith._blink(0.02)
	_check(wraith._is_blink_marked, "wraith did not mark a spot")
	wraith._blink(1.0)
	_check(not wraith._is_blink_marked and wraith._fire_cooldown < 1.5, "wraith shot not ready after teleport")
	# Dead turret: stays where it was put.
	var turret: Enemy = _spawn(scene, load("res://data/enemies/dead_turret.tres"), ship, Vector2(500, 300))
	for i: int in 20:
		turret._physics_process(0.1)
	_check(turret.global_position.is_equal_approx(Vector2(500, 300)), "dead turret moved")
	for node: Node in [ally, wraith, turret, ship]:
		node.free()


func _spawn(scene: PackedScene, data: EnemyData, ship: Node2D, at: Vector2) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	root.add_child(enemy)
	enemy.global_position = at
	enemy.activate(data, ship, at)
	return enemy


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL: ", message)
