class_name EclipseKingData
extends StagedBossData
## El Rey Apagado: he puts the arena out. Shooting a lantern lights it; with
## enough of them lit his shield falls for a while. Then he blows them out.

@export_group("Dark")
@export_range(0.0, 1.0) var darkness: float = 0.9
@export_range(20.0, 1000.0) var ship_light: float = 190.0
@export_range(20.0, 1000.0) var own_light: float = 170.0
@export_range(20.0, 1000.0) var lantern_light: float = 210.0

@export_group("Lanterns")
@export_range(1, 8) var lanterns: int = 4
@export_range(1, 8) var lit_to_open: int = 3
@export_range(50.0, 1500.0) var lantern_distance: float = 380.0
@export_range(0.5, 60.0) var open_time: float = 9.0
## Share of the damage that goes through the shield.
@export_range(0.0, 1.0) var shield_leak: float = 0.3

@export_group("Attacks")
@export_range(3, 60) var ring_bullets: int = 16
@export_range(0.5, 10.0) var flash_windup: float = 2.1
@export_range(20.0, 400.0) var shade_radius: float = 95.0
@export_range(0, 6000) var flash_damage: int = 120
