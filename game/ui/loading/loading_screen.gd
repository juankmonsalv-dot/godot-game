class_name LoadingScreen
extends CanvasLayer
## Run-start loading screen. Game shows it when Jugar opens a run (every platform): the picked
## ship over the menu's dark space, a pixel progress bar and a gameplay tip. Behind it, it loads
## the run scene, bakes the pixel art ships the run uses, swaps the scene and fades out once the
## run has drawn its first frames (shader compile, texture uploads). It never waits longer than
## that work takes: on a warm cache (the web build pre-loads in the menu) it is a blink.

const LAYER: int = 120
## The ship is drawn at its game size and scaled up by whole pixels (chunky, like the menu).
const SHIP_SCALE: float = 3.0
const TIP_SECONDS: float = 4.5
## Frames the new run draws behind the screen before it fades.
const SETTLE_FRAMES: int = 4
const FADE_TIME: float = 0.3
## Milliseconds of ship baking per frame, so the bar keeps moving.
const BAKE_BUDGET_MS: int = 24
## Share of the bar for loading the scene; the rest is the ship bakes.
const LOAD_SHARE: float = 0.5

var progress: float = 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		if _space != null:
			_space.progress = progress
			_status.text = "Preparando la partida  %d %%" % roundi(progress * 100.0)

var _space: LoadingSpace
var _root: Control
var _ship: ShipBody
var _name: Label
var _status: Label
var _tip: Label
var _time: float = 0.0
var _tip_time: float = 0.0


func _init() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


## Shows `ship` (null = the default ship), loads `path`, hands the scene to `change` (a
## Callable taking the PackedScene) and fades away. Await it: it returns once the screen is gone.
func load_scene(path: String, ship: ShipData, change: Callable) -> void:
	_show_ship(ship)
	progress = 0.0
	for i: int in 2:  # the screen is on before the heavy work starts
		await get_tree().process_frame
	var packed: PackedScene = await _load(path)
	progress = LOAD_SHARE
	await _bake_ships(ship)
	progress = 1.0
	if packed != null:
		change.call(packed)
	await get_tree().process_frame  # the run is in the tree
	NeonFx.warm_up()
	for i: int in SETTLE_FRAMES:
		await get_tree().process_frame
	var tween: Tween = create_tween()
	tween.tween_property(_root, ^"modulate:a", 0.0, FADE_TIME)
	await tween.finished
	queue_free()


func get_tip() -> String:
	return _tip.text


func _process(delta: float) -> void:
	_time += delta
	_tip_time += delta
	if _tip_time >= TIP_SECONDS:  # a long load (first time on a slow PC) rotates the tip
		_tip_time = 0.0
		_tip.text = LoadingTips.pick()
	if _ship != null:
		_ship.position.y = roundf(sin(_time * 2.4) * 2.0) * SHIP_SCALE  # bob by whole pixels


func _load(path: String) -> PackedScene:
	# The web build has no threads, and the menu already loaded the run there.
	if OS.has_feature("web") or ResourceLoader.has_cached(path) \
			or ResourceLoader.load_threaded_request(path) != OK:
		return load(path) as PackedScene
	var status: Array = []
	while true:
		var state: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path, status)
		if state == ResourceLoader.THREAD_LOAD_LOADED:
			return ResourceLoader.load_threaded_get(path) as PackedScene
		if state != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return load(path) as PackedScene
		progress = float(status[0]) * LOAD_SHARE
		await get_tree().process_frame
	return null


## Bakes every ship the run can show (cached ones cost nothing), a few per frame.
func _bake_ships(ship: ShipData) -> void:
	var ids: Array[StringName] = []
	if ship != null:
		ids.append(ship.design)
	ids.append_array(ShipDesigns.PLAYER_IDS)
	ids.append_array(ShipDesigns.ENEMY_IDS)
	ids = ids.filter(PixelShipArt.needs_bake)
	var start: int = Time.get_ticks_msec()
	for i: int in ids.size():
		PixelShipArt.get_art(ids[i], ShipDesigns.get_shape(ids[i])["radius"])
		if Time.get_ticks_msec() - start >= BAKE_BUDGET_MS:
			progress = LOAD_SHARE + (1.0 - LOAD_SHARE) * float(i + 1) / ids.size()
			await get_tree().process_frame
			start = Time.get_ticks_msec()


func _show_ship(ship: ShipData) -> void:
	var palette: NeonPalette = NeonPalette.current()
	var design: StringName = ship.design if ship != null else &"player"
	_ship.design = design
	_ship.radius = ShipDesigns.get_shape(design)["radius"]
	_name.text = ship.display_name.to_upper() if ship != null and not ship.display_name.is_empty() else "PROYECTO OLEADA"
	_name.add_theme_color_override(&"font_color", ship.color if ship != null else palette.primary)
	_tip.text = LoadingTips.pick()
	_tip_time = 0.0


func _build() -> void:
	var palette: NeonPalette = NeonPalette.current()
	_root = Control.new()
	_root.name = "Root"
	_root.theme = NeonUi.hud_theme()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP  # nothing behind takes clicks meanwhile
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_space = LoadingSpace.new()
	_space.set_anchors_preset(Control.PRESET_FULL_RECT)
	_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_space)

	var center := Control.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	var holder := Node2D.new()
	holder.position = Vector2(0.0, -110.0)
	holder.scale = Vector2.ONE * SHIP_SCALE
	center.add_child(holder)
	_ship = ShipBody.new()
	_ship.rotation = -PI * 0.5
	holder.add_child(_ship)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 10)
	box.custom_minimum_size = Vector2(900.0, 0.0)
	box.position = Vector2(-450.0, 20.0)
	center.add_child(box)
	_name = _label(box, 64, palette.primary)
	_status = _label(box, 30, palette.text_dim)
	var bar_gap := Control.new()  # the bar is drawn by LoadingSpace right under the status
	bar_gap.custom_minimum_size = Vector2(0.0, 34.0)
	bar_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(bar_gap)
	_space.bar_anchor = bar_gap

	var tip_box := VBoxContainer.new()
	tip_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	tip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_box.custom_minimum_size = Vector2(1100.0, 0.0)
	tip_box.position = Vector2(-550.0, -150.0)
	_root.add_child(tip_box)
	_label(tip_box, 26, palette.accent).text = "PISTA"
	_tip = _label(tip_box, 32, palette.text)
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	progress = 0.0


func _label(parent: Control, size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
