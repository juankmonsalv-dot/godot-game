class_name CodexPlan
extends Control
## The technical plan of a codex entry, on blueprint paper: the sprite very
## big with up to four notes pointing at its parts (CodexNotes.plan), its shots
## drawn ahead of it and a film strip to leaf through the other plans.
## Left/right change the plan; Esc or P goes back to the codex.

signal closed(entry: Dictionary)

const PAPER := Color("#071430")
const LINES := Color(0.4, 0.72, 1.0)
const FRAME: float = 98.0
const FRAME_STEP: float = 106.0
const STRIP_HEIGHT: float = 140.0
const ART_SIZE: float = 400.0
## Where each kind of note points, as a fraction of the sprite, and which
## text column it uses (0 left top, 1 right top, 2 left bottom, 3 right bottom).
const SPOTS: Dictionary = {
	&"front": [Vector2(-0.16, -0.3), 0],
	&"core": [Vector2(0.12, -0.06), 1],
	&"engine": [Vector2(-0.08, 0.32), 2],
	&"hull": [Vector2(0.26, 0.14), 3],
}

var entries: Array[Dictionary] = []
var index: int = 0
var _profile: Node
var _time: float = 0.0
var _reveal: float = 0.0
var _strip_x: float = 0.0
var _images: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_profile = get_node_or_null(^"/root/Profile")
	var back := Button.new()
	back.text = "Volver al codex (Esc)"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size = Vector2(270.0, 46.0)
	back.add_theme_font_size_override(&"font_size", 22)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	back.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	back.pressed.connect(close)
	add_child(back)
	hide()


## True for the kinds that have a plan.
static func has_plan(kind: StringName) -> bool:
	return kind == CodexCatalog.ENEMY or kind == CodexCatalog.BOSS or kind == CodexCatalog.SHIP


func open(list: Array[Dictionary], entry: Dictionary) -> void:
	entries = list
	index = maxi(0, entries.find(entry))
	_strip_x = _strip_target()
	_reveal = 0.0
	show()
	Sfx.play(&"map_unfold")


func close() -> void:
	hide()
	closed.emit(entries[index])


func select(new_index: int) -> void:
	new_index = posmod(new_index, entries.size())
	if new_index == index:
		return
	index = new_index
	_reveal = 0.0
	if _is_seen(index):
		CodexCatalog.mark_viewed(_profile, entries[index]["kind"], entries[index]["id"])
	Sfx.play(&"codex_move")


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var key: InputEventKey = event as InputEventKey
	var toggles: bool = key != null and key.pressed and not key.echo and key.physical_keycode == KEY_P
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"ui_accept") or toggles:
		close()
	elif event.is_action_pressed(&"ui_left", true):
		select(index - 1)
	elif event.is_action_pressed(&"ui_right", true):
		select(index + 1)
	else:
		return
	get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed:
		return
	if button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		select(index + 1)
	elif button.button_index == MOUSE_BUTTON_WHEEL_UP:
		select(index - 1)
	elif button.button_index == MOUSE_BUTTON_LEFT and button.position.y >= _strip_top():
		var picked: int = floori((button.position.x + _strip_x) / FRAME_STEP)
		if picked >= 0 and picked < entries.size():
			select(picked)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_reveal = minf(1.0, _reveal + delta * 2.6)
	_strip_x = lerpf(_strip_x, _strip_target(), 1.0 - exp(-delta * 10.0))
	queue_redraw()


func _is_seen(at: int) -> bool:
	return CodexCatalog.is_seen(_profile, entries[at]["kind"], entries[at]["id"])


func _strip_top() -> float:
	return size.y - STRIP_HEIGHT - 50.0


func _strip_target() -> float:
	var full: float = FRAME_STEP * entries.size() + 12.0
	if full <= size.x:
		return (full - size.x) * 0.5
	return clampf(FRAME_STEP * (index + 0.5) - size.x * 0.5, 0.0, full - size.x)


func _draw() -> void:
	if entries.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	for x: int in ceili(size.x / 20.0):
		draw_line(Vector2(x * 20.0, 0.0), Vector2(x * 20.0, size.y), Color(LINES, 0.12 if x % 5 == 0 else 0.045), 1.0)
	for y: int in ceili(size.y / 20.0):
		draw_line(Vector2(0.0, y * 20.0), Vector2(size.x, y * 20.0), Color(LINES, 0.12 if y % 5 == 0 else 0.045), 1.0)
	var palette: NeonPalette = NeonPalette.current()
	var entry: Dictionary = entries[index]
	var seen: bool = _is_seen(index)
	var color: Color = CodexCatalog.color_of(entry) if seen else palette.text_dim
	MetaInk.text(self, Vector2(60.0, 84.0), String(entry["name"]).to_upper() if seen else "???", 64, color)
	MetaInk.text(self, Vector2(62.0, 116.0), "Plano %d de %d%s" % [index + 1, entries.size(), _origin(entry)], 22, palette.text)
	var center := Vector2(size.x * 0.5, _strip_top() * 0.5 + 40.0)
	for ring: int in 4:
		draw_arc(center, 110.0 + ring * 58.0, 0.0, TAU, 80, Color(LINES, 0.16), 1.0)
	draw_line(center - Vector2(330.0, 0.0), center + Vector2(330.0, 0.0), Color(LINES, 0.3), 1.0)
	draw_line(center - Vector2(0.0, 250.0), center + Vector2(0.0, 250.0), Color(LINES, 0.3), 1.0)
	if seen:
		_draw_shots(entry, center)
	MetaInk.sprite(self, CodexIcon.get_ship_art(entry), center + Vector2(0.0, 16.0), ART_SIZE, Color.WHITE if seen else Color(0.1, 0.18, 0.4))
	if seen:
		_draw_notes(entry, center + Vector2(0.0, 16.0), palette)
	else:
		MetaInk.text(self, center + Vector2(0.0, 30.0), "SIN DATOS", 44, LINES, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_strip()
	MetaInk.text(self, Vector2(size.x * 0.5, size.y - 18.0), "[Flechas] Pasar planos     [Esc] Volver al codex", 20, Color(palette.text, 0.7), HORIZONTAL_ALIGNMENT_CENTER)


func _origin(entry: Dictionary) -> String:
	var enemy: EnemyData = entry["resource"] as EnemyData
	var enemy_theme: EnemyTheme = ThemeCatalog.get_theme(enemy.theme) if enemy != null else null
	return " · %s · Etapa %d" % [enemy_theme.display_name, enemy_theme.stage] if enemy_theme != null else ""


func _draw_notes(entry: Dictionary, center: Vector2, palette: NeonPalette) -> void:
	var colors: Array[Color] = [palette.danger, palette.accent, palette.primary, palette.heal]
	var used: Dictionary = {}
	for note: Array in CodexNotes.plan(entry):
		var column: int = SPOTS[note[2]][1]
		while used.has(column):
			column = (column + 1) % 4
		used[column] = true
		var spot: Vector2 = center + _on_sprite(entry, SPOTS[note[2]][0]) * ART_SIZE
		var left: bool = column % 2 == 0
		var y: float = center.y + (-170.0 if column < 2 else 110.0)
		var width: float = minf(330.0, center.x - 330.0 - 60.0)
		var text_x: float = 62.0 if left else size.x - 62.0 - width
		var joint := Vector2(text_x + width + 14.0 if left else text_x - 14.0, y - 10.0)
		var elbow := Vector2(joint.x + (56.0 if left else -56.0), joint.y)
		var color: Color = colors[column]
		draw_circle(spot, 6.0, color)
		draw_line(spot, spot.lerp(elbow, _reveal), color, 2.0)
		if _reveal > 0.6:
			var alpha: float = (_reveal - 0.6) / 0.4
			draw_line(elbow, joint, Color(color, alpha), 2.0)
			MetaInk.text_fit(self, Vector2(text_x, y), note[0], 30, Color(color, alpha), width)
			MetaInk.paragraph(self, Vector2(text_x, y + 28.0), note[1], 21, Color(palette.text, alpha), width)


## Moves a spot (fraction of the drawn sprite) towards its centre until it
## lands on a solid pixel, so notes never point at empty space.
func _on_sprite(entry: Dictionary, spot: Vector2) -> Vector2:
	var art: PixelShipArt = CodexIcon.get_ship_art(entry)
	var id: StringName = entry["id"]
	if not _images.has(id):
		_images[id] = art.texture.get_image()
	var image: Image = _images[id]
	if image == null:
		return spot
	var longest: float = maxf(image.get_width(), image.get_height())
	for i: int in 12:
		var tried: Vector2 = spot * (1.0 - i / 12.0)
		var texel: Vector2 = tried.rotated(-art.portrait_angle) * longest + Vector2(image.get_size()) * 0.5
		if Rect2(Vector2.ZERO, image.get_size()).has_point(texel) and image.get_pixelv(Vector2i(texel)).a > 0.5:
			return tried
	return Vector2.ZERO


## Its shots, leaving the front in the pattern it really uses.
func _draw_shots(entry: Dictionary, center: Vector2) -> void:
	var enemy: EnemyData = entry["resource"] as EnemyData
	if enemy == null:
		return
	var enemy_theme: EnemyTheme = ThemeCatalog.get_theme(enemy.theme)
	var color: Color = enemy_theme.projectile_color if enemy_theme != null else enemy.projectile_color
	var nose: Vector2 = center + Vector2(0.0, -ART_SIZE * 0.4)
	if enemy.beam_duration > 0.0:
		draw_line(nose, nose + Vector2(0.0, -110.0), Color(color, 0.3), 16.0)
		draw_line(nose, nose + Vector2(0.0, -110.0), color, 5.0)
	elif enemy.behavior == EnemyData.Behavior.DASH:
		for i: int in 3:
			var tip: Vector2 = nose + Vector2(0.0, -14.0 - i * 24.0 - fposmod(_time * 40.0, 24.0))
			draw_polyline(PackedVector2Array([tip + Vector2(-26.0, 20.0), tip, tip + Vector2(26.0, 20.0)]), Color(color, 0.9 - i * 0.25), 5.0)
	elif enemy.fire_range > 0.0 and enemy.boost_radius <= 0.0 and enemy.rune_radius <= 0.0 \
			and (enemy.behavior == EnemyData.Behavior.RANGED or enemy.orbit_fires or enemy.blink_fires):
		for shot: int in enemy.burst_count:
			var lane: float = float(shot) - float(enemy.burst_count - 1) * 0.5
			var angle: float = 0.0
			var offset := Vector2.ZERO
			if enemy.burst_line_spacing > 0.0:
				offset.x = lane * 70.0
			elif enemy.ring_pattern:
				angle = TAU * shot / enemy.burst_count + _time * 0.8
			elif enemy.burst_count > 1:
				angle = deg_to_rad(enemy.burst_spread_degrees) * lane / float(enemy.burst_count - 1)
			for step: int in 3:
				var reach: float = 10.0 + step * 30.0 + fposmod(_time * 45.0, 30.0)
				var from: Vector2 = center if enemy.ring_pattern else nose + offset
				if enemy.ring_pattern:
					reach += ART_SIZE * 0.5
				draw_circle(from + Vector2.UP.rotated(angle) * reach, 6.0, Color(color, 1.0 - reach / 420.0))


func _draw_strip() -> void:
	var top: float = _strip_top()
	draw_rect(Rect2(0.0, top, size.x, STRIP_HEIGHT), Color("#030816"))
	var hole: float = -fposmod(_strip_x, 30.0)
	while hole < size.x:
		draw_rect(Rect2(hole + 8.0, top + 6.0, 16.0, 8.0), Color("#0f2450"))
		draw_rect(Rect2(hole + 8.0, top + STRIP_HEIGHT - 14.0, 16.0, 8.0), Color("#0f2450"))
		hole += 30.0
	for i: int in entries.size():
		var rect := Rect2(i * FRAME_STEP - _strip_x + 6.0, top + 21.0, FRAME, FRAME)
		if rect.end.x < 0.0 or rect.position.x > size.x:
			continue
		var color: Color = CodexCatalog.color_of(entries[i])
		draw_rect(rect, Color("#0a1a3c"))
		draw_rect(rect, color if i == index else Color(LINES, 0.25), false, 4.0 if i == index else 1.0)
		MetaInk.sprite(self, CodexIcon.get_ship_art(entries[i]), rect.get_center(), 82.0, Color.WHITE if _is_seen(i) else Color(0.12, 0.2, 0.42))
