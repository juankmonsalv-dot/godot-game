class_name BorerData
extends StagedBossData
## La Tuneladora: charges along marked tunnels, breaks rocks and leaves dynamite.

@export_group("Tunnel")
@export_range(0.3, 5.0) var tunnel_windup: float = 1.25
@export_range(100.0, 5000.0) var tunnel_speed: float = 950.0
@export_range(100.0, 3000.0) var tunnel_length: float = 1000.0

@export_group("Rockfall")
@export_range(1, 20) var falls: int = 4
@export_range(20.0, 300.0) var fall_radius: float = 78.0
@export_range(0.2, 5.0) var fall_windup: float = 1.3

@export_group("Dynamite")
@export_range(0, 12) var charges: int = 3
@export_range(10, 10000) var charge_health: int = 80
@export_range(0.5, 20.0) var fuse: float = 4.0
@export_range(20.0, 400.0) var dynamite_radius: float = 125.0
## Damage the borer takes from a charge that goes off beside it, as a share of its health.
@export_range(0.0, 1.0) var dynamite_self_damage: float = 0.05
