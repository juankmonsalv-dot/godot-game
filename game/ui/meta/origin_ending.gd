class_name OriginEnding
extends CanvasLayer
## The true ending: the boss of the secret stage falls into itself, a flash, and
## the ship drifts away from a quiet star while the story closes. The first win
## also shows the relic it unlocks. "Continuar" (Enter, Esc) emits `closed`.
## Built in code; works while the tree is paused.

signal closed()

const RELIC_PATH: String = "res://data/items/event_horizon.tres"
## A tap still meant for the fight does not close the screen this soon.
const TAP_GUARD_MS: int = 1500
const TEXT_START: float = 2.6
const COLOR := Color(1.0, 0.62, 0.88)

var _shown: bool = false
var _opened_at: int = 0


func _init() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS


func play(ship: ShipData, is_first: bool) -> void:
	_shown = true
	_opened_at = Time.get_ticks_msec()
	var view := View.new()
	view.ship = ship
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(view)
	var box := VBoxContainer.new()
	box.theme = NeonUi.hud_theme()
	box.add_theme_constant_override(&"separation", 12)
	box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_bottom = -40.0
	add_child(box)
	var lines: Array[Control] = [
		_label("FINAL VERDADERO", 58, COLOR),
		_label("La señal no era una trampa. Era alguien pidiendo ayuda, siglo tras siglo, sin que nadie llegara.", 24, Color.WHITE),
		_label("Hoy alguien llegó. El origen guarda silencio y el cielo vuelve a tener una estrella.", 24, Color(1, 1, 1, 0.85)),
	]
	if is_first:
		lines.append(_relic_row())
	lines.append(_continue_button())
	var tween: Tween = create_tween()
	tween.tween_interval(TEXT_START)
	for line: Control in lines:
		line.modulate.a = 0.0
		box.add_child(line)
		tween.tween_property(line, ^"modulate:a", 1.0, 0.7)
	Sfx.play(&"signal_fragment")


func is_open() -> bool:
	return _shown


func _unhandled_input(event: InputEvent) -> void:
	if not _shown:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_continue_pressed()


func _on_continue_pressed() -> void:
	if _shown and Time.get_ticks_msec() - _opened_at >= TAP_GUARD_MS:
		_shown = false
		closed.emit()


func _relic_row() -> Control:
	var relic: ItemData = load(RELIC_PATH) as ItemData
	var row := HBoxContainer.new()
	row.name = "Relic"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 20)
	var icon := RelicIcon.new()
	icon.item = relic
	icon.custom_minimum_size = Vector2(84.0, 84.0)
	row.add_child(icon)
	var text := _label("Reliquia desbloqueada: %s\n%s" % [relic.display_name, relic.description], 20, relic.color.lightened(0.35))
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.custom_minimum_size.x = 640.0
	row.add_child(text)
	return row


func _continue_button() -> Button:
	var button := Button.new()
	button.name = "ContinueButton"
	button.theme = NeonUi.hud_theme()
	button.text = "Continuar (Enter)"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(320.0, 60.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override(&"font_size", 26)
	button.add_theme_stylebox_override(&"normal", NeonUi.panel_style(COLOR, 0.5, 0))
	button.add_theme_stylebox_override(&"hover", NeonUi.panel_style(COLOR, 0.9, 0))
	button.add_theme_stylebox_override(&"pressed", NeonUi.panel_style(COLOR, 1.0, 0))
	button.pressed.connect(_on_continue_pressed)
	return button


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(1100.0, 0.0)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override(&"outline_size", 6)
	return label


class RelicIcon:
	extends Control

	var item: ItemData

	func _draw() -> void:
		var id: StringName = item.icon if item.icon != &"" else item.id
		ItemIcon.get_icon(id, size.x * 0.45).draw(self, size * 0.5, item.color)


## The picture: singularity, flash, quiet star and the ship leaving.
class View:
	extends Control

	const HOLE: Texture2D = preload("res://assets/textures/backdrops/signal_origin_hole.png")
	const CLOSE_TIME: float = 1.6
	const FLASH_TIME: float = 1.4

	var ship: ShipData
	var _time: float = 0.0
	var _stars := PackedVector3Array()

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var rng := RandomNumberGenerator.new()
		rng.seed = 249
		for i: int in 170:
			_stars.append(Vector3(rng.randf(), rng.randf(), rng.randf()))

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var center := Vector2(size.x * 0.5, size.y * 0.3)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.012, 0.05, minf(1.0, _time * 2.0)))
		for star: Vector3 in _stars:
			var glint: float = 0.35 + 0.4 * sin(_time * (0.6 + star.z) + star.x * 40.0)
			draw_rect(Rect2((Vector2(star.x, star.y) * size * 0.25).floor() * 4.0, Vector2.ONE * (4.0 if star.z > 0.85 else 2.0)),
					Color(0.85, 0.8, 1.0, maxf(glint, 0.1) * minf(1.0, _time)))
		if _time < CLOSE_TIME:
			var closing: float = 1.0 - pow(_time / CLOSE_TIME, 3.0)
			var box: Vector2 = HOLE.get_size() * 2.4 * closing
			draw_set_transform(center, _time * 1.4)
			draw_texture_rect(HOLE, Rect2(-box * 0.5, box), false)
			draw_set_transform(Vector2.ZERO)
			return
		var after: float = _time - CLOSE_TIME
		_draw_star(center, after)
		_draw_ship(center, after)
		if after < FLASH_TIME:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.95, 1.0, pow(1.0 - after / FLASH_TIME, 1.5)))

	func _draw_star(center: Vector2, after: float) -> void:
		for i: int in 5:  # The last call, opening until it is gone.
			var radius: float = 60.0 + after * 130.0 - i * 70.0
			if radius > 60.0:
				var alpha: float = clampf(1.0 - radius / 900.0, 0.0, 1.0) * 0.6
				draw_arc(center, radius, i * 1.3, i * 1.3 + TAU * 0.7, 72, Color(1.0, 0.48, 0.85, alpha), 4.0)
		for i: int in 7:
			draw_circle(center, 170.0 - i * 20.0 + 5.0 * sin(after * 1.4), Color(1.0, 0.62, 0.55, 0.05 + i * 0.012))
		draw_circle(center, 38.0, Color(1.0, 0.78, 0.6))
		draw_circle(center, 29.0, Color(1.0, 0.95, 0.86))

	func _draw_ship(center: Vector2, after: float) -> void:
		if ship == null:
			return
		var art: PixelShipArt = PixelShipArt.get_art(ship.design, 30.0)
		var way: float = 1.0 - exp(-after * 0.35)
		var at: Vector2 = center + Vector2(lerpf(60.0, size.x * 0.27, way), lerpf(40.0, -size.y * 0.1, way))
		var angle: float = -0.38
		var back: Vector2 = Vector2.from_angle(angle + PI)
		for i: int in 12:
			var puff: float = fmod(after * 1.6 + i / 12.0, 1.0)
			draw_rect(Rect2((at + back * (50.0 + puff * 130.0)).floor() - Vector2.ONE * 4.0, Vector2.ONE * 8.0),
					Color(ship.color.lightened(0.3), 0.7 * (1.0 - puff)))
		draw_set_transform(at, angle, Vector2.ONE * 2.0)
		draw_texture_rect(art.texture, art.rect, false)
		draw_set_transform(Vector2.ZERO)
