class_name NeonPalette
extends Resource
## The game's neon colors in one place. Read them with NeonPalette.current():
##     var palette: NeonPalette = NeonPalette.current()
##     draw_line(a, b, palette.glow(palette.primary), 2.0)
## Change the look by editing data/visual/neon_palette.tres (no code).
##
## Glow: the run and the menus have a NeonGlow (WorldEnvironment) with 2D HDR.
## Anything drawn brighter than glow_threshold blooms; colors above 1.0
## (palette.glow(color)) bloom strongly. Plain 0-1 colors barely glow, so dark
## fills stay clean and only bright lines and cores shine.

const DEFAULT_PATH: String = "res://data/visual/neon_palette.tres"

@export_group("Base")
## Player side, UI borders, friendly things.
@export var primary: Color = Color(0.2, 0.9, 1.0)
## Second neon color: hovers, highlights, enemy side.
@export var secondary: Color = Color(1.0, 0.25, 0.85)
## Money, scrap, rewards, warnings that are not damage.
@export var accent: Color = Color(1.0, 0.82, 0.25)
## Damage, low health, danger.
@export var danger: Color = Color(1.0, 0.2, 0.3)
## Healing, shields restored, success.
@export var heal: Color = Color(0.3, 1.0, 0.55)
## Screen clear color, behind everything.
@export var background: Color = Color(0.02, 0.02, 0.06)
## Dark inside of panels and shapes (neon = bright outline, dark fill).
@export var panel: Color = Color(0.03, 0.05, 0.12, 0.88)
@export var text: Color = Color(0.9, 0.96, 1.0)
@export var text_dim: Color = Color(0.55, 0.65, 0.8)

@export_group("Glow")
## How much brighter than 1.0 palette.glow() makes a color.
@export_range(1.0, 4.0) var glow_energy: float = 1.8
## Bloom intensity and threshold for the NeonGlow environment.
@export_range(0.0, 2.0) var glow_intensity: float = 0.9
@export_range(0.0, 2.0) var glow_threshold: float = 0.75
@export_range(0.0, 1.0) var glow_bloom: float = 0.05

@export_group("Stages")
## One entry per stage (1-3). Floors past the last use the last one.
@export var stages: Array[NeonStageColors] = []

static var _current: NeonPalette


## The palette in use (loaded once from DEFAULT_PATH; a fresh default if the
## file is missing, so drawing code never gets null).
static func current() -> NeonPalette:
	if _current == null:
		if ResourceLoader.exists(DEFAULT_PATH):
			_current = load(DEFAULT_PATH) as NeonPalette
		if _current == null:
			_current = NeonPalette.new()
	return _current


## Replaces the palette in use (tests, future options).
static func set_current(palette: NeonPalette) -> void:
	_current = palette


## Colors of a stage (1-based). Never null.
func get_stage(stage: int) -> NeonStageColors:
	if stages.is_empty():
		return NeonStageColors.new()
	return stages[clampi(stage - 1, 0, stages.size() - 1)]


## The same color pushed above 1.0 so it blooms (alpha kept).
func glow(color: Color, energy: float = -1.0) -> Color:
	var e: float = glow_energy if energy < 0.0 else energy
	return Color(color.r * e, color.g * e, color.b * e, color.a)
