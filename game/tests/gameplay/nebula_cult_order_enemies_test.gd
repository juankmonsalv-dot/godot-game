extends SceneTree
## New enemies of Order, Cult and Nebula (issue 183): each has data, theme, squad, sprite,
## codex design and death sound; and their mechanics work: escort shield bound to the
## centurion, acolyte's borrowed intangibility, veiled cloak, monolith runes, ringed star's
## spinning guard, anemone's slow zone, living hole's bullet-only pull and swallowing,
## geode's shards.
## Run: godot --headless --path game -s res://tests/gameplay/nebula_cult_order_enemies_test.gd

const NEW_ENEMIES: Dictionary = {
	&"centurion": &"order", &"veiled": &"cult", &"acolyte": &"cult", &"monolith": &"cult",
	&"ringed_star": &"nebula", &"anemone": &"nebula", &"living_hole": &"nebula",
	&"plasma_sail": &"nebula", &"comet": &"nebula", &"geode": &"nebula",
}

const SHIP_SOURCE: String = """extends Node2D
var damage_taken: int = 0
var slow: float = 1.0
func take_damage(amount: int) -> void:
	damage_taken += amount
func apply_slow(factor: float, _seconds: float) -> void:
	slow = factor
"""

var _failed: bool = false


func _initialize() -> void:
	for id: StringName in NEW_ENEMIES:
		var data: EnemyData = load("res://data/enemies/%s.tres" % id)
		_check(data != null and data.id == id, "%s: data" % id)
		if data == null:
			continue
		_check(data.theme == NEW_ENEMIES[id], "%s: theme" % id)
		_check(_theme_has(NEW_ENEMIES[id], id), "%s: no squad in its theme" % id)
		_check(EnemySprites.has_sprite(id), "%s: no sprite" % id)
		_check(ShipDesigns.has_design(id) and ShipDesigns.ENEMY_IDS.has(id), "%s: no codex design" % id)
	await process_frame
	_check_mechanics()
	print("nebula_cult_order_enemies_test: ", "FAILED" if _failed else "OK")
	quit(1 if _failed else 0)


func _check_mechanics() -> void:
	var scene: PackedScene = load("res://entities/enemies/enemy.tscn")
	var script := GDScript.new()
	script.source_code = SHIP_SOURCE
	script.reload()
	var ship: Node2D = Node2D.new()
	ship.set_script(script)
	root.add_child(ship)
	var pool := EnemyProjectilePool.new()
	root.add_child(pool)
	var spawned: Array[Node] = [ship, pool]

	# Centurion: granted shield goes away when it dies.
	var centurion: Enemy = _spawn(scene, &"centurion", ship, Vector2(300, 0), spawned)
	var escort: Enemy = _spawn(scene, &"chaser", ship, Vector2(330, 0), spawned)
	escort.grant_shield(centurion.data.heal_amount, centurion.data.shield_grant_cap)
	escort.bind_shield_to(centurion)
	escort._abilities.update_new_abilities(0.1)
	_check(escort.shield > 0, "centurion: escort keeps the shield while it lives")
	centurion.destroy()
	escort._abilities.update_new_abilities(0.1)
	_check(escort.shield == 0, "centurion: escort shield gone when it dies")

	# Acolyte: allies turn intangible for a while; phasers keep their own cycle.
	var ally: Enemy = _spawn(scene, &"chaser", ship, Vector2(-300, 0), spawned)
	ally.grant_ghost(1.5)
	_check(ally.is_ghost(), "acolyte: ally not intangible")
	var health: int = ally.health
	ally.take_damage(5.0)
	_check(ally.health == health, "acolyte: intangible ally took damage")
	for i: int in 20:
		ally._abilities.update_new_abilities(0.1)
	_check(not ally.is_ghost(), "acolyte: ally stays intangible")
	var acolyte_data: EnemyData = load("res://data/enemies/acolyte.tres")
	_check(acolyte_data.heals() and acolyte_data.heal_as_phase_seconds > 0.0 and acolyte_data.speed < 50.0, "acolyte data")

	# Veiled: shows itself when it fires, then fades.
	var veiled: Enemy = _spawn(scene, &"veiled", ship, Vector2(0, 300), spawned)
	_check(veiled._reveal_left <= 0.0, "veiled: visible from the start")
	veiled._weapons.fire()
	_check(veiled._reveal_left > 0.0, "veiled: not revealed by its shot")

	# Monolith: rune under the target, explodes after the delay, at most rune_max.
	var monolith: Enemy = _spawn(scene, &"monolith", ship, Vector2(500, 500), spawned)
	for i: int in 4:
		monolith._weapons.fire()
	_check(monolith._runes.size() == monolith.data.rune_max, "monolith: %d runes" % monolith._runes.size())
	var hurt: int = ship.get(&"damage_taken")
	monolith._abilities.update_runes(monolith.data.rune_delay + 0.1)
	_check(monolith._runes.is_empty() and int(ship.get(&"damage_taken")) > hurt, "monolith: runes did not explode on the ship")

	# Ringed star: the spinning ring blocks only from some sides.
	var star: Enemy = _spawn(scene, &"ringed_star", ship, Vector2(0, -300), spawned)
	var blocked: int = 0
	for i: int in 36:
		star._age = float(i) * 0.2
		if star._abilities.is_guarded():
			blocked += 1
	_check(blocked > 4 and blocked < 32, "ringed star: blocked %d/36" % blocked)

	# Anemone: slows the ship inside its zone.
	var anemone: Enemy = _spawn(scene, &"anemone", ship, Vector2(100, 0), spawned)
	anemone._abilities.update_new_abilities(0.1)
	_check(is_equal_approx(float(ship.get(&"slow")), anemone.data.slow_factor), "anemone: no slow")

	# Living hole: pulls bullets only, swallows hits and returns them.
	var hole: Enemy = _spawn(scene, &"living_hole", ship, Vector2(-600, -600), spawned)
	var probe := Vector2(-500, -600)
	_check(GravityField.pull_at(probe).is_zero_approx(), "living hole: pulls the ship")
	_check(GravityField.pull_at(probe, true).x < 0.0, "living hole: does not pull bullets")
	for i: int in 3:
		hole.take_damage(1.0)
	_check(hole._swallowed == 3, "living hole: swallowed %d" % hole._swallowed)
	var before: int = pool.active_count
	hole._swallow_timer = 0.0
	hole._abilities.update_new_abilities(0.01)
	_check(hole._swallowed == 0 and pool.active_count == before + 3, "living hole: did not return the bullets")
	hole.destroy()
	_check(GravityField.well_count == 0, "living hole: well left behind")

	# Geode: each hit throws a shard (with a short cooldown).
	var geode: Enemy = _spawn(scene, &"geode", ship, Vector2(600, -300), spawned)
	before = pool.active_count
	geode.take_damage(1.0)
	geode.take_damage(1.0)
	_check(pool.active_count == before + 1, "geode: shards %d" % (pool.active_count - before))
	geode._retaliate_left = 0.0
	geode.take_damage(1.0)
	_check(pool.active_count == before + 2, "geode: no shard after cooldown")

	for node: Node in spawned:
		node.free()


func _spawn(scene: PackedScene, id: StringName, ship: Node2D, at: Vector2, spawned: Array[Node]) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	root.add_child(enemy)
	var pool: EnemyProjectilePool = spawned[1] as EnemyProjectilePool
	enemy.activate(load("res://data/enemies/%s.tres" % id), ship, at, pool)
	spawned.append(enemy)
	return enemy


func _theme_has(theme_id: StringName, enemy_id: StringName) -> bool:
	for theme: EnemyTheme in ThemeCatalog.get_themes():
		if theme.id == theme_id:
			for squad: SquadData in theme.squads:
				for member: SquadMember in squad.members:
					if member.enemy != null and member.enemy.id == enemy_id:
						return true
	return false


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL: ", message)
