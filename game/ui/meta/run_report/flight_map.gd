class_name FlightMap
extends Control
## The second sheet of the end-of-run report: the run as a route of floors over
## a galaxy. Each stop shows its theme's most destroyed enemy, the items taken
## there and the hull lost (red arc). Pick a floor (click, arrows) to read it.
## Long runs scroll sideways (drag, wheel or arrows). Esc or M goes back.

signal closed()

const STEP: float = 140.0
const MIDDLE: float = 400.0
const WAVE: float = 118.0
const EDGE: float = 130.0
const STRIP_TOP: float = 676.0
const MAX_HIT_ARC: float = 360.0

var summary: RunSummary
var selected: int = 0
var _scroll: float = 0.0
var _scroll_target: float = 0.0
var _dragging: bool = false
var _drag_moved: float = 0.0
var _time: float = 0.0
var _back: Button
var _sky: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sky = Control.new()
	_sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sky.show_behind_parent = true
	_sky.draw.connect(func() -> void:
		MetaInk.backdrop(_sky, Rect2(Vector2.ZERO, _sky.size), &"spiral_galaxy", 2.4, 0.5))
	add_child(_sky)
	_back = Button.new()
	_back.text = "Volver al reporte (Esc)"
	_back.focus_mode = Control.FOCUS_NONE
	_back.custom_minimum_size = Vector2(290.0, 46.0)
	_back.add_theme_font_size_override(&"font_size", 22)
	_back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	_back.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_back.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_back.pressed.connect(close)
	add_child(_back)
	hide()


func open(run: RunSummary) -> void:
	summary = run
	selected = maxi(0, run.floor_numbers.size() - 1)
	show()
	_scroll_target = _scroll_for(selected)
	_scroll = maxf(0.0, _scroll_target - 260.0)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	Sfx.play(&"map_unfold")


func close() -> void:
	hide()
	closed.emit()


func select(index: int) -> void:
	var clamped: int = clampi(index, 0, maxi(0, summary.floor_numbers.size() - 1))
	if clamped != selected:
		selected = clamped
		Sfx.play(&"codex_move")
	_scroll_target = _scroll_for(selected)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var key: InputEventKey = event as InputEventKey
	var toggles: bool = key != null and key.pressed and not key.echo and key.physical_keycode == KEY_M
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"ui_accept") or toggles:
		close()
	elif event.is_action_pressed(&"ui_left", true):
		select(selected - 1)
	elif event.is_action_pressed(&"ui_right", true):
		select(selected + 1)
	else:
		return
	get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null:
		if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll_target = _clamp_scroll(_scroll_target + STEP)
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll_target = _clamp_scroll(_scroll_target - STEP)
		elif button.button_index == MOUSE_BUTTON_LEFT:
			_dragging = button.pressed
			if button.pressed:
				_drag_moved = 0.0
			elif _drag_moved < 12.0:
				_pick(button.position)
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _dragging:
		_drag_moved += absf(motion.relative.x)
		_scroll_target = _clamp_scroll(_scroll_target - motion.relative.x)
		_scroll = _scroll_target


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_scroll = lerpf(_scroll, _scroll_target, 1.0 - exp(-delta * 9.0))
	queue_redraw()


func _pick(at: Vector2) -> void:
	for i: int in summary.floor_numbers.size():
		if at.distance_to(_spot(i)) <= _radius(i) + 22.0:
			select(i)
			return


func _is_boss(index: int) -> bool:
	return String(summary.floor_themes[index]).begins_with("boss:")


func _is_last(index: int) -> bool:
	return index == summary.floor_numbers.size() - 1


## A floor where nothing was fought: shop, event, workshop...
func _is_stop(index: int) -> bool:
	return summary.floor_themes[index] == &"" and summary.floor_kills[index] == 0


func _radius(index: int) -> float:
	if _is_boss(index):
		return 58.0
	return 26.0 if _is_stop(index) else 40.0


func _spot(index: int) -> Vector2:
	var span: float = STEP * float(maxi(0, summary.floor_numbers.size() - 1))
	var start: float = maxf(EDGE, (size.x - span) * 0.5)
	return Vector2(start + STEP * float(index) - _scroll, MIDDLE + sin(float(index) * 0.95 + 0.4) * WAVE)


func _clamp_scroll(value: float) -> float:
	var span: float = STEP * float(maxi(0, summary.floor_numbers.size() - 1)) + EDGE * 2.0
	return clampf(value, 0.0, maxf(0.0, span - size.x))


func _scroll_for(index: int) -> float:
	return _clamp_scroll(EDGE + STEP * float(index) - size.x * 0.5)


func _draw() -> void:
	if summary == null:
		return
	var palette: NeonPalette = NeonPalette.current()
	var count: int = summary.floor_numbers.size()
	_draw_stages(palette)
	for i: int in count - 1:
		draw_dashed_line(_spot(i), _spot(i + 1), Color(palette.primary, 0.85), 4.0, 11.0)
	for i: int in count:
		_draw_floor(i, palette)
	if count > 0:
		# The ship patrols the leg into the chosen floor.
		var here: Vector2 = _spot(selected) + Vector2(0.0, -_radius(selected) - 2.0).rotated(_time * 1.2)
		var design: StringName = summary.ship.design if summary.ship != null else &"player"
		MetaInk.sprite(self, PixelShipArt.get_art(design, 14.0), here, 34.0, Color.WHITE, _time * 1.2)
	_draw_header(palette)
	_draw_strip(palette)


func _draw_stages(palette: NeonPalette) -> void:
	var colors: Array[Color] = [palette.primary, palette.secondary, palette.accent]
	var count: int = summary.floor_numbers.size()
	var first: int = 0
	while first < count:
		var stage: int = summary.stage_of(first)
		var last: int = first
		while last + 1 < count and summary.stage_of(last + 1) == stage:
			last += 1
		var color: Color = colors[(stage - 1) % colors.size()]
		var stage_title: String = "SIN FIN %d" % (stage - summary.stage) if summary.is_endless_floor(first) else "ETAPA %d" % stage
		var left: float = _spot(first).x - STEP * 0.5 + 4.0
		var area := Rect2(left, 134.0, _spot(last).x + STEP * 0.5 - 4.0 - left, STRIP_TOP - 148.0)
		draw_rect(area, Color(color, 0.055))
		draw_rect(area, Color(color, 0.25), false, 1.0)
		MetaInk.text(self, Vector2(maxf(area.position.x, 20.0) + 14.0, 162.0), stage_title, 24, Color(color, 0.9))
		first = last + 1


func _draw_floor(index: int, palette: NeonPalette) -> void:
	var at: Vector2 = _spot(index)
	if at.x < -120.0 or at.x > size.x + 120.0:
		return
	var radius: float = _radius(index)
	var crashed: bool = _is_last(index) and (summary.reason == RunSummary.Reason.DEATH or summary.killer != &"")
	var color: Color = palette.danger if crashed else MetaInk.floor_color(summary.floor_themes[index])
	if _is_stop(index) and not crashed:
		color = palette.accent
	if index == selected:
		draw_circle(at, radius + 16.0, Color(color, 0.16))
	draw_circle(at, radius, Color(color.darkened(0.85), 0.96))
	draw_arc(at, radius, 0.0, TAU, 48, color, 4.0 if index == selected else 2.5)
	var lost: int = summary.floor_damage_taken[index]
	if lost > 0:
		draw_arc(at, radius + 7.0, -PI * 0.5, -PI * 0.5 + TAU * minf(1.0, lost / MAX_HIT_ARC), 40, palette.danger, 5.0)
	var caption: String = "%d bajas" % summary.floor_kills[index]
	if _is_stop(index):
		caption = "Parada"
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -11), at + Vector2(11, 0), at + Vector2(0, 11), at + Vector2(-11, 0)]), color)
	else:
		var face: StringName = _face(index)
		if _is_boss(index):
			caption = MetaInk.threat_name(face)
		if face != &"":
			MetaInk.sprite(self, MetaInk.threat_art(face), at, radius * 1.6)
	if crashed:
		_draw_crash(at, radius)
		if summary.killer != &"":
			caption = MetaInk.threat_name(summary.killer)
	MetaInk.text(self, at + Vector2(0.0, radius + 28.0), "PISO %d" % summary.floor_numbers[index], 20, color, HORIZONTAL_ALIGNMENT_CENTER)
	MetaInk.text_fit(self, at + Vector2(0.0, radius + 49.0), caption, 17, palette.text, STEP - 8.0, HORIZONTAL_ALIGNMENT_CENTER)
	var taken: Array = summary.floor_items[index]
	for i: int in mini(taken.size(), 3):
		var spot: Vector2 = at + Vector2((float(i) - float(mini(taken.size(), 3) - 1) * 0.5) * 42.0, -radius - 34.0)
		ItemFrame.draw_slot(self, spot, 18.0, (taken[i] as ItemData).rarity, _time, 1.0, 1.0, false)
		ItemIcon.draw_item(self, taken[i], spot, 14.0)


## The enemy that stands for a floor: its boss, or the one destroyed the most.
func _face(index: int) -> StringName:
	if _is_boss(index):
		return StringName(String(summary.floor_themes[index]).trim_prefix("boss:"))
	var top: Array[Array] = summary.top_kills(1, summary.floor_enemies[index])
	return top[0][0] if not top.is_empty() else &""


func _draw_crash(at: Vector2, radius: float) -> void:
	var colors: Array[Color] = [Color("#fff3c4"), Color("#ffb13b"), Color("#ff5d2a"), Color("#a3213a")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i: int in 46:
		var distance: float = radius * 0.8 * sqrt(rng.randf())
		var spot: Vector2 = at + Vector2.from_angle(rng.randf() * TAU) * distance
		var side: float = snappedf(lerpf(11.0, 3.0, distance / radius), 2.0)
		var beat: float = 0.65 + 0.35 * sin(_time * 5.0 + float(i))
		draw_rect(Rect2(spot.snapped(Vector2(2.0, 2.0)), Vector2(side, side)), Color(colors[clampi(int(distance / radius * 5.0), 0, 3)], beat))


func _draw_header(palette: NeonPalette) -> void:
	draw_rect(Rect2(0.0, 0.0, size.x, 118.0), Color(0.02, 0.02, 0.06, 0.8))
	MetaInk.text(self, Vector2(50.0, 66.0), "MAPA DEL VUELO", 56, palette.primary)
	var count: int = summary.floor_numbers.size()
	MetaInk.text(self, Vector2(52.0, 98.0), "%d %s en %s" % [count, "piso" if count == 1 else "pisos", summary.time_text()], 23, palette.text)
	MetaInk.text(self, Vector2(size.x - 50.0, 50.0), "PUNTAJE", 17, palette.text_dim, HORIZONTAL_ALIGNMENT_RIGHT)
	MetaInk.text(self, Vector2(size.x - 50.0, 90.0), "%s   %s" % [MetaInk.number(summary.score()), summary.rank()], 40, palette.accent, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_strip(palette: NeonPalette) -> void:
	draw_rect(Rect2(0.0, STRIP_TOP, size.x, size.y - STRIP_TOP), Color(0.02, 0.02, 0.06, 0.9))
	draw_line(Vector2(0.0, STRIP_TOP), Vector2(size.x, STRIP_TOP), Color(palette.primary, 0.6), 2.0)
	if summary.floor_numbers.is_empty():
		return
	var i: int = selected
	var color: Color = MetaInk.floor_color(summary.floor_themes[i])
	var enemy_theme: EnemyTheme = ThemeCatalog.get_theme(summary.floor_themes[i])
	var place: String = "Parada sin combate" if _is_stop(i) else "Enemigos variados"
	if _is_boss(i):
		place = "Jefe: %s" % MetaInk.threat_name(_face(i))
	elif enemy_theme != null:
		place = enemy_theme.display_name
	MetaInk.text(self, Vector2(50.0, STRIP_TOP + 50.0), "PISO %d" % summary.floor_numbers[i], 44, color)
	MetaInk.text_fit(self, Vector2(52.0, STRIP_TOP + 78.0), place, 21, palette.text, 230.0)
	var hits: int = summary.floor_damage_taken[i]
	var x: float = 300.0
	for cell: Array in [["Bajas", MetaInk.number(summary.floor_kills[i]), palette.primary], ["Daño hecho", MetaInk.number(summary.floor_damage_dealt[i]), palette.secondary],
			["Casco perdido", str(hits) if hits > 0 else "Nada", palette.danger if hits > 0 else palette.heal]]:
		MetaInk.text(self, Vector2(x, STRIP_TOP + 32.0), cell[0], 18, palette.text_dim)
		MetaInk.text(self, Vector2(x, STRIP_TOP + 76.0), cell[1], 40, cell[2])
		x += 150.0
	x = 780.0
	for row: Array in summary.top_kills(5, summary.floor_enemies[i]):
		MetaInk.sprite(self, MetaInk.threat_art(row[0]), Vector2(x, STRIP_TOP + 40.0), 56.0)
		MetaInk.text(self, Vector2(x, STRIP_TOP + 88.0), "×%d" % row[1], 20, palette.text, HORIZONTAL_ALIGNMENT_CENTER)
		x += 72.0
	var y: float = STRIP_TOP + 32.0
	MetaInk.text(self, Vector2(1170.0, y), "Tomaste" if not summary.floor_items[i].is_empty() else "Sin objetos en este piso", 18, palette.text_dim)
	for item: ItemData in summary.floor_items[i].slice(0, 3):
		y += 26.0
		MetaInk.text_fit(self, Vector2(1170.0, y), item.display_name, 22, item.get_rarity_color(), size.x - 1190.0)
	draw_line(Vector2(40.0, STRIP_TOP + 116.0), Vector2(size.x - 40.0, STRIP_TOP + 116.0), Color(palette.primary, 0.2), 1.0)
	x = 52.0
	for cell: Array in [["Enemigos", summary.kills, palette.primary], ["Daño", summary.damage_dealt, palette.secondary], ["Casco perdido", summary.damage_taken, palette.danger],
			["Cartas", summary.cards_played, palette.accent], ["Dinero", summary.money_earned, palette.accent], ["Núcleos", summary.cores, palette.heal]]:
		var width: float = MetaInk.text(self, Vector2(x, STRIP_TOP + 148.0), cell[0] + " ", 18, palette.text_dim)
		width += MetaInk.text(self, Vector2(x + width, STRIP_TOP + 149.0), MetaInk.number(cell[1]), 26, cell[2])
		x += width + 34.0
	MetaInk.text(self, Vector2(52.0, STRIP_TOP + 194.0), "[Flechas] Ver cada piso     [Arrastrar] Mover el mapa", 19, Color(palette.text, 0.6))
