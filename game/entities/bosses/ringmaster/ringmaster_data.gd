class_name RingmasterData
extends StagedBossData
## El Maestro de Pista: three circus acts, one more on stage each phase.

@export_group("Juggling")
@export_range(1, 20) var balls: int = 3
@export_range(10.0, 2000.0) var ball_speed: float = 430.0
@export_range(4.0, 60.0) var ball_radius: float = 17.0
@export_range(0, 6) var ball_bounces: int = 2
## Seconds the paths are drawn before the balls leave.
@export_range(0.2, 5.0) var ball_windup: float = 1.1

@export_group("Balloons")
@export_range(0, 12) var balloons: int = 4
@export_range(1, 12) var bombs: int = 2
@export_range(20.0, 300.0) var bomb_radius: float = 105.0
@export_range(0.0, 10.0) var prize_energy: float = 1.0
@export_range(1.0, 30.0) var balloon_time: float = 7.0

@export_group("Spotlights")
@export_range(0, 6) var spotlights: int = 2
@export_range(20.0, 400.0) var spotlight_radius: float = 88.0
## Slower than the ship.
@export_range(0.0, 1000.0) var spotlight_speed: float = 175.0
@export_range(1.0, 30.0) var spotlight_time: float = 6.0
