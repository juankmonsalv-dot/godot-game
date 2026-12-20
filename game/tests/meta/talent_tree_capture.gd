extends SceneTree
## Screenshot of the talent tree (tank, a Casco build plus a bit of Arsenal).
## Run: xvfb-run -a godot --rendering-driver opengl3 --display-driver x11 --path game -s res://tests/meta/talent_tree_capture.gd -- out=/tmp/tree.png

const PROFILE_SCRIPT: String = "res://autoload/profile.gd"
const SHIPS_PATH: String = "res://data/ships/ship_catalog.tres"
const TEST_PATH: String = "user://talent_tree_capture.json"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = "user://talent_tree.png"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.substr(4)
	var profile: Node = (load(PROFILE_SCRIPT) as GDScript).new()
	profile.file_path = TEST_PATH
	profile.catalog = MilestoneCatalog.new()
	profile.show_notices = false
	root.add_child(profile)
	var ship: Variant = null
	for candidate: Variant in (load(SHIPS_PATH) as Resource).get(&"ships"):
		if candidate.id == &"tank":
			ship = candidate
	profile.add_cores(200)
	# Casco to the capstone, then a little Arsenal.
	for branch: int in [TalentNode.Branch.HULL, TalentNode.Branch.ARSENAL]:
		var budget: int = 50 if branch == TalentNode.Branch.HULL else 30
		var start: int = ShipTalents.get_spent(profile, ship)
		var bought: bool = true
		while bought and ShipTalents.get_spent(profile, ship) - start < budget:
			bought = false
			for node: Variant in ship.talents:
				if node.branch == branch and ShipTalents.buy(profile, ship, node):
					bought = true
					break
	var screen := TalentTreeScreen.new()
	root.add_child(screen)
	screen.open(ship, profile)
	for i: int in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	for path: String in [TEST_PATH, TEST_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	quit()
