class_name WaveRolls
extends RefCounted
## The random choices WaveSpawner makes per floor and per enemy: the floor's
## enemy theme and its threat budget, the variant (affix) of each enemy and
## the difficulty curve (DifficultyModifiers). Shares the spawner's
## RandomNumberGenerator so seeded waves stay repeatable.

## Chance that a loose group is two ships instead of one.
const LOOSE_PAIR_CHANCE: float = 0.35
const LOOSE_SPREAD: float = 60.0

var _spawner: WaveSpawner
var _rng: RandomNumberGenerator
## Theme of the running floor (null if it has none).
var theme: EnemyTheme
## Theme already picked for the next themed floor (peek_theme), and its stage.
var _next_theme: EnemyTheme
var _next_stage: int = 0
## Threat the floor's theme may still add.
var _theme_budget_left: int = 0
## Enemy type of the last loose group.
var _last_loose: EnemyData


func _init(spawner: WaveSpawner, rng: RandomNumberGenerator) -> void:
	_spawner = spawner
	_rng = rng


## Picks the floor's theme and threat budget (regular timeline floors only).
## Returns false when the floor does not roll one (`theme` stays null).
func roll_theme(wave: WaveData, mode: WaveSpawner.TimelineMode) -> bool:
	theme = null
	_last_loose = null
	_theme_budget_left = 0
	if not _spawner.themes_enabled or mode != WaveSpawner.TimelineMode.ONCE or wave.has_boss() \
			or wave.get_total_squads() == 0:
		return false
	theme = peek_theme(wave.stage)
	_next_theme = null
	var floor_number: int = 1
	var state: Node = _spawner.get_node_or_null(^"/root/GameState")
	if state != null:
		floor_number = int(state.get(&"floor_number"))
	_theme_budget_left = ThemeCatalog.budget_for(wave.stage, floor_number)
	return true


## The theme the next themed floor of `stage` will have (picked now if it was not yet).
func peek_theme(stage: int) -> EnemyTheme:
	if _next_theme == null or _next_stage != stage:
		_next_theme = ThemeCatalog.pick_theme(stage, _rng)
		_next_stage = stage
	return _next_theme


## What one timeline drop brings: a squad of the line (or of the floor's theme),
## whole or broken down to a loose group. `extra_chance` is what items, events and
## the Test panel add: it raises the floor's squad chance first, and only what goes
## past 100 % becomes a chance of a second squad (see second_squad_chance).
func roll_drop(spawn: WaveSpawn, wave: WaveData, extra_chance: float) -> SquadData:
	var line_squad: SquadData = spawn.pick_squad(_rng)
	var squad: SquadData = _themed(line_squad, wave)
	var is_themed: bool = squad != line_squad
	var chance: float = wave.squad_chance + extra_chance
	if not spawn.always_squad and chance < 1.0 and _rng.randf() >= chance:
		squad = _loose_group(squad, wave)
	else:
		squad = size_squad(squad, wave)
	if is_themed:
		_theme_budget_left -= EnemyTheme.squad_threat(squad)
	return squad


## The squad with the ships it has on this floor: trimmed on early floors,
## reinforced on late ones (WaveData.squad_max_size and squad_extra_ships).
static func size_squad(squad: SquadData, wave: WaveData) -> SquadData:
	if wave.get_squad_size(squad) == squad.get_size() and wave.get_squad_extra(squad) == 0:
		return squad
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(squad.members.size())
	var left: int = wave.get_squad_size(squad) - wave.get_squad_extra(squad)
	while left > 0:
		for i: int in counts.size():
			if left > 0 and counts[i] < squad.members[i].count:
				counts[i] += 1
				left -= 1
	var lightest: int = squad.members.find(squad.get_lightest_member())
	if lightest >= 0:
		counts[lightest] += wave.get_squad_extra(squad)
	var sized := SquadData.new()
	sized.id = squad.id
	sized.display_name = squad.display_name
	# Same room per ship as the original.
	sized.spread = squad.spread * maxf(1.0, sqrt(float(wave.get_squad_size(squad)) / float(squad.get_size())))
	for i: int in counts.size():
		if counts[i] <= 0:
			continue
		var member := SquadMember.new()
		member.enemy = squad.members[i].enemy
		member.affix = squad.members[i].affix
		member.count = counts[i]
		sized.members.append(member)
	return sized


## Chance that a drop brings a second squad: the extra chance left once the
## floor's own squad chance is full.
static func second_squad_chance(wave: WaveData, extra_chance: float) -> float:
	return clampf(wave.squad_chance + extra_chance - 1.0, 0.0, maxf(0.0, extra_chance))


## Sometimes swaps a timeline squad for one of the floor's theme, within budget.
func _themed(squad: SquadData, wave: WaveData) -> SquadData:
	if theme == null or _theme_budget_left <= 0 or _rng.randf() >= ThemeCatalog.THEME_CHANCE:
		return squad
	var picked: SquadData = ThemeCatalog.pick_squad(theme, _theme_budget_left, _rng, wave.max_theme_threat)
	return picked if picked != null else squad


## One ship (sometimes two) of a single type of the squad, avoiding the type of
## the previous loose group so the floor mixes enemies.
func _loose_group(squad: SquadData, wave: WaveData) -> SquadData:
	var members: Array[SquadMember] = _other_members(squad)
	if members.is_empty():
		for spawn: WaveSpawn in wave.spawns:
			for option: SquadData in spawn.get_choices():
				members.append_array(_other_members(option))
	if members.is_empty():
		members = squad.members
	var source: SquadMember = members[_rng.randi() % members.size()]
	_last_loose = source.enemy
	var member := SquadMember.new()
	member.enemy = source.enemy
	member.affix = source.affix
	member.count = 2 if source.count > 1 and _rng.randf() < LOOSE_PAIR_CHANCE else 1
	var group := SquadData.new()
	group.id = &"loose_group"
	group.display_name = "Naves sueltas"
	group.members = [member]
	group.spread = LOOSE_SPREAD
	return group


## Members of the squad whose type is not the one of the last loose group.
func _other_members(squad: SquadData) -> Array[SquadMember]:
	var others: Array[SquadMember] = []
	for member: SquadMember in squad.members:
		if member.enemy != null and member.enemy != _last_loose:
			others.append(member)
	return others


## The floor event's variant, then the floor's own roll, then the items' extra chance.
func roll_affix(wave: WaveData) -> EnemyAffix:
	if _spawner.event_affix != null and _rng.randf() < _spawner.event_affix_chance:
		return _spawner.event_affix
	var affix: EnemyAffix = wave.roll_affix(_rng)
	if affix != null or _spawner.extra_affix_chance <= 0.0:
		return affix
	var choices: Array[EnemyAffix] = wave.affixes if not wave.affixes.is_empty() else _spawner.extra_affixes
	if choices.is_empty() or _rng.randf() >= _spawner.extra_affix_chance:
		return null
	return choices[_rng.randi() % choices.size()]


## Predictive aim, bullet speed and fire rate (DifficultyModifiers, issue #63).
func apply_difficulty(enemy: Enemy, wave: WaveData) -> void:
	var fire_rate: float = DifficultyModifiers.get_fire_rate(wave)
	var projectile_speed: float = DifficultyModifiers.get_projectile_speed(wave)
	var chance: float = DifficultyModifiers.get_predictive_chance(wave)
	var predictive: bool = chance > 0.0 and _rng.randf() < chance
	if predictive or fire_rate != 1.0 or projectile_speed != 1.0:
		enemy.set_difficulty(fire_rate, projectile_speed, predictive)
