class_name CorsairData
extends BossData
## Corsario Ancla: a galleon that fights broadside. Its guns only reach what is
## beside it, so the bow and the stern are the safe spots. From phase 2 it also
## throws its anchor, and in phase 3 it calls a pirate boarding party.

@export_group("Sailing")
@export_range(0.0, 500.0) var speed: float = 85.0
## Radians per second: slow, so circling it is the way to fight.
@export_range(0.1, 10.0) var turn_speed: float = 0.75
@export_range(50.0, 1000.0) var preferred_distance: float = 320.0
## Seconds between attacks.
@export_range(0.1, 10.0) var attack_pause: float = 1.3

@export_group("Broadside")
@export_range(10, 100000) var cannon_health: int = 450
@export_range(0.1, 5.0) var broadside_windup: float = 0.9
## Balls per gun and seconds between them.
@export_range(1, 20) var broadside_shots: int = 4
@export_range(0.02, 1.0) var broadside_interval: float = 0.17
@export_range(50.0, 1500.0) var warning_length: float = 460.0

@export_group("Anchor")
## Seconds the red line follows the ship, then seconds it stays frozen.
@export_range(0.1, 5.0) var anchor_aim_time: float = 0.8
@export_range(0.1, 5.0) var anchor_lock_time: float = 0.4
@export_range(100.0, 3000.0) var anchor_speed: float = 950.0
@export_range(100.0, 2000.0) var anchor_range: float = 640.0
@export_range(5.0, 100.0) var anchor_radius: float = 28.0
@export_range(0, 600) var anchor_damage: int = 60
@export_range(50.0, 2000.0) var drag_speed: float = 430.0
@export_range(0.1, 5.0) var drag_time: float = 0.8

@export_group("Boarding mines")
@export_range(1, 10) var mine_count: int = 3
@export_range(20.0, 300.0) var mine_radius: float = 72.0
@export_range(0.2, 5.0) var mine_fuse: float = 1.3
@export_range(0, 600) var mine_damage: int = 60
@export_range(0, 24) var mine_bullets: int = 6

@export_group("Boarding party")
@export var crew_enemy: EnemyData
@export_range(0, 20) var crew_count: int = 3
@export_range(1.0, 60.0) var crew_interval: float = 11.0
@export_range(0, 50) var crew_limit: int = 7
