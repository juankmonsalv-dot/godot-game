class_name CompoundInterestNode
extends ItemEffectNode
## Runtime of CompoundInterestEffect.


func _setup() -> void:
	if spawner != null:
		spawner.wave_started.connect(_on_wave_started)


func _on_wave_started(_wave: WaveData) -> void:
	# By path, not the GameState identifier: see ScrapField._collect().
	var game_state: Node = get_node_or_null(^"/root/GameState")
	if game_state == null:
		return
	var data: CompoundInterestEffect = effect as CompoundInterestEffect
	var interest: int = floori(float(game_state.get(&"money")) * data.rate)
	if interest <= 0:
		return
	game_state.call(&"add_loot", interest, 0)
	show_popup("%s +%d" % [data.label, interest], data.color)
