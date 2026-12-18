extends SceneTree
## Light mode checks (headless): off on a PC, half the NeonFx pools when forced on, and the
## FPS counter text names the mode.
## godot --headless --path game -s res://tests/visual/performance_profile_test.gd

var _failures: int = 0


func _initialize() -> void:
	_check(not PerformanceProfile.is_light(), "a PC build is not in light mode")
	_check(is_equal_approx(PerformanceProfile.render_scale(), 1.0), "a PC renders at 100 %")
	_check(PerformanceProfile.particles(14) == 14, "a PC keeps every particle")
	var normal: int = await _emitter_count()
	_check(FpsCounter.build_text(60.0, 17.0).ends_with("normal"), "FPS counter says normal")
	PerformanceProfile.force_light(true)
	_check(PerformanceProfile.particles(14) == 7, "light mode keeps half")
	_check(PerformanceProfile.particles(1, 1) == 1, "never below the minimum")
	var light: int = await _emitter_count()
	_check(light * 2 == normal, "light mode builds half the emitters (%d vs %d)" % [light, normal])
	_check(FpsCounter.build_text(30.0, 40.0).contains("ligero"), "FPS counter says ligero")
	PerformanceProfile.force_light(false)
	print("Performance profile: OK" if _failures == 0 else "Performance profile: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		push_error("FAIL " + label)


func _emitter_count() -> int:
	var fx := NeonFx.new()
	root.add_child(fx)
	await process_frame
	var count: int = 0
	for child: Node in fx.get_children():
		if child is GPUParticles2D:
			count += 1
	fx.free()
	return count
