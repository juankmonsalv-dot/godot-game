extends SceneTree
## Screenshots of the end-of-run report, its flight map, the codex and a
## technical plan, with a made-up run and profile.
## Run: xvfb-run -a godot --rendering-driver opengl3 --display-driver x11 --path game
##      -s res://tests/meta/run_report_capture.gd -- <out_dir> [death|victory]

const KILLS: Array[int] = [9, 14, 0, 12, 18, 3, 16, 21, 25, 19, 0, 23, 27, 4, 30, 34]
const HITS: Array[int] = [0, 2, 0, 1, 3, 0, 1, 2, 3, 1, 0, 2, 5, 1, 4, 3]
const THEMES: Array[StringName] = [&"creatures", &"pirates", &"", &"derelict", &"pirates", &"boss:mother_leech", &"cult", &"order",
	&"nebula", &"order", &"", &"nebula", &"nebula", &"boss:fortress", &"machines", &"titans"]
const FACES: Dictionary = {
	&"creatures": [&"swarmling", &"leech", &"leechling"], &"pirates": [&"scrapper", &"bomber"], &"derelict": [&"turret", &"missile_pod"],
	&"cult": [&"acolyte", &"veiled"], &"order": [&"centurion", &"sniper"], &"nebula": [&"phaser", &"comet", &"wraith"],
	&"machines": [&"tracer", &"rotor_drone"], &"titans": [&"warden", &"manta"],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://"
	var victory: bool = args.size() > 1 and args[1] == "victory"
	var profile: Node = root.get_node(^"Profile")
	profile.file_path = "user://run_report_capture.json"
	profile.show_notices = false
	profile.load_profile()
	profile.reset()
	_fill_profile(profile)
	var screen := RunSummaryScreen.new()
	root.add_child(screen)
	screen.show_summary(_make_summary(victory))
	await _wait(3.4)
	_save(out, "report")
	screen.open_map()
	await _wait(1.6)
	_save(out, "map")
	screen.queue_free()
	var codex := CodexScreen.new()
	root.add_child(codex)
	codex.open_entry(&"wraith")
	await _wait(0.6)
	_save(out, "codex")
	for tile: Button in codex.get_tiles():
		if (tile as CodexTile).entry["id"] == &"manta":
			tile.grab_focus()
	codex.open_plan()
	await _wait(1.0)
	_save(out, "plan")
	codex.get_node(^".").call(&"_on_plan_closed", {})
	for child: Node in codex.get_children():
		if child is CodexPlan:
			child.hide()
	for kind: StringName in [CodexCatalog.ITEM, CodexCatalog.CARD, CodexCatalog.SHIP, CodexCatalog.BOSS]:
		codex.show_kind(kind)
		await _wait(0.4)
		_save(out, "codex_%s" % kind)
	profile.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(profile.file_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(profile.file_path + ".bak"))
	quit()


func _fill_profile(profile: Node) -> void:
	for kind: StringName in CodexCatalog.KINDS:
		var i: int = 0
		for entry: Dictionary in CodexCatalog.get_entries(kind):
			i += 1
			if i % 4 == 0 and entry["id"] != &"manta":
				continue
			CodexCatalog.mark_seen(profile, kind, entry["id"])
			if i % 7 != 0:
				CodexCatalog.mark_viewed(profile, kind, entry["id"])
			var stat: StringName = {CodexCatalog.ENEMY: ProfileStats.enemy_kills(entry["id"]), CodexCatalog.BOSS: ProfileStats.boss(entry["id"]),
					CodexCatalog.ITEM: ProfileStats.item_taken(entry["id"]), CodexCatalog.CARD: ProfileStats.card_played(entry["id"]),
					CodexCatalog.SHIP: ProfileStats.ship_runs(entry["id"])}[kind]
			profile.add_stat(stat, (i * 13) % 60)
	profile.add_stat(ProfileStats.killed_by(&"wraith"), 3)


func _make_summary(victory: bool) -> RunSummary:
	var summary := RunSummary.new()
	summary.reason = RunSummary.Reason.VICTORY if victory else RunSummary.Reason.DEATH
	summary.ship = load("res://data/ships/fighter.tres") as ShipData
	summary.floor_number = KILLS.size() if victory else 13
	summary.stage = 3 if victory else 2
	summary.time = 1312.0
	summary.killer = &"" if victory else &"wraith"
	var items: Array[Dictionary] = CodexCatalog.get_entries(CodexCatalog.ITEM)
	for i: int in summary.floor_number:
		summary.begin_floor(i + 1)
		summary.log_theme(THEMES[i])
		summary.log_floor(&"floor_kills", KILLS[i])
		summary.log_floor(&"floor_damage_dealt", KILLS[i] * 37)
		summary.log_floor(&"floor_damage_taken", HITS[i])
		summary.kills += KILLS[i]
		summary.damage_taken += HITS[i]
		var faces: Array = FACES.get(THEMES[i], [&"chaser"])
		for k: int in KILLS[i]:
			summary.log_kill(faces[mini(k * faces.size() / KILLS[i], faces.size() - 1)])
		if i % 3 != 2 and i < summary.floor_number - 1:
			var item: ItemData = items[(i * 17 + 5) % items.size()]["resource"]
			summary.log_item(item)
			summary.items.append(item)
	summary.damage_dealt = summary.kills * 37
	summary.best_hit = 96
	summary.longest_streak = 102.0
	summary.cards_played = 23
	summary.money_earned = 1840
	summary.cores = 14
	summary.bosses = PackedStringArray(["Sanguijuela madre"])
	summary.new_entries.assign([[&"enemy", &"comet"], [&"enemy", &"wraith"], [&"enemy", &"acolyte"], [&"enemy", &"ringed_star"]])
	summary.deck.assign((load("res://data/ships/fighter_deck.tres") as CardPool).cards)
	summary.milestones.append(load("res://data/meta/milestone_catalog.tres").milestones[0])
	summary.previous_best = {RunSummary.FLOOR: 10, RunSummary.KILLS: 120, RunSummary.DAMAGE: 7200, RunSummary.BEST_HIT: 80,
			RunSummary.STREAK: 130, RunSummary.SCORE: 21000}
	summary.records.assign([RunSummary.FLOOR, RunSummary.KILLS, RunSummary.BEST_HIT])
	return summary


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout  # game time: a slow renderer still finishes the tweens
	await RenderingServer.frame_post_draw


func _save(out: String, name: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
