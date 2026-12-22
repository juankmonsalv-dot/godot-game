class_name KeyFoundScreen
extends CanvasLayer
## A boss dropped its key: shows the key, what it says and the stage it opens
## for later runs. "Continuar" (Enter, Esc) emits `closed` (the run goes on).
## Built in code; works while the tree is paused.

signal closed()

## A tap still meant for the fight does not close the screen this soon.
const TAP_GUARD_MS: int = 600

var _shown: bool = false
var _panel: Control
var _opened_at: int = 0


func _init() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS


func show_key(key: StageKeyData, boss_name: String) -> void:
	_shown = true
	_opened_at = Time.get_ticks_msec()
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.03, 0.78)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	box.custom_minimum_size = Vector2(620.0, 0.0)
	center.add_child(box)
	_panel = box
	_add_label(box, "JEFE VENCIDO: %s" % boss_name.to_upper(), 22, Color(1, 1, 1, 0.75))
	var icon := KeyIcon.new()
	icon.color = key.color
	icon.custom_minimum_size = Vector2(140.0, 140.0)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	_add_label(box, "Hallado en sus entrañas: %s" % key.display_name, 30, key.color)
	_add_label(box, key.description, 17, Color(1, 1, 1, 0.85))
	_add_label(box, "Etapa %d desbloqueada" % key.opens_stage, 26, Color(0.5, 1.0, 0.6))
	_add_label(box, "La run sigue. Desde ahora, tus partidas pueden empezar en la etapa %d." % key.opens_stage,
			15, Color(1, 1, 1, 0.65))
	_add_button(box, key.color)
	box.modulate.a = 0.0
	create_tween().tween_property(box, "modulate:a", 1.0, 0.6)


func is_open() -> bool:
	return _shown


func _unhandled_input(event: InputEvent) -> void:
	if not _shown:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	if not _shown:
		return
	_shown = false
	closed.emit()


func _on_continue_pressed() -> void:
	if Time.get_ticks_msec() - _opened_at >= TAP_GUARD_MS:
		_close()


func _add_button(parent: Control, color: Color) -> void:
	var button := Button.new()
	button.name = "ContinueButton"
	button.theme = NeonUi.hud_theme()
	button.text = "Continuar (Enter)"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(320.0, 64.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override(&"font_size", 26)
	button.add_theme_stylebox_override(&"normal", NeonUi.panel_style(color, 0.5, 0))
	button.add_theme_stylebox_override(&"hover", NeonUi.panel_style(color, 0.9, 0))
	button.add_theme_stylebox_override(&"pressed", NeonUi.panel_style(color, 1.0, 0))
	button.pressed.connect(_on_continue_pressed)
	parent.add_child(button)


func _add_label(parent: Control, text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(620.0, 0.0)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override(&"outline_size", 5)
	parent.add_child(label)
