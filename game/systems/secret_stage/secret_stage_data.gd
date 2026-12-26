class_name SecretStageData
extends Resource
## Everything about the secret stage that is not a rule: its floors, its map and
## the three signal fragments (data/secret_stage/secret_stage.tres).
## Contract: docs/architecture/contracts/secret_stage.md

## Floors added to the run when the rift opens; the last one has the true boss.
@export var floors: Array[WaveData] = []
## Map rules of the stage (no merchant, no workshop).
@export var generator: MapGenerator
## The fragments, in order: one per stage of the run. Shown like items, but
## they never enter the inventory.
@export var fragments: Array[ItemData] = []
## Short line under the counter: how to get the next fragment (one per
## fragment; the first is never shown: finding it is the secret).
@export var hints: PackedStringArray = []
@export var complete_hint: String = "Vence al jefe final"
## Caption of the marked elite's portal and of the rift.
@export var elite_text: String = "Señal extraña"
@export var rift_text: String = "La grieta"
## The marked elite is harder than a normal one.
@export_range(1.0, 5.0) var elite_health_multiplier: float = 1.3
@export_range(0.0, 1.0) var elite_affix_chance: float = 0.3
