extends DecisionIllustration
## Rogue AI: through the cockpit window, a giant holographic eye made of rings
## looks around while columns of code fall; a console types its request.

const EYE: Vector2 = Vector2(0.0, -90.0)
const MESSAGE: String = "> SOLICITUD DE ASILO..."
const GLYPHS: String = "01#$%<>/=+*{}[]"

## Code columns: x, speed, length, phase.
var _columns: Array[Vector4] = []


func _build() -> void:
	for i: int in 16:
		_columns.append(Vector4(-400.0 + i * 53.0 + rng.randf_range(-10, 10), rng.randf_range(60, 160), rng.randi_range(6, 14), rng.randf() * 900.0))


func _draw_scene() -> void:
	_draw_code_rain()
	_draw_hex_grid()
	_draw_eye()
	_draw_glitch()
	_draw_cockpit()


func _draw_code_rain() -> void:
	for column: Vector4 in _columns:
		var head_y: float = fposmod(column.w + time * column.y, 1100.0) - 550.0
		for k: int in int(column.z):
			var y: float = head_y - k * 24.0
			if y < -450.0 or y > 300.0:
				continue
			var glyph_index: int = int(absf(column.x * 7.0 + k * 13.0 + floorf(time * 6.0 + k))) % GLYPHS.length()
			var fade: float = 1.0 - float(k) / column.z
			var color: Color = Color.WHITE if k == 0 else accent
			draw_string(_font, Vector2(column.x, y), GLYPHS[glyph_index], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(color, 0.45 * fade))


func _draw_hex_grid() -> void:
	var c := Color(accent, 0.07)
	for row: int in 9:
		for col: int in 10:
			var center := Vector2(-405.0 + col * 90.0 + (45.0 if row % 2 == 1 else 0.0), -420.0 + row * 78.0)
			draw_polyline(arc_points(center, 50.0, 50.0, 0.0, TAU, PI / 6.0, 6), c, 1.5)


func _draw_eye() -> void:
	var look := Vector2(sin(time * 0.7) * 50.0, sin(time * 0.43) * 18.0)
	if reaction > 0.0:
		look = look.lerp(Vector2(60.0, 0.0), reaction)
	var open: float = 1.0
	var blink: float = fposmod(time, 5.0)
	if blink < 0.18:
		open = absf(blink - 0.09) / 0.09
	# Outer segmented ring, turning.
	for i: int in 12:
		var a: float = i * TAU / 12.0 + time * 0.3
		glow_arc(EYE, 250.0, a, a + 0.38, Color(accent, 0.7), 3.0)
	for i: int in 24:
		var a: float = i * TAU / 24.0 - time * 0.15
		var p: Vector2 = EYE + Vector2.from_angle(a) * 222.0
		draw_line(p, p + Vector2.from_angle(a) * (10.0 if i % 3 == 0 else 5.0), Color(accent, 0.5), 2.0)
	# Eye shape (almond), opens and closes.
	var almond := PackedVector2Array()
	for k: int in 33:
		var t: float = k / 32.0 * TAU
		almond.append(EYE + Vector2(cos(t) * 200.0, sin(t) * 95.0 * open * (1.0 - 0.3 * absf(cos(t)))))
	neon_shape(almond, accent, 3.0, Color(ink, 0.92))
	if open < 0.2:
		return
	var iris: Vector2 = EYE + look
	var pulse: float = 1.0 + 0.06 * sin(time * 3.0) + reaction * 0.2
	draw_circle(iris, 78.0 * open, Color(accent, 0.15))
	for r: float in [78.0, 60.0, 44.0]:
		glow_line(arc_points(iris, r * pulse, r * pulse * open), Color(accent, 0.9 if r == 78.0 else 0.5), 2.0)
	for i: int in 16:
		var a: float = i * TAU / 16.0 + time * 0.5
		draw_line(iris + Vector2.from_angle(a) * 46.0, iris + Vector2.from_angle(a) * 74.0, Color(accent, 0.35), 2.0)
	# Pupil: a vertical slit.
	var slit := PackedVector2Array([iris + Vector2(0, -34 * open), iris + Vector2(9, 0), iris + Vector2(0, 34 * open), iris + Vector2(-9, 0)])
	neon_shape(slit, Color.WHITE, 2.0, Color(accent.lerp(Color.WHITE, 0.6), 0.9))


func _draw_glitch() -> void:
	for i: int in 3:
		if flicker(float(i) * 3.0, 6.0) > 0.8:
			var y: float = -400.0 + fposmod(i * 271.0 + floorf(time * 10.0) * 97.0, 700.0)
			draw_rect(Rect2(-430.0, y, 860.0, 6.0 + i * 4.0), Color(accent, 0.18))


func _draw_cockpit() -> void:
	# Window frame: dark struts from the corners and a console below.
	var c := Color(primary, 0.6)
	var console := PackedVector2Array([Vector2(-470, 250), Vector2(-260, 200), Vector2(260, 200), Vector2(470, 250), Vector2(470, 470), Vector2(-470, 470)])
	neon_shape(console, c, 3.0, Color(0.01, 0.015, 0.035))
	for side: float in [-1.0, 1.0]:
		var strut := PackedVector2Array([Vector2(470 * side, -470), Vector2(380 * side, -470), Vector2(260 * side, 200), Vector2(470 * side, 250)])
		neon_shape(strut, c, 3.0, Color(0.01, 0.015, 0.035))
	# Typing message with a blinking cursor.
	var typed: int = mini(int(time * 12.0), MESSAGE.length())
	var cursor: String = "_" if fposmod(time, 0.8) < 0.4 else " "
	draw_string(_font, Vector2(-220.0, 262.0), MESSAGE.substr(0, typed) + cursor, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, accent.lerp(Color.WHITE, 0.3))
	if typed >= MESSAGE.length():
		draw_string(_font, Vector2(-220.0, 302.0), "[ACEPTAR]   [RECHAZAR]", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(gold, 0.7 + 0.3 * sin(time * 4.0)))
	for i: int in 10:
		var on: bool = fposmod(time * 3.0 + i * 1.3, 4.0) < 2.0
		glow_dot(Vector2(-200.0 + i * 44.0, 360.0), 4.0, Color(danger if i % 4 == 0 else primary, 0.9 if on else 0.2))
