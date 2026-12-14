class_name ConditionList
extends CanvasLayer
## Small list on the right of the screen with the active decision effects:
## curses in red, the rest in cyan, each with what it does and the floors
## it has left, e.g. "Escolta ofendida (+30 % de daño enemigo · 1 piso)".

const CURSE_COLOR: Color = Color(1.0, 0.35, 0.45)
const EFFECT_COLOR: Color = Color(0.4, 0.95, 1.0)

@onready var _box: VBoxContainer = %Box


func bind(director: DecisionDirector) -> void:
	director.conditions_changed.connect(_on_conditions_changed.bind(director))
	_on_conditions_changed(director.conditions, director)


func _on_conditions_changed(conditions: Array[RunCondition], director: DecisionDirector) -> void:
	for child: Node in _box.get_children():
		child.queue_free()
	for i: int in conditions.size():
		var condition: RunCondition = conditions[i]
		var left: int = director.floors_left[i]
		var label := Label.new()
		label.add_theme_font_size_override(&"font_size", 14)
		label.add_theme_color_override(&"font_color", CURSE_COLOR if condition.is_curse else EFFECT_COLOR)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.text = "%s (%s)" % [condition.display_name, DecisionDirector.describe(condition, left)]
		label.tooltip_text = condition.description
		_box.add_child(label)
