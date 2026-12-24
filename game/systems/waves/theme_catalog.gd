class_name ThemeCatalog
extends RefCounted
## Rolls the theme of a floor. Pure rules, no scene (WaveRolls picks its squads).

const THEMES_DIR: String = "res://data/themes"
## A theme of another stage still comes up, but much less often.
const OFF_STAGE_WEIGHT: float = 0.15
## Chance that a timeline line with only neutral enemies swaps its squad for a themed one
## of similar threat. Lines with enemies of other factions always do.
const THEME_CHANCE: float = 0.65
## Threat of the themed squad compared with the one it replaces.
const MATCH_MIN: float = 0.5
const MATCH_MAX: float = 1.4
## With nothing in that range, the closest one up to this much.
const MATCH_LIMIT: float = 2.0
## Weight of the squads that suit the place in the backdrop (WaveSpawner.favored_squads).
const FAVORED_WEIGHT: float = 3.0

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
