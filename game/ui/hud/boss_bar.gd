class_name BossBar
extends Control
## Big boss health bar at the top of the screen: name, phase, a white trail
## that catches up after each hit and a notch at every phase threshold.
## show_boss() binds it to a Boss; it hides itself once the boss is defeated.

const TRAIL_DELAY: float = 0.35
const TRAIL_SPEED: float = 0.6  ## Fraction of the bar per second.
const HIDE_DELAY: float = 1.5
const BAR_HEIGHT: float = 18.0
const BAR_TOP: float = 30.0

var _boss: Boss
var _fraction: float = 1.0
var _trail: float = 1.0
var _trail_wait: float = 0.0
var _hide_left: float = 0.0
var _color: Color = Color.WHITE
var _thresholds: PackedFloat32Array = PackedFloat32Array()

@onready var _name_label: Label = %NameLabel
@onready var _phase_label: Label = %PhaseLabel


func _ready() -> void:
	hide()
	set_process(false)


func show_boss(boss: Boss) -> void:
	_unbind()
	_boss = boss
	_color = boss.data.color
	_thresholds = boss.data.phase_thresholds
	_name_label.text = boss.data.display_name.to_upper()
	_name_label.modulate = _color.lightened(0.3)
	boss.health_changed.connect(_on_health_changed)
	boss.phase_changed.connect(_on_phase_changed)
	boss.defeated.connect(_on_defeated)
	boss.tree_exiting.connect(_on_boss_gone)
	_fraction = float(boss.health) / float(maxi(1, boss.max_health))
	_trail = _fraction
	_hide_left = 0.0
	modulate.a = 1.0  # The last boss faded the bar out.
	_on_phase_changed(boss.phase)
	show()
	set_process(true)
	queue_redraw()


## True while it follows a boss that has not fallen.
func is_busy() -> bool:
	return is_instance_valid(_boss)


func get_fraction() -> float:
	return _fraction


func _process(delta: float) -> void:
	if _trail_wait > 0.0:
		_trail_wait -= delta
	elif _trail > _fraction:
		_trail = maxf(_fraction, _trail - TRAIL_SPEED * delta)
	if _hide_left > 0.0:
		_hide_left -= delta
		modulate.a = clampf(_hide_left / HIDE_DELAY * 2.0, 0.0, 1.0)
		if _hide_left <= 0.0:
			hide()
			set_process(false)
	queue_redraw()


func _draw() -> void:
	var bar := Rect2(Vector2(0.0, BAR_TOP), Vector2(size.x, BAR_HEIGHT))
	draw_rect(bar.grow(3.0), Color(0.0, 0.0, 0.0, 0.6))
	draw_rect(bar, Color(_color, 0.15))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _trail, bar.size.y)), Color(1.0, 1.0, 1.0, 0.85))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _fraction, bar.size.y)), _color)
	# Bright top edge: a cheap neon look.
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _fraction, 3.0)), _color.lightened(0.5))
	for threshold: float in _thresholds:
		var x: float = bar.position.x + bar.size.x * threshold
		var notch: Color = Color.WHITE if _fraction > threshold else Color(1.0, 1.0, 1.0, 0.35)
		draw_line(Vector2(x, bar.position.y - 4.0), Vector2(x, bar.end.y + 4.0), notch, 2.0)
	draw_rect(bar.grow(3.0), _color.lightened(0.2), false, 2.0)


func _on_health_changed(health: int, max_health: int) -> void:
	_fraction = float(health) / float(maxi(1, max_health))
	_trail_wait = TRAIL_DELAY


func _on_phase_changed(new_phase: int) -> void:
	_phase_label.text = "FASE %d/%d" % [new_phase + 1, _thresholds.size() + 1]


func _on_defeated(_defeated_boss: Boss) -> void:
	_phase_label.text = "DERROTADO"
	_hide_left = HIDE_DELAY
	_unbind()


func _on_boss_gone() -> void:
	# Freed without being defeated (the wave was stopped).
	if _hide_left <= 0.0:
		hide()
		set_process(false)
	_unbind()


func _unbind() -> void:
	if _boss == null:
		return
	if is_instance_valid(_boss):
		_boss.health_changed.disconnect(_on_health_changed)
		_boss.phase_changed.disconnect(_on_phase_changed)
		_boss.defeated.disconnect(_on_defeated)
		_boss.tree_exiting.disconnect(_on_boss_gone)
	_boss = null
	_boss = null
