class_name EventPanel
extends VBoxContainer
## Top-right box of the HUD for the floor event: name, what to do, a status
## line (timer, progress) and the result when it ends. Builds its own labels.

const RESULT_TIME: float = 3.0
const TOP: float = 206.0  # below the minimap

var _title := Label.new()
var _description := Label.new()
var _status := Label.new()
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 16)
	offset_top = TOP
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	custom_minimum_size = Vector2(340.0, 0.0)
	alignment = BoxContainer.ALIGNMENT_BEGIN
	for label: Label in [_title, _description, _status]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	_title.add_theme_font_size_override(&"font_size", 22)
	_description.add_theme_font_size_override(&"font_size", 14)
	_description.modulate = Color(1.0, 1.0, 1.0, 0.8)
	_status.add_theme_font_size_override(&"font_size", 18)
	hide()


func show_event(event_data: EventData) -> void:
	_kill_tween()
	modulate = Color.WHITE
	_title.text = "⚠ " + event_data.display_name
	_title.modulate = event_data.color
	_description.text = event_data.description
	_description.visible = event_data.description != ""
	_status.text = ""
	_status.hide()
	show()


## Leaves `height` px free above the panel for another widget under the minimap.
func make_room(height: float) -> void:
	offset_top = TOP + height


func set_status(text: String) -> void:
	_status.text = text
	_status.visible = text != ""


func show_result(success: bool) -> void:
	_status.text = "Evento superado" if success else "Evento fallido"
	_status.modulate = Color(0.5, 1.0, 0.6) if success else Color(1.0, 0.45, 0.4)
	_status.show()
	_kill_tween()
	_tween = create_tween()
	_tween.tween_interval(RESULT_TIME)
	_tween.tween_property(self, "modulate:a", 0.0, 0.5)
	_tween.tween_callback(hide_event)


func hide_event() -> void:
	_kill_tween()
	_status.modulate = Color.WHITE
	hide()


func _kill_tween() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
