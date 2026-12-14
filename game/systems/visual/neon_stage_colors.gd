class_name NeonStageColors
extends Resource
## Colors of one stage (1-3) of the run: floor grid, nebula and stars.
## Lives inside NeonPalette.stages; edit data/visual/neon_palette.tres.

@export var name: String = ""
## Floor grid lines (alpha = how visible they are).
@export var grid: Color = Color(0.2, 0.4, 1.0, 0.28)
## Arena border and the crest of grid ripples.
@export var border: Color = Color(0.3, 0.9, 1.0, 1.0)
## Two nebula colors mixed by noise in the background.
@export var nebula_a: Color = Color(0.25, 0.05, 0.45, 1.0)
@export var nebula_b: Color = Color(0.0, 0.25, 0.45, 1.0)
## 0 = no nebula, 1 = full.
@export_range(0.0, 1.0) var nebula_strength: float = 0.55
@export var star_tint: Color = Color(0.8, 0.9, 1.0, 1.0)
