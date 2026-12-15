class_name ShipArt
extends RefCounted
## A ShipDesigns design scaled to one radius, ready to draw in the neon vector
## style: dark fill, glowing outline, thin panel lines, bright cores and
## engine flames. Shared and cached: every enemy of the same kind and size
## uses the same ShipArt, so nothing is rebuilt when a pooled enemy respawns.
##     var art: ShipArt = ShipArt.get_art(&"chaser", 12.0)
##     art.draw(self, color)   # inside _draw()

const FILL_DARKEN: float = 0.88
const FILL_ALPHA: float = 0.92
const HALO_ALPHA: float = 0.18
const ENGINE_COLOR: Color = Color(1.0, 0.75, 0.35)

static var _cache: Dictionary = {}

var design: StringName
var radius: float
## Solid pieces (hull first), and the same pieces as closed loops.
var solids: Array[PackedVector2Array] = []
var loops: Array[PackedVector2Array] = []
var panels: Array[PackedVector2Array] = []
var core_points: PackedVector2Array = PackedVector2Array()
var core_sizes: PackedFloat32Array = PackedFloat32Array()
var engines: PackedVector2Array = PackedVector2Array()
var line_width: float = 2.0


static func get_art(design_id: StringName, size: float) -> ShipArt:
	var key: String = "%s|%d" % [design_id, roundi(size * 10.0)]
	var art: ShipArt = _cache.get(key)
	if art == null:
		art = ShipArt.new()
		art._build(design_id, size)
		_cache[key] = art
	return art


## Colour that blooms: NeonPalette.glow() when the viewport renders in HDR
## (NeonGlow turns it on), plain otherwise, so the hue never clips to white.
static func glow(color: Color, canvas: CanvasItem, boost: float = 1.0) -> Color:
	if not is_hdr(canvas):
		return color
	var palette: NeonPalette = NeonPalette.current()
	return palette.glow(color, palette.glow_energy * boost)


static func is_hdr(canvas: CanvasItem) -> bool:
	var viewport: Viewport = canvas.get_viewport()
	return viewport != null and viewport.use_hdr_2d


func _build(design_id: StringName, size: float) -> void:
	design = design_id
	radius = size
	var shape: Dictionary = ShipDesigns.get_shape(design_id)
	solids = ShipDesigns.solids(design_id, size)
	for poly: PackedVector2Array in solids:
		loops.append(ShipDesigns.closed(poly))
	for line: PackedVector2Array in shape["panels"]:
		panels.append(ShipDesigns.scaled(line, size))
	for core: Array in shape["cores"]:
		core_points.append(core[0] * size)
		core_sizes.append(maxf(core[1] * size, 1.5))
	for engine: Vector2 in shape["engines"]:
		engines.append(engine * size)
	line_width = clampf(size * 0.11, 1.5, 4.0)


## Draws the whole ship on `canvas` (call from its _draw). `alpha` fades it
## (ghosts, mines about to vanish); `core_color`, if not transparent, replaces
## the colour of the glowing cores (charging, hot, linked...).
func draw(canvas: CanvasItem, color: Color, alpha: float = 1.0, core_color: Color = Color.TRANSPARENT) -> void:
	var fill := Color(color.darkened(FILL_DARKEN), FILL_ALPHA * alpha)
	for poly: PackedVector2Array in solids:
		canvas.draw_colored_polygon(poly, fill)
	draw_outline(canvas, color, alpha)
	var panel_color: Color = glow(Color(color, alpha), canvas, 0.55)
	for line: PackedVector2Array in panels:
		canvas.draw_polyline(line, panel_color, line_width * 0.5)
	var core: Color = color if core_color.a == 0.0 else core_color
	draw_cores(canvas, Color(core, alpha))
	draw_engines(canvas, alpha)


## Outline only (halo + bright line), e.g. for variant marks in another colour.
func draw_outline(canvas: CanvasItem, color: Color, alpha: float = 1.0, width_scale: float = 1.0) -> void:
	# With HDR the bloom makes the halo; without it, a soft wide line fakes it.
	var fake_halo: bool = not is_hdr(canvas)
	var halo := Color(color, HALO_ALPHA * alpha)
	var line: Color = glow(Color(color, alpha), canvas)
	for loop: PackedVector2Array in loops:
		if fake_halo:
			canvas.draw_polyline(loop, halo, line_width * 3.0 * width_scale)
		canvas.draw_polyline(loop, line, line_width * width_scale)


func draw_cores(canvas: CanvasItem, color: Color) -> void:
	var bright: Color = glow(color, canvas, 0.7)
	var center: Color = glow(Color(1.0, 1.0, 1.0, color.a), canvas, 0.6)
	for i: int in core_points.size():
		canvas.draw_circle(core_points[i], core_sizes[i], bright)
		canvas.draw_circle(core_points[i], core_sizes[i] * 0.5, center)


func draw_engines(canvas: CanvasItem, alpha: float = 1.0) -> void:
	var flame_color: Color = glow(Color(ENGINE_COLOR, alpha), canvas, 0.8)
	var flame: float = radius * 0.55
	var half: float = radius * 0.1
	for at: Vector2 in engines:
		canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -half), at + Vector2(-flame, 0.0),
				at + Vector2(0.0, half)]), flame_color)
