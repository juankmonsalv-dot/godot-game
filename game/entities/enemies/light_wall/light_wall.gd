class_name LightWall
extends Node2D
## Look of the Order's wall of light (custodians): two pylons slide out from the middle and hold
## a row of hexagonal panels between them. Only the look: EnemyZone owns the collision and times.
##
## - Warning: thin beam and hollow cells that light up from the pylons to the middle. The wall
##   closes when they meet.
## - Working: solid panels, a wave of light running through them, ripples where bullets hit.
## - Ending: the panels blink out from the middle to the pylons.
##
## Everything comes from one small atlas (tools/enemy_sprites/export_light_wall.py), so the
## whole wall is a single batch and needs no shader or particles.

const ATLAS: Texture2D = preload("res://entities/enemies/light_wall/light_wall.png")
const PANEL := Rect2(0, 0, 40, 48)
const RIM := Rect2(40, 0, 40, 48)
const PYLON := Rect2(80, 0, 48, 64)
const HALO := Rect2(128, 0, 8, 96)
const CELL: Vector2 = Vector2(40, 48) * PixelArt.TEXEL
## Share of the warning that the pylons take to reach their place.
const DEPLOY_SHARE: float = 0.35
const FLASH_TIME: float = 0.3
const MAX_RIPPLES: int = 6
const RIPPLE_TIME: float = 0.45
## World units per second.
const RIPPLE_SPEED: float = 260.0

var length: float = 400.0
var color: Color = Color.WHITE
## 0..1 through the warning; 1 = the wall is up.
var warned: float = 0.0
## 1 while it works, down to 0 as it ends.
var fade: float = 1.0

var _age: float = 0.0
## Seconds since the wall closed.
var _up_time: float = 0.0
## Hits still rippling: x = place along the wall, y = age.
var _ripples: PackedVector2Array = []


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_age += delta
	if warned >= 1.0:
		_up_time += delta
	for i: int in range(_ripples.size() - 1, -1, -1):
		_ripples[i].y += delta
		if _ripples[i].y >= RIPPLE_TIME:
			_ripples.remove_at(i)
	queue_redraw()


## A bullet hit the wall at `x` (along it, 0 = middle).
func ripple(x: float) -> void:
	if _ripples.size() >= MAX_RIPPLES:
		_ripples.remove_at(0)
	_ripples.append(Vector2(x, 0.0))


func _draw() -> void:
	var half: float = length * 0.5
	if warned < 1.0:
		_draw_warning(half)
	else:
		_draw_wall(half)


func _draw_warning(half: float) -> void:
	var open: float = ease(minf(warned / DEPLOY_SHARE, 1.0), 0.3)
	# The whole reach is marked from the first frame, before the pylons arrive.
	draw_dashed_line(Vector2(-half, 0.0), Vector2(half, 0.0), Color(color, 0.45 + 0.4 * warned), 2.0, 10.0)
	var charge: float = clampf((warned - DEPLOY_SHARE) / (1.0 - DEPLOY_SHARE), 0.0, 1.0)
	var count: int = _cell_count()
	for i: int in count:
		var x: float = _cell_x(i, count)
		if absf(x) > half * open:
			continue
		var from_pylon: float = 1.0 - absf(x) / half
		var lit: float = clampf((charge - from_pylon) * 8.0, 0.0, 1.0)
		# Hollow until it closes: only the outline, brighter where the charge has passed.
		_blit(RIM, x, CELL * (0.7 + 0.3 * lit), Color(color, 0.28 + 0.5 * lit))
	_draw_pylons(half * open, 1.0)


func _draw_wall(half: float) -> void:
	var flash: float = maxf(0.0, 1.0 - _up_time / FLASH_TIME)
	var breath: float = 0.85 + 0.15 * sin(_age * 5.0)
	draw_texture_rect_region(ATLAS, Rect2(-half, -24.0, length, 48.0), HALO,
			Color(color, (0.5 * breath + 0.4 * flash) * fade))
	# Beam that joins the panels.
	draw_texture_rect_region(ATLAS, Rect2(-half, -9.0, length, 18.0), HALO, Color(color.lightened(0.3), fade))
	var bright: Color = color.lightened(0.12)
	var count: int = _cell_count()
	for i: int in count:
		var x: float = _cell_x(i, count)
		# It ends from the middle to the pylons.
		var alive: float = clampf(fade * 2.0 - 1.0 + absf(x) / half, 0.0, 1.0)
		if alive <= 0.0:
			continue
		# Light running from both pylons to the middle.
		var wave: float = pow(0.5 + 0.5 * sin(absf(x) * 0.045 + _age * 6.0), 4.0)
		var hit: float = _ripple_at(x)
		var glow: float = clampf(0.55 * wave + hit + flash, 0.0, 1.0)
		var cell_size: Vector2 = CELL * (0.6 + 0.4 * alive)
		_blit(PANEL, x, cell_size, Color(bright.lerp(Color.WHITE, glow * 0.6), (0.88 + 0.12 * glow) * alive))
		if glow > 0.08:
			var rim: Color = bright.lerp(Color.WHITE, glow) * (1.0 + 0.7 * glow)
			_blit(RIM, x, cell_size, Color(rim, glow * alive))
	_draw_pylons(half, minf(fade * 2.0, 1.0))


func _draw_pylons(at: float, alpha: float) -> void:
	var size: Vector2 = PYLON.size * PixelArt.TEXEL
	var tint := Color(1.0, 1.0, 1.0, alpha)
	for side: float in [-1.0, 1.0]:
		# Both face the middle.
		draw_set_transform(Vector2(at * side, 0.0), 0.0 if side < 0.0 else PI)
		draw_texture_rect_region(ATLAS, Rect2(-size * 0.5, size), PYLON, tint)
	draw_set_transform(Vector2.ZERO)


func _blit(region: Rect2, x: float, size: Vector2, tint: Color) -> void:
	draw_texture_rect_region(ATLAS, Rect2(Vector2(x, 0.0) - size * 0.5, size), region, tint)


func _ripple_at(x: float) -> float:
	var total: float = 0.0
	for hit: Vector2 in _ripples:
		var front: float = absf(absf(x - hit.x) - hit.y * RIPPLE_SPEED)
		total += maxf(0.0, 1.0 - front / (CELL.x * 1.2)) * (1.0 - hit.y / RIPPLE_TIME)
	return minf(total, 1.0)


func _cell_count() -> int:
	return maxi(1, roundi(length / CELL.x))


func _cell_x(i: int, count: int) -> float:
	return (float(i) + 0.5 - float(count) * 0.5) * CELL.x
