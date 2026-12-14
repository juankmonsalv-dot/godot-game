class_name DebugCatalog
extends RefCounted
## Every data resource the debug panel can offer, read from res://data/ when
## the panel needs it. New items, enemies, events... show up with no change
## here: anything saved under data/ is sorted by its script's class name.
## Types that may not exist yet (decision events) are matched by name, so
## the panel compiles with or without them.

const DATA_ROOT: String = "res://data/"

## Class name -> Array[Resource], sorted by file path.
var _by_class: Dictionary = {}
var _loaded: bool = false


## Resources whose script is `class_name` (or extends it), e.g. &"ItemData".
func get_all(class_name_: StringName) -> Array[Resource]:
	_ensure_loaded()
	var found: Array[Resource] = []
	var list: Array = _by_class.get(class_name_, [])
	for resource: Resource in list:
		found.append(resource)
	return found


func reload() -> void:
	_by_class.clear()
	_loaded = false
	_ensure_loaded()


## Text name shown in lists: display_name, title or id, whatever the resource has.
static func get_label(resource: Resource) -> String:
	for property: StringName in [&"display_name", &"title"]:
		var value: Variant = resource.get(property)
		if value is String and not (value as String).is_empty():
			return value
	return String(get_id(resource))


static func get_id(resource: Resource) -> StringName:
	var value: Variant = resource.get(&"id")
	if value is StringName and value != &"":
		return value
	return StringName(resource.resource_path.get_file().get_basename())


## Name of the value of an enum property ("rarity" -> "RARE"), read from the
## resource's own script so new tiers appear without touching the panel.
## Empty when the resource has no such property.
static func get_enum_name(resource: Resource, property: StringName, enum_name: String) -> String:
	var value: Variant = resource.get(property)
	if typeof(value) != TYPE_INT:
		return ""
	var script: Script = resource.get_script() as Script
	while script != null:
		var constants: Dictionary = script.get_script_constant_map()
		if constants.has(enum_name):
			var key: Variant = (constants[enum_name] as Dictionary).find_key(value)
			return String(key) if key != null else str(value)
		script = script.get_base_script()
	return str(value)


func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var paths: PackedStringArray = PackedStringArray()
	_collect(DATA_ROOT, paths)
	paths.sort()
	for path: String in paths:
		var resource: Resource = ResourceLoader.load(path)
		if resource == null or resource.get_script() == null:
			continue
		var script: Script = resource.get_script() as Script
		while script != null:
			var name_: StringName = script.get_global_name()
			if name_ != &"":
				if not _by_class.has(name_):
					_by_class[name_] = []
				(_by_class[name_] as Array).append(resource)
			script = script.get_base_script()


## .tres/.res files under `dir`, recursively. Exported games list them as
## .remap: the original path is what ResourceLoader wants.
func _collect(dir: String, out: PackedStringArray) -> void:
	var access: DirAccess = DirAccess.open(dir)
	if access == null:
		return
	for sub: String in access.get_directories():
		_collect(dir.path_join(sub), out)
	for file: String in access.get_files():
		var name_: String = file.trim_suffix(".remap")
		if name_.ends_with(".tres") or name_.ends_with(".res"):
			out.append(dir.path_join(name_))
