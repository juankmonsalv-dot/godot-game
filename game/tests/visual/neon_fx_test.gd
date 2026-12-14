extends SceneTree
## Neon look checks (headless): the static helpers do nothing without a
## NeonFx, explosions and numbers never create nodes, hit-stop gives the time
## scale back, and the palette always answers.
## godot --headless --path game -s res://tests/visual/neon_fx_test.gd

var _failures: int = 0


func _initialize() -> void:
	_check_palette()
	_check_without_fx()
	await _check_fx()
	print("Neon FX: OK" if _failures == 0 else "Neon FX: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		push_error("FAIL " + label)


func _check_palette() -> void:
	var palette: NeonPalette = NeonPalette.current()
	_check(palette != null, "the palette loads")
	_check(palette.stages.size() == 3, "three stages")
	_check(palette.get_stage(99) == palette.stages[2], "floors past the last stage use the last one")
	var bright: Color = palette.glow(Color(0.5, 0.5, 0.5, 0.4))
	_check(bright.r > 1.0 and is_equal_approx(bright.a, 0.4), "glow() goes above 1 and keeps alpha")


func _check_without_fx() -> void:
	NeonFx.explosion(Vector2.ZERO, Color.RED)
	NeonFx.hit(Vector2.ZERO, Color.RED)
	NeonFx.shake(1.0)
	NeonFx.hit_stop(1.0)
	NeonGrid.ripple(Vector2.ZERO)
	_check(Engine.time_scale == 1.0 and NeonFx.get_instance() == null, "helpers do nothing without a NeonFx")


func _check_fx() -> void:
	var fx := NeonFx.new()
	root.add_child(fx)
	var grid := NeonGrid.new()
	root.add_child(grid)
	await process_frame
	var nodes_before: int = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var dummy := Node2D.new()
	root.add_child(dummy)
	for i: int in 200:
		NeonFx.explosion(Vector2(i, 0), Color.CYAN, 14.0)
		NeonFx.hit(Vector2(i, 5), Color.YELLOW, Vector2.RIGHT)
		NeonFx.damage_number(dummy, 1.0)
	await process_frame
	var created: int = Performance.get_monitor(Performance.OBJECT_NODE_COUNT) - nodes_before - 1
	_check(created == 0, "200 explosions, sparks and numbers create no nodes (%d)" % created)
	_check(fx._overlay._pos.size() == 1, "hits on one enemy merge into one number")
	_check(grid._ripple_data.size() == NeonGrid.MAX_RIPPLES, "grid keeps at most %d ripples" % NeonGrid.MAX_RIPPLES)
	Engine.time_scale = 2.0
	NeonFx.hit_stop(0.05)
	_check(Engine.time_scale < 0.2, "hit-stop slows time")
	await create_timer(0.2, true, false, true).timeout
	_check(is_equal_approx(Engine.time_scale, 2.0), "hit-stop gives back the previous time scale")
	NeonFx.hit_stop(5.0)
	fx.queue_free()
	await process_frame
	await process_frame
	_check(is_equal_approx(Engine.time_scale, 2.0), "removing NeonFx mid hit-stop restores time")
	Engine.time_scale = 1.0
	_check(NeonFx.get_instance() == null, "instance cleared on exit")
