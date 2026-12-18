class_name DebugOverlay
extends Label
## Corner readout for the debug panel: FPS, frame cost, enemies, bullets,
## floor, wave and event. Refreshes a few times per second, not every frame.

const REFRESH_SECONDS: float = 0.25

var tools: DebugRunTools

var _left: float = 0.0


func _process(delta: float) -> void:
	# Real seconds, so it keeps its pace at any game speed or in pause.
	_left -= delta / maxf(Engine.time_scale, 0.01)
	if _left > 0.0:
		return
	_left = REFRESH_SECONDS
	text = build_text()


func build_text() -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("FPS %d · proceso %.1f ms · física %.1f ms" % [
			Engine.get_frames_per_second(),
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
	lines.append("Nodos %d · velocidad ×%s" % [
			Performance.get_monitor(Performance.OBJECT_NODE_COUNT), str(Engine.time_scale)])
	lines.append("Modo ligero: %s" % ("sí, render %d %%" % roundi(PerformanceProfile.render_scale() * 100.0)
			if PerformanceProfile.is_light() else "no"))
	if tools == null:
		return "\n".join(lines)
	var spawner: WaveSpawner = tools.get_spawner()
	if spawner != null:
		var wave_name: String = spawner.current_wave.display_name if spawner.current_wave != null else "—"
		lines.append("Enemigos %d (activos %d) · balas enemigas %d" % [
				spawner.alive_count, spawner.get_active_enemies().size(), spawner.get_projectile_count()])
		lines.append("Piso %d · %s%s" % [tools.get_floor_number(), wave_name,
				"" if spawner.is_running else " (sin oleada)"])
	var director: EventDirector = tools.get_events()
	if director != null and director.current_data != null:
		lines.append("Evento: %s" % director.current_data.display_name)
	var player: Player = tools.get_player()
	if player != null:
		lines.append("Casco %d/%d%s" % [player.hp, player.max_hp, " · INVENCIBLE" if tools.invincible else ""])
	if tools.hold_floor:
		lines.append("Piso abierto (no termina solo)")
	return "\n".join(lines)
