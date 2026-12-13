extends Node
## Global run state: score, progress and saving.
## Contract: docs/architecture/contracts.md

signal state_reset()


func reset() -> void:
	state_reset.emit()
