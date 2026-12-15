class_name KillScrapNode
extends ItemEffectNode
## Base for item nodes that pay scrap for killing chosen enemies (Cebo de
## enjambre, Imán de élites). Subclasses call track(); a tracked enemy killed
## by the player drops its pieces where it dies. Enemies are pooled, so the
## list is cleared every floor and each enemy node is connected only once.

## Tracked enemy -> scrap pieces it drops.
## Enemy -> scrap pieces. Untyped: typed dictionaries need Godot 4.4 and the project targets 4.3.
var _tracked: Dictionary = {}


func _setup() -> void:
	if spawner != null:
		spawner.wave_started.connect(_on_floor_started)
	_setup_tracking()


## Subclasses connect their own signals here.
func _setup_tracking() -> void:
	pass


func track(enemy: Enemy, pieces: int) -> void:
	if enemy == null or pieces <= 0:
		return
	_tracked[enemy] = _tracked.get(enemy, 0) + pieces
	if not enemy.died.is_connected(_on_tracked_died):
		enemy.died.connect(_on_tracked_died)


func is_tracked(enemy: Enemy) -> bool:
	return _tracked.has(enemy)


func _on_floor_started(_wave: WaveData) -> void:
	# Enemies removed without dying (boss killed, floor skipped) are forgotten.
	_tracked.clear()
	_floor_started()


## Subclasses: what to do when a floor starts (after the list is cleared).
func _floor_started() -> void:
	pass


func _on_tracked_died(enemy: Enemy, killed_by_player: bool) -> void:
	if not _tracked.has(enemy):
		return
	var pieces: int = _tracked[enemy]
	_tracked.erase(enemy)
	if killed_by_player and inventory.scrap_field != null:
		inventory.scrap_field.drop(enemy.global_position, pieces)
