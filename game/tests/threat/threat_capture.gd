extends "res://tests/ships/ship_select_capture.gd"
## Selection screen with a profile that has climbed: Caza won level 3, Tanque level 5.
## Run: godot --path game --resolution 1920x1080 -s res://tests/threat/threat_capture.gd -- --out=/abs/dir --ship=1
## Uses its own profile file; the real one is not touched.


func _initialize() -> void:
	_climb.call_deferred()  # after the autoloads are ready


func _climb() -> void:
	var profile: Node = root.get_node(^"Profile")
	profile.file_path = "user://threat_capture.json"
	profile.load_profile()
	profile.reset()
	profile.show_notices = false
	for entry: Array in [["fighter", 3], ["tank", 5], ["laser", 1]]:
		profile.unlock("ship:%s" % entry[0])
		profile.add_stat(StringName("ship_wins_%s" % entry[0]), 1)
		profile.set_stat_max(StringName("threat_%s" % entry[0]), entry[1])
	root.get_node(^"Game").threat_level = 3
	super._initialize()
