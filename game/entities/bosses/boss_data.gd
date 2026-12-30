class_name BossData
extends Resource
## Balance shared by every boss. Each boss extends it with its own attacks
## (MotherLeechData, FortressData). Instances live in game/data/bosses/.

@export var id: StringName = &"boss"
## Shown on the boss bar and on the floor banner.
@export var display_name: String = "Jefe"
## Enemy theme (EnemyTheme.id) of its floor: escort and backdrop. Empty = the one rolled.
@export var theme: StringName = &""
## The boss scene; its root script extends Boss.
@export var scene: PackedScene
@export_range(10, 1000000) var max_health: int = 9000
## Health fractions where a new phase starts, highest first. [0.66, 0.33] gives
## three phases: 100–66 %, 66–33 % and 33–0 %.
@export var phase_thresholds: PackedFloat32Array = PackedFloat32Array([0.66, 0.33])
## Each phase speeds up every attack by this much: 0.25 → ×1, ×1.25, ×1.5.
@export_range(0.0, 2.0) var phase_tempo_step: float = 0.25
@export var color: Color = Color(1.0, 0.3, 0.5)
## Ring around its sprite (bosses drawn with BossSprites). Never cyan.
@export var edge_color: Color = Color(1.0, 0.36, 0.29)
## How often it comes up when a floor draws its boss (WaveData.boss_options).
@export_range(0.0, 10.0) var roll_weight: float = 1.0
## Fits floors of several stages: its health is multiplied by
## WaveData.wildcard_health_multiplier there.
@export var is_wildcard: bool = false
@export_range(0, 6000) var contact_damage: int = 120
## Seconds it glows where it is about to appear, untouchable and harmless.
@export_range(0.0, 5.0) var intro_time: float = 1.2
## Keeps at least this far from the arena edge (pixels).
@export_range(0.0, 600.0) var arena_margin: float = 160.0

@export_group("Projectiles")
@export_range(10.0, 3000.0) var projectile_speed: float = 260.0
@export_range(0, 6000) var projectile_damage: int = 60
@export_range(0.1, 10.0) var projectile_lifetime: float = 4.0
@export var projectile_color: Color = Color(1.0, 0.4, 0.75)
## Enemy bullets created when the floor starts, so dense patterns never stutter.
@export_range(0, 1000) var projectile_reserve: int = 96


## 0 for the first phase, then 1, 2… as health crosses each threshold.
func get_phase_for(health: int, total: int) -> int:
	var phase: int = 0
	for threshold: float in phase_thresholds:
		if float(health) <= float(total) * threshold:
			phase += 1
	return phase


## A copy whose boss has `total` health.
func with_health(total: int) -> BossData:
	var copy: BossData = duplicate() as BossData
	copy.max_health = maxi(1, total)
	return copy


func get_phase_count() -> int:
	return phase_thresholds.size() + 1


## Speed multiplier for attacks in a phase.
func get_tempo(phase: int) -> float:
	return 1.0 + float(phase) * phase_tempo_step
