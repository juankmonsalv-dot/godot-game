class_name PixelBaker
extends RefCounted
## Bakes pixel art sprites from simple shape designs (from the pixel_hd test room, issue #67).
##
## A design is a Dictionary (see PixelDesigns). Shapes use unit coordinates (0..1) with the
## nose pointing UP. Each bake draws the shape already turned to `facing`, and lights it from the
## top-left of the SCREEN, so every baked direction keeps the same light (unlike rotating a sprite).
##
## Recipe (same as the research slides): shape masks -> height from the distance to the edge ->
## normal from the height -> light top-left -> colour ramp with a 4×4 Bayer dither -> painted
## details -> neon rim on the right edge -> dark outline.

const BAYER: Array[float] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const OUTLINE := Color("#07071a")
const DEFAULT_RIM := Color("#5ff6ff")
const ENGINE_HOT := Color("#ffe6b0")
const ENGINE := Color("#ff9a3c")
const DARKEN: float = 0.55


## Returns an RGBA image of (size + 2)² pixels: `size` is the ship length, plus 1 pixel of outline on
## each side. `facing` is the angle in radians the nose points to (0 = right, like Node2D.rotation).
## `outline` replaces the dark outline colour (variant marks); transparent = default.
## `halo`, if not transparent, adds a second ring of 1 pixel outside the dark outline (the image
## grows to size + 4): it keeps ships readable over the dark backdrop (issue #121).
static func bake(design: Dictionary, size: int, facing: float, outline: Color = Color.TRANSPARENT,
		halo: Color = Color.TRANSPARENT) -> Image:
	var n: int = size
	var canvas: int = n + 2
	var count: int = canvas * canvas
	var half: float = canvas * 0.5
	var turn: float = -(facing + PI * 0.5)  # screen -> design space
	var unturn: float = facing + PI * 0.5
	var locals := PackedVector2Array()
	locals.resize(count)
	for y: int in canvas:
		for x: int in canvas:
			var screen := Vector2(x + 0.5 - half, y + 0.5 - half) / float(n)
			locals[y * canvas + x] = screen.rotated(turn) + Vector2(0.5, 0.5)

	# Height map: each part is a dome, highest far from its edge.
	var part_of := PackedInt32Array()
	part_of.resize(count)
	part_of.fill(-1)
	var height := PackedFloat32Array()
	height.resize(count)
	var parts: Array = design.parts
	for p: int in parts.size():
		var part: Dictionary = parts[p]
		var depth := PackedFloat32Array()
		depth.resize(count)
		var deepest: float = 0.0
		for i: int in count:
			var d: float = _depth(part, locals[i])
			depth[i] = d
			deepest = maxf(deepest, d)
		if deepest <= 0.0:
			continue
		var k: float = part.get("k", 1.0)
		var lift: float = part.get("lift", 0.0)
		for i: int in count:
			if depth[i] <= 0.0:
				continue
			var h: float = sqrt(depth[i] / deepest) * k
			height[i] = h + lift if lift > 0.0 else maxf(height[i], h)
			part_of[i] = p

	var image := Image.create(canvas, canvas, false, Image.FORMAT_RGBA8)
	var light := Vector3(-0.55, -0.7, 0.45).normalized()
	var dither: bool = n >= 32
	var contrast: float = design.get("contrast", 1.0)  # < 1 squeezes light and shadow together
	for y: int in canvas:
		for x: int in canvas:
			var i: int = y * canvas + x
			var p: int = part_of[i]
			if p < 0:
				continue
			var gx: float = (_h(height, canvas, x + 1, y) - _h(height, canvas, x - 1, y)) * 0.5
			var gy: float = (_h(height, canvas, x, y + 1) - _h(height, canvas, x, y - 1)) * 0.5
			var normal := Vector3(-gx * n * 0.12, -gy * n * 0.12, 1.0).normalized()
			var lit: float = clampf(normal.dot(light) * 0.85 + height[i] * 0.25, 0.0, 1.2)
			lit = 0.66 + (lit - 0.6) * contrast
			var ramp: PackedColorArray = parts[p].ramp
			var v: float = lit * (ramp.size() - 1)
			if dither:
				v += (BAYER[(y % 4) * 4 + x % 4] / 16.0 - 0.5) * 0.5
			image.set_pixel(x, y, ramp[clampi(roundi(v), 0, ramp.size() - 1)])

	# Painted details (panel lines, stripes), only on top of the part they belong to.
	for paint: Dictionary in design.get("paints", []):
		var on: int = paint.get("part", -1)
		var darken: bool = paint.get("darken", false)
		var colour: Color = paint.get("color", Color.BLACK)
		for i: int in count:
			if part_of[i] < 0 or (on >= 0 and part_of[i] != on):
				continue
			if _depth(paint, locals[i]) <= 0.0:
				continue
			var x: int = i % canvas
			var y: int = i / canvas
			image.set_pixel(x, y, image.get_pixel(x, y) * Color(DARKEN, DARKEN, DARKEN) if darken else colour)

	# Neon rim on the side away from the light (hull only, before nozzles and lights).
	var rim: Color = design.get("rim", DEFAULT_RIM)
	if n >= 32:
		var solid := _alpha_mask(image)
		for y: int in canvas:
			for x: int in canvas - 1:
				if x > 0 and solid[y * canvas + x] and solid[y * canvas + x - 1] and not solid[y * canvas + x + 1]:
					image.set_pixel(x, y, rim)
	# Single-pixel lights and engine nozzles (they stay 1 px whatever the angle).
	if n >= 48:
		for spot: Dictionary in design.get("lights", []):
			_put(image, _to_pixel(spot.pos, unturn, n, half), spot.color)
	for engine: Vector2 in design.get("engines", []):
		for k: int in maxi(1, n / 16):
			var at: Vector2 = engine + Vector2(0.0, float(k) / n)
			_put(image, _to_pixel(at, unturn, n, half), ENGINE_HOT if k == 0 else ENGINE)

	# Dark outline around everything.
	var filled := _alpha_mask(image)
	for y: int in canvas:
		for x: int in canvas:
			if filled[y * canvas + x]:
				continue
			if _solid(filled, canvas, x + 1, y) or _solid(filled, canvas, x - 1, y) \
					or _solid(filled, canvas, x, y + 1) or _solid(filled, canvas, x, y - 1):
				image.set_pixel(x, y, OUTLINE if outline.a == 0.0 else outline)
	if halo.a > 0.0:
		image = add_ring(image, halo)
	return image


## Returns `image` grown by 1 pixel on each side, with a ring of `colour` around everything solid
## (alpha above `solid_alpha`: fainter pixels, like soft halos, may be covered by the ring).
static func add_ring(image: Image, colour: Color, solid_alpha: float = 0.0) -> Image:
	var canvas: int = image.get_width() + 2
	var grown := Image.create(canvas, canvas, false, Image.FORMAT_RGBA8)
	grown.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ONE)
	var filled := _alpha_mask(grown, solid_alpha)
	for y: int in canvas:
		for x: int in canvas:
			if filled[y * canvas + x]:
				continue
			if _solid(filled, canvas, x + 1, y) or _solid(filled, canvas, x - 1, y) \
					or _solid(filled, canvas, x, y + 1) or _solid(filled, canvas, x, y - 1):
				grown.set_pixel(x, y, colour)
	return grown


## How far inside the shape `point` is (in unit lengths), or 0 when outside.
## A shape has "polys" (Array of PackedVector2Array) and/or "ellipses" (Array of Rect2).
static func _depth(shape: Dictionary, point: Vector2) -> float:
	var best: float = 0.0
	for poly: PackedVector2Array in shape.get("polys", []):
		if not Geometry2D.is_point_in_polygon(point, poly):
			continue
		var edge: float = INF
		for j: int in poly.size():
			var a: Vector2 = poly[j]
			var b: Vector2 = poly[(j + 1) % poly.size()]
			edge = minf(edge, point.distance_to(Geometry2D.get_closest_point_to_segment(point, a, b)))
		best = maxf(best, edge)
	for rect: Rect2 in shape.get("ellipses", []):
		var radius: Vector2 = rect.size * 0.5
		var q: float = ((point - rect.get_center()) / radius).length()
		if q < 1.0:
			best = maxf(best, (1.0 - q) * minf(radius.x, radius.y))
	return best


static func _h(height: PackedFloat32Array, canvas: int, x: int, y: int) -> float:
	if x < 0 or y < 0 or x >= canvas or y >= canvas:
		return 0.0
	return height[y * canvas + x]


static func _to_pixel(unit: Vector2, unturn: float, n: int, half: float) -> Vector2i:
	var screen: Vector2 = (unit - Vector2(0.5, 0.5)).rotated(unturn) * n + Vector2(half, half)
	return Vector2i(floori(screen.x), floori(screen.y))


static func _put(image: Image, at: Vector2i, colour: Color) -> void:
	if at.x >= 0 and at.y >= 0 and at.x < image.get_width() and at.y < image.get_height():
		image.set_pixelv(at, colour)


static func _alpha_mask(image: Image, solid_alpha: float = 0.0) -> Array[bool]:
	var mask: Array[bool] = []
	var size: int = image.get_width()
	mask.resize(size * size)
	for y: int in size:
		for x: int in size:
			mask[y * size + x] = image.get_pixel(x, y).a > solid_alpha
	return mask


static func _solid(mask: Array[bool], canvas: int, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= canvas or y >= canvas:
		return false
	return mask[y * canvas + x]
