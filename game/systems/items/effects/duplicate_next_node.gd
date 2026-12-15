class_name DuplicateNextNode
extends ItemEffectNode
## Runtime of DuplicateNextEffect: waits for the next item, doubles it, then
## does nothing for the rest of the run.

var used: bool = false


func _setup() -> void:
	inventory.item_added.connect(_on_item_added)


func _on_item_added(item: ItemData) -> void:
	if used or item == null or _is_own_item(item) or _duplicates(item):
		return
	used = true
	inventory.item_added.disconnect(_on_item_added)
	# After the item's own handlers (HUD toast, curses) are done.
	_double.call_deferred(item)


func _double(item: ItemData) -> void:
	inventory.duplicate_item(item)
	show_popup("%s ×2" % item.display_name, (effect as DuplicateNextEffect).color)


func _is_own_item(item: ItemData) -> bool:
	return item.effects.has(effect)


func _duplicates(item: ItemData) -> bool:
	for other: ItemEffect in item.effects:
		if other is DuplicatorEffect or other is DuplicateNextEffect:
			return true
	return false
