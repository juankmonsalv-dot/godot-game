extends SceneTree
## Light mode checks (headless): off on a PC, half the NeonFx pools when forced on, and the
## FPS counter text names the mode; WebPerformance resolution rules.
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
	_check(WebPerformance.should_step_down(0, 30.0), "web: slow at 720 px steps down")
	_check(not WebPerformance.should_step_down(0, 58.0), "web: fast keeps 720 px")
	_check(not WebPerformance.should_step_down(WebPerformance.RENDER_HEIGHTS.size() - 1, 20.0),
			"web: never below the lowest level")
	_check(WebPerformance.step_helped(40.0, 30.0), "web: a step from 30 to 40 FPS helped")
	_check(not WebPerformance.step_helped(30.5, 30.0), "web: a capped 30 FPS step did not help")
	_test_governor()
	await _test_nebula_cache()
	print("Performance profile: OK" if _failures == 0 else "Performance profile: %d FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## Feeds FPS samples (one every SAMPLE_SECONDS) to the adaptive resolution.
func _test_governor() -> void:
	var smooth: int = ceili(WebPerformance.RAISE_SECONDS / WebPerformance.SAMPLE_SECONDS)
	var web := WebPerformance.new()
	web.judge(30.0)
	web.judge(60.0)
	web.judge(30.0)
	_check(web.get_level() == 0, "governor: single slow samples keep the resolution")
	web.judge(30.0)
	_check(web.get_level() == 1, "governor: two slow samples in a row step down")
	for i: int in smooth:
		web.judge(60.0)
	_check(web.get_level() == 0, "governor: climbs back after running smoothly")
	web.judge(35.0)
	web.judge(35.0)
	_check(web.get_level() == 1, "governor: too sharp, goes down again")
	for i: int in smooth:
		web.judge(60.0)
	_check(web.get_level() == 1, "governor: waits longer after a failed climb")
	for i: int in smooth:
		web.judge(60.0)
	_check(web.get_level() == 0, "governor: tries again after twice the wait")
	web.free()
	web = WebPerformance.new()
	for fps: float in [30.0, 30.0, 30.5]:
		web.judge(fps)
	_check(web.get_level() == 0, "governor: undoes a step that did not help")
	web.free()
	web = WebPerformance.new()
	for i: int in 6:  # hopping between menus with the phone capped at 30 FPS (power saving)
		web.judge(30.0)
		web.judge(30.0)
		web.on_screen_changed("main_menu")
	_check(web.get_level() == 0, "governor: changing screens never keeps an unproven step")
	for fps: float in [30.0, 30.0, 40.0]:
		web.judge(fps)
	web.on_screen_changed("run")
	_check(web.get_level() == 1, "governor: a proven step survives a screen change")
	web.free()


## With the cache the nebula is painted once and slides; it repaints only past its margin.
func _test_nebula_cache() -> void:
	var backdrop := PixelBackdrop.new()
	backdrop._nebula_cached = true
	root.add_child(backdrop)
	for i: int in PixelBackdrop.NEBULA_BLEND_FRAMES + 2:
		await process_frame
	backdrop.set_process(false)
	backdrop._update_nebula(Vector2.ZERO, 0.0)
	var origin: Vector2 = backdrop._nebula_origin
	var near := Vector2(PixelBackdrop.NEBULA_MARGIN - 1.0, 5.0)
	backdrop._update_nebula(near, 0.0)
	_check(backdrop._nebula_origin == origin, "nebula: slides inside its margin without painting")
	_check(backdrop._nebula_sprite.position == origin - near, "nebula: follows the camera")
	var far := Vector2(PixelBackdrop.NEBULA_MARGIN + 50.0, 0.0)
	backdrop._update_nebula(far, 0.0)
	_check(backdrop._nebula_origin == far - Vector2.ONE * PixelBackdrop.NEBULA_MARGIN,
			"nebula: painted again around the camera past the margin")
	backdrop.free()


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
