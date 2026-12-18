class_name VictoryScreen
extends CanvasLayer
## End of a won run (last stage's boss beaten): title, floor reached and the
## Núcleos earned. Accept or Esc emits `closed` (back to the menu).
## Built in code; works while the tree is paused.

signal closed()

const GOLD: Color = Color(1.0, 0.85, 0.3)

var _shown: bool = false


func _init() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS


func show_victory(boss_name: String, floor_number: int, cores: int) -> void:
	_shown = true
	var shade := ColorRect.new()
	shade.color = Color(0.0, 0.0, 0.03, 0.78)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 14)
	center.add_child(box)
	_add_label(box, "JEFE VENCIDO: %s" % boss_name.to_upper(), 22, Color(1, 1, 1, 0.75))
	_add_label(box, "¡VICTORIA!", 54, GOLD)
	_add_label(box, "Llegaste al final de la ruta en el piso %d." % floor_number, 18, Color(1, 1, 1, 0.85))
	_add_label(box, "+%d Núcleos en esta partida" % cores, 26, Color(0.5, 0.95, 1.0))
	_add_label(box, "Enter: volver al menú", 15, Color(1, 1, 1, 0.5))
	box.modulate.a = 0.0
	create_tween().tween_property(box, "modulate:a", 1.0, 0.6)


func is_open() -> bool:
	return _shown


func _unhandled_input(event: InputEvent) -> void:
	if not _shown:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_shown = false
		closed.emit()


func _add_label(parent: Control, text: String, font_size: int, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(620.0, 0.0)
	label.add_theme_font_size_override(&"font_size", font_size)
	label.add_theme_color_override(&"font_color", color)
	label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override(&"outline_size", 5)
	parent.add_child(label)
