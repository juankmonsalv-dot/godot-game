extends SceneTree
## Writes every item's vector icon (ItemIconDesigns) and colour as JSON, for export.py.

const ITEMS_DIR: String = "res://data/items/"


func _initialize() -> void:
	var out: Array[Dictionary] = []
	for file: String in DirAccess.get_files_at(ITEMS_DIR):
		if not file.ends_with(".tres"):
			continue
		var item: Variant = load(ITEMS_DIR + file)
		if not item is ItemData:
			continue
		var design: StringName = ItemIcon.design_of(item)
		var shape: ItemIconShape = ItemIconDesigns.get_shape(design)
		var entry: Dictionary = {"id": String(design), "color": _rgb(item.color), "tints": Array(shape.tints).map(_rgb)}
		for key: String in ["solids", "lines", "details", "brights"]:
			entry[key] = shape.get(key).map(func(poly: PackedVector2Array) -> Array:
				return Array(poly).map(func(p: Vector2) -> Array: return [p.x, p.y]))
			entry[key + "_t"] = Array(shape.get(key.trim_suffix("s") + "_tints"))
		entry["dots"] = range(shape.dots.size()).map(func(i: int) -> Array:
			return [shape.dots[i].x, shape.dots[i].y, shape.dot_sizes[i]])
		out.append(entry)
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(out))
	print("%d items" % out.size())
	quit()


func _rgb(color: Color) -> Array:
	return [color.r, color.g, color.b]
