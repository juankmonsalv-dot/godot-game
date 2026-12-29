class_name WaveRolls
extends RefCounted
## The random choices WaveSpawner makes per floor and per enemy: the floor's
## enemy theme and the squads it brings, the variant (affix) of each enemy and
## the difficulty curve (DifficultyModifiers). Shares the spawner's
## RandomNumberGenerator so seeded waves stay repeatable.

## Chance that a loose group is two ships instead of one.
const LOOSE_PAIR_CHANCE: float = 0.35
const LOOSE_SPREAD: float = 60.0
## Highest EnemyData.threat there can be.
const MAX_THREAT: int = 10

var _spawner: WaveSpawner
var _rng: RandomNumberGenerator
## Theme of the running floor (null if it has none).
var theme: EnemyTheme
## Stage -> its theme (EnemyTheme), drawn the first time it is asked for and kept for the run.
var _stage_themes: Dictionary = {}
## Enemy type of the last loose group.
var _last_loose: EnemyData


func _init(spawner: WaveSpawner, rng: RandomNumberGenerator) -> void:
	_spawner = spawner
	_rng = rng


## Picks the floor's theme (floors with a timeline; a boss brings its own, see
## BossData.theme). Returns false when the floor has none (`theme` stays null).
func roll_theme(wave: WaveData, mode: WaveSpawner.TimelineMode) -> bool:
	theme = null
	_last_loose = null
	if not _spawner.themes_enabled or mode == WaveSpawner.TimelineMode.NONE \
			or (wave.get_total_squads() == 0 and not wave.has_boss()):
		return false
	theme = _boss_theme(wave)
	if theme == null:
		theme = peek_theme(wave.stage)
		if ThemeCatalog.get_stage_themes(wave.stage).is_empty():
			_stage_themes.erase(wave.stage)  # the secret stage: another one on each floor
	return theme != null


## The theme the next themed floor of `stage` will have.
## `next_wave` is that floor when it is already known: its boss may decide the theme.
func peek_theme(stage: int, next_wave: WaveData = null) -> EnemyTheme:
	var of_boss: EnemyTheme = _boss_theme(next_wave)
	if of_boss != null:
		return of_boss
	if _spawner.forced_theme != null:
		return _spawner.forced_theme
	return get_stage_theme(stage)


## The only theme of `stage` in this run.
func get_stage_theme(stage: int) -> EnemyTheme:
	if not _stage_themes.has(stage):
		_stage_themes[stage] = ThemeCatalog.pick_theme(stage, _rng)
	return _stage_themes[stage]


func set_stage_theme(stage: int, stage_theme: EnemyTheme) -> void:
	_stage_themes[stage] = stage_theme


func _boss_theme(wave: WaveData) -> EnemyTheme:
	return ThemeCatalog.get_theme(wave.boss.theme) if wave != null and wave.has_boss() else null


## What one timeline drop brings: a squad of the line (or of the floor's theme),
## whole or broken down to a loose group. `extra_chance` is what items, events and
## the Test panel add: it raises the floor's squad chance first, and only what goes
## past 100 % becomes a chance of a second squad (see second_squad_chance).
func roll_drop(spawn: WaveSpawn, wave: WaveData, extra_chance: float) -> SquadData:
	var line: SquadData = spawn.pick_squad(_rng)
	var squad: SquadData = fit_theme(line, wave)
	var chance: float = wave.squad_chance + extra_chance
	if not spawn.always_squad and chance < 1.0 and _rng.randf() >= chance:
		return _loose_group(squad, wave, line)
	return size_squad(squad, wave)


## The squad with the ships it has on this floor (WaveData.squad_size and each
## enemy's max_squad_size). The same squad if the floor uses the catalog's sizes.
static func size_squad(squad: SquadData, wave: WaveData) -> SquadData:
	if wave.squad_size < 0.0:
		return squad
	var counts: PackedInt32Array = wave.get_member_counts(squad)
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


## The squad this floor brings instead of `squad`: one of its theme with similar threat if
## `squad` has any enemy from outside it, and sometimes if it does not (more variety).
func fit_theme(squad: SquadData, wave: WaveData) -> SquadData:
	if theme == null:
		return squad
	if not theme.has_strangers(squad) and _rng.randf() >= ThemeCatalog.THEME_CHANCE:
		return squad
	var picked: SquadData = _pick_match(squad, wave)
	return picked if picked != null else squad


## Squads of the theme this floor may bring: none with an enemy over WaveData.max_theme_threat.
## A theme with fewer than two enemy types under that limit gets a higher one, so the
## tutorial floors still mix enemies.
func _allowed_squads(wave: WaveData) -> Array[SquadData]:
	if wave.max_theme_threat <= 0:
		return theme.squads
	var allowed: Array[SquadData] = []
	for limit: int in range(wave.max_theme_threat, MAX_THREAT + 1):
		allowed = theme.squads.filter(func(squad: SquadData) -> bool: return EnemyTheme.top_threat(squad) <= limit)
		var types: Dictionary = {}
		for squad: SquadData in allowed:
			for member: SquadMember in squad.members:
				types[member.enemy] = true
		if types.size() >= 2:
			break
	return allowed


## A squad of the theme about as dangerous as `squad` on this floor, rather one that suits the
## place. If none is in range, the closest one.
func _pick_match(squad: SquadData, wave: WaveData) -> SquadData:
	var target: float = float(EnemyTheme.squad_threat(size_squad(squad, wave)))
	var in_range: Array[SquadData] = []
	var weights: Array[float] = []
	var total: float = 0.0
	var closest: SquadData = null
	var closest_gap: float = INF
	for option: SquadData in _allowed_squads(wave):
		var threat: float = float(EnemyTheme.squad_threat(size_squad(option, wave)))
		if absf(threat - target) < closest_gap:
			closest = option
			closest_gap = absf(threat - target)
		if threat >= target * ThemeCatalog.MATCH_MIN and threat <= target * ThemeCatalog.MATCH_MAX:
			var weight: float = ThemeCatalog.FAVORED_WEIGHT if option.id in _spawner.favored_squads else 1.0
			in_range.append(option)
			weights.append(weight)
			total += weight
	var roll: float = _rng.randf() * total
	for i: int in in_range.size():
		roll -= weights[i]
		if roll < 0.0:
			return in_range[i]
	return closest


## One ship (sometimes two) of a single type of the squad, avoiding the type of
## the previous loose group so the floor mixes enemies. A ship heavier than the ones of
## the `line` it stands for comes alone: themes without light ships do not make the
## first floors harder.
func _loose_group(squad: SquadData, wave: WaveData, line: SquadData) -> SquadData:
	var members: Array[SquadMember] = _other_members(squad)
	if members.is_empty() and theme != null:
		for option: SquadData in _allowed_squads(wave):
			members.append_array(_other_members(option))
	elif members.is_empty():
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
	var heavier: bool = theme != null \
			and source.enemy.threat * line.get_size() > EnemyTheme.squad_threat(line)
	member.count = 2 if source.count > 1 and not heavier and _rng.randf() < LOOSE_PAIR_CHANCE else 1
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
