class_name MilestoneNotice
extends CanvasLayer
## Small banner in the bottom right corner (free in the HUD) when a milestone is
## reached: "LOGRO", its title and description. Several in a row wait their turn.
## Lives under the Profile autoload, so it survives scene changes and runs while
## paused. Screens that need the whole view join WAIT_GROUP while open (the
## banner comes back after them) or MUTE_GROUP (it is dropped).

const SHOW_TIME: float = 3.6
const SLIDE_TIME: float = 0.3
const MARGIN: float = 24.0
## Extra room on touch screens, whose buttons fill that edge (TouchControls).
const TOUCH_MARGIN: float = 280.0
const WAIT_GROUP: StringName = &"milestone_notice_wait"
const MUTE_GROUP: StringName = &"milestone_notice_mute"
const SOUND: StringName = &"reward_claim"

var _queue: Array[MilestoneData] = []
var _panel: PanelContainer
var _header: Label
var _title: Label
var _description: Label
var _busy: bool = false
var _tween: Tween


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()


func _process(_delta: float) -> void:
	if _queue.is_empty() and not _busy:
		return
	if _has_screen(MUTE_GROUP):
		_drop_all()
	elif _has_screen(WAIT_GROUP):
		_hold(true)
	elif _busy:
		_hold(false)
	else:
		_show_next()


## Queues a milestone; shown as soon as the one on screen leaves.
func push(milestone: MilestoneData) -> void:
	if not _has_screen(MUTE_GROUP):
		_queue.append(milestone)


## Milestones still waiting (tests).
func get_pending_count() -> int:
	return _queue.size() + (1 if _busy else 0)


func is_banner_visible() -> bool:
	return _panel.visible


func get_banner_rect() -> Rect2:
	return _panel.get_rect()


func _has_screen(group: StringName) -> bool:
	return is_inside_tree() and get_tree().get_first_node_in_group(group) != null


## Hides the banner and stops its time, or lets it go on.
func _hold(held: bool) -> void:
	if not _busy or _panel.visible != held:
		return
	_panel.visible = not held
	if held:
		_tween.pause()
	else:
		_tween.play()


func _drop_all() -> void:
	_queue.clear()
	if _busy:
		_tween.kill()
	_on_banner_gone()


func _on_banner_gone() -> void:
	_panel.visible = false
	_busy = false


func _show_next() -> void:
	_busy = true
	_fill(_queue.pop_front())
	var audio: Node = get_node_or_null(^"/root/Audio")
	if audio != null and audio.has_method(&"has_sound") and audio.call(&"has_sound", SOUND):
		audio.call(&"play", SOUND)
	_panel.visible = true
	_place(0.0)
	_tween = create_tween()
	_tween.tween_method(_place, 0.0, 1.0, SLIDE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(SHOW_TIME)
	_tween.tween_method(_place, 1.0, 0.0, SLIDE_TIME).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_on_banner_gone)


## `shown` 0 = past the right edge, 1 = in its corner. Reads the sizes every
## time: the text wraps a frame later and the window may change.
func _place(shown: float) -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	_panel.reset_size()
	var right: float = MARGIN + (TOUCH_MARGIN if DisplayServer.is_touchscreen_available() else 0.0)
	_panel.position = Vector2(view.x - (_panel.size.x + right) * shown, view.y - _panel.size.y - MARGIN)


func _fill(milestone: MilestoneData) -> void:
	var color: Color = milestone.color
	_panel.add_theme_stylebox_override(&"panel", NeonUi.panel_style(color, 1.0, 6))
	_header.add_theme_color_override(&"font_color", color)
	_title.text = milestone.title if not milestone.title.is_empty() else String(milestone.id)
	_description.text = milestone.description
	_description.visible = not milestone.description.is_empty()


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.theme = NeonUi.hud_theme()
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: StringName in [&"margin_left", &"margin_right"]:
		margin.add_theme_constant_override(side, 18)
	for side: StringName in [&"margin_top", &"margin_bottom"]:
		margin.add_theme_constant_override(side, 10)
	_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 2)
	margin.add_child(box)
	_header = _label(box, 16)
	_header.text = "LOGRO"
	_title = _label(box, 26)
	_description = _label(box, 18)
	_description.custom_minimum_size.x = 300.0
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _label(parent: Control, font_size: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	parent.add_child(label)
	return label
