class_name MilestoneNotice
extends CanvasLayer
## Banner at the top of the screen when a milestone is reached: "LOGRO", its
## title and description. Several in a row wait their turn. Lives under the
## Profile autoload, so it survives scene changes and runs while paused.

const SHOW_TIME: float = 3.6
const SLIDE_TIME: float = 0.3
const SOUND: StringName = &"reward_claim"

var _queue: Array[MilestoneData] = []
var _panel: PanelContainer
var _header: Label
var _title: Label
var _description: Label
var _busy: bool = false


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


## Queues a milestone; shown as soon as the one on screen leaves.
func push(milestone: MilestoneData) -> void:
	_queue.append(milestone)
	if not _busy:
		_show_next()


## Milestones still waiting (tests).
func get_pending_count() -> int:
	return _queue.size() + (1 if _busy else 0)


func _show_next() -> void:
	if _queue.is_empty() or not is_inside_tree():
		_busy = false
		return
	_busy = true
	var milestone: MilestoneData = _queue.pop_front()
	_fill(milestone)
	var audio: Node = get_node_or_null(^"/root/Audio")
	if audio != null and audio.has_method(&"has_sound") and audio.call(&"has_sound", SOUND):
		audio.call(&"play", SOUND)
	_panel.visible = true
	await get_tree().process_frame
	var width: float = get_viewport().get_visible_rect().size.x
	_panel.position = Vector2((width - _panel.size.x) * 0.5, -_panel.size.y - 8.0)
	var tween: Tween = create_tween()
	tween.tween_property(_panel, ^"position:y", 24.0, SLIDE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(SHOW_TIME)
	tween.tween_property(_panel, ^"position:y", -_panel.size.y - 8.0, SLIDE_TIME).set_ease(Tween.EASE_IN)
	await tween.finished
	_panel.visible = false
	_show_next()


func _fill(milestone: MilestoneData) -> void:
	var color: Color = milestone.color
	_panel.add_theme_stylebox_override(&"panel", NeonUi.panel_style(color, 1.0, 6))
	_header.add_theme_color_override(&"font_color", color)
	_title.text = milestone.title if not milestone.title.is_empty() else String(milestone.id)
	_description.text = milestone.description
	_description.visible = not milestone.description.is_empty()
	_panel.reset_size()


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.theme = NeonUi.hud_theme()
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var margin := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right"]:
		margin.add_theme_constant_override(side, 28)
	for side: StringName in [&"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 10)
	_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	margin.add_child(box)
	_header = _label(box, 22)
	_header.text = "LOGRO"
	_title = _label(box, 40)
	_description = _label(box, 24)
	_description.custom_minimum_size.x = 420.0
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _label(parent: Control, font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	parent.add_child(label)
	return label
