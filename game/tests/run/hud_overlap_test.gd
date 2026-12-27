extends SceneTree
## Texts of the run HUD must not cover each other: the item toast goes under the banner and the
## boss bar, the ability badge under the item icons and the help line. The portal hint goes away
## as soon as the ship enters a portal, not when the trip ends.
## Run: godot --headless --path game -s res://tests/run/hud_overlap_test.gd
## Exits with code 1 if any check fails.

const HUD_SCENE: String = "res://ui/hud/run_hud.tscn"
const POOL_PATH: String = "res://data/items/item_pool.tres"

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var hud: Variant = (load(HUD_SCENE) as PackedScene).instantiate()
	root.add_child(hud)
	hud.get_node(^"%Hand").set_process(false)  # no cards bound here
	await process_frame
	await _test_toast(hud)
	await _test_badge(hud)
	await _test_hint(hud)
	if _failures == 0:
		print("hud_overlap_test: OK")
	quit(1 if _failures > 0 else 0)


func _test_toast(hud: Variant) -> void:
	var pool: Variant = load(POOL_PATH)
	var banner: Label = hud.get_node(^"%BannerLabel")
	var toast: Label = hud.get_node(^"%ItemToast")
	var icon: Control = hud.get_node(^"%ItemToast/ItemToastIcon")
	var bar: Control = hud.get_node(^"%BossBar")
	hud.hide_banner()
	hud.show_item_toast(pool.items[0])
	var usual: float = toast.position.y
	hud.show_banner("Elige un portal\nMantén Shift para volar rápido")
	await process_frame
	_check(_top(icon) >= banner.position.y + banner.size.y, "a banner shown after the toast does not cover it")
	hud.show_item_toast(pool.items[1])
	_check(_top(icon) >= banner.position.y + banner.size.y, "a toast shown after the banner goes under it")
	bar.show()
	hud.show_item_toast(pool.items[1])
	_check(_top(icon) >= bar.position.y + bar.size.y, "the toast goes under the boss bar")
	bar.hide()
	hud.hide_banner()
	hud.show_item_toast(pool.items[0])
	_check(toast.position.y == usual, "without them the toast is back in its place")


func _test_badge(hud: Variant) -> void:
	var badge := AbilityIndicator.new()
	hud.add_ability_indicator(badge)
	badge.set_process(false)  # no ability here: it would hide itself
	await process_frame
	await process_frame
	var help: Control = hud.get_node(^"%HelpLabel")
	_check(badge.global_position.y >= help.global_position.y + help.size.y, "the ability badge is under the help line")
	_check(badge.size == AbilityIndicator.SIZE, "the ability badge keeps its size")


func _test_hint(hud: Variant) -> void:
	var arena := Arena.new()
	root.add_child(arena)
	var ship := CharacterBody2D.new()
	root.add_child(ship)
	var route := RouteDirector.new()
	route.arena = arena
	route.player = ship
	route.hud = hud
	root.add_child(route)
	var nodes: Array[MapNode] = [MapNode.new(MapNode.Type.COMBAT)]
	route.choose_portal(nodes)
	_check(hud.get_banner_text() != "", "the hint shows while the portals are open")
	route.choose(nodes[0], true)
	_check(route.is_traveling and hud.get_banner_text() == "", "the hint is gone during the trip")
	await route.travel_finished


func _top(control: Control) -> float:
	return control.global_position.y


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok   ", message)
	else:
		_failures += 1
		printerr("FAIL: ", message)
