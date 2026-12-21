class_name WaveRolls
extends RefCounted
## The random choices WaveSpawner makes per floor and per enemy: the floor's
## enemy theme and its threat budget, the variant (affix) of each enemy and
## the difficulty curve (DifficultyModifiers). Shares the spawner's
## RandomNumberGenerator so seeded waves stay repeatable.

var _spawner: WaveSpawner
var _rng: RandomNumberGenerator
## Theme of the running floor (null if it has none).
var theme: EnemyTheme
## Theme already picked for the next themed floor (peek_theme), and its stage.
var _next_theme: EnemyTheme
var _next_stage: int = 0
## Threat the floor's theme may still add.
var _theme_budget_left: int = 0


func _init(spawner: WaveSpawner, rng: RandomNumberGenerator) -> void:
	_spawner = spawner
	_rng = rng


## Picks the floor's theme and threat budget (regular timeline floors only).
## Returns false when the floor does not roll one (`theme` stays null).
func roll_theme(wave: WaveData, mode: WaveSpawner.TimelineMode) -> bool:
	theme = null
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


## Sometimes swaps a timeline squad for one of the floor's theme, within budget.
func themed(squad: SquadData) -> SquadData:
	if theme == null or _theme_budget_left <= 0 or _rng.randf() >= ThemeCatalog.THEME_CHANCE:
		return squad
	var picked: SquadData = ThemeCatalog.pick_squad(theme, _theme_budget_left, _rng)
	if picked == null:
		return squad
	_theme_budget_left -= EnemyTheme.squad_threat(picked)
	return picked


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
