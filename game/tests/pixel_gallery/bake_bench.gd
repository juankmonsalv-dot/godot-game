extends SceneTree
## Times the pixel bakes of every ship design: godot --headless --path game -s res://tests/pixel_gallery/bake_bench.gd

func _initialize() -> void:
	var ids: Array[StringName] = []
	ids.append_array(ShipDesigns.PLAYER_IDS)
	ids.append_array(ShipDesigns.ENEMY_IDS)
	var total: int = 0
	for id: StringName in ids:
		var started: int = Time.get_ticks_usec()
		PixelShipArt.get_art(id, ShipDesigns.get_shape(id)["radius"])
		var spent: int = Time.get_ticks_usec() - started
		total += spent
		print("%-16s %6.1f ms" % [id, spent / 1000.0])
	print("total %.1f ms" % (total / 1000.0))
	quit()
