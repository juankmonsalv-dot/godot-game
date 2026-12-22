class_name ItemIconShape
extends RefCounted
## Builder for one item icon, in unit space: x right, y down, the drawing fits
## in a box from -1 to 1. ItemIconDesigns fills one of these per item; ItemIcon
## scales it to a size and draws it in the neon style.
##
## Pieces (all lists of points, already moved by `xf`):
##   solids   dark fill + glowing outline (the body of the thing)
##   lines    open glowing strokes (beams, handles, arrows, sparks)
##   details  thin dimmer strokes (panel lines, rivets, cracks)
##   brights  polygons filled with the glowing colour (flames, lenses, beams)
##   dots     glowing cores with a white centre (radius in `dot_sizes`)
## Detailed icons call fine() for a 64-texel grid and tint() to give the next
## pieces their own material colour (steel, brass...) instead of the item's.

## Every point added from now on is moved by this transform (rotate, shift).
var xf: Transform2D = Transform2D.IDENTITY
var solids: Array[PackedVector2Array] = []
var lines: Array[PackedVector2Array] = []
var details: Array[PackedVector2Array] = []
var brights: Array[PackedVector2Array] = []
var dots: PackedVector2Array = PackedVector2Array()
var dot_sizes: PackedFloat32Array = PackedFloat32Array()
## Largest grid this icon is baked at (0 = ItemIcon.MAX_TEXELS).
var max_texels: int = 0
## Material colours used by tint(); the lists below point into it for each
## piece (-1 = the item's colour).
var tints: PackedColorArray = PackedColorArray()
var solid_tints: PackedInt32Array = PackedInt32Array()
var line_tints: PackedInt32Array = PackedInt32Array()
var detail_tints: PackedInt32Array = PackedInt32Array()
var bright_tints: PackedInt32Array = PackedInt32Array()
var dot_tints: PackedInt32Array = PackedInt32Array()
var _tint: int = -1


# --- transform -------------------------------------------------------------

## Rotates (degrees) and moves the next pieces. reset() goes back to normal.
func place(x: float, y: float, degrees: float = 0.0, scale: float = 1.0) -> ItemIconShape:
	xf = Transform2D(deg_to_rad(degrees), Vector2(scale, scale), 0.0, Vector2(x, y))
	return self


func reset() -> ItemIconShape:
	xf = Transform2D.IDENTITY
	return self


## Bakes this icon at up to 64 texels, for designs with small parts.
func fine() -> ItemIconShape:
	max_texels = 64
	return self


## The next pieces use `color` instead of the item's colour.
func tint(color: Color) -> ItemIconShape:
	_tint = tints.find(color)
	if _tint < 0:
		tints.append(color)
		_tint = tints.size() - 1
	return self


## Back to the item's colour.
func untint() -> ItemIconShape:
	_tint = -1
	return self


# --- raw pieces --------------------------------------------------------------

## Closed body from flat coordinates [x0, y0, x1, y1, ...].
func solid(flat: Array) -> ItemIconShape:
	solids.append(_points(flat))
	solid_tints.append(_tint)
	return self


func line(flat: Array) -> ItemIconShape:
	lines.append(_points(flat))
	line_tints.append(_tint)
	return self


func detail(flat: Array) -> ItemIconShape:
	details.append(_points(flat))
	detail_tints.append(_tint)
	return self


func bright(flat: Array) -> ItemIconShape:
	brights.append(_points(flat))
	bright_tints.append(_tint)
	return self


func dot(x: float, y: float, r: float) -> ItemIconShape:
	dots.append(xf * Vector2(x, y))
	dot_sizes.append(r * xf.get_scale().x)
	dot_tints.append(_tint)
	return self


# --- shapes --------------------------------------------------------------------

func rect(cx: float, cy: float, w: float, h: float) -> ItemIconShape:
	return solid(_rect_flat(cx, cy, w, h))


func bright_rect(cx: float, cy: float, w: float, h: float) -> ItemIconShape:
	return bright(_rect_flat(cx, cy, w, h))


func detail_rect(cx: float, cy: float, w: float, h: float) -> ItemIconShape:
	var flat: Array = _rect_flat(cx, cy, w, h)
	flat.append_array([flat[0], flat[1]])
	return detail(flat)


## Filled circle (dark inside, glowing rim).
func disc(cx: float, cy: float, r: float, segments: int = 20) -> ItemIconShape:
	return solid(_arc_flat(cx, cy, r, 0.0, 360.0 - 360.0 / segments, segments - 1))


## Circle outline only.
func ring(cx: float, cy: float, r: float, segments: int = 24) -> ItemIconShape:
	return line(_arc_flat(cx, cy, r, 0.0, 360.0, segments))


func detail_ring(cx: float, cy: float, r: float, segments: int = 20) -> ItemIconShape:
	return detail(_arc_flat(cx, cy, r, 0.0, 360.0, segments))


## Arc from `from_deg` to `to_deg` (0 = right, 90 = down).
func arc(cx: float, cy: float, r: float, from_deg: float, to_deg: float) -> ItemIconShape:
	return line(_arc_flat(cx, cy, r, from_deg, to_deg, _arc_segments(from_deg, to_deg)))


func detail_arc(cx: float, cy: float, r: float, from_deg: float, to_deg: float) -> ItemIconShape:
	return detail(_arc_flat(cx, cy, r, from_deg, to_deg, _arc_segments(from_deg, to_deg)))


## Star with `points` tips (bright when `glowing`, else a solid body).
func star(cx: float, cy: float, outer: float, inner: float, tips: int = 5, glowing: bool = true,
		turn: float = -90.0) -> ItemIconShape:
	var flat: Array = []
	for i: int in tips * 2:
		var r: float = outer if i % 2 == 0 else inner
		var angle: float = deg_to_rad(turn + 180.0 * i / tips)
		flat.append_array([cx + cos(angle) * r, cy + sin(angle) * r])
	return bright(flat) if glowing else solid(flat)


## Bullet pointing along `degrees` (0 = right), centred at cx, cy.
func bullet(cx: float, cy: float, length: float, width: float, degrees: float = 0.0,
		glowing: bool = false) -> ItemIconShape:
	var saved: Transform2D = xf
	xf = saved * Transform2D(deg_to_rad(degrees), Vector2(cx, cy))
	var h: float = length * 0.5
	var w: float = width * 0.5
	var flat: Array = [-h, -w, h * 0.25, -w, h * 0.7, -w * 0.6, h, 0.0, h * 0.7, w * 0.6, h * 0.25, w, -h, w]
	if glowing:
		bright(flat)
	else:
		solid(flat)
		detail([h * 0.25, -w, h * 0.25, w])
	xf = saved
	return self


## Lightning bolt from (x0, y0) to (x1, y1), as a glowing stroke.
func bolt(x0: float, y0: float, x1: float, y1: float, kinks: int = 3, amplitude: float = 0.12) -> ItemIconShape:
	var flat: Array = [x0, y0]
	var direction := Vector2(x1 - x0, y1 - y0)
	var normal: Vector2 = direction.orthogonal().normalized()
	for i: int in range(1, kinks + 1):
		var t: float = float(i) / (kinks + 1)
		var side: float = amplitude if i % 2 == 1 else -amplitude
		var at: Vector2 = Vector2(x0, y0) + direction * t + normal * side
		flat.append_array([at.x, at.y])
	flat.append_array([x1, y1])
	return line(flat)


## Thick lightning bolt shape (filled, glowing), about 1 tall around cx, cy.
func bolt_shape(cx: float, cy: float, size: float = 1.0) -> ItemIconShape:
	var flat: Array = [0.15, -0.5, -0.25, 0.05, -0.02, 0.05, -0.15, 0.5, 0.25, -0.08, 0.02, -0.08]
	for i: int in flat.size():
		flat[i] = flat[i] * size + (cx if i % 2 == 0 else cy)
	return bright(flat)


## Arrow stroke from (x0, y0) to (x1, y1) with a head.
func arrow(x0: float, y0: float, x1: float, y1: float, head: float = 0.18) -> ItemIconShape:
	line([x0, y0, x1, y1])
	var back: Vector2 = Vector2(x0 - x1, y0 - y1).normalized() * head
	var a: Vector2 = Vector2(x1, y1) + back.rotated(0.6)
	var b: Vector2 = Vector2(x1, y1) + back.rotated(-0.6)
	return line([a.x, a.y, x1, y1, b.x, b.y])


## Zigzag spring between two points.
func spring(x0: float, y0: float, x1: float, y1: float, coils: int = 5, amplitude: float = 0.25) -> ItemIconShape:
	var flat: Array = [x0, y0]
	var direction := Vector2(x1 - x0, y1 - y0)
	var normal: Vector2 = direction.orthogonal().normalized()
	var steps: int = coils * 2
	for i: int in range(1, steps):
		var at: Vector2 = Vector2(x0, y0) + direction * (float(i) / steps)
		at += normal * (amplitude if i % 2 == 1 else -amplitude)
		flat.append_array([at.x, at.y])
	flat.append_array([x1, y1])
	return line(flat)


## Heart body centred at cx, cy (about 1.6 wide at size 1).
func heart(cx: float, cy: float, size: float = 1.0, as_detail: bool = false) -> ItemIconShape:
	var flat: Array = []
	for i: int in 28:
		var t: float = TAU * i / 28.0
		var x: float = 16.0 * pow(sin(t), 3.0)
		var y: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		flat.append_array([cx + x / 18.0 * size, cy + (y + 2.0) / 18.0 * size])
	if as_detail:
		flat.append_array([flat[0], flat[1]])
		return detail(flat)
	return solid(flat)


## Battery lying down: body, terminal and charge bars.
func battery(cx: float, cy: float, w: float, h: float, bars: int = 0) -> ItemIconShape:
	rect(cx - 0.05 * w, cy, w * 0.9, h)
	rect(cx + w * 0.45, cy, w * 0.1, h * 0.4)
	for i: int in bars:
		var x: float = cx - w * 0.38 + i * w * 0.2
		bright_rect(x, cy, w * 0.12, h * 0.6)
	return self


## Microchip: square body with pins on every side.
func chip(cx: float, cy: float, size: float, pins: int = 3) -> ItemIconShape:
	var h: float = size * 0.5
	for i: int in pins:
		var t: float = (i - (pins - 1) * 0.5) * size / (pins + 0.5)
		line([cx + t, cy - h, cx + t, cy - h - size * 0.18])
		line([cx + t, cy + h, cx + t, cy + h + size * 0.18])
		line([cx - h, cy + t, cx - h - size * 0.18, cy + t])
		line([cx + h, cy + t, cx + h + size * 0.18, cy + t])
	return rect(cx, cy, size, size)


## Horseshoe magnet opening upwards.
func magnet(cx: float, cy: float, size: float) -> ItemIconShape:
	var outer: float = 0.75 * size
	var inner: float = 0.35 * size
	var top: float = cy - 0.7 * size
	var flat: Array = [cx + outer, top, cx + outer, cy]
	flat.append_array(_arc_flat(cx, cy, outer, 0.0, 180.0, 10))
	flat.append_array([cx - outer, top, cx - inner, top, cx - inner, cy])
	flat.append_array(_arc_flat(cx, cy, inner, 180.0, 0.0, 8))
	flat.append_array([cx + inner, top])
	solid(flat)
	var cap: float = top + 0.25 * size
	bright([cx - outer, top, cx - inner, top, cx - inner, cap, cx - outer, cap])
	return bright([cx + inner, top, cx + outer, top, cx + outer, cap, cx + inner, cap])


## Sack with a tied neck.
func sack(cx: float, cy: float, size: float) -> ItemIconShape:
	var flat: Array = _arc_flat(cx, cy + 0.2 * size, 0.68 * size, -55.0, 235.0, 18)
	flat.append_array([cx - 0.2 * size, cy - 0.5 * size, cx - 0.38 * size, cy - 0.85 * size,
			cx + 0.38 * size, cy - 0.85 * size, cx + 0.2 * size, cy - 0.5 * size])
	solid(flat)
	return line([cx - 0.3 * size, cy - 0.55 * size, cx + 0.3 * size, cy - 0.55 * size])


## Gem crystal standing up.
func gem(cx: float, cy: float, size: float) -> ItemIconShape:
	var s: float = size
	solid([cx, cy - 0.6 * s, cx + 0.35 * s, cy - 0.25 * s, cx + 0.3 * s, cy + 0.35 * s, cx, cy + 0.6 * s,
			cx - 0.3 * s, cy + 0.35 * s, cx - 0.35 * s, cy - 0.25 * s])
	detail([cx - 0.35 * s, cy - 0.25 * s, cx, cy - 0.05 * s, cx + 0.35 * s, cy - 0.25 * s])
	return detail([cx, cy - 0.05 * s, cx, cy + 0.6 * s])


## Pistol seen from the side, with its trigger glowing.
func trigger(cx: float, cy: float, size: float) -> ItemIconShape:
	var s: float = size
	solid([cx - 0.95 * s, cy - 0.62 * s, cx + 0.95 * s, cy - 0.62 * s, cx + 0.95 * s, cy - 0.28 * s,
			cx - 0.95 * s, cy - 0.28 * s])
	solid([cx - 0.95 * s, cy - 0.28 * s, cx - 0.38 * s, cy - 0.28 * s, cx - 0.5 * s, cy + 0.9 * s,
			cx - 0.98 * s, cy + 0.82 * s])
	line([cx - 0.42 * s, cy + 0.1 * s, cx + 0.12 * s, cy + 0.1 * s, cx + 0.28 * s, cy - 0.05 * s,
			cx + 0.28 * s, cy - 0.28 * s])
	bright([cx - 0.12 * s, cy - 0.28 * s, cx + 0.04 * s, cy - 0.28 * s, cx + 0.0 * s, cy - 0.02 * s,
			cx - 0.16 * s, cy + 0.04 * s, cx - 0.08 * s, cy - 0.06 * s])
	return detail([cx + 0.55 * s, cy - 0.62 * s, cx + 0.55 * s, cy - 0.28 * s])


# --- helpers ----------------------------------------------------------------------

func _points(flat: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in range(0, flat.size() - 1, 2):
		points.append(xf * Vector2(float(flat[i]), float(flat[i + 1])))
	return points


func _rect_flat(cx: float, cy: float, w: float, h: float) -> Array:
	var x0: float = cx - w * 0.5
	var y0: float = cy - h * 0.5
	return [x0, y0, x0 + w, y0, x0 + w, y0 + h, x0, y0 + h]


func _arc_flat(cx: float, cy: float, r: float, from_deg: float, to_deg: float, segments: int) -> Array:
	var flat: Array = []
	for i: int in segments + 1:
		var angle: float = deg_to_rad(lerpf(from_deg, to_deg, float(i) / segments))
		flat.append_array([cx + cos(angle) * r, cy + sin(angle) * r])
	return flat


func _arc_segments(from_deg: float, to_deg: float) -> int:
	return maxi(3, ceili(absf(to_deg - from_deg) / 15.0))
