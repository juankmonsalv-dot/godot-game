class_name TalentNodeButton
extends Button
## One talent on the tree: its pixel art icon in a frame (square, circle or
## hexagon), the rank badge, and how it stands (locked, open, owned, full).
## `burst()` and `deny()` are the answers to a click.

enum Frame { SQUARE, CIRCLE, HEXAGON }

const ICON_PATH: String = "res://assets/textures/talents/%s.png"
const GOLD: Color = Color(1.0, 0.82, 0.32)
const OFF: Color = Color(0.36, 0.38, 0.46)

var node: TalentNode
var color: Color = Color.WHITE
var frame: Frame = Frame.SQUARE
var rank: int = 0
## Its row is open.
var reachable: bool = false
## The other capstone of the branch is owned (this one swaps with it).
var excluded: bool = false

var _icon_texture: Texture2D
var _time: float = 0.0
## 1 → 0 after buying / after a refused click.
var _flash: float = 0.0
var _shake: float = 0.0


static func icon_of(talent: TalentNode) -> Texture2D:
	var path: String = ICON_PATH % talent.icon
	return load(path) as Texture2D if talent.icon != &"" and ResourceLoader.exists(path) else null


func setup(talent: TalentNode, branch_color: Color, shape: Frame, side: float) -> void:
	node = talent
	color = branch_color
	frame = shape
	name = String(talent.id)
	flat = true
	custom_minimum_size = Vector2(side, side)
	size = custom_minimum_size
	pivot_offset = size * 0.5
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon_texture = icon_of(talent)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func show_state(new_rank: int, is_reachable: bool, is_excluded: bool) -> void:
	rank = new_rank
	reachable = is_reachable
	excluded = is_excluded
	queue_redraw()


func burst() -> void:
	_flash = 1.0
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"scale", Vector2.ONE * 1.18, 0.06)
	tween.tween_property(self, ^"scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func deny() -> void:
	_shake = 1.0


func _process(delta: float) -> void:
	_time += delta
	_flash = maxf(0.0, _flash - delta * 2.2)
	_shake = maxf(0.0, _shake - delta * 3.5)
	# Only the ones that move are drawn again.
	if _flash > 0.0 or _shake > 0.0 or not disabled:
		queue_redraw()


func _outline(grow: float) -> PackedVector2Array:
	var center: Vector2 = size * 0.5
	var r: float = size.x * 0.5 + grow
	var points := PackedVector2Array()
	match frame:
		Frame.CIRCLE:
			for i: int in 40:
				points.append(center + Vector2.from_angle(TAU * i / 40.0) * r)
		Frame.HEXAGON:
			var cut: float = r * 0.42
			points = PackedVector2Array([Vector2(-r + cut, -r), Vector2(r - cut, -r), Vector2(r, -r + cut), Vector2(r, r - cut),
					Vector2(r - cut, r), Vector2(-r + cut, r), Vector2(-r, r - cut), Vector2(-r, -r + cut)])
			for i: int in points.size():
				points[i] += center
		_:
			points = PackedVector2Array([center + Vector2(-r, -r), center + Vector2(r, -r),
					center + Vector2(r, r), center + Vector2(-r, r)])
	return points


func _draw() -> void:
	if node == null:
		return
	if _shake > 0.0:
		draw_set_transform(Vector2(sin(_shake * 40.0) * 5.0 * _shake, 0.0))
	var full: bool = rank >= node.max_rank
	var hot: bool = is_hovered() or has_focus()
	var edge: Color = GOLD if full else (color if rank > 0 or reachable else OFF)
	var pulse: float = 0.5 + 0.5 * sin(_time * 3.2)
	# Halo: steady when owned, breathing when it can be bought.
	var halo: float = 0.0
	if rank > 0:
		halo = 0.20
	elif not disabled:
		halo = 0.06 + 0.12 * pulse
	if hot:
		halo += 0.16
	for ring: int in 4:
		if halo > 0.0:
			draw_colored_polygon(_outline(5.0 + ring * 3.0), Color(edge, halo * (0.55 - ring * 0.12)))
	draw_colored_polygon(_outline(5.0), Color(0.01, 0.01, 0.03))
	draw_colored_polygon(_outline(4.0), edge if hot or rank > 0 else edge.darkened(0.35 if reachable else 0.45))
	draw_colored_polygon(_outline(1.5), Color(0.01, 0.01, 0.03))
	var tint: Color = Color.WHITE
	if rank == 0:
		tint = Color(0.78, 0.78, 0.84) if not disabled and not excluded else Color(0.42, 0.43, 0.5)
	if hot:
		tint = tint.lightened(0.25)
	var inside: PackedVector2Array = _outline(0.0)
	if _icon_texture != null:
		var uvs := PackedVector2Array()
		for point: Vector2 in inside:
			uvs.append(point / size)
		draw_polygon(inside, PackedColorArray([tint]), uvs, _icon_texture)
	else:
		draw_colored_polygon(inside, Color(color, 0.25) * tint)
	if not reachable and rank == 0:
		_draw_padlock(Vector2(size.x - 9.0, 9.0))
	_draw_badge(full, edge)
	if _flash > 0.0:
		draw_colored_polygon(inside, Color(1, 1, 1, _flash * 0.6))
		var wave: PackedVector2Array = _outline(4.0 + (1.0 - _flash) * 34.0)
		wave.append(wave[0])
		draw_polyline(wave, Color(edge, _flash), 3.0)


func _draw_badge(full: bool, edge: Color) -> void:
	var text: String = "%d/%d" % [rank, node.max_rank]
	var font: Font = NeonUi.PIXEL_FONT
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 10.0
	var box := Rect2(Vector2(size.x * 0.5 - width * 0.5, size.y - 7.0), Vector2(width, 19.0))
	draw_rect(box.grow(1.5), edge.darkened(0.1 if rank > 0 else 0.4))
	draw_rect(box, Color(0.02, 0.02, 0.05))
	draw_string(font, box.position + Vector2(5.0, 15.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20,
			GOLD if full else (Color.WHITE if rank > 0 or reachable else Color(0.6, 0.62, 0.7)))


func _draw_padlock(center: Vector2) -> void:
	var body: Color = Color(0.72, 0.75, 0.85)
	draw_rect(Rect2(center + Vector2(-10.0, -3.0), Vector2(20.0, 15.0)), Color(0.02, 0.02, 0.05))
	draw_arc(center + Vector2(0.0, -3.0), 7.0, PI, TAU, 10, Color(0.02, 0.02, 0.05), 7.0)
	draw_arc(center + Vector2(0.0, -3.0), 7.0, PI, TAU, 10, body, 3.0)
	draw_rect(Rect2(center + Vector2(-8.0, -1.0), Vector2(16.0, 11.0)), body)
	draw_rect(Rect2(center + Vector2(-1.5, 2.0), Vector2(3.0, 5.0)), Color(0.02, 0.02, 0.05))
