extends Node2D
## Item icon room: every item's neon icon (G) and the pickups of each rarity
## appearing and being taken (P). Open with F6.
##   G  gallery of all items, by rarity      P  pickups of rarity 1-4
##   Space  spawn the pickups again          T  take the next pickup
##   1-4  only show that rarity in the gallery, 0 all
## Screenshots: godot --path game res://tests/item_icons/item_icons.tscn -- --capture=<dir>

const ITEMS_DIR: String = "res://data/items/"
const PICKUP_SCENE: PackedScene = preload("res://entities/items/item_pickup.tscn")
const COLUMNS: int = 12
const CELL: Vector2 = Vector2(128.0, 122.0)
const ICON_SIZE: float = 30.0
## One sample item per rarity for the pickup demo.
const DEMO_ITEMS: Array[StringName] = [&"aux_thruster", &"hair_trigger", &"twin_barrel", &"orbit_missiles"]

var items: Array[ItemData] = []
var _mode: int = 0
var _filter: int = -1
var _font: Font
var _pickups: Node2D


func _ready() -> void:
	_font = ThemeDB.fallback_font
	items = load_all_items()
	_pickups = Node2D.new()
	add_child(_pickups)
	var capture_dir: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			capture_dir = arg.trim_prefix("--capture=")
	if capture_dir != "":
		_capture.call_deferred(capture_dir)


static func load_all_items() -> Array[ItemData]:
	var found: Array[ItemData] = []
	for file: String in DirAccess.get_files_at(ITEMS_DIR):
		var path: String = ITEMS_DIR + file.trim_suffix(".remap")
		if not path.ends_with(".tres"):
			continue
		var item: ItemData = load(path) as ItemData
		if item != null:
			found.append(item)
	found.sort_custom(func(a: ItemData, b: ItemData) -> bool:
		return a.rarity < b.rarity if a.rarity != b.rarity else a.display_name < b.display_name)
	return found


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_G:
			_show_gallery(-1)
		KEY_P, KEY_SPACE:
			_show_pickups()
		KEY_T:
			for pickup: Node in _pickups.get_children():
				var item_pickup: ItemPickup = pickup as ItemPickup
				if item_pickup != null and not item_pickup.is_leaving():
					item_pickup.collect()
					break
		KEY_0:
			_show_gallery(-1)
		KEY_1, KEY_2, KEY_3, KEY_4:
			_show_gallery(key.keycode - KEY_1)


func _show_gallery(rarity: int) -> void:
	_mode = 0
	_filter = rarity
	for child: Node in _pickups.get_children():
		child.queue_free()
	queue_redraw()


func _show_pickups() -> void:
	_mode = 1
	for child: Node in _pickups.get_children():
		child.queue_free()
	var by_id: Dictionary = {}
	for item: ItemData in items:
		by_id[item.id] = item
	for i: int in DEMO_ITEMS.size():
		var pickup: ItemPickup = PICKUP_SCENE.instantiate()
		pickup.item = by_id.get(DEMO_ITEMS[i])
		pickup.position = Vector2(260.0 + 360.0 * i, 420.0)
		_pickups.add_child(pickup)
	queue_redraw()


func _draw() -> void:
	if _mode != 0:
		draw_string(_font, Vector2(40.0, 60.0), "Recogibles por rareza (1-4) · Espacio: otra vez · T: recoger",
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, 22, Color(0.8, 0.9, 1.0))
		return
	var shown: Array[ItemData] = []
	for item: ItemData in items:
		if _filter < 0 or item.rarity == _filter:
			shown.append(item)
	var origin := Vector2((1600.0 - COLUMNS * CELL.x) * 0.5, 14.0)
	for i: int in shown.size():
		var item: ItemData = shown[i]
		var cell: Vector2 = origin + Vector2(i % COLUMNS, i / COLUMNS) * CELL
		var center: Vector2 = cell + Vector2(CELL.x * 0.5, 52.0)
		var rarity_color: Color = item.get_rarity_color()
		ItemFrame.draw_slot(self, center, ICON_SIZE * 1.3, item.rarity, 0.0, 1.0, 1.0, false)
		ItemFrame.draw_pips(self, cell + Vector2(CELL.x * 0.5, 4.0), item.rarity, 1.0, 3.0)
		ItemIcon.draw_item(self, item, center, ICON_SIZE)
		draw_string(_font, cell + Vector2(0.0, 112.0), item.display_name, HORIZONTAL_ALIGNMENT_CENTER,
				CELL.x, 12, rarity_color)


func _capture(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await _frames(8)
	await _save(dir.path_join("galeria.png"))
	for rarity: int in 4:
		_show_gallery(rarity)
		await _frames(4)
		await _save(dir.path_join("galeria-r%d.png" % (rarity + 1)))
	_show_pickups()
	var shots: Array[float] = [0.12, 0.3, 0.55, 0.9, 1.6]
	var elapsed: float = 0.0
	for at: float in shots:
		await get_tree().create_timer(at - elapsed).timeout
		elapsed = at
		await _save(dir.path_join("aparicion-%03d.png" % roundi(at * 100.0)))
	var children: Array[Node] = _pickups.get_children()
	(children[3] as ItemPickup).collect()
	for pickup: Node in children:
		if pickup != children[3]:
			(pickup as ItemPickup).dismiss()
	elapsed = 0.0
	for at: float in [0.08, 0.2, 0.35]:
		await get_tree().create_timer(at - elapsed).timeout
		elapsed = at
		await _save(dir.path_join("recogida-%03d.png" % roundi(at * 100.0)))
	get_tree().quit()


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame
