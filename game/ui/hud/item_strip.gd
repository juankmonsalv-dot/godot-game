class_name ItemStrip
extends Control
## The run's items as a row of small neon icons, each in its rarity mount
## (ItemFrame), wrapping to a new row when full. A freshly added item pops in
## with its rarity's flash. Drawn in one _draw, redrawn only when it changes.
## An icon takes ~17 draw calls, every frame: on the web and on phones the finished row is kept
## as a picture (one draw call) and only painted again when it changes.

const ICON_SIZE: float = 12.0
const SLOT: float = 42.0
const POP_TIME: float = 0.6
## Room around the picture for mounts that stick out of their slot.
const PICTURE_MARGIN: float = 8.0

var _items: Array[ItemData] = []
var _doubled: Array[bool] = []
var _font: Font
var _pop_index: int = -1
var _pop_time: float = 0.0
## Null = drawn directly.
var _picture: SubViewport
var _picture_ink: Node2D
var _picture_view: TextureRect


func _ready() -> void:
	_font = NeonUi.PIXEL_FONT
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	if PerformanceProfile.is_light() or OS.has_feature("web"):
		_build_picture()


## Shows `items`; `doubled` marks the ones the Duplicador doubled. When the
## list grew by one, the new item pops in.
func set_items(items: Array[ItemData], doubled: Array[bool] = []) -> void:
	var grew: bool = items.size() == _items.size() + 1
	_items = items.duplicate()
	_doubled = doubled.duplicate()
	_doubled.resize(_items.size())
	if grew:
		_pop_index = _items.size() - 1
		_pop_time = 0.0
		set_process(true)
	_update_minimum_size()
	_refresh()


func _process(delta: float) -> void:
	_pop_time += delta
	if _pop_time >= POP_TIME:
		_pop_index = -1
		set_process(false)
	_refresh()


func _columns() -> int:
	return maxi(1, floori(maxf(size.x, custom_minimum_size.x) / SLOT))


func _update_minimum_size() -> void:
	var rows: int = ceili(float(_items.size()) / _columns()) if not _items.is_empty() else 0
	custom_minimum_size.y = rows * SLOT


func _build_picture() -> void:
	_picture = SubViewport.new()
	_picture.transparent_bg = true
	_picture.disable_3d = true
	_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_picture)
	_picture_ink = Node2D.new()
	_picture_ink.draw.connect(func() -> void: _draw_items(_picture_ink))
	_picture.add_child(_picture_ink)
	_picture_view = TextureRect.new()
	_picture_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_picture_view.texture = _picture.get_texture()
	# What a transparent viewport holds is already multiplied by its alpha.
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_picture_view.material = blend
	add_child(_picture_view)
	resized.connect(_refresh)
	get_viewport().size_changed.connect(_refresh)


## The pop spreads outside the row, so while it lasts the row is drawn directly.
func _refresh() -> void:
	queue_redraw()
	if _picture == null:
		return
	_picture_view.visible = _pop_index < 0 and not _items.is_empty()
	if not _picture_view.visible:
		return
	var area := Vector2(size.x, custom_minimum_size.y) + Vector2.ONE * PICTURE_MARGIN * 2.0
	var pixels: float = maxf(0.1, get_screen_transform().get_scale().x)
	_picture.size = Vector2i((area * pixels).ceil()).clamp(Vector2i.ONE * 2, Vector2i.ONE * 4096)
	_picture_ink.scale = Vector2.ONE * pixels
	_picture_ink.position = Vector2.ONE * PICTURE_MARGIN * pixels
	_picture_ink.queue_redraw()
	_picture_view.position = -Vector2.ONE * PICTURE_MARGIN
	_picture_view.size = Vector2(_picture.size) / pixels
	_picture.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw() -> void:
	if _picture == null or not _picture_view.visible:
		_draw_items(self)


func _draw_items(canvas: CanvasItem) -> void:
	var columns: int = _columns()
	for i: int in _items.size():
		var item: ItemData = _items[i]
		var center := Vector2((i % columns + 0.5) * SLOT, (i / columns + 0.5) * SLOT)
		var scale: float = 1.0
		if i == _pop_index:
			var t: float = clampf(_pop_time / POP_TIME, 0.0, 1.0)
			scale = 1.0 + (1.0 - t) * (0.6 + 0.2 * item.rarity)
			var ring := Color(item.get_rarity_color(), 1.0 - t)
			canvas.draw_arc(center, ICON_SIZE * (1.4 + t * (2.0 + item.rarity)), 0.0, TAU, 28, ring, 2.0, true)
		canvas.draw_set_transform(center, 0.0, Vector2(scale, scale))
		ItemFrame.draw_slot(canvas, Vector2.ZERO, ICON_SIZE * 1.3, item.rarity, 0.0, 1.0, 1.0, false)
		if item.is_cursed():
			ItemFrame.draw_curse(canvas, Vector2.ZERO, ICON_SIZE * 1.3, 0.0)
		ItemIcon.draw_item(canvas, item, Vector2.ZERO, ICON_SIZE)
		canvas.draw_set_transform(Vector2.ZERO)
		if i < _doubled.size() and _doubled[i]:
			canvas.draw_string(_font, center + Vector2(4.0, SLOT * 0.5 - 2.0), "×2", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12,
					item.get_rarity_color())
