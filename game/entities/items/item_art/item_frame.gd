class_name ItemFrame
extends RefCounted
## The mount drawn around an item icon, one look per rarity, so the tier reads
## at a glance without any card shape:
##   1 Relleno     two corner brackets (grey)
##   2 Mejora      four corner brackets (green)
##   3 Clave       four brackets and a spinning dashed ring (blue)
##   4 Legendario  double ring, spinning light rays and brackets (gold)
## Plus one small diamond per tier under the slot.
## Cursed items add a red border on top (draw_curse): a ring of thorns that
## pulses, so the price shows before the item is picked up.


const CURSE_THORNS: int = 10

## Draws the frame of `rarity` around `center`. `time` animates the spinning
## parts; `alpha` fades everything; `spread` > 1 pushes the brackets out.
static func draw_slot(canvas: CanvasItem, center: Vector2, radius: float, rarity: int, time: float,
		alpha: float = 1.0, spread: float = 1.0, show_pips: bool = true) -> void:
	if alpha <= 0.0:
		return
	var color: Color = ItemData.color_of_rarity(rarity)
	var line := ItemIcon.glow(Color(color, alpha), canvas, 0.45)
	var halo := Color(color, 0.1 * alpha)
	var width: float = clampf(radius * 0.06, 1.2, 3.0)
	if rarity >= ItemData.Rarity.LEGENDARY:
		_draw_rays(canvas, center, radius, time, Color(color, 0.06 * alpha))
	canvas.draw_circle(center, radius * 0.95, Color(color.darkened(0.92), 0.6 * alpha))
	if rarity >= ItemData.Rarity.KEY:
		var spin: float = time * (0.6 if rarity == ItemData.Rarity.KEY else 0.9)
		for i: int in 8:
			var start: float = spin + TAU * i / 8.0
			canvas.draw_arc(center, radius * 1.08, start, start + TAU / 16.0, 5, line, width * 0.8, false)
	if rarity >= ItemData.Rarity.LEGENDARY:
		canvas.draw_arc(center, radius * 1.22, 0.0, TAU, 40, halo, width * 3.0, false)
		canvas.draw_arc(center, radius * 1.22, 0.0, TAU, 40, line, width * 0.7, false)
	var corners: int = 2 if rarity == ItemData.Rarity.FILLER else 4
	var reach: float = radius * 0.92 * spread
	var arm: float = radius * 0.42
	for i: int in corners:
		var quadrant: int = i * (2 if corners == 2 else 1)
		var sx: float = -1.0 if quadrant == 0 or quadrant == 3 else 1.0
		var sy: float = -1.0 if quadrant < 2 else 1.0
		var corner: Vector2 = center + Vector2(sx, sy) * reach
		var points := PackedVector2Array([corner + Vector2(0.0, -sy * arm), corner, corner + Vector2(-sx * arm, 0.0)])
		canvas.draw_polyline(points, halo, width * 3.0, false)
		canvas.draw_polyline(points, line, width, false)
	if show_pips:
		draw_pips(canvas, center + Vector2(0.0, radius * 1.32 + 6.0), rarity, alpha, clampf(radius * 0.11, 3.0, 5.0))


## Red border of a cursed item: a pulsing ring with thorns pointing in.
## Draw it after draw_slot(), before the icon.
static func draw_curse(canvas: CanvasItem, center: Vector2, radius: float, time: float,
		alpha: float = 1.0) -> void:
	if alpha <= 0.0:
		return
	var pulse: float = 0.75 + 0.25 * sin(time * 4.0)
	var color := ItemData.CURSE_COLOR
	var line := ItemIcon.glow(Color(color, alpha * pulse), canvas, 0.7)
	var width: float = clampf(radius * 0.07, 1.4, 3.2)
	var r: float = radius * 1.16
	canvas.draw_arc(center, r, 0.0, TAU, 40, Color(color, 0.14 * alpha * pulse), width * 3.5, false)
	canvas.draw_arc(center, r, 0.0, TAU, 40, line, width, false)
	var spin: float = -time * 0.4
	for i: int in CURSE_THORNS:
		var angle: float = spin + TAU * i / CURSE_THORNS
		var dir := Vector2.from_angle(angle)
		var side := dir.orthogonal() * radius * 0.09
		var base: Vector2 = center + dir * r
		var tip: Vector2 = center + dir * radius * 0.9
		canvas.draw_colored_polygon(PackedVector2Array([base + side, tip, base - side]), line)


## One diamond per tier (1-4), centred on `at`.
static func draw_pips(canvas: CanvasItem, at: Vector2, rarity: int, alpha: float = 1.0, size: float = 4.0) -> void:
	var color := ItemIcon.glow(Color(ItemData.color_of_rarity(rarity), alpha), canvas, 0.45)
	var pips: int = rarity + 1
	for i: int in pips:
		var pip: Vector2 = at + Vector2((i - (pips - 1) * 0.5) * size * 2.8, 0.0)
		canvas.draw_colored_polygon(PackedVector2Array([pip + Vector2(0, -size), pip + Vector2(size, 0),
				pip + Vector2(0, size), pip + Vector2(-size, 0)]), color)


static func _draw_rays(canvas: CanvasItem, center: Vector2, radius: float, time: float, color: Color) -> void:
	for i: int in 8:
		var angle: float = time * 0.35 + TAU * i / 8.0
		var tip: Vector2 = center + Vector2.from_angle(angle) * radius * 2.1
		var side: Vector2 = Vector2.from_angle(angle + PI * 0.5) * radius * 0.2
		canvas.draw_colored_polygon(PackedVector2Array([center + side, tip, center - side]), color)
