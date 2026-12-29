class_name ShipDesigns
extends RefCounted
## Every ship design (player, enemies, bosses) in units of the ship radius,
## facing right (+x). ShipArt draws them in the neon vector style; the style
## comparison scene (tests/ship_styles) also draws them in other styles.
## "legacy" is the old flat placeholder, kept for that comparison.
##   hull: main outline · parts: extra solid pieces (barrels, pods, tail)
##   panels: open lines inside · cores: glowing points [pos, size]
##   engines: exhaust points · shield: frontal arc in degrees (0 = none)
##   name: label in Spanish · color/radius: real game values

## Player designs: today's ship plus ideas for the future ship classes.
const PLAYER_IDS: Array[StringName] = [&"player", &"interceptor", &"gunship", &"phantom", &"lancer",
	&"hive", &"excavator", &"revenant", &"twin_core", &"cathedral"]
## Every enemy in game/data/enemies, in alphabetical order.
const ENEMY_IDS: Array[StringName] = [
	&"acolyte", &"acrobat", &"alarm_buoy", &"anemone", &"ark", &"arrow_satellite", &"assembler", &"balloon",
	&"battering_ram", &"big_top", &"blaster", &"blinker", &"boarder", &"bomber", &"broadsider", &"bulwark",
	&"cargo_pod", &"carrier", &"centurion", &"charger", &"chaser", &"comet", &"custodian", &"dead_turret",
	&"dish_antenna", &"dreadnought", &"dreadnought_turret", &"driller", &"duelist", &"echo", &"geode",
	&"glitcher", &"great_dial", &"herald", &"hourglass", &"inquisitor", &"ironclad", &"jammer", &"javelin",
	&"juggler", &"laser_spar", &"leech", &"leechling", &"linker", &"living_hole", &"magnet", &"manta",
	&"medic", &"mine", &"mine_cart", &"mine_layer", &"mirror_feed", &"missile", &"missile_pod", &"monolith",
	&"node_station", &"orbiter", &"page_disc", &"patroller", &"pendulum", &"phaser", &"plasma_sail",
	&"powder_keg", &"quarry_digger", &"repeater", &"ringed_star", &"rock_hauler", &"rotor_drone", &"salvager",
	&"scatter_turret", &"scrapper", &"second_hand", &"shieldbearer", &"siphon", &"sniper", &"spiral_turret",
	&"spore_larva", &"stunt_cannon", &"swarmling", &"sweeper", &"tracer", &"turret", &"umbra", &"urchin",
	&"veiled", &"wallbreaker", &"warden", &"wraith",
]
const BOSS_IDS: Array[StringName] = [&"mother_leech", &"corsair", &"fortress", &"oracle", &"mirror", &"ship_echo", &"forge", &"singular", &"fortress_elite",
	&"dredger", &"borer", &"ringmaster", &"medusa", &"midnight", &"orbital", &"king", &"source"]

## Mirrors EnemyData.Look, for the legacy placeholders.
enum Look { DART, DIAMOND, BLOB, TURRET, RAM, BOMB, MINE, CARRIER, MEDIC, LINKER, PHASER, BULWARK, POD, MISSILE, TRACER, MAGNET }

## Design per EnemyData.Look, in enum order.
const LOOK_FALLBACK: Array[StringName] = [
	&"chaser", &"blinker", &"leech", &"turret", &"charger", &"bomber", &"mine", &"carrier",
	&"medic", &"linker", &"phaser", &"bulwark", &"missile_pod", &"missile", &"tracer", &"magnet",
]

static var _shapes: Dictionary = {}


static func get_shape(id: StringName) -> Dictionary:
	if _shapes.is_empty():
		_build()
	return _shapes[id]


static func has_design(id: StringName) -> bool:
	if _shapes.is_empty():
		_build()
	return _shapes.has(id)


## Design for an enemy: its own (by EnemyData.id) or, for enemies added later
## without one, the closest design for its look.
static func for_enemy(id: StringName, look: int) -> StringName:
	if has_design(id):
		return id
	return LOOK_FALLBACK[clampi(look, 0, LOOK_FALLBACK.size() - 1)]


## All solid polygons (hull first, then parts), already scaled.
static func solids(id: StringName, radius: float) -> Array[PackedVector2Array]:
	var shape: Dictionary = get_shape(id)
	var result: Array[PackedVector2Array] = [scaled(shape["hull"], radius)]
	for part: PackedVector2Array in shape["parts"]:
		result.append(scaled(part, radius))
	return result


static func scaled(points: PackedVector2Array, radius: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point: Vector2 in points:
		result.append(point * radius)
	return result


static func closed(points: PackedVector2Array) -> PackedVector2Array:
	var result: PackedVector2Array = points.duplicate()
	result.append(points[0])
	return result


# --- Builders ------------------------------------------------------------------

## Upper half from the nose (on the axis) to the tail (on the axis); the lower
## half is its mirror image.
static func mirror(half: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p: Vector2 in half:
		result.append(p)
	for i: int in range(half.size() - 2, 0, -1):
		var p: Vector2 = half[i]
		result.append(Vector2(p.x, -p.y))
	return result


static func regular(sides: int, r: float, offset: float = 0.0, squash: Vector2 = Vector2.ONE) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i: int in sides:
		result.append(Vector2.from_angle(offset + TAU * float(i) / float(sides)) * r * squash)
	return result


static func star(tips: int, outer: float, inner: float, offset: float = 0.0) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i: int in tips * 2:
		result.append(Vector2.from_angle(offset + PI * float(i) / float(tips)) * (outer if i % 2 == 0 else inner))
	return result


static func arc(r: float, from: float, to: float, steps: int) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i: int in steps + 1:
		result.append(Vector2.from_angle(lerpf(from, to, float(i) / float(steps))) * r)
	return result


## A box from x0 to x1, centred on y, of the given height, turned by angle.
static func bar(x0: float, x1: float, y: float, height: float, angle: float = 0.0) -> PackedVector2Array:
	var h: float = height * 0.5
	var result := PackedVector2Array([Vector2(x0, y - h), Vector2(x1, y - h), Vector2(x1, y + h), Vector2(x0, y + h)])
	for i: int in result.size():
		result[i] = result[i].rotated(angle)
	return result


static func legacy(look: Look) -> PackedVector2Array:
	match look:
		Look.DIAMOND:
			return PackedVector2Array([Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)])
		Look.BLOB:
			return regular(10, 1.0, 0.0, Vector2(1.2, 0.8))
		Look.TURRET:
			return regular(6, 1.0)
		Look.RAM:
			return PackedVector2Array([Vector2(1.2, 0), Vector2(-1, 1), Vector2(-0.35, 0), Vector2(-1, -1)])
		Look.BOMB, Look.MAGNET:
			return regular(12, 1.0)
		Look.MINE:
			return star(8, 1.0, 0.55)
		Look.CARRIER:
			return regular(8, 1.0)
		Look.MEDIC:
			var a: float = 0.35
			return PackedVector2Array([
				Vector2(a, -1), Vector2(a, -a), Vector2(1, -a), Vector2(1, a), Vector2(a, a), Vector2(a, 1),
				Vector2(-a, 1), Vector2(-a, a), Vector2(-1, a), Vector2(-1, -a), Vector2(-a, -a), Vector2(-a, -1),
			])
		Look.LINKER:
			return regular(5, 1.0)
		Look.PHASER:
			return PackedVector2Array([Vector2(1.2, 0), Vector2(0, 0.7), Vector2(-1.2, 0), Vector2(0, -0.7)])
		Look.BULWARK:
			return PackedVector2Array([Vector2(0.7, -1), Vector2(0.7, 1), Vector2(-1, 0.6), Vector2(-1, -0.6)])
		Look.POD:
			return PackedVector2Array([Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)])
		Look.MISSILE:
			return PackedVector2Array([Vector2(1.4, 0), Vector2(-1, 0.45), Vector2(-1, -0.45)])
		Look.TRACER:
			return PackedVector2Array([Vector2(1.3, 0), Vector2(-1, 0.8), Vector2(-0.4, 0), Vector2(-1, -0.8)])
	return PackedVector2Array([Vector2(1, 0), Vector2(-0.8, 0.8), Vector2(-0.8, -0.8)])


static func _add(id: StringName, name: String, color: Color, radius: float, legacy_look: Look, hull: PackedVector2Array,
		extra: Dictionary = {}) -> void:
	var shape: Dictionary = {
		"name": name, "color": color, "radius": radius, "look": legacy_look,
		"legacy": legacy(legacy_look), "hull": hull,
		"parts": [] as Array[PackedVector2Array], "panels": [] as Array[PackedVector2Array],
		"cores": [], "engines": [], "shield": 0.0, "legacy_extra": "",
	}
	for key: String in extra:
		if key == "parts" or key == "panels":
			for line: Variant in extra[key]:
				(shape[key] as Array[PackedVector2Array]).append(PackedVector2Array(line))
		else:
			shape[key] = extra[key]
	_shapes[id] = shape


static func _build() -> void:
	var cyan := Color(0.35, 0.85, 1.0)
	# --- Player ships (today's + future classes) ---
	_add(&"player", "Vanguardia (actual)", cyan, 14.0, Look.DART, mirror([
		Vector2(1.45, 0.0), Vector2(0.55, -0.24), Vector2(0.15, -0.36), Vector2(-0.25, -1.05),
		Vector2(-0.75, -1.05), Vector2(-0.55, -0.32), Vector2(-0.9, -0.22), Vector2(-0.9, 0.0)]), {
		"legacy": PackedVector2Array([Vector2(1.43, 0.0), Vector2(-1.0, -0.93), Vector2(-0.57, 0.0), Vector2(-1.0, 0.93)]),
		"panels": [[Vector2(0.15, -0.36), Vector2(-0.4, -0.3), Vector2(-0.5, -0.85)],
			[Vector2(0.15, 0.36), Vector2(-0.4, 0.3), Vector2(-0.5, 0.85)]],
		"cores": [[Vector2(0.45, 0.0), 0.16]],
		"engines": [Vector2(-0.9, -0.12), Vector2(-0.9, 0.12)],
	})
	_add(&"interceptor", "Interceptor (dash)", Color(0.3, 1.0, 0.75), 14.0, Look.DART, mirror([
		Vector2(1.7, 0.0), Vector2(0.55, -0.14), Vector2(0.15, -0.22), Vector2(0.55, -0.8), Vector2(0.3, -0.88),
		Vector2(-0.45, -0.3), Vector2(-0.95, -0.36), Vector2(-0.8, 0.0)]), {
		"legacy": PackedVector2Array([Vector2(1.43, 0.0), Vector2(-1.0, -0.93), Vector2(-0.57, 0.0), Vector2(-1.0, 0.93)]),
		"panels": [[Vector2(1.2, 0.0), Vector2(-0.5, 0.0)]],
		"cores": [[Vector2(0.6, 0.0), 0.12]],
		"engines": [Vector2(-0.85, -0.18), Vector2(-0.85, 0.18)],
	})
	_add(&"gunship", "Cañonera (más disparos)", Color(1.0, 0.7, 0.25), 15.0, Look.DART, mirror([
		Vector2(1.05, 0.0), Vector2(0.6, -0.3), Vector2(0.1, -0.4), Vector2(-0.1, -1.0), Vector2(-0.65, -1.0),
		Vector2(-0.8, -0.45), Vector2(-1.0, -0.3), Vector2(-1.0, 0.0)]), {
		"legacy": PackedVector2Array([Vector2(1.43, 0.0), Vector2(-1.0, -0.93), Vector2(-0.57, 0.0), Vector2(-1.0, 0.93)]),
		"parts": [bar(-0.3, 1.15, -0.78, 0.2), bar(-0.3, 1.15, 0.78, 0.2)],
		"panels": [[Vector2(0.4, -0.3), Vector2(-0.6, -0.3), Vector2(-0.6, 0.3), Vector2(0.4, 0.3)]],
		"cores": [[Vector2(0.35, 0.0), 0.18], [Vector2(1.1, -0.78), 0.08], [Vector2(1.1, 0.78), 0.08]],
		"engines": [Vector2(-1.0, -0.15), Vector2(-1.0, 0.15)],
	})
	_add(&"phantom", "Fantasma (teletransporte)", Color(0.8, 0.45, 1.0), 14.0, Look.DART, mirror([
		Vector2(0.55, 0.0), Vector2(1.3, -0.22), Vector2(0.5, -0.42), Vector2(0.95, -0.92), Vector2(-0.15, -0.62),
		Vector2(-0.85, -0.82), Vector2(-0.5, -0.22), Vector2(-0.78, 0.0)]), {
		"legacy": PackedVector2Array([Vector2(1.43, 0.0), Vector2(-1.0, -0.93), Vector2(-0.57, 0.0), Vector2(-1.0, 0.93)]),
		"panels": [[Vector2(0.5, -0.42), Vector2(-0.1, -0.25), Vector2(-0.1, 0.25), Vector2(0.5, 0.42)]],
		"cores": [[Vector2(0.15, 0.0), 0.2]],
		"engines": [Vector2(-0.75, 0.0)],
	})
	_add(&"lancer", "Lancero (láser)", Color(1.0, 0.35, 0.55), 14.0, Look.DART, mirror([
		Vector2(1.8, 0.0), Vector2(0.35, -0.16), Vector2(0.05, -0.55), Vector2(-0.35, -0.62), Vector2(-0.45, -0.26),
		Vector2(-0.95, -0.32), Vector2(-0.95, 0.0)]), {
		"legacy": PackedVector2Array([Vector2(1.43, 0.0), Vector2(-1.0, -0.93), Vector2(-0.57, 0.0), Vector2(-1.0, 0.93)]),
		"panels": [[Vector2(0.05, -0.55), Vector2(-0.2, 0.0), Vector2(0.05, 0.55)]],
		"cores": [[Vector2(1.0, 0.0), 0.1], [Vector2(-0.1, 0.0), 0.16]],
		"engines": [Vector2(-0.95, -0.16), Vector2(-0.95, 0.16)],
	})
	# Hand-made sprites (assets/textures/ships/, tools/ship_sprites/): these shapes only give the
	# silhouette for the vector look and where the engines glow.
	_add(&"hive", "Portadrones (drones)", Color(0.66, 0.91, 0.41), 14.0, Look.DART, mirror([
		Vector2(1.0, 0.0), Vector2(0.3, -0.25), Vector2(0.1, -0.9), Vector2(-0.35, -1.0), Vector2(-0.75, -0.8),
		Vector2(-0.7, -0.3), Vector2(-0.95, -0.2), Vector2(-0.95, 0.0)]), {
		"legacy": PackedVector2Array([Vector2(1.43, 0.0), Vector2(-1.0, -0.93), Vector2(-0.57, 0.0), Vector2(-1.0, 0.93)]),
		"engines": [Vector2(-1.05, -0.16), Vector2(-1.05, 0.16)],
	})
	_add(&"excavator", "Excavadora (embestida)", Color(1.0, 0.88, 0.3), 14.0, Look.DART, mirror([
		Vector2(0.65, 0.0), Vector2(0.3, -0.25), Vector2(0.3, -0.45), Vector2(1.05, -0.7), Vector2(0.2, -1.0),
		Vector2(-0.85, -0.9), Vector2(-0.85, -0.45), Vector2(-0.8, 0.0)]), {
		"legacy": PackedVector2Array([Vector2(1.43, 0.0), Vector2(-1.0, -0.93), Vector2(-0.57, 0.0), Vector2(-1.0, 0.93)]),
		"engines": [Vector2(-1.0, -0.72), Vector2(-1.0, 0.72)],
	})
	_add(&"revenant", "Espectro (salto)", Color(0.64, 0.56, 1.0), 14.0, Look.DART, mirror([
		Vector2(0.5, 0.0), Vector2(1.05, -0.2), Vector2(0.5, -0.35), Vector2(0.05, -0.4), Vector2(-0.95, -0.95),
		Vector2(-0.65, -0.3), Vector2(-0.8, 0.0)]), {
		"legacy": PackedVector2Array([Vector2(1.43, 0.0), Vector2(-1.0, -0.93), Vector2(-0.57, 0.0), Vector2(-1.0, 0.93)]),
		"engines": [Vector2(-0.95, -0.12), Vector2(-0.95, 0.12)],
	})
	_add(&"twin_core", "Bimotor (calor)", Color(1.0, 0.42, 0.12), 14.0, Look.DART, mirror([
		Vector2(0.65, 0.0), Vector2(0.3, -0.2), Vector2(0.3, -0.35), Vector2(0.85, -0.6), Vector2(0.5, -0.9),
		Vector2(-0.75, -0.9), Vector2(-1.0, -0.6), Vector2(-0.7, -0.3), Vector2(-0.7, 0.0)]), {
		"legacy": PackedVector2Array([Vector2(1.43, 0.0), Vector2(-1.0, -0.93), Vector2(-0.57, 0.0), Vector2(-1.0, 0.93)]),
		"engines": [Vector2(-1.05, -0.62), Vector2(-1.05, 0.62)],
	})
	_add(&"cathedral", "Catedral (sangre)", Color(0.8, 0.2, 0.95), 14.0, Look.DART, mirror([
		Vector2(1.1, 0.0), Vector2(0.4, -0.3), Vector2(0.75, -0.6), Vector2(0.2, -0.75), Vector2(-0.1, -1.05),
		Vector2(-0.6, -1.0), Vector2(-0.8, -0.6), Vector2(-0.8, -0.35), Vector2(-1.0, 0.0)]), {
		"legacy": PackedVector2Array([Vector2(1.43, 0.0), Vector2(-1.0, -0.93), Vector2(-0.57, 0.0), Vector2(-1.0, 0.93)]),
		"engines": [Vector2(-1.05, 0.0), Vector2(-0.88, -0.59), Vector2(-0.88, 0.59)],
	})

	# --- Enemies (colours and radii from game/data/enemies) ---
	_add(&"blinker", "Parpadeador", Color(0.7, 0.4, 1.0), 12.0, Look.DIAMOND, star(4, 1.1, 0.32), {
		"panels": [regular(4, 0.55, PI * 0.25)], "cores": [[Vector2.ZERO, 0.22]],
	})
	_add(&"bomber", "Bombardero", Color(1.0, 0.8, 0.2), 14.0, Look.BOMB, regular(10, 0.92), {
		"parts": [bar(-1.25, -0.8, 0.0, 0.22), _translated(regular(6, 0.2), Vector2(-1.35, 0.0))],
		"panels": [arc(0.62, -2.2, 2.2, 10)], "cores": [[Vector2.ZERO, 0.38]],
	})
	_add(&"bulwark", "Baluarte", Color(0.95, 0.85, 0.3), 20.0, Look.BULWARK, mirror([
		Vector2(0.95, 0.0), Vector2(0.95, -0.6), Vector2(0.7, -1.0), Vector2(-0.55, -0.8), Vector2(-1.0, -0.4),
		Vector2(-1.0, 0.0)]), {
		"panels": [[Vector2(0.5, -0.75), Vector2(-0.5, -0.55)], [Vector2(0.5, 0.75), Vector2(-0.5, 0.55)],
			[Vector2(0.6, -0.3), Vector2(0.6, 0.3)]],
		"cores": [[Vector2(-0.1, 0.0), 0.22]], "engines": [Vector2(-1.0, -0.22), Vector2(-1.0, 0.22)], "shield": 60.0,
	})
	_add(&"carrier", "Portanaves", Color(0.85, 0.35, 1.0), 30.0, Look.CARRIER, mirror([
		Vector2(1.0, 0.0), Vector2(0.92, -0.5), Vector2(0.45, -0.85), Vector2(-0.6, -0.85), Vector2(-1.0, -0.5),
		Vector2(-1.0, 0.0)]), {
		"parts": [bar(0.55, 1.15, -0.35, 0.18), bar(0.55, 1.15, 0.35, 0.18)],
		"panels": [[Vector2(-0.7, -0.3), Vector2(0.45, -0.3)], [Vector2(-0.7, 0.3), Vector2(0.45, 0.3)],
			[Vector2(-0.3, -0.85), Vector2(-0.3, 0.85)]],
		"cores": [[Vector2(0.65, 0.0), 0.14], [Vector2(-0.55, 0.0), 0.14]],
		"engines": [Vector2(-1.0, -0.4), Vector2(-1.0, 0.4)],
	})
	_add(&"charger", "Embestidor", Color(1.0, 0.25, 0.75), 15.0, Look.RAM, mirror([
		Vector2(1.35, 0.0), Vector2(0.05, -0.5), Vector2(-0.15, -1.0), Vector2(-0.9, -0.6), Vector2(-0.55, 0.0)]), {
		"panels": [[Vector2(1.0, 0.0), Vector2(0.0, -0.25), Vector2(-0.5, -0.55)], [Vector2(0.0, 0.25), Vector2(-0.5, 0.55)]],
		"cores": [[Vector2(0.25, 0.0), 0.18]], "engines": [Vector2(-0.6, -0.35), Vector2(-0.6, 0.35)],
	})
	_add(&"chaser", "Perseguidor", Color(1.0, 0.35, 0.3), 12.0, Look.DART, mirror([
		Vector2(1.3, 0.0), Vector2(0.1, -0.35), Vector2(-0.7, -0.95), Vector2(-0.45, -0.2), Vector2(-0.75, 0.0)]), {
		"panels": [[Vector2(0.9, 0.0), Vector2(-0.3, 0.0)]],
		"cores": [[Vector2(0.2, 0.0), 0.2]], "engines": [Vector2(-0.75, 0.0)],
	})
	var leech_hull: PackedVector2Array = mirror([
		Vector2(1.05, 0.0), Vector2(1.15, -0.35), Vector2(0.7, -0.75), Vector2(0.1, -0.85), Vector2(-0.45, -0.7),
		Vector2(-0.9, -0.42), Vector2(-1.15, 0.0)])
	var leech_extra: Dictionary = {
		"parts": [_translated(regular(8, 0.42), Vector2(-1.45, 0.0)), _translated(regular(8, 0.28), Vector2(-1.95, 0.0))],
		"panels": [[Vector2(0.2, -0.7), Vector2(0.05, 0.0), Vector2(0.2, 0.7)],
			[Vector2(-0.4, -0.62), Vector2(-0.52, 0.0), Vector2(-0.4, 0.62)]],
		"cores": [[Vector2(0.62, 0.0), 0.22]],
	}
	_add(&"leech", "Sanguijuela", Color(0.4, 0.9, 0.3), 18.0, Look.BLOB, leech_hull, leech_extra)
	_add(&"leechling", "Cría de sanguijuela", Color(0.7, 1.0, 0.45), 9.0, Look.BLOB, leech_hull, leech_extra)
	_add(&"linker", "Enlazador", Color(0.75, 0.4, 1.0), 13.0, Look.LINKER, regular(5, 1.0), {
		"parts": [bar(0.9, 1.45, 0.0, 0.14), bar(0.9, 1.45, 0.0, 0.14, TAU * 0.4), bar(0.9, 1.45, 0.0, 0.14, -TAU * 0.4)],
		"panels": [regular(5, 0.5, PI / 5.0)] as Array, "cores": [[Vector2.ZERO, 0.28], [Vector2(1.45, 0.0), 0.1]],
	})
	var magnet_hull := PackedVector2Array()
	magnet_hull.append_array(arc(1.0, 0.75, TAU - 0.75, 14))
	magnet_hull.append_array(arc(0.5, TAU - 0.95, 0.95, 10))
	_add(&"magnet", "Imán", Color(0.6, 0.35, 1.0), 18.0, Look.MAGNET, magnet_hull, {
		"parts": [bar(0.55, 0.95, -0.82, 0.22, 0.0), bar(0.55, 0.95, 0.82, 0.22, 0.0)],
		"panels": [arc(0.75, 1.2, TAU - 1.2, 10)], "cores": [[Vector2(-0.75, 0.0), 0.16]],
	})
	# Nebula enemies: simple shapes, colors from their .tres.
	_add(&"jammer", "Interferidor", Color(0.85, 0.35, 1.0), 14.0, Look.DIAMOND, star(4, 1.0, 0.55), {
		"parts": [bar(0.9, 1.35, 0.0, 0.1), bar(0.9, 1.35, 0.0, 0.1, PI * 0.5)],
		"panels": [regular(4, 0.45)] as Array, "cores": [[Vector2.ZERO, 0.24]],
	})
	var siphon_hull := PackedVector2Array()
	siphon_hull.append_array(arc(1.0, 0.6, TAU - 0.6, 14))
	siphon_hull.append(Vector2(0.15, -0.28))
	siphon_hull.append(Vector2(0.15, 0.28))
	_add(&"siphon", "Succionador", Color(0.3, 0.9, 1.0), 15.0, Look.BLOB, siphon_hull, {
		"panels": [arc(0.6, 0.9, TAU - 0.9, 10)], "cores": [[Vector2(-0.25, 0.0), 0.3]],
	})
	# Order, Cult and Nebula, new enemies (issue 183): simple shapes; in play they use their PNG.
	var pink := Color(1.0, 0.478, 0.816)
	var violet := Color(0.69, 0.361, 1.0)
	_add(&"centurion", "Centurión", Color(0.478, 0.659, 1.0), 16.0, Look.MEDIC, mirror([
		Vector2(1.1, 0.0), Vector2(0.5, -0.45), Vector2(-0.2, -0.95), Vector2(-0.9, -0.6), Vector2(-0.7, 0.0)]), {
		"cores": [[Vector2(0.1, 0.0), 0.24]],
	})
	_add(&"veiled", "Velado", violet, 13.0, Look.PHASER, mirror([
		Vector2(1.0, 0.0), Vector2(0.2, -0.7), Vector2(-0.9, -0.85), Vector2(-0.5, 0.0)]), {
		"cores": [[Vector2.ZERO, 0.2]],
	})
	_add(&"acolyte", "Acólito", violet, 15.0, Look.LINKER, regular(5, 1.0), {
		"panels": [regular(5, 0.55, PI / 5.0)] as Array, "cores": [[Vector2.ZERO, 0.25]],
	})
	_add(&"monolith", "Monolito rúnico", violet, 20.0, Look.TURRET, regular(4, 1.0, PI / 4.0, Vector2(0.7, 1.2)), {
		"panels": [regular(4, 0.5, PI / 4.0, Vector2(0.7, 1.2))] as Array, "cores": [[Vector2.ZERO, 0.22]],
	})
	_add(&"ringed_star", "Astro anillado", pink, 17.0, Look.MAGNET, regular(10, 0.75), {
		"parts": [arc(1.3, -0.7, 0.7, 8), arc(1.3, PI - 0.7, PI + 0.7, 8)], "cores": [[Vector2.ZERO, 0.3]],
	})
	_add(&"anemone", "Anémona", pink, 17.0, Look.BOMB, star(8, 1.0, 0.55), {"cores": [[Vector2.ZERO, 0.3]]})
	_add(&"living_hole", "Agujero vivo", pink, 18.0, Look.MAGNET, regular(12, 1.0), {
		"panels": [regular(12, 0.65)] as Array, "cores": [[Vector2.ZERO, 0.4]],
	})
	_add(&"plasma_sail", "Velero de plasma", pink, 15.0, Look.BLOB, mirror([
		Vector2(1.0, 0.0), Vector2(0.3, -0.9), Vector2(-0.8, -0.7), Vector2(-0.5, 0.0)]), {
		"cores": [[Vector2(0.2, 0.0), 0.2]],
	})
	_add(&"comet", "Cometa", pink, 12.0, Look.TRACER, mirror([
		Vector2(1.0, 0.0), Vector2(0.4, -0.6), Vector2(-1.2, -0.3), Vector2(-1.5, 0.0)]), {
		"cores": [[Vector2(0.4, 0.0), 0.3]],
	})
	_add(&"geode", "Geoda", pink, 18.0, Look.DIAMOND, regular(6, 1.0), {
		"panels": [regular(6, 0.55, PI / 6.0)] as Array, "cores": [[Vector2.ZERO, 0.25]],
	})
	# Theme enemies, batch 2: simple shapes, colors from their .tres.
	_add(&"swarmling", "Enjambre", Color(0.75, 1.0, 0.3), 7.0, Look.BLOB, mirror([
		Vector2(1.1, 0.0), Vector2(0.4, -0.6), Vector2(-0.5, -0.7), Vector2(-1.0, -0.2), Vector2(-0.7, 0.0)]), {
		"cores": [[Vector2(0.3, 0.0), 0.25]],
	})
	_add(&"scrapper", "Chatarrero", Color(1.0, 0.55, 0.25), 14.0, Look.DART, mirror([
		Vector2(1.15, 0.0), Vector2(0.6, -0.35), Vector2(0.3, -0.9), Vector2(-0.2, -0.55), Vector2(-0.6, -0.95),
		Vector2(-0.95, -0.4), Vector2(-0.8, 0.0)]), {
		"panels": [[Vector2(0.3, -0.5), Vector2(-0.3, 0.0), Vector2(0.3, 0.5)]], "cores": [[Vector2(-0.2, 0.0), 0.22]],
	})
	_add(&"dead_turret", "Torreta muerta", Color(0.6, 0.65, 0.7), 16.0, Look.TURRET, PackedVector2Array([
		Vector2(0.95, -0.2), Vector2(0.55, -0.85), Vector2(-0.3, -0.95), Vector2(-0.6, -0.6), Vector2(-1.0, -0.35),
		Vector2(-0.8, 0.3), Vector2(-0.45, 0.95), Vector2(0.4, 0.8), Vector2(0.75, 0.45)]), {
		"parts": [bar(0.3, 1.4, 0.0, 0.28), bar(0.3, 1.2, -0.3, 0.16, -0.35)],
		"panels": [[Vector2(-0.6, -0.5), Vector2(-0.2, -0.1), Vector2(-0.5, 0.3)]], "cores": [[Vector2.ZERO, 0.26]],
	})
	_add(&"shieldbearer", "Escudero", Color(0.4, 0.6, 1.0), 15.0, Look.MEDIC, regular(6, 1.0), {
		"panels": [regular(6, 0.62), arc(1.3, -0.7, 0.7, 8)], "cores": [[Vector2.ZERO, 0.3]],
	})
	_add(&"wraith", "Fantasma", Color(0.6, 0.85, 1.0), 13.0, Look.PHASER, mirror([
		Vector2(1.2, 0.0), Vector2(0.3, -0.75), Vector2(-0.4, -0.95), Vector2(-0.2, -0.45), Vector2(-1.1, -0.6),
		Vector2(-0.7, -0.15), Vector2(-1.15, 0.0)]), {
		"panels": [[Vector2(0.7, 0.0), Vector2(-0.6, 0.0)]], "cores": [[Vector2(0.35, -0.25), 0.12], [Vector2(0.35, 0.25), 0.12]],
	})
	var cross: PackedVector2Array = PackedVector2Array([
		Vector2(0.32, -1.0), Vector2(0.32, -0.32), Vector2(1.0, -0.32), Vector2(1.0, 0.32), Vector2(0.32, 0.32),
		Vector2(0.32, 1.0), Vector2(-0.32, 1.0), Vector2(-0.32, 0.32), Vector2(-1.0, 0.32), Vector2(-1.0, -0.32),
		Vector2(-0.32, -0.32), Vector2(-0.32, -1.0)])
	_add(&"medic", "Médico", Color(0.4, 1.0, 0.6), 13.0, Look.MEDIC, _rotated(cross, PI * 0.25), {
		"panels": [regular(8, 0.55)], "cores": [[Vector2.ZERO, 0.26]],
	})
	_add(&"mine", "Mina", Color(1.0, 0.3, 0.2), 11.0, Look.MINE, star(8, 1.0, 0.5), {
		"panels": [regular(8, 0.4, PI / 8.0)], "cores": [[Vector2.ZERO, 0.24]],
	})
	_add(&"mine_layer", "Sembrador de minas", Color(1.0, 0.9, 0.3), 15.0, Look.DART, mirror([
		Vector2(1.0, 0.0), Vector2(0.3, -0.45), Vector2(-0.3, -0.92), Vector2(-0.72, -0.92), Vector2(-0.62, -0.42),
		Vector2(-1.0, -0.42), Vector2(-1.0, 0.0)]), {
		"panels": [[Vector2(-0.3, -0.92), Vector2(-0.35, 0.92)], [Vector2(0.5, 0.0), Vector2(-0.1, 0.0)]],
		"cores": [[Vector2(-0.75, 0.0), 0.2], [Vector2(0.35, 0.0), 0.12]],
	})
	_add(&"missile", "Misil", Color(1.0, 0.75, 0.3), 8.0, Look.MISSILE, mirror([
		Vector2(1.5, 0.0), Vector2(0.9, -0.2), Vector2(-0.6, -0.2), Vector2(-1.0, -0.55), Vector2(-1.0, 0.0)]), {
		"cores": [[Vector2(1.0, 0.0), 0.12]], "engines": [Vector2(-1.0, 0.0)],
	})
	_add(&"missile_pod", "Lanzamisiles", Color(1.0, 0.5, 0.15), 18.0, Look.POD, PackedVector2Array([
		Vector2(0.75, -0.95), Vector2(0.95, -0.75), Vector2(0.95, 0.75), Vector2(0.75, 0.95), Vector2(-0.75, 0.95),
		Vector2(-0.95, 0.75), Vector2(-0.95, -0.75), Vector2(-0.75, -0.95)]), {
		"parts": [bar(-0.4, 1.25, -0.48, 0.32), bar(-0.4, 1.25, 0.48, 0.32)],
		"panels": [[Vector2(-0.95, 0.0), Vector2(-0.4, 0.0)]],
		"cores": [[Vector2(1.2, -0.48), 0.12], [Vector2(1.2, 0.48), 0.12], [Vector2(-0.65, 0.0), 0.16]],
	})
	_add(&"orbiter", "Orbitador", Color(0.4, 0.8, 1.0), 16.0, Look.DIAMOND, star(3, 1.05, 0.42), {
		"panels": [regular(6, 0.42, PI / 6.0)] as Array, "cores": [[Vector2.ZERO, 0.24],
			[Vector2.from_angle(TAU / 3.0) * 0.75, 0.08], [Vector2.from_angle(-TAU / 3.0) * 0.75, 0.08], [Vector2(0.75, 0.0), 0.08]],
	})
	_add(&"phaser", "Espectro", Color(0.55, 1.0, 0.85), 14.0, Look.PHASER, mirror([
		Vector2(1.25, 0.0), Vector2(0.2, -0.38), Vector2(-0.15, -0.8), Vector2(-0.4, -0.32), Vector2(-1.2, 0.0)]), {
		"panels": [[Vector2(0.6, 0.0), Vector2(-0.7, 0.0)]], "cores": [[Vector2(0.25, 0.0), 0.16]],
	})
	var turret_base: PackedVector2Array = regular(6, 1.0, PI / 6.0)
	_add(&"scatter_turret", "Torreta de abanico", Color(1.0, 0.3, 0.6), 19.0, Look.TURRET, turret_base, {
		"parts": [bar(0.3, 1.5, 0.0, 0.22, -0.45), bar(0.3, 1.6, 0.0, 0.24), bar(0.3, 1.5, 0.0, 0.22, 0.45)],
		"panels": [regular(6, 0.55, PI / 6.0)], "cores": [[Vector2.ZERO, 0.3]],
	})
	_add(&"sniper", "Francotirador", Color(0.3, 1.0, 0.9), 13.0, Look.TURRET, turret_base, {
		"parts": [PackedVector2Array([Vector2(0.35, -0.17), Vector2(2.1, -0.12), Vector2(2.1, 0.12), Vector2(0.35, 0.17)])],
		"panels": [regular(6, 0.55, PI / 6.0)], "cores": [[Vector2.ZERO, 0.3]], "legacy_extra": "long_barrel",
	})
	_add(&"spiral_turret", "Torreta espiral", Color(1.0, 0.4, 0.8), 18.0, Look.TURRET, regular(8, 0.95, PI / 8.0), {
		"parts": [bar(0.5, 1.35, 0.0, 0.26), bar(0.5, 1.35, 0.0, 0.26, PI * 0.5), bar(0.5, 1.35, 0.0, 0.26, PI),
			bar(0.5, 1.35, 0.0, 0.26, PI * 1.5)],
		"panels": [arc(0.55, 0.0, PI * 1.5, 10)], "cores": [[Vector2.ZERO, 0.28]],
	})
	# Máquinas rebeldes (issue 182): the game draws their sprite PNG; these are the codex
	# names and the vector fallback.
	var lime := Color(0.6, 1.0, 0.25)
	_add(&"arrow_satellite", "Satélite flecha", lime, 15.0, Look.DIAMOND, mirror([
		Vector2(1.3, 0.0), Vector2(0.2, -0.45), Vector2(-0.3, -1.1), Vector2(-0.7, -1.1), Vector2(-0.5, -0.3), Vector2(-0.9, 0.0)]), {
		"cores": [[Vector2(0.3, 0.0), 0.2]],
	})
	_add(&"dish_antenna", "Antena parabólica", lime, 20.0, Look.TURRET, regular(6, 0.9, PI / 6.0), {
		"parts": [PackedVector2Array([Vector2(0.4, -0.9), Vector2(1.2, -1.1), Vector2(0.9, 0.0), Vector2(1.2, 1.1), Vector2(0.4, 0.9)])],
		"cores": [[Vector2(1.0, 0.0), 0.18]],
	})
	_add(&"rotor_drone", "Dron rotor", lime, 11.0, Look.DART, regular(4, 0.7, PI / 4.0), {
		"panels": [arc(1.0, 0.0, PI * 0.6, 6), arc(1.0, PI, PI * 1.6, 6)], "cores": [[Vector2.ZERO, 0.25]],
	})
	_add(&"node_station", "Estación nodo", lime, 30.0, Look.CARRIER, regular(8, 1.0, PI / 8.0), {
		"panels": [regular(4, 0.55, PI / 4.0)], "cores": [[Vector2.ZERO, 0.22]],
	})
	_add(&"laser_spar", "Viga láser", lime, 20.0, Look.TURRET, regular(6, 0.6, PI / 6.0), {
		"parts": [bar(0.4, 1.4, 0.0, 0.3), bar(-1.4, -0.4, 0.0, 0.3)], "cores": [[Vector2.ZERO, 0.25]],
	})
	_add(&"sweeper", "Barredor", Color(1.0, 0.2, 0.45), 17.0, Look.TURRET, turret_base, {
		"parts": [PackedVector2Array([Vector2(0.45, -0.3), Vector2(1.3, -0.75), Vector2(1.45, -0.55), Vector2(1.45, 0.55),
			Vector2(1.3, 0.75), Vector2(0.45, 0.3)])],
		"panels": [[Vector2(1.3, -0.5), Vector2(1.3, 0.5)]], "cores": [[Vector2.ZERO, 0.3], [Vector2(1.38, 0.0), 0.12]],
	})
	_add(&"tracer", "Trazador", Color(0.2, 0.9, 1.0), 11.0, Look.TRACER, mirror([
		Vector2(1.2, 0.0), Vector2(-0.45, -0.95), Vector2(-0.95, -0.95), Vector2(0.15, 0.0)]), {
		"cores": [[Vector2(0.55, 0.0), 0.14]], "engines": [Vector2(-0.7, -0.75), Vector2(-0.7, 0.75)],
	})
	_add(&"turret", "Torreta", Color(1.0, 0.6, 0.15), 15.0, Look.TURRET, turret_base, {
		"parts": [bar(0.3, 1.45, 0.0, 0.32)],
		"panels": [regular(6, 0.55, PI / 6.0)], "cores": [[Vector2.ZERO, 0.3]], "legacy_extra": "barrel",
	})
	_add(&"warden", "Guardián", Color(0.55, 0.7, 1.0), 20.0, Look.DIAMOND, mirror([
		Vector2(1.15, 0.0), Vector2(0.95, -0.3), Vector2(0.3, -0.85), Vector2(0.0, -1.0), Vector2(-0.3, -0.85),
		Vector2(-0.95, -0.3), Vector2(-1.15, 0.0)]), {
		"panels": [[Vector2(0.85, -0.12), Vector2(0.0, -0.62), Vector2(-0.85, -0.12)],
			[Vector2(0.85, 0.12), Vector2(0.0, 0.62), Vector2(-0.85, 0.12)]],
		"cores": [[Vector2(0.0, 0.0), 0.2], [Vector2(0.75, 0.0), 0.1]],
	})

	# --- Bosses ---
	var fortress_hull: PackedVector2Array = regular(8, 1.0, PI / 8.0)
	var pods: Array[PackedVector2Array] = []
	var pod_cores: Array = [[Vector2.ZERO, 0.22]]
	for i: int in 4:
		var angle: float = PI * 0.5 * float(i)
		pods.append(_translated(regular(6, 0.32), Vector2.from_angle(angle)))
		pod_cores.append([Vector2.from_angle(angle) * 1.0, 0.09])
	_add(&"fortress", "Jefe: Fortaleza", Color(1.0, 0.35, 0.6), 46.0, Look.CARRIER, fortress_hull, {
		"parts": pods, "panels": [regular(8, 0.48, PI / 8.0)] as Array, "cores": pod_cores,
		"legacy_extra": "fortress",
	})
	var elite_pods: Array[PackedVector2Array] = []
	var elite_cores: Array = [[Vector2.ZERO, 0.24]]
	for i: int in 8:
		var angle: float = PI * 0.25 * float(i)
		elite_pods.append(_translated(regular(6, 0.24 if i % 2 == 1 else 0.32), Vector2.from_angle(angle) * 1.02))
		elite_cores.append([Vector2.from_angle(angle) * 1.02, 0.07])
	_add(&"fortress_elite", "Jefe: Fortaleza élite", Color(1.0, 0.25, 0.35), 46.0, Look.CARRIER, star(8, 0.95, 0.78, PI / 8.0), {
		"parts": elite_pods, "panels": [regular(8, 0.5), regular(8, 0.3, PI / 8.0)] as Array, "cores": elite_cores,
		"legacy_extra": "fortress",
	})
	_add(&"mother_leech", "Jefa: Sanguijuela madre", Color(0.45, 1.0, 0.35), 62.0, Look.BLOB, mirror([
		Vector2(0.9, 0.0), Vector2(1.05, -0.3), Vector2(0.85, -0.62), Vector2(0.45, -0.82), Vector2(-0.05, -0.88),
		Vector2(-0.5, -0.75), Vector2(-0.88, -0.45), Vector2(-1.05, 0.0)]), {
		"parts": [_translated(regular(10, 0.42), Vector2(-1.35, 0.0)), _translated(regular(10, 0.3), Vector2(-1.9, 0.0)),
			_translated(regular(10, 0.2), Vector2(-2.3, 0.0))],
		"panels": [[Vector2(0.3, -0.8), Vector2(0.15, 0.0), Vector2(0.3, 0.8)], [Vector2(-0.3, -0.8), Vector2(-0.42, 0.0), Vector2(-0.3, 0.8)],
			arc(0.25, PI * 0.6, PI * 1.4, 6)],
		"cores": [[Vector2(0.5, 0.0), 0.26], [Vector2(-1.35, 0.0), 0.1], [Vector2(-1.9, 0.0), 0.07]],
	})

	# Bosses with their own sprites (BossSprites, MirrorSkin, EchoSkin): these are only fallback shapes.
	_add(&"corsair", "Jefe: Corsario Ancla", Color(1.0, 0.6, 0.2), 60.0, Look.CARRIER, mirror([
		Vector2(1.1, 0.0), Vector2(0.6, -0.45), Vector2(-0.5, -0.5), Vector2(-1.0, -0.25), Vector2(-1.0, 0.0)]), {"cores": [[Vector2(0.2, 0.0), 0.2]]})
	_add(&"oracle", "Jefe: Oráculo del Vacío", Color(0.69, 0.36, 1.0), 50.0, Look.PHASER, regular(6, 1.0), {"cores": [[Vector2.ZERO, 0.3]]})
	_add(&"forge", "Jefe: Forja Titán", Color(1.0, 0.55, 0.15), 60.0, Look.CARRIER, regular(8, 1.0, PI / 8.0), {"cores": [[Vector2.ZERO, 0.36]]})
	_add(&"singular", "Jefe: Núcleo Singular", Color(0.62, 0.42, 1.0), 60.0, Look.MAGNET, regular(12, 1.0), {"cores": [[Vector2.ZERO, 0.4]]})
	_add(&"dredger", "Jefe: Draga Carroñera", Color(1.0, 0.29, 0.23), 60.0, Look.CARRIER, regular(6, 1.0), {"cores": [[Vector2.ZERO, 0.3]]})
	_add(&"borer", "Jefe: La Tuneladora", Color(1.0, 0.86, 0.1), 60.0, Look.RAM, regular(7, 1.0), {"cores": [[Vector2.ZERO, 0.3]]})
	_add(&"ringmaster", "Jefe: El Maestro de Pista", Color(1.0, 0.18, 0.42), 60.0, Look.CARRIER, regular(8, 1.0), {"cores": [[Vector2.ZERO, 0.3]]})
	_add(&"medusa", "Jefe: Medusa de Nebulosa", Color(1.0, 0.54, 0.85), 60.0, Look.BLOB, regular(9, 1.0), {"cores": [[Vector2.ZERO, 0.3]]})
	_add(&"midnight", "Jefe: Medianoche", Color(1.0, 0.94, 0.69), 60.0, Look.MAGNET, regular(10, 1.0), {"cores": [[Vector2.ZERO, 0.3]]})
	_add(&"orbital", "Jefe: Sierpe Orbital", Color(0.69, 1.0, 0.31), 60.0, Look.CARRIER, regular(6, 1.0), {"cores": [[Vector2.ZERO, 0.3]]})
	_add(&"king", "Jefe: El Rey Apagado", Color(1.0, 0.93, 0.72), 60.0, Look.PHASER, regular(7, 1.0), {"cores": [[Vector2.ZERO, 0.3]]})
	_add(&"source", "Jefe: Fuente Desconocida", Color(1.0, 0.17, 0.94), 60.0, Look.PHASER, regular(8, 1.0), {"cores": [[Vector2.ZERO, 0.3]]})
	_add(&"mirror", "Jefe: Doble Espejo", Color(0.8, 0.72, 1.0), 34.0, Look.DART, mirror([
		Vector2(1.2, 0.0), Vector2(0.1, -0.35), Vector2(-0.7, -1.0), Vector2(-0.8, 0.0)]), {"cores": [[Vector2(0.3, 0.0), 0.2]]})
	_add(&"ship_echo", "Jefe: El Eco", Color(1.0, 0.4, 0.5), 34.0, Look.DART, mirror([
		Vector2(1.2, 0.0), Vector2(0.1, -0.35), Vector2(-0.7, -1.0), Vector2(-0.8, 0.0)]), {"cores": [[Vector2(0.3, 0.0), 0.2]]})

	# Titans (lote de 23): the game draws their PNG sprites; these are codex and fallback shapes.
	var titan := Color(1.0, 0.8, 0.3)
	var wedge: PackedVector2Array = mirror([Vector2(1.15, 0.0), Vector2(0.5, -0.55), Vector2(-0.6, -0.8), Vector2(-1.05, -0.4), Vector2(-1.05, 0.0)])
	_add(&"ironclad", "Acorazado imán", titan, 22.0, Look.MAGNET, wedge, {"cores": [[Vector2(0.35, 0.0), 0.24]]})
	_add(&"ark", "Arca imán", titan, 22.0, Look.DIAMOND, regular(8, 1.0, PI / 8.0, Vector2(1.0, 0.8)), {
		"panels": [arc(0.6, 0.0, TAU, 12)], "cores": [[Vector2(0.55, 0.0), 0.22]]})
	_add(&"manta", "Manta artillera", titan, 24.0, Look.DIAMOND, mirror([Vector2(0.8, 0.0), Vector2(0.2, -0.45),
		Vector2(-0.3, -1.0), Vector2(-0.7, -0.35), Vector2(-0.6, 0.0)]), {"cores": [[Vector2(0.1, 0.0), 0.2]]})
	_add(&"battering_ram", "Ariete", titan, 20.0, Look.RAM, mirror([Vector2(1.2, 0.0), Vector2(0.6, -0.75),
		Vector2(-0.9, -0.55), Vector2(-0.9, 0.0)]), {"cores": [[Vector2(-0.2, 0.0), 0.2]]})
	_add(&"wallbreaker", "Rompemuros", titan, 22.0, Look.RAM, mirror([Vector2(1.1, 0.0), Vector2(0.85, -0.95),
		Vector2(-0.95, -0.7), Vector2(-0.95, 0.0)]), {"parts": [bar(0.75, 1.15, 0.0, 1.6)], "cores": [[Vector2(-0.3, 0.0), 0.22]]})
	_add(&"javelin", "Lancero", titan, 18.0, Look.TURRET, mirror([Vector2(1.5, 0.0), Vector2(0.2, -0.2),
		Vector2(-0.5, -0.75), Vector2(-0.9, -0.2), Vector2(-0.9, 0.0)]), {"cores": [[Vector2(-0.2, 0.0), 0.18]]})
	_add(&"driller", "Taladro", titan, 18.0, Look.RAM, mirror([Vector2(1.3, 0.0), Vector2(0.4, -0.6),
		Vector2(-0.9, -0.7), Vector2(-0.9, 0.0)]), {"panels": [[Vector2(1.0, -0.15), Vector2(0.55, 0.2)], [Vector2(0.75, -0.35), Vector2(0.35, 0.0)]]})
	_add(&"dreadnought", "Dreadnought", titan, 30.0, Look.CARRIER, mirror([Vector2(1.1, 0.0), Vector2(0.8, -0.5),
		Vector2(-0.8, -0.65), Vector2(-1.1, -0.3), Vector2(-1.1, 0.0)]), {"cores": [[Vector2(-0.45, 0.0), 0.2], [Vector2(0.45, 0.0), 0.2]]})
	_add(&"dreadnought_turret", "Torreta de dreadnought", titan, 11.0, Look.TURRET, regular(6, 0.9), {
		"parts": [bar(0.4, 1.4, 0.0, 0.3)], "cores": [[Vector2.ZERO, 0.3]]})

	# Pirates, Creatures, Derelicts and Order (issue 211): simple shapes; in play they use their PNG.
	var pirate := Color(1.0, 0.604, 0.18)
	var acid := Color(0.776, 0.91, 0.196)
	var alarm := Color(0.91, 0.227, 0.227)
	var order := Color(0.478, 0.659, 1.0)
	_add(&"boarder", "Abordador", pirate, 16.0, Look.DART, mirror([Vector2(0.8, 0.0), Vector2(0.3, -0.35),
		Vector2(-0.6, -1.0), Vector2(-0.8, 0.0)]), {"parts": [bar(0.7, 1.4, 0.0, 0.2)], "cores": [[Vector2.ZERO, 0.22]]})
	_add(&"broadsider", "Cañonero", pirate, 22.0, Look.CARRIER, mirror([Vector2(1.2, 0.0), Vector2(0.5, -0.5),
		Vector2(-0.9, -0.5), Vector2(-1.0, 0.0)]), {"panels": [[Vector2(0.4, -0.9), Vector2(0.4, 0.9)],
		[Vector2(0.0, -0.9), Vector2(0.0, 0.9)], [Vector2(-0.4, -0.9), Vector2(-0.4, 0.9)]]})
	_add(&"powder_keg", "Polvorín", pirate, 14.0, Look.BOMB, regular(8, 0.9, PI / 8.0), {
		"parts": [regular(6, 0.35, 0.0), regular(6, 0.3, 0.0)], "cores": [[Vector2.ZERO, 0.35]]})
	_add(&"spore_larva", "Larva espora", acid, 16.0, Look.BLOB, mirror([Vector2(1.1, 0.0), Vector2(0.5, -0.5),
		Vector2(-0.5, -0.6), Vector2(-1.1, 0.0)]), {"cores": [[Vector2(0.1, -0.25), 0.2], [Vector2(0.1, 0.25), 0.2]]})
	_add(&"urchin", "Erizo", acid, 17.0, Look.BLOB, star(8, 1.1, 0.7), {"cores": [[Vector2.ZERO, 0.22]]})
	_add(&"salvager", "Reanimador", alarm, 16.0, Look.MEDIC, star(5, 1.1, 0.6), {"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"assembler", "Ensamblador", alarm, 16.0, Look.TURRET, regular(7, 0.9), {
		"parts": [bar(0.6, 1.3, 0.0, 0.25)], "cores": [[Vector2.ZERO, 0.28]]})
	_add(&"cargo_pod", "Contenedor", alarm, 26.0, Look.POD, regular(8, 1.0, PI / 8.0, Vector2(1.1, 0.7)), {
		"panels": [[Vector2(0.4, -0.65), Vector2(0.4, 0.65)], [Vector2(-0.4, -0.65), Vector2(-0.4, 0.65)]]})
	_add(&"alarm_buoy", "Boya de alarma", alarm, 15.0, Look.LINKER, regular(3, 1.1), {"cores": [[Vector2.ZERO, 0.35]]})
	_add(&"patroller", "Patrulla", order, 12.0, Look.DART, mirror([Vector2(1.2, 0.0), Vector2(0.1, -0.3),
		Vector2(-0.8, -1.0), Vector2(-0.6, 0.0)]), {"cores": [[Vector2(0.1, 0.0), 0.18]]})
	_add(&"inquisitor", "Inquisidor", order, 18.0, Look.MEDIC, mirror([Vector2(1.1, 0.0), Vector2(0.4, -0.4),
		Vector2(0.4, -1.0), Vector2(-0.3, -0.9), Vector2(-1.0, 0.0)]), {"cores": [[Vector2(0.2, 0.0), 0.3]]})
	_add(&"custodian", "Custodio", order, 18.0, Look.LINKER, mirror([Vector2(1.3, 0.0), Vector2(0.0, -0.3),
		Vector2(-1.2, 0.0)]), {"panels": [regular(16, 1.0)] as Array, "cores": [[Vector2.ZERO, 0.2]]})

	# New factions (issue 242): Mining Consortium, Carnival, Clockmakers, Eclipse Court and The Signal.
	var mining := Color(1.0, 0.863, 0.102)
	var carnival := Color(1.0, 0.184, 0.416)
	var brass := Color(1.0, 0.941, 0.69)
	var crown := Color(1.0, 1.0, 1.0)
	var static_pink := Color(1.0, 0.173, 0.941)
	_add(&"rock_hauler", "Carretilla", mining, 16.0, Look.CARRIER, regular(4, 1.0, PI / 4.0),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"blaster", "Dinamitero", mining, 18.0, Look.MEDIC, regular(8, 0.95),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"quarry_digger", "Excavadora", mining, 27.0, Look.BULWARK, regular(6, 1.0),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"mine_cart", "Vagoneta", mining, 20.0, Look.RAM, regular(4, 1.05, PI / 4.0),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"balloon", "Globo", carnival, 14.0, Look.BLOB, regular(12, 0.9),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"juggler", "Malabarista", carnival, 18.0, Look.MEDIC, star(3, 1.1, 0.6),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"big_top", "Carpa", carnival, 27.0, Look.CARRIER, star(8, 1.05, 0.85),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"stunt_cannon", "Cañón de feria", carnival, 22.0, Look.TURRET, mirror([Vector2(1.1, 0.0), Vector2(1.1, -0.7), Vector2(-0.6, -0.4), Vector2(-1.0, 0.0)]),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"acrobat", "Acróbata", carnival, 11.0, Look.DART, star(3, 1.1, 0.5),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"second_hand", "Segundero", brass, 15.0, Look.DART, mirror([Vector2(1.3, 0.0), Vector2(0.3, -0.6), Vector2(-0.8, -0.5), Vector2(-0.8, 0.0)]),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"pendulum", "Péndulo", brass, 20.0, Look.LINKER, regular(12, 0.95),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"great_dial", "Gran Esfera", brass, 28.0, Look.PHASER, star(12, 1.05, 0.92),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"hourglass", "Reloj de arena", brass, 20.0, Look.MEDIC, mirror([Vector2(1.0, 0.0), Vector2(1.0, -0.6), Vector2(0.0, -0.15), Vector2(-1.0, -0.6), Vector2(-1.0, 0.0)]),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"page_disc", "Paje", crown, 14.0, Look.DIAMOND, regular(12, 0.9),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"herald", "Heraldo", crown, 21.0, Look.MEDIC, star(5, 1.1, 0.7),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"umbra", "Umbra", crown, 27.0, Look.PHASER, star(16, 1.1, 0.85),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"duelist", "Duelista", crown, 17.0, Look.RAM, mirror([Vector2(1.4, 0.0), Vector2(0.0, -0.4), Vector2(-0.9, -0.8), Vector2(-0.6, 0.0)]),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"echo", "Eco", static_pink, 15.0, Look.DART, mirror([Vector2(1.1, 0.0), Vector2(0.2, -0.5), Vector2(-0.7, -0.8), Vector2(-0.8, 0.0)]),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"glitcher", "Desfase", static_pink, 18.0, Look.DIAMOND, regular(4, 1.0, PI / 4.0),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"repeater", "Repetidora", static_pink, 25.0, Look.LINKER, regular(10, 1.0, 0.0, Vector2(0.7, 1.1)),
		{"cores": [[Vector2.ZERO, 0.25]]})
	_add(&"mirror_feed", "Reflejo", static_pink, 18.0, Look.TRACER, regular(4, 1.0, PI / 4.0),
		{"cores": [[Vector2.ZERO, 0.25]]})


static func _translated(points: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p: Vector2 in points:
		result.append(p + offset)
	return result


static func _rotated(points: PackedVector2Array, angle: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p: Vector2 in points:
		result.append(p.rotated(angle))
	return result
