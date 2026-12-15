extends Node2D
## Every ship as the game draws it in pixel art (player classes and enemies), at game scale.
## Open pixel_gallery.tscn; mouse wheel = zoom, Space = spin, Esc = quit.
## Capture: godot --path game --resolution 1920x1080 res://tests/pixel_gallery/pixel_gallery.tscn -- --capture=/abs/file.png

const COLUMNS: int = 6
const CELL := Vector2(150.0, 92.0)

var _ships: Array[Node2D] = []
var _spin: bool = false
var _camera := Camera2D.new()


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("#07071a"))
	_camera.zoom = Vector2.ONE * PixelArt.CAMERA_ZOOM
	add_child(_camera)
	var ids: Array[StringName] = []
	ids.append_array(ShipDesigns.PLAYER_IDS)
	ids.append_array(ShipDesigns.ENEMY_IDS)
	var started: int = Time.get_ticks_msec()
	var rows: int = ceili(float(ids.size()) / COLUMNS)
	var origin := Vector2(-(COLUMNS - 1) * 0.5 * CELL.x, -(rows - 1) * 0.5 * CELL.y)
	for i: int in ids.size():
		var id: StringName = ids[i]
		var shape: Dictionary = ShipDesigns.get_shape(id)
		var ship := ShipBody.new()
		ship.design = id
		ship.radius = shape["radius"]
		ship.position = origin + Vector2(i % COLUMNS, i / COLUMNS) * CELL
		ship.rotation = -PI * 0.5
		add_child(ship)
		_ships.append(ship)
		var label := Label.new()
		label.text = "%s %d px" % [shape["name"], PixelArt.texels(PixelDesigns.world_size(id, shape["radius"]))]
		label.add_theme_font_size_override(&"font_size", 9)
		label.position = ship.position + Vector2(-70.0, 30.0)
		label.size = Vector2(140.0, 12.0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(label)
	print("pixel_gallery: baked %d ships in %d ms" % [ids.size(), Time.get_ticks_msec() - started])
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg.trim_prefix("--capture="))
			get_tree().quit()


func _process(delta: float) -> void:
	if _spin:
		for ship: Node2D in _ships:
			ship.rotation += delta


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match (event as InputEventKey).keycode:
			KEY_SPACE:
				_spin = not _spin
			KEY_ESCAPE:
				get_tree().quit()
	elif event is InputEventMouseButton and event.pressed:
		var button: MouseButton = (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP:
			_camera.zoom *= 1.25
		elif button == MOUSE_BUTTON_WHEEL_DOWN:
			_camera.zoom /= 1.25
