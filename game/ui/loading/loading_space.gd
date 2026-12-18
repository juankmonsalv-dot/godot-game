class_name LoadingSpace
extends Control
## Backdrop of the loading screen: dark space with blocky stars drifting down (snapped to a
## pixel grid like the game's art) and the segmented progress bar under `bar_anchor`.

const PIXEL: float = 4.0
const STAR_COUNT: int = 90
const SEGMENTS: int = 24
const BAR_WIDTH: float = 576.0
const BAR_HEIGHT: float = 20.0

var progress: float = 0.0:
	set(value):
		progress = value
		queue_redraw()
## The bar is drawn centered on this control (a spacer in the screen's text column).
var bar_anchor: Control

var _stars: PackedVector3Array = PackedVector3Array()  # x, y in 0..1, z = speed / size layer
var _palette: NeonPalette


func _ready() -> void:
	_palette = NeonPalette.current()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in STAR_COUNT:
		_stars.append(Vector3(rng.randf(), rng.randf(), float(rng.randi_range(1, 3))))


func _process(delta: float) -> void:
	for i: int in _stars.size():
		var star: Vector3 = _stars[i]
		star.y = fposmod(star.y + delta * 0.03 * star.z, 1.0)
		_stars[i] = star
	queue_redraw()


func _draw() -> void:
	var view: Vector2 = size
	draw_rect(Rect2(Vector2.ZERO, view), _palette.background)
	for star: Vector3 in _stars:
		var at: Vector2 = (Vector2(star.x, star.y) * view / PIXEL).floor() * PIXEL
		var side: float = PIXEL * (1.0 if star.z < 3.0 else 2.0)
		draw_rect(Rect2(at, Vector2(side, side)), Color(_palette.text, 0.25 + 0.2 * star.z))
	if bar_anchor != null and bar_anchor.is_visible_in_tree():
		var anchor: Rect2 = bar_anchor.get_global_rect()
		var origin := Vector2(anchor.get_center().x - BAR_WIDTH * 0.5, anchor.get_center().y - BAR_HEIGHT * 0.5)
		draw_bar(self, Rect2(origin.round(), Vector2(BAR_WIDTH, BAR_HEIGHT)), progress, _palette)


## A pixel bar: SEGMENTS blocks inside a 1-block frame; lit blocks in the primary colour,
## the next one blinking in the secondary colour while it fills.
static func draw_bar(canvas: CanvasItem, rect: Rect2, value: float, palette: NeonPalette) -> void:
	canvas.draw_rect(rect.grow(PIXEL), Color(palette.primary, 0.9), false, PIXEL)
	var gap: float = PIXEL
	var block: float = (rect.size.x - gap * (SEGMENTS - 1)) / SEGMENTS
	var lit: float = value * SEGMENTS
	for i: int in SEGMENTS:
		var cell := Rect2(rect.position + Vector2(i * (block + gap), 0.0), Vector2(block, rect.size.y))
		var color: Color = Color(palette.primary, 0.12)
		if i < floori(lit):
			color = palette.primary
		elif i == floori(lit) and lit < SEGMENTS:
			color = Color(palette.secondary, 0.35 + 0.65 * (lit - floorf(lit)))
		canvas.draw_rect(cell, color)
