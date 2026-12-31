class_name Sfx
extends RefCounted
## Short way to play a sound from any script, also from class_name scripts
## (they compile before the autoloads exist, so they cannot name `Audio`).
## Does nothing when the Audio autoload is missing.
## Sfx.play(&"ui_click")  ·  Sfx.play_at(&"hit", global_position)

static var _audio: Node


static func play(id: StringName, volume_offset_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	var audio: Node = get_audio()
	if audio != null:
		audio.call(&"play", id, volume_offset_db, pitch_scale)


static func play_at(id: StringName, position: Vector2, volume_offset_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	var audio: Node = get_audio()
	if audio != null:
		audio.call(&"play_at", id, position, volume_offset_db, pitch_scale)


## Flat version of play_variant_at (the ship's own shot).
static func play_variant(id: StringName, variant: StringName, volume_offset_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	var audio: Node = get_audio()
	if audio != null:
		audio.call(&"play", id if variant == &"" else audio.call(&"resolve", id, variant), volume_offset_db, pitch_scale)


## `id_<variant>` when the bank has it, otherwise `id` (per-enemy or per-boss sounds).
static func play_variant_at(id: StringName, variant: StringName, position: Vector2, volume_offset_db: float = 0.0, pitch_scale: float = 1.0) -> void:
	var audio: Node = get_audio()
	if audio != null:
		audio.call(&"play_at", audio.call(&"resolve", id, variant), position, volume_offset_db, pitch_scale)


static func get_audio() -> Node:
	if _audio != null and is_instance_valid(_audio):
		return _audio
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	_audio = tree.root.get_node_or_null(^"Audio")
	return _audio
