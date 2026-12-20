extends SceneTree
## Screenshot of the end-of-run report with a made-up run (no arena behind).
## Run: xvfb-run -a godot --rendering-driver opengl3 --display-driver x11 --path game
##      -s res://tests/meta/run_report_capture.gd -- <out.png> [death|victory]

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://run_report.png"
	var victory: bool = args.size() > 1 and args[1] == "victory"
	var summary := RunSummary.new()
	summary.reason = RunSummary.Reason.VICTORY if victory else RunSummary.Reason.DEATH
	summary.ship = load("res://data/ships/fighter.tres") as ShipData
	summary.stage = 3 if victory else 2
	summary.floor_number = 14 if victory else 8
	summary.time = 1312.0 if victory else 734.0
	var kills: Array[int] = [9, 14, 12, 18, 3, 16, 21, 25, 19, 23, 27, 4, 30, 34]
	var hits: Array[int] = [0, 2, 1, 3, 0, 4, 2, 6, 3, 2, 5, 0, 4, 7]
	for i: int in summary.floor_number:
		summary.begin_floor(i + 1)
		summary.log_floor(&"floor_kills", kills[i])
		summary.log_floor(&"floor_damage_taken", hits[i])
		summary.kills += kills[i]
		summary.damage_taken += hits[i]
	summary.damage_dealt = summary.kills * 37
	summary.cards_played = 23
	summary.money_earned = 1840
	summary.minerals_earned = 96
	summary.cores = 14
	summary.bosses = PackedStringArray(["Fortaleza"]) if not victory else PackedStringArray(["Fortaleza", "Sanguijuela", "Coloso"])
	summary.previous_best = {RunSummary.FLOOR: 10, RunSummary.KILLS: 120, RunSummary.DAMAGE: 7200}
	for stat: StringName in [RunSummary.FLOOR, RunSummary.KILLS, RunSummary.DAMAGE]:
		var value: int = summary.floor_number if stat == RunSummary.FLOOR else (summary.kills if stat == RunSummary.KILLS else summary.damage_dealt)
		if value > summary.best_before(stat):
			summary.records.append(stat)
	var items: Array[ItemData] = []
	var dir := DirAccess.open("res://data/items")
	if dir != null:
		for file: String in dir.get_files():
			if file.ends_with(".tres") and items.size() < 11:
				var item: Resource = load("res://data/items/" + file)
				if item is ItemData:
					items.append(item)
	summary.items = items
	var screen := RunSummaryScreen.new()
	root.add_child(screen)
	screen.show_summary(summary)
	var start: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < 2500:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
