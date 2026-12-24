class_name ItemIcon
extends RefCounted
## An item's icon (ItemIconDesigns) baked into hi-bit pixel art: the vector
## design is rasterised once into a grid of at most 32×32 texels (hard pixels,
## no antialias), shaded with the item colour's hue-shifted ramp, lit from the
## top-left and wrapped in a dark outline. Cached per design and size, and the
## texture per colour, so drawing it every frame is one textured quad.
##     ItemIcon.draw_item(self, item, Vector2.ZERO, 24.0)          # inside _draw()
##     ItemIcon.get_icon(&"twin_barrel", 24.0).draw(self, Vector2.ZERO, color)
## Use draw_set_transform() on the canvas to scale or squash it for animations.

## Largest grid an icon is baked at (texels per side).
const MAX_TEXELS: int = 32
const MIN_TEXELS: int = 12
## Material colours darker than this stay dark (the ramp ignores brightness).
const DARK_TINT: float = 0.25
## Brightness of the icon in an HDR viewport (the arena): >1 lets highlights
## bloom a little, like a hologram.
const HOLOGRAM_GLOW: float = 1.2

enum Paint { EMPTY, BODY, BRIGHT, LINE, DETAIL, DOT, CORE, OUTLINE }

const _BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

static var _cache: Dictionary = {}

var design: StringName
var size: float
var solids: Array[PackedVector2Array] = []
var lines: Array[PackedVector2Array] = []
var details: Array[PackedVector2Array] = []
var brights: Array[PackedVector2Array] = []
## Polygons with a real area (a degenerate one would bake to nothing).
var fillable: Array[bool] = []
var dots: PackedVector2Array = PackedVector2Array()
var dot_sizes: PackedFloat32Array = PackedFloat32Array()
## Texels per side of the baked grid.
var texels: int = MAX_TEXELS

## Per texel: what was painted there (Paint), which body it belongs to (-1 =
## none) and how much light the body gets (0 dark .. 1 lit).
var _paint: PackedByteArray = PackedByteArray()
var _body: PackedInt32Array = PackedInt32Array()
var _light: PackedFloat32Array = PackedFloat32Array()
## Per texel: index in `_tints` of its material colour (-1 = the item's).
var _tint: PackedInt32Array = PackedInt32Array()
var _tints: PackedColorArray = PackedColorArray()
var _textures: Dictionary = {}
var _mask: CanvasTexture


## `size` is the half-width of the icon in pixels (the design spans -1..1).
static func get_icon(design_id: StringName, icon_size: float) -> ItemIcon:
	var key: String = "%s|%d" % [design_id, roundi(icon_size * 10.0)]
	var icon: ItemIcon = _cache.get(key)
	if icon == null:
		icon = ItemIcon.new()
		icon._build(design_id, icon_size)
		_cache[key] = icon
	return icon


## Design id of an item: its `icon` field, or its id.
static func design_of(item: ItemData) -> StringName:
	if item == null:
		return &""
	return item.icon if item.icon != &"" else item.id


## Draws `item` centred at `center` on `canvas`, in the item's colour.
static func draw_item(canvas: CanvasItem, item: ItemData, center: Vector2, icon_size: float,
		alpha: float = 1.0) -> void:
	if item == null:
		return
	get_icon(design_of(item), icon_size).draw(canvas, center, item.color, alpha)


## Colour that blooms when the viewport renders in HDR (NeonGlow), plain
## otherwise, so the hue never clips to white.
static func glow(color: Color, canvas: CanvasItem, boost: float = 1.0) -> Color:
	var viewport: Viewport = canvas.get_viewport()
	if viewport == null or not viewport.use_hdr_2d:
		return color
	return NeonPalette.current().glow(color, NeonPalette.current().glow_energy * boost)


## Draws the icon centred at `center`, baked in `color`.
func draw(canvas: CanvasItem, center: Vector2, color: Color, alpha: float = 1.0) -> void:
	if alpha <= 0.0:
		return
	var key: int = color.to_rgba32()
	var texture: CanvasTexture = _textures.get(key)
	if texture == null:
		texture = _bake(color)
		_textures[key] = texture
	var tint := Color(1.0, 1.0, 1.0, alpha)
	var viewport: Viewport = canvas.get_viewport()
	if viewport != null and viewport.use_hdr_2d:
		tint = Color(HOLOGRAM_GLOW, HOLOGRAM_GLOW, HOLOGRAM_GLOW, alpha)
	canvas.draw_texture_rect(texture, _rect(center), false, tint)


## Flat silhouette in one colour (shadows, holograms switching off).
func draw_flat(canvas: CanvasItem, center: Vector2, color: Color) -> void:
	if _mask == null:
		_mask = _bake(Color.WHITE, true)
	canvas.draw_texture_rect(_mask, _rect(center), false, color)


func _rect(center: Vector2) -> Rect2:
	return Rect2(center - Vector2(size, size), Vector2(size, size) * 2.0)


func _build(design_id: StringName, icon_size: float) -> void:
	design = design_id
	size = icon_size
	var shape: ItemIconShape = ItemIconDesigns.get_shape(design_id)
	texels = clampi(roundi(icon_size * 2.0), MIN_TEXELS, maxi(MAX_TEXELS, shape.max_texels))
	_tints = shape.tints
	for poly: PackedVector2Array in shape.solids:
		solids.append(_scaled(poly))
		fillable.append(poly.size() >= 3 and not Geometry2D.triangulate_polygon(poly).is_empty())
	for poly: PackedVector2Array in shape.lines:
		lines.append(_scaled(poly))
	for poly: PackedVector2Array in shape.details:
		details.append(_scaled(poly))
	for poly: PackedVector2Array in shape.brights:
		brights.append(_scaled(poly))
	for i: int in shape.dots.size():
		dots.append(shape.dots[i] * icon_size)
		dot_sizes.append(shape.dot_sizes[i] * icon_size)
	_rasterise(shape)


func _scaled(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(poly.size())
	for i: int in poly.size():
		out[i] = poly[i] * size
	return out


# --- baking ------------------------------------------------------------------

## Paints the design into the texel grid (unit space, y down), back to front:
## bodies, bright shapes, strokes, dim details, cores.
func _rasterise(shape: ItemIconShape) -> void:
	var n: int = texels
	_paint.resize(n * n)
	_paint.fill(Paint.EMPTY)
	_body.resize(n * n)
	_body.fill(-1)
	_light.resize(n * n)
	_light.fill(0.5)
	_tint.resize(n * n)
	_tint.fill(-1)
	var unit: float = 2.0 / float(n)
	for b: int in shape.solids.size():
		var poly: PackedVector2Array = shape.solids[b]
		if poly.size() < 3:
			continue
		var box: Rect2 = _bounds(poly)
		var middle: Vector2 = box.get_center()
		var reach: float = maxf(box.size.length() * 0.5, 0.001)
		_fill(poly, func(k: int, p: Vector2) -> void:
			_paint[k] = Paint.BODY
			_body[k] = b
			_tint[k] = shape.solid_tints[b]
			var lit: float = (p - middle).dot(Vector2(-0.7071, -0.7071)) / reach
			_light[k] = clampf(0.5 + 0.55 * lit, 0.0, 1.0))
	for i: int in shape.brights.size():
		if shape.brights[i].size() >= 3:
			_fill(shape.brights[i], func(k: int, _p: Vector2) -> void:
				_paint[k] = Paint.BRIGHT
				_tint[k] = shape.bright_tints[i])
	for i: int in shape.lines.size():
		_stroke(shape.lines[i], unit * 0.75, Paint.LINE, shape.line_tints[i])
	for i: int in shape.details.size():
		_stroke(shape.details[i], unit * 0.5, Paint.DETAIL, shape.detail_tints[i])
	for i: int in shape.dots.size():
		var r: float = maxf(shape.dot_sizes[i], unit * 0.75)
		_disc(shape.dots[i], r, Paint.DOT, shape.dot_tints[i])
		if r * 0.5 >= unit * 0.5:
			_disc(shape.dots[i], r * 0.5, Paint.CORE, shape.dot_tints[i])


## Calls `paint(index, point)` for every texel whose centre is inside `poly`.
func _fill(poly: PackedVector2Array, paint: Callable) -> void:
	var box: Rect2 = _bounds(poly)
	var n: int = texels
	var unit: float = 2.0 / float(n)
	var x0: int = clampi(floori((box.position.x + 1.0) / unit), 0, n - 1)
	var x1: int = clampi(ceili((box.end.x + 1.0) / unit), 0, n - 1)
	var y0: int = clampi(floori((box.position.y + 1.0) / unit), 0, n - 1)
	var y1: int = clampi(ceili((box.end.y + 1.0) / unit), 0, n - 1)
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
			var p := Vector2(-1.0 + (x + 0.5) * unit, -1.0 + (y + 0.5) * unit)
			if Geometry2D.is_point_in_polygon(p, poly):
				paint.call(y * n + x, p)


func _stroke(poly: PackedVector2Array, half_width: float, paint: int, tint: int) -> void:
	var n: int = texels
	var unit: float = 2.0 / float(n)
	for s: int in poly.size() - 1:
		var a: Vector2 = poly[s]
		var b: Vector2 = poly[s + 1]
		var x0: int = clampi(floori((minf(a.x, b.x) - half_width + 1.0) / unit), 0, n - 1)
		var x1: int = clampi(ceili((maxf(a.x, b.x) + half_width + 1.0) / unit), 0, n - 1)
		var y0: int = clampi(floori((minf(a.y, b.y) - half_width + 1.0) / unit), 0, n - 1)
		var y1: int = clampi(ceili((maxf(a.y, b.y) + half_width + 1.0) / unit), 0, n - 1)
		for y: int in range(y0, y1 + 1):
			for x: int in range(x0, x1 + 1):
				var p := Vector2(-1.0 + (x + 0.5) * unit, -1.0 + (y + 0.5) * unit)
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) <= half_width:
					_paint[y * n + x] = paint
					_tint[y * n + x] = tint


func _disc(center: Vector2, radius: float, paint: int, tint: int) -> void:
	var n: int = texels
	var unit: float = 2.0 / float(n)
	for y: int in range(clampi(floori((center.y - radius + 1.0) / unit), 0, n - 1),
			clampi(ceili((center.y + radius + 1.0) / unit), 0, n - 1) + 1):
		for x: int in range(clampi(floori((center.x - radius + 1.0) / unit), 0, n - 1),
				clampi(ceili((center.x + radius + 1.0) / unit), 0, n - 1) + 1):
			var p := Vector2(-1.0 + (x + 0.5) * unit, -1.0 + (y + 0.5) * unit)
			if p.distance_to(center) <= radius:
				_paint[y * n + x] = paint
				_tint[y * n + x] = tint


## The texel grid in `color`: bodies shaded with the ramp (lit edge top-left,
## shadow edge bottom-right, dithered middle), bright parts near white, a dark
## outline around everything. `mask` = plain white silhouette.
func _bake(color: Color, mask: bool = false) -> CanvasTexture:
	var n: int = texels
	var item_ramp: PackedColorArray = PixelDesigns.ramp_for(color)
	var tint_ramps: Array[PackedColorArray] = []
	for tint: Color in _tints:
		tint_ramps.append(PixelDesigns.ramp_for(tint, 1.0, 0.5 if tint.v < DARK_TINT else 1.0))
	var outline: Color = item_ramp[0].darkened(0.6)
	var image := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y: int in n:
		for x: int in n:
			var k: int = y * n + x
			var paint: int = _paint[k]
			var ramp: PackedColorArray = item_ramp if _tint[k] < 0 else tint_ramps[_tint[k]]
			var pixel := Color(0.0, 0.0, 0.0, 0.0)
			if paint == Paint.EMPTY:
				if _filled(x - 1, y) or _filled(x + 1, y) or _filled(x, y - 1) or _filled(x, y + 1):
					pixel = outline
			elif paint == Paint.BODY:
				var b: int = _body[k]
				if _body_at(x - 1, y) != b or _body_at(x, y - 1) != b:
					pixel = ramp[4]
				elif _body_at(x + 1, y) != b or _body_at(x, y + 1) != b:
					pixel = ramp[1]
				else:
					var dither: float = (float(_BAYER[(y % 4) * 4 + x % 4]) / 16.0 - 0.47) * 0.7
					pixel = ramp[clampi(roundi(1.0 + _light[k] * 2.0 + dither), 1, 3)]
			elif paint == Paint.BRIGHT or paint == Paint.DOT:
				pixel = ramp[5]
			elif paint == Paint.LINE:
				pixel = ramp[4]
			elif paint == Paint.DETAIL:
				pixel = ramp[0] if _body[k] >= 0 else ramp[3]
			elif paint == Paint.CORE:
				pixel = Color.WHITE
			if mask and pixel.a > 0.0:
				pixel = Color.WHITE
			image.set_pixel(x, y, pixel)
	var texture := CanvasTexture.new()
	texture.diffuse_texture = ImageTexture.create_from_image(image)
	texture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return texture


func _filled(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= texels or y >= texels:
		return false
	return _paint[y * texels + x] != Paint.EMPTY


## Body under texel (x, y), or -1 when it is empty or outside the grid. Bright
## parts and strokes count as their own surface, so a body gets an edge there.
func _body_at(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= texels or y >= texels:
		return -1
	var k: int = y * texels + x
	return _body[k] if _paint[k] == Paint.BODY or _paint[k] == Paint.DETAIL else -2


static func _bounds(poly: PackedVector2Array) -> Rect2:
	var box := Rect2(poly[0], Vector2.ZERO)
	for p: Vector2 in poly:
		box = box.expand(p)
	return box
