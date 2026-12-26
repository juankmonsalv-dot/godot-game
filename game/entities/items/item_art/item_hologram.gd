class_name ItemHologram
extends RefCounted
## An item as a hologram for its card (choice screen, shop): a 96×96 picture in
## one light colour, with a soft halo. The arena, the HUD and the pause menu
## keep the pixel art of ItemIcon.
##     ItemHologram.draw_item(self, item, Vector2.ZERO, 90.0, time)   # inside _draw()
##
## Pictures: DIR/<design id>.png, made by tools/item_holograms/. An item
## without one falls back to its ItemIcon.

const DIR: String = "res://assets/textures/items"
## The halo is baked on a grid this much wider than the picture...
const HALO_PAD: float = 0.25
## ...and at most this small (texels per side): smooth scaling does the blur.
const HALO_TEXELS: int = 20
const HALO_ALPHA: float = 0.7
## Light swings by this share, like a projector.
const FLICKER: float = 0.06

static var _cache: Dictionary = {}

var _body: CanvasTexture
var _halo: CanvasTexture


static func has_hologram(design_id: StringName) -> bool:
	return ResourceLoader.exists("%s/%s.png" % [DIR, design_id])


## The hologram of a design, or null when it has no picture.
static func get_hologram(design_id: StringName) -> ItemHologram:
	var hologram: ItemHologram = _cache.get(design_id)
	if hologram == null and has_hologram(design_id):
		hologram = ItemHologram.new()
		hologram._build(load("%s/%s.png" % [DIR, design_id]) as Texture2D)
		_cache[design_id] = hologram
	return hologram


## Draws `item` centred at `center`; `half` is half the side of the picture.
static func draw_item(canvas: CanvasItem, item: ItemData, center: Vector2, half: float, time: float = 0.0,
		alpha: float = 1.0) -> void:
	if item == null:
		return
	var hologram: ItemHologram = get_hologram(ItemIcon.design_of(item))
	if hologram == null:
		ItemIcon.draw_item(canvas, item, center, half * 0.8, alpha)
		return
	hologram.draw(canvas, center, half, time, alpha)


func draw(canvas: CanvasItem, center: Vector2, half: float, time: float = 0.0, alpha: float = 1.0) -> void:
	var light: float = 1.0 - FLICKER * (0.5 + 0.5 * sin(time * 9.0) * sin(time * 2.3))
	var side := Vector2(half, half)
	var halo: Vector2 = side * (1.0 + HALO_PAD * 2.0)
	canvas.draw_texture_rect(_halo, Rect2(center - halo, halo * 2.0), false, Color(1.0, 1.0, 1.0, HALO_ALPHA * light * alpha))
	canvas.draw_texture_rect(_body, Rect2(center - side, side * 2.0), false, Color(1.0, 1.0, 1.0, light * alpha))


func _build(texture: Texture2D) -> void:
	_body = CanvasTexture.new()
	_body.diffuse_texture = texture
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var pad: int = roundi(image.get_width() * HALO_PAD)
	var wide := Image.create(image.get_width() + pad * 2, image.get_height() + pad * 2, false, Image.FORMAT_RGBA8)
	wide.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(pad, pad))
	wide.fix_alpha_edges()  # empty texels take the light's colour, not black
	# Halving averages every texel, so the halo is even and centred.
	while wide.get_width() > HALO_TEXELS:
		wide.shrink_x2()
	_halo = CanvasTexture.new()
	_halo.diffuse_texture = ImageTexture.create_from_image(wide)
	_halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
