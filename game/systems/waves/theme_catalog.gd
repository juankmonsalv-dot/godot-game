class_name ThemeCatalog
extends RefCounted
## Rolls the theme of a stage. Pure rules, no scene (WaveRolls picks its squads).

const THEMES_DIR: String = "res://data/themes"
const BOSSES_DIR: String = "res://data/bosses"
## Chance that a timeline line whose enemies all belong to the theme still swaps its squad
## for another of the theme with similar threat. Lines with any other enemy always do.
const THEME_CHANCE: float = 0.65
## Threat of the themed squad compared with the one it replaces.
const MATCH_MIN: float = 0.5
const MATCH_MAX: float = 1.4
## Weight of the squads that suit the place in the backdrop (WaveSpawner.favored_squads).
const FAVORED_WEIGHT: float = 3.0

static var _themes: Array[EnemyTheme] = []
## Ids of the themes with a boss of their own (BossData.theme).
static var _led: Dictionary = {}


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


## True if some boss leads this theme.
static func has_boss(theme: EnemyTheme) -> bool:
	if _led.is_empty():
		for file: String in DirAccess.get_files_at(BOSSES_DIR):
			var name: String = file.trim_suffix(".remap")
			var boss: BossData = load("%s/%s" % [BOSSES_DIR, name]) as BossData if name.ends_with(".tres") else null
			if boss != null and boss.theme != &"":
				_led[boss.theme] = true
	return _led.has(theme.id)


## Themes a run can draw for `stage`: the ones that belong to it and have a boss (a new
## boss opens its theme by itself). None for the secret stage.
static func get_stage_themes(stage: int) -> Array[EnemyTheme]:
	return get_themes().filter(func(theme: EnemyTheme) -> bool: return theme.stage == stage and has_boss(theme))


## One of the stage's own themes (EnemyTheme.roll_weight); any of them all if it has none.
static func pick_theme(stage: int, rng: RandomNumberGenerator) -> EnemyTheme:
	var themes: Array[EnemyTheme] = get_stage_themes(stage)
	if themes.is_empty():
		themes = get_themes()
	if themes.is_empty():
		return null
	var total: float = 0.0
	for theme: EnemyTheme in themes:
		total += theme.roll_weight
	var roll: float = rng.randf() * total
	for theme: EnemyTheme in themes:
		roll -= theme.roll_weight
		if roll <= 0.0:
			return theme
	return themes[themes.size() - 1]
