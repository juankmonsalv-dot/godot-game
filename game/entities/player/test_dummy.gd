extends CharacterBody2D
## Test-only target for player_test.tscn: flashes and counts hits. Not a real enemy.

var hits: int = 0

@onready var _label: Label = $Label
@onready var _body: Polygon2D = $Body


func take_damage(amount: int) -> void:
	hits += amount
	_label.text = str(hits)
	_body.color = Color.WHITE
	var tween: Tween = create_tween()
	tween.tween_property(_body, "color", Color(1, 0.35, 0.35), 0.15)
