extends SceneTree
## Pause menu "Objetos": lists the run's items and hovering one shows what it
## does (name, description, curse). Exits with code 1 if something breaks.
## Run: godot --headless --path game -s res://tests/main_menu/pause_items_test.gd

const MAX_FRAMES: int = 600
const ITEM_PATHS: Array[String] = ["res://data/items/arc_coil.tres", "res://data/items/dark_twin.tres"]

var _frames: int = 0
var _step: int = 0


func _initialize() -> void:
	RunMap.auto_pick = true
	change_scene_to_file("res://levels/run/run.tscn")


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > MAX_FRAMES:
		return _fail("timed out at step %d" % _step)
	var scene: Node = current_scene
	if scene == null or scene.name != "Run" or _frames < 10:
		return false
	match _step:
		0:
			var pause: PauseMenu = scene.get_node("PauseMenu")
			var panel: PauseItemsPanel = pause.find_child("ItemsPanel", true, false)
			pause.open()
			pause.toggle_items()
			if not panel.visible or not panel.get_slots().is_empty():
				return _fail("empty run should show an empty item panel")
			pause.close()
			var inventory: ItemInventory = scene.get_node("ItemInventory")
			for path: String in ITEM_PATHS:
				inventory.add_item(load(path))
			pause.open()
			if panel.visible:
				return _fail("item panel should start hidden on open")
			pause.toggle_items()
			var slots: Array[PauseItemSlot] = panel.get_slots()
			if slots.size() != inventory.items.size():
				return _fail("expected %d slots, got %d" % [inventory.items.size(), slots.size()])
			var cursed: PauseItemSlot = null
			for slot: PauseItemSlot in slots:
				if slot.item.is_cursed():
					cursed = slot
			if cursed == null:
				return _fail("cursed item missing from the grid")
			cursed.mouse_entered.emit()
			if panel.get_shown_item() != cursed.item or not cursed.is_highlighted():
				return _fail("hovering a slot did not show its item")
			var text: String = ""
			for label: Node in panel.get_children():
				if label is Label and (label as Label).visible:
					text += (label as Label).text + "\n"
			if not text.contains(cursed.item.display_name) or not text.contains(cursed.item.get_curse_text()):
				return _fail("detail misses name or curse: %s" % text)
			pause.toggle_stats()
			if panel.visible:
				return _fail("stats should hide the item panel")
			pause.close()
			print("pause_items_test: OK")
			quit(0)
			return true
	_step += 1
	return false


func _fail(reason: String) -> bool:
	push_error("pause_items_test: " + reason)
	quit(1)
	return true
