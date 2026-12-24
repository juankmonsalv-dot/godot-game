class_name ThemeCatalog
extends RefCounted
## Rolls the theme of a floor and its threat budget. Pure rules, no scene.

const THEMES_DIR: String = "res://data/themes"
## A theme of another stage still comes up, but much less often.
const OFF_STAGE_WEIGHT: float = 0.15
const BUDGET_BASE: int = 8
const BUDGET_PER_STAGE: int = 10
const BUDGET_PER_FLOOR: int = 1
## Chance that a timeline line swaps its squad for a themed one (while budget lasts).
const THEME_CHANCE: float = 0.5

static var _themes: Array[EnemyTheme] = []


static func get_themes() -> Array[EnemyTheme]:
	if _themes.is_empty():
		for file: String in DirAccess.get_files_at(THEMES_DIR):
			var name: String = file.trim_suffix(".remap")
			if name.ends_with(".tres"):
				var theme: EnemyTheme = load("%s/%s" % [THEMES_DIR, name]) as EnemyTheme
				if theme != null and not theme.squads.is_empty():
					_themes.append(theme)
	return _themes


## The theme with this id, or null (empty id, unknown or without squads).
static func get_theme(id: StringName) -> EnemyTheme:
	if id == &"":
		return null
	for theme: EnemyTheme in get_themes():
		if theme.id == id:
			return theme
	return null


## Weight of a theme on a floor of `stage`.
static func weight_for(theme: EnemyTheme, stage: int) -> float:
	return theme.roll_weight * (1.0 if theme.stage == stage else OFF_STAGE_WEIGHT)


static func pick_theme(stage: int, rng: RandomNumberGenerator) -> EnemyTheme:
	var themes: Array[EnemyTheme] = get_themes()
	var total: float = 0.0
	for theme: EnemyTheme in themes:
		total += weight_for(theme, stage)
	if total <= 0.0:
		return null
	var roll: float = rng.randf() * total
	for theme: EnemyTheme in themes:
		roll -= weight_for(theme, stage)
		if roll <= 0.0:
			return theme
	return themes[themes.size() - 1]


## Threat the themed squads of a floor may add up to. Grows with stage and floor.
static func budget_for(stage: int, floor_number: int) -> int:
	return BUDGET_BASE + BUDGET_PER_STAGE * (stage - 1) + BUDGET_PER_FLOOR * floor_number


## A squad of the theme that still fits in `budget_left`, or null. With
## `max_threat` > 0, squads with any enemy above that threat are left out.
static func pick_squad(theme: EnemyTheme, budget_left: int, rng: RandomNumberGenerator,
		max_threat: int = 0) -> SquadData:
	var fits: Array[SquadData] = []
	for squad: SquadData in theme.squads:
		if squad != null and EnemyTheme.squad_threat(squad) <= budget_left \
				and (max_threat <= 0 or EnemyTheme.top_threat(squad) <= max_threat):
			fits.append(squad)
	if fits.is_empty():
		return null
	return fits[rng.randi() % fits.size()]
