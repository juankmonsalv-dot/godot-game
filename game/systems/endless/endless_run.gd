class_name EndlessRun
extends RefCounted
## The floors after a win: legs of a few floors that end in a boss (a pair from
## floor 30 on), each with a fleet mixed from two factions and a permanent curse
## picked at its start. The run keeps one while it lasts and asks it for floors;
## numbers are data (EndlessConfig). Contract: docs/architecture/contracts/run.md

const CONFIG_PATH: String = "res://data/endless/endless_config.tres"

var config: EndlessConfig
## Floor whose boss won the run: depth counts from the next one.
var win_floor: int = 0
## Returns a boss made at run time (El Eco) or null. It keeps its own health,
## which grows with the depth like the rest.
var guest_boss: Callable

var _rng: RandomNumberGenerator
## One pair of factions per leg.
var _leg_themes: Array[Array] = []
var _last_bosses: Array[StringName] = []
var _offered: Array[StringName] = []


func _init(from_floor: int, rng: RandomNumberGenerator, endless_config: EndlessConfig = null) -> void:
	win_floor = from_floor
	_rng = rng
	config = endless_config if endless_config != null else load(CONFIG_PATH) as EndlessConfig


## Floors past the win: 1 on the first endless floor.
func get_depth(floor_number: int) -> int:
	return maxi(0, floor_number - win_floor)


## 0 for the first leg.
func get_leg(floor_number: int) -> int:
	return maxi(0, get_depth(floor_number) - 1) / config.leg_floors


func is_leg_start(floor_number: int) -> bool:
	return get_depth(floor_number) > 0 and (get_depth(floor_number) - 1) % config.leg_floors == 0


## Adds whole legs to the run's floor list until it holds `floor_number`.
func extend(floors: Array[WaveData], floor_number: int) -> void:
	if floors.size() > win_floor and _leg_themes.is_empty():
		floors.resize(win_floor)
	while floors.size() < maxi(floor_number, win_floor + 1):
		_leg_themes.append(_pick_themes())
		for i: int in config.leg_floors:
			floors.append(_make_wave(floors.size() + 1, i == config.leg_floors - 1))


## The fleet of a floor: the squads of both factions of its leg. They take
## turns to give it their look (backdrop, colours).
func get_theme(floor_number: int) -> EnemyTheme:
	var leg: int = get_leg(floor_number)
	if leg >= _leg_themes.size() or _leg_themes[leg].size() < 2:
		return null
	var turn: int = get_depth(floor_number) % 2
	var main: EnemyTheme = _leg_themes[leg][1 - turn]
	var guest: EnemyTheme = _leg_themes[leg][turn]
	var mixed: EnemyTheme = main.duplicate() as EnemyTheme
	mixed.display_name = "%s + %s" % [main.display_name, guest.display_name]
	var squads: Array[SquadData] = main.squads.duplicate()
	squads.append_array(guest.squads)
	mixed.squads = squads
	return mixed


## The choice at the start of a leg: one curse of three. Curses not offered yet
## come first; `max_hull` leaves out the ones the ship could not survive.
func make_curse_event(floor_number: int, max_hull: int) -> DecisionEventData:
	var event := DecisionEventData.new()
	event.id = &"endless_curse"
	event.title = "El precio de seguir"
	event.text = "Profundidad %d. Más allá de este salto nada juega limpio. Elige qué cargará tu nave hasta el final." \
			% get_depth(floor_number)
	event.color = Color(1.0, 0.35, 0.45)
	for curse: RunCondition in _pick_curses(max_hull):
		var outcome := DecisionOutcome.new()
		outcome.conditions = [curse]
		var choice := DecisionChoice.new()
		choice.label = curse.display_name
		choice.hint = curse.description
		choice.outcomes = [outcome]
		event.choices.append(choice)
	return event


func _pick_curses(max_hull: int) -> Array[RunCondition]:
	var fresh: Array[RunCondition] = []
	var known: Array[RunCondition] = []
	for curse: RunCondition in config.curses:
		if max_hull <= 2 * Balance.HULL_UNIT and _costs_hull(curse):
			continue
		if _offered.has(curse.id):
			known.append(curse)
		else:
			fresh.append(curse)
	var picked: Array[RunCondition] = []
	while picked.size() < config.curse_choices and not (fresh.is_empty() and known.is_empty()):
		var from: Array[RunCondition] = fresh if not fresh.is_empty() else known
		picked.append(from.pop_at(_rng.randi() % from.size()))
	for curse: RunCondition in picked:
		_offered.append(curse.id)
	return picked


func _costs_hull(curse: RunCondition) -> bool:
	if curse.max_hull_loss > 0:
		return true
	return curse.ship_modifiers.any(func(modifier: StatModifier) -> bool: return modifier.stat == &"max_hp")


func _pick_themes() -> Array:
	var left: Array[EnemyTheme] = ThemeCatalog.get_themes().duplicate()
	if not _leg_themes.is_empty() and left.size() >= 4:
		for used: EnemyTheme in _leg_themes[-1]:
			left.erase(used)
	var picked: Array = []
	while picked.size() < 2 and not left.is_empty():
		picked.append(left.pop_at(_rng.randi() % left.size()))
	return picked


func _make_wave(floor_number: int, with_boss: bool) -> WaveData:
	var depth: int = get_depth(floor_number)
	var template: WaveData = config.boss_template if with_boss \
			else config.wave_templates[_rng.randi() % config.wave_templates.size()]
	var wave: WaveData = template.duplicate() as WaveData
	wave.display_name = "Sin fin %d" % depth
	wave.enemy_health_multiplier *= _growth(depth)
	wave.enemy_damage_multiplier += config.damage_per_floor * float(depth)
	wave.enemy_speed_multiplier = minf(config.max_speed_multiplier,
			wave.enemy_speed_multiplier + config.speed_per_floor * float(depth))
	# Bullets, fire rate and aim: the difficulty that needs no more ships.
	wave.own_curve = true
	wave.enemy_projectile_speed_multiplier = minf(config.max_projectile_speed,
			config.projectile_speed + config.projectile_speed_per_floor * float(depth))
	wave.enemy_fire_rate_multiplier = minf(config.max_fire_rate,
			config.fire_rate + config.fire_rate_per_floor * float(depth))
	wave.enemy_predictive_chance = minf(config.max_predictive_chance,
			config.predictive_chance + config.predictive_chance_per_floor * float(depth))
	if with_boss:
		_put_bosses(wave, floor_number)
		return wave
	wave.squad_chance = 1.0
	wave.squad_size = config.squad_size
	wave.affix_chance = minf(config.max_affix_chance,
			config.affix_chance + config.affix_chance_per_floor * float(depth))
	return wave


func _put_bosses(wave: WaveData, floor_number: int) -> void:
	var count: int = 2 if floor_number >= config.pairs_from_floor else 1
	var health: float = float(config.boss_health) * _growth(get_depth(floor_number))
	if count > 1:
		health *= config.pair_health
	var pool: Array[BossData] = config.bosses.duplicate()
	var fresh: Array[BossData] = pool.filter(func(boss: BossData) -> bool: return not _last_bosses.has(boss.id))
	if fresh.size() >= count:
		pool = fresh
	_last_bosses.clear()
	var picked: Array[BossData] = []
	if guest_boss.is_valid() and _rng.randf() < config.guest_boss_chance:
		var guest: BossData = guest_boss.call()
		if guest != null:
			guest.max_health = roundi(float(guest.max_health) * _growth(get_depth(floor_number)) \
					* (config.pair_health if count > 1 else 1.0))
			picked.append(guest)
	while picked.size() < count and not pool.is_empty():
		var boss: BossData = pool.pop_at(_rng.randi() % pool.size())
		boss = boss.with_health(roundi(health))
		_last_bosses.append(boss.id)
		picked.append(boss)
	wave.boss_options = []
	wave.boss = picked[0] if not picked.is_empty() else null
	wave.partner_boss = picked[1] if picked.size() > 1 else null


func _growth(depth: int) -> float:
	return pow(config.health_growth, float(depth))
