class_name ItemIcon
extends RefCounted
## An item's icon (ItemIconDesigns) scaled to one size and drawn in the neon
## vector style: dark fill, glowing outline, dim detail lines, bright cores.
## Shared and cached per design and size, so drawing it every frame is cheap.
##     ItemIcon.draw_item(self, item, Vector2.ZERO, 24.0)          # inside _draw()
##     ItemIcon.get_icon(&"twin_barrel", 24.0).draw(self, Vector2.ZERO, color)
## Use draw_set_transform() on the canvas to scale or squash it for animations.

const FILL_DARKEN: float = 0.86
const FILL_ALPHA: float = 0.94
const HALO_ALPHA: float = 0.12
## How much each part blooms (1 = NeonPalette.glow_energy). Icons are small
## and dense, so they glow less than ships or they turn into blobs.
const LINE_GLOW: float = 0.5
const BRIGHT_GLOW: float = 0.62
const DETAIL_GLOW: float = 0.3

static var _cache: Dictionary = {}

var design: StringName
var size: float
var solids: Array[PackedVector2Array] = []
var loops: Array[PackedVector2Array] = []
var lines: Array[PackedVector2Array] = []
var details: Array[PackedVector2Array] = []
var brights: Array[PackedVector2Array] = []
## Polygons Godot can fill (a self-crossing one only gets its outline).
var fillable: Array[bool] = []
var brights_fillable: Array[bool] = []
var dots: PackedVector2Array = PackedVector2Array()
var dot_sizes: PackedFloat32Array = PackedFloat32Array()
var line_width: float = 2.0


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


func _build(design_id: StringName, icon_size: float) -> void:
	design = design_id
	size = icon_size
	var shape: ItemIconShape = ItemIconDesigns.get_shape(design_id)
	for poly: PackedVector2Array in shape.solids:
		var scaled: PackedVector2Array = _scaled(poly)
		solids.append(scaled)
		fillable.append(_can_fill(scaled))
		var loop: PackedVector2Array = scaled.duplicate()
		loop.append(scaled[0])
		loops.append(loop)
	for poly: PackedVector2Array in shape.lines:
		lines.append(_scaled(poly))
	for poly: PackedVector2Array in shape.details:
		details.append(_scaled(poly))
	for poly: PackedVector2Array in shape.brights:
		var scaled: PackedVector2Array = _scaled(poly)
		brights.append(scaled)
		brights_fillable.append(_can_fill(scaled))
	for i: int in shape.dots.size():
		dots.append(shape.dots[i] * icon_size)
		dot_sizes.append(maxf(shape.dot_sizes[i] * icon_size, 1.2))
	line_width = clampf(icon_size * 0.075, 1.2, 4.0)


## Draws the icon centred at `center`. Order: bodies (dark fill + glowing
## outline, later ones cover earlier ones), bright shapes, strokes, dim
## details, cores on top.
func draw(canvas: CanvasItem, center: Vector2, color: Color, alpha: float = 1.0) -> void:
	if alpha <= 0.0:
		return
	var offset: bool = center != Vector2.ZERO
	var fill := Color(color.darkened(FILL_DARKEN), FILL_ALPHA * alpha)
	var halo := Color(color, HALO_ALPHA * alpha)
	var bright: Color = glow(Color(color, alpha), canvas, LINE_GLOW)
	var hot: Color = glow(Color(color.lerp(Color.WHITE, 0.3), alpha * 0.95), canvas, BRIGHT_GLOW)
	var dim: Color = glow(Color(color, 0.75 * alpha), canvas, DETAIL_GLOW)
	for i: int in solids.size():
		if fillable[i]:
			_polygon(canvas, solids[i], center, offset, fill)
		_polyline(canvas, loops[i], center, offset, halo, line_width * 2.4)
		_polyline(canvas, loops[i], center, offset, bright, line_width)
	for i: int in brights.size():
		if brights_fillable[i]:
			_polygon(canvas, brights[i], center, offset, hot)
	for poly: PackedVector2Array in lines:
		_polyline(canvas, poly, center, offset, halo, line_width * 2.4)
		_polyline(canvas, poly, center, offset, bright, line_width)
	for poly: PackedVector2Array in details:
		_polyline(canvas, poly, center, offset, dim, line_width * 0.55)
	var core_white: Color = glow(Color(1.0, 1.0, 1.0, alpha), canvas, BRIGHT_GLOW)
	for i: int in dots.size():
		canvas.draw_circle(center + dots[i], dot_sizes[i], hot)
		canvas.draw_circle(center + dots[i], dot_sizes[i] * 0.5, core_white)


## Flat silhouette in one colour (shadows, holograms switching off).
func draw_flat(canvas: CanvasItem, center: Vector2, color: Color) -> void:
	var offset: bool = center != Vector2.ZERO
	for i: int in brights.size():
		if brights_fillable[i]:
			_polygon(canvas, brights[i], center, offset, color)
	for i: int in solids.size():
		if fillable[i]:
			_polygon(canvas, solids[i], center, offset, color)
	for poly: PackedVector2Array in lines:
		_polyline(canvas, poly, center, offset, color, line_width)


static func _can_fill(poly: PackedVector2Array) -> bool:
	return poly.size() >= 3 and not Geometry2D.triangulate_polygon(poly).is_empty()


func _scaled(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(poly.size())
	for i: int in poly.size():
		out[i] = poly[i] * size
	return out


func _polygon(canvas: CanvasItem, poly: PackedVector2Array, center: Vector2, offset: bool, color: Color) -> void:
	canvas.draw_colored_polygon(_moved(poly, center) if offset else poly, color)


func _polyline(canvas: CanvasItem, poly: PackedVector2Array, center: Vector2, offset: bool, color: Color,
		width: float) -> void:
	if poly.size() < 2:
		return
	canvas.draw_polyline(_moved(poly, center) if offset else poly, color, width, true)


func _moved(poly: PackedVector2Array, center: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(poly.size())
	for i: int in poly.size():
		out[i] = poly[i] + center
	return out
