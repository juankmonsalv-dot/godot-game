extends SceneTree
## Update notice: reads version.json, shows only for a newer build and stays hidden offline.
## Run: godot --headless --path game -s res://tests/main_menu/update_notice_test.gd

const PORT: int = 18473

var _server := TCPServer.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var notice_script: GDScript = load("res://ui/menus/main_menu/update_notice.gd")
	var ok: bool = true
	for case: Array in [['{"build": 8}', true], ['{"build": 7}', false], ['{"build": "9"}', false], ["<html>", false], ["[]", false]]:
		if notice_script.call("is_newer", case[0], 7) != case[1]:
			ok = _fail("is_newer(%s)" % case[0])
	_server.listen(PORT, "127.0.0.1")
	if not await _shows(notice_script, 7):
		ok = _fail("a newer build did not show the notice")
	if await _shows(notice_script, 8):
		ok = _fail("the same build showed the notice")
	if await _shows(notice_script, 0):
		ok = _fail("a hand-made build showed the notice")
	_server.stop()
	if await _shows(notice_script, 7):
		ok = _fail("the notice showed without a connection")
	if ok:
		print("update_notice_test: OK")
	quit(0 if ok else 1)


## Runs one check against a tiny server that always answers build 8.
func _shows(notice_script: GDScript, build: int) -> bool:
	var notice: Button = notice_script.new()
	root.add_child(notice)
	notice.call("check", build, "http://127.0.0.1:%d/" % PORT)
	var until: int = Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() < until and not notice.visible:
		if _server.is_listening() and _server.is_connection_available():
			var peer: StreamPeerTCP = _server.take_connection()
			while peer.get_available_bytes() == 0 and Time.get_ticks_msec() < until:
				await process_frame
				peer.poll()
			peer.get_data(peer.get_available_bytes())
			var body: String = '{"build": 8}'
			peer.put_data(("HTTP/1.1 200 OK\r\nContent-Length: %d\r\nConnection: close\r\n\r\n%s" % [body.length(), body]).to_utf8_buffer())
			await create_timer(0.1).timeout
		await process_frame
	var shown: bool = notice.visible
	notice.free()
	return shown


func _fail(message: String) -> bool:
	push_error("update_notice_test: " + message)
	return false
