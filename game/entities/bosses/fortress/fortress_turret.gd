class_name FortressTurret
extends BossPart
## One turret of the fortress: a hexagon with a barrel that tracks its aim
## and glows white while charging. Also used for the core (with `is_core`),
## which shows a rotating shield while the turrets live.

const SIDES: int = 6

var is_core: bool = false
var charging: bool = false
## Barrel direction, global angle (the part itself never rotates).
var aim_angle: float = 0.0

var _age: float = 0.0

## Sprite tints (above 1 = it glows): white flash when hit, bright while charging.
const HIT_FLASH := Color(2.6, 2.6, 2.6)
const CHARGE_GLOW := Color(1.5, 1.5, 1.5)


func _process(delta: float) -> void:
	if not is_active:
		return  # Destroyed or not out yet: nothing to animate.
	_age += delta
	queue_redraw()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _draw() -> void:
	# Pixel art sprites (PixelDesigns.turret_base / turret_barrel); glow only for the effects.
	var tint: Color = HIT_FLASH if is_flashing() and not shielded else (CHARGE_GLOW if charging else Color.WHITE)
	draw_circle(Vector2.ZERO, radius * 1.3, Color(color, 0.08 + (0.22 if charging else 0.0)))
	var barrel_length: float = 0.9 if is_core else 1.45
	var barrel_width: float = 0.25 if is_core else 0.4
	var key: String = "%s|%s" % [color.to_html(), is_core]
	var barrel: Dictionary = PixelDesigns.turret_barrel(color, barrel_length, barrel_width)
	PixelShipArt.get_custom("turret_barrel|" + key, barrel, radius * float(barrel.span), PixelArt.ENEMY_EDGE).draw_at(self, Vector2.ZERO, aim_angle, tint)
	var base: Dictionary = PixelDesigns.turret_base(color, is_core)
	PixelShipArt.get_custom("turret_base|" + key, base, radius * float(base.span), PixelArt.ENEMY_EDGE) \
			.draw_at(self, Vector2.ZERO, _age * (0.6 if is_core else 0.0), tint)
	var heart_size: float = radius * (0.3 if not is_core else 0.38)
	draw_circle(Vector2.ZERO, heart_size * 0.45, ShipArt.glow(Color.WHITE if charging else color, self, 0.6))
	if charging:
		draw_arc(Vector2.ZERO, radius * 1.4, 0.0, TAU, 32, ShipArt.glow(Color(1.0, 1.0, 1.0, 0.85), self), 3.0)
	if shielded:
		var shield: Color = Color(0.55, 0.9, 1.0, 0.95 if is_flashing() else 0.55)
		var points: PackedVector2Array = _polygon(radius * 1.55, -_age * 0.8)
		points.append(points[0])
		draw_polyline(points, ShipArt.glow(shield, self, 0.75), 4.0 if is_flashing() else 3.0)


func _polygon(size: float, spin: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in SIDES:
		points.append(Vector2.from_angle(spin + TAU * float(i) / float(SIDES)) * size)
	return points
