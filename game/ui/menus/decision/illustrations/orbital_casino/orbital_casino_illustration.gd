extends DecisionIllustration
## Orbital casino: a hollow asteroid with a neon CASINO sign, a ring of pink
## lights turning around it, plasma chips floating by and a slot machine
## hologram that spins (and stops on three stars when you choose).

const RING_RX: float = 330.0
const RING_RY: float = 78.0
const RING_TILT: float = -0.18
const ROCK_CENTER: Vector2 = Vector2(0.0, -40.0)

var _rock: PackedVector2Array = PackedVector2Array()
var _craters: Array[Vector3] = []
## Chips: orbit angle offset, orbit radius, height, color index.
var _chips: Array[Vector4] = []


func _build() -> void:
	for i: int in 28:
		var angle: float = i * TAU / 28.0
		_rock.append(ROCK_CENTER + Vector2.from_angle(angle) * rng.randf_range(150.0, 185.0) * Vector2(1.1, 1.0))
	for i: int in 6:
		_craters.append(Vector3(rng.randf_range(-120, 120), rng.randf_range(-20, 90), rng.randf_range(10, 24)))
	for i: int in 7:
		_chips.append(Vector4(i * TAU / 7.0, rng.randf_range(250, 400), rng.randf_range(-260, 280), i % 3))
	var coins: CPUParticles2D = add_particles(front_stage, ROCK_CENTER + Vector2(0, 60), 30, 2.2, Color(gold, 0.9))
	coins.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	coins.emission_sphere_radius = 30.0
	coins.direction = Vector2.UP
	coins.spread = 70.0
	coins.initial_velocity_min = 60.0
	coins.initial_velocity_max = 140.0
	coins.gravity = Vector2(0, 90)


func _draw_scene() -> void:
	_draw_chips(true)
	_draw_ring(PI, TAU, 0.35)
	_draw_rock()
	_draw_ring(0.0, PI, 1.0)
	_draw_chips(false)
	_draw_slots(Vector2(0.0, 300.0))


func _draw_rock() -> void:
	neon_shape(_rock, Color(accent, 0.55), 2.5, Color(0.06, 0.03, 0.08))
	for crater: Vector3 in _craters:
		glow_line(arc_points(ROCK_CENTER + Vector2(crater.x, crater.y), crater.z, crater.z * 0.7, PI * 0.1, PI * 1.1), Color(accent, 0.25), 1.5)
	# The hollow entrance, lit from inside, with tiny windows.
	var door := ROCK_CENTER + Vector2(0.0, 40.0)
	draw_circle(door, 70.0, Color(accent, 0.12))
	var mouth: PackedVector2Array = arc_points(door, 62.0, 44.0)
	neon_shape(mouth, accent, 3.0, Color(accent, 0.2 + 0.1 * sin(time * 3.0)))
	for i: int in 7:
		var on: bool = fposmod(time * 4.0 + i * 1.7, 3.0) < 2.0
		draw_rect(Rect2(door + Vector2(-48.0 + i * 14.0, -6.0), Vector2(8, 10)), Color(gold, 0.85 if on else 0.2))
	# Sign: letters flicker on their own.
	var word: String = "CASINO"
	for i: int in word.length():
		var alpha: float = 1.0 if flicker(float(i), 6.0) < 0.92 else 0.15
		text(ROCK_CENTER + Vector2(-100.0 + i * 40.0, -75.0), word[i], 46, Color(accent.lerp(Color.WHITE, 0.15), alpha), HORIZONTAL_ALIGNMENT_CENTER, 60.0)


## Half of the light ring: the back half (dim) before the rock, the front after.
func _draw_ring(from: float, to: float, strength: float) -> void:
	glow_line(arc_points(ROCK_CENTER, RING_RX, RING_RY, from, to, RING_TILT, 48), Color(accent, 0.6 * strength), 4.0)
	glow_line(arc_points(ROCK_CENTER, RING_RX + 22.0, RING_RY + 8.0, from, to, RING_TILT, 48), Color(accent, 0.25 * strength), 2.0)
	var lights: int = 40
	for i: int in lights:
		var angle: float = fposmod(i * TAU / lights + time * 0.4, TAU)
		if angle < from or angle >= to:
			continue
		var pos: Vector2 = ROCK_CENTER + Vector2(cos(angle) * RING_RX, sin(angle) * RING_RY).rotated(RING_TILT)
		var color: Color = gold if i % 2 == 0 else accent
		var on: float = 0.5 + 0.5 * sin(time * 6.0 + i)
		glow_dot(pos, 3.5, Color(color, (0.4 + 0.6 * on) * strength))


func _draw_chips(behind: bool) -> void:
	var colors: Array[Color] = [accent, primary, gold]
	for chip: Vector4 in _chips:
		var angle: float = chip.x + time * 0.25
		var in_back: bool = sin(angle) < 0.0
		if in_back != behind:
			continue
		var pos := Vector2(cos(angle) * chip.y, chip.z + sin(time + chip.x) * 12.0)
		var flip: float = absf(cos(time * 1.5 + chip.x))
		var color: Color = Color(colors[int(chip.w)], 0.5 if behind else 1.0)
		push(pos, 0.0, Vector2(maxf(flip, 0.15), 1.0))
		draw_circle(Vector2.ZERO, 20.0, Color(color, 0.25))
		glow_line(arc_points(Vector2.ZERO, 20.0, 20.0), color, 2.5)
		for k: int in 6:
			var a: float = k * TAU / 6.0
			draw_line(Vector2.from_angle(a) * 12.0, Vector2.from_angle(a) * 20.0, color, 4.0)
		pop()


func _draw_slots(center: Vector2) -> void:
	var frame := PackedVector2Array([center + Vector2(-150, -50), center + Vector2(150, -50), center + Vector2(150, 50), center + Vector2(-150, 50)])
	neon_shape(frame, Color(accent, 0.9), 3.0, Color(accent, 0.08))
	var stopped: bool = reaction > 0.0
	for i: int in 3:
		var slot: Vector2 = center + Vector2(-95.0 + i * 95.0, 0.0)
		draw_rect(Rect2(slot - Vector2(38, 38), Vector2(76, 76)), Color(ink, 0.8))
		glow_line(PackedVector2Array([slot + Vector2(-38, -38), slot + Vector2(38, -38), slot + Vector2(38, 38), slot + Vector2(-38, 38)]), Color(accent, 0.6), 1.5, true)
		var spin: float = time * (9.0 + i * 2.0)
		var symbol: int = 0 if stopped else int(spin) % 4
		var roll: float = 0.0 if stopped else fposmod(spin, 1.0) * 30.0 - 15.0
		_draw_symbol(slot + Vector2(0.0, roll), symbol)


func _draw_symbol(pos: Vector2, symbol: int) -> void:
	match symbol:
		0:
			var star := PackedVector2Array()
			for k: int in 10:
				star.append(pos + Vector2.from_angle(-PI * 0.5 + k * PI / 5.0) * (24.0 if k % 2 == 0 else 10.0))
			neon_shape(star, gold, 2.0, Color(gold, 0.3))
		1:
			neon_shape(PackedVector2Array([pos + Vector2(0, -22), pos + Vector2(18, 0), pos + Vector2(0, 22), pos + Vector2(-18, 0)]), primary, 2.0, Color(primary, 0.3))
		2:
			text(pos + Vector2(0, 16), "7", 46, accent, HORIZONTAL_ALIGNMENT_CENTER, 60.0)
		_:
			glow_line(arc_points(pos, 18.0, 18.0), danger, 2.5)
