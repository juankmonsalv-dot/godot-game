extends Node
## Test scene for the shop: the real run (waves, no map) with 400 money and a
## damaged hull. T opens the run's shop (the game pauses until you leave it),
## M adds 100 money, H takes 1 hull point. In a real run a shop node of the
## route opens it.

const RUN_SCENE: PackedScene = preload("res://levels/run/run.tscn")

var _run: Node
var _shop: Shop
var _player: Player


func _ready() -> void:
	RunMap.auto_pick = true
	_run = RUN_SCENE.instantiate()
	add_child(_run)
	_player = _run.get_node(^"Player")
	_player.invulnerability_time = 9999.0
	_shop = _run.get_node(^"Shop")
	GameState.add_loot(400, 0)
	_player.hp = maxi(1, _player.max_hp - 3)
	_player.hp_changed.emit(_player.hp, _player.max_hp)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var help := Label.new()
	help.position = Vector2(16.0, 140.0)
	help.add_theme_font_size_override(&"font_size", 14)
	help.modulate = Color(1.0, 1.0, 1.0, 0.75)
	help.text = "Sandbox de la tienda\nT  abrir la tienda\nM  +100 de dinero\nH  quitar 1 de casco"
	layer.add_child(help)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.is_pressed() or event.is_echo() or _shop.is_open:
		return
	match (event as InputEventKey).keycode:
		KEY_T:
			_open_shop()
		KEY_M:
			GameState.add_loot(100, 0)
		KEY_H:
			_player.hp = maxi(1, _player.hp - 1)
			_player.hp_changed.emit(_player.hp, _player.max_hp)


func _open_shop() -> void:
	get_tree().paused = true
	await _shop.visit(GameState.floor_number, RunMap.get_wave(_run.get(&"floors"), GameState.floor_number).stage)
	get_tree().paused = false
