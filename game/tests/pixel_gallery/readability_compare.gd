extends SceneTree
## Same still scene drawn with and without each readability change (issue #121), for side by side
## comparisons: edge (dark / double), bullets (old / new) and calm zone (off / on).
## Run: godot --path game --resolution 1920x1080 -s res://tests/pixel_gallery/readability_compare.gd -- --out=/abs/dir

## [name, edge style, new bullets, calm zone]
const VARIANTS: Array = [
	["antes", PixelArt.EdgeStyle.DARK, false, false],
	["borde", PixelArt.EdgeStyle.DOUBLE, false, false],
	["balas", PixelArt.EdgeStyle.DARK, true, false],
	["fondo", PixelArt.EdgeStyle.DARK, false, true],
	["despues", PixelArt.EdgeStyle.DOUBLE, true, true],
]
## [design id, position] around the player (world units, camera centred on 0,0).
const ENEMIES: Array = [
	[&"chaser", Vector2(150, -70)], [&"sniper", Vector2(-170, -110)], [&"wraith", Vector2(230, 90)],
	[&"turret", Vector2(-210, 120)], [&"swarmling", Vector2(90, 140)], [&"bomber", Vector2(-60, -190)],
]
## Enemy bullets: [position, data colour] (cyan ones are what sniper/wraith/dead_turret use).
const ENEMY_SHOTS: Array = [
	[Vector2(70, -40), Color(1, 0.55, 0.2)], [Vector2(-95, -60), Color(0.7, 0.95, 1)],
	[Vector2(-130, -80), Color(0.7, 0.95, 1)], [Vector2(150, 50), Color(0.5, 1, 1)],
	[Vector2(-120, 60), Color(1, 0.55, 0.2)], [Vector2(40, 85), Color(1, 0.45, 0.8)],
]
## Player bolts: [position, angle].
const PLAYER_SHOTS: Array = [[Vector2(50, -20), -0.4], [Vector2(90, -38), -0.4], [Vector2(-40, -60), -2.0], [Vector2(-60, -100), -2.0]]

var _out: String = "user://"
var _frames: int = 0
var _variant: int = 0
var _canvas: Node2D
var _new_bullets: bool = true
var _srgb := PackedByteArray()


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	_srgb.resize(256)
	for i: int in 256:
		var c: float = i / 255.0
		var s: float = c * 12.92 if c < 0.0031308 else 1.055 * pow(c, 1.0 / 2.4) - 0.055
		_srgb[i] = clampi(roundi(s * 255.0), 0, 255)
	var glow := NeonGlow.new()
	glow.pixel_art = true
	root.add_child(glow)
	var backdrop := PixelBackdrop.new()
	root.add_child(backdrop)
	backdrop.set_stage.call_deferred(2)
	var camera := Camera2D.new()
	camera.zoom = Vector2.ONE * PixelArt.CAMERA_ZOOM
	root.add_child(camera)
	_canvas = Node2D.new()
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.add_to_group(&"player")  # the calm zone follows it (the player sits at 0,0)
	_canvas.draw.connect(_draw_scene)
	root.add_child(_canvas)
	_apply(VARIANTS[0])


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames % 20 == 0:
		_save("%s/%s.png" % [_out, VARIANTS[_variant][0]])
		_variant += 1
		if _variant >= VARIANTS.size():
			return true
		_apply(VARIANTS[_variant])
	return false


func _apply(variant: Array) -> void:
	PixelArt.edge_style = variant[1]
	_new_bullets = variant[2]
	PixelBackdrop.calm_enabled = variant[3]
	PixelShipArt.clear_cache()
	_canvas.queue_redraw()


func _draw_scene() -> void:
	PixelShipArt.get_art(&"player", ShipDesigns.get_shape(&"player")["radius"]).draw_at(_canvas, Vector2.ZERO, -PI * 0.25)
	for e: Array in ENEMIES:
		var id: StringName = e[0]
		var pos: Vector2 = e[1]
		PixelShipArt.get_art(id, ShipDesigns.get_shape(id)["radius"]).draw_at(_canvas, pos, (Vector2.ZERO - pos).angle())
	for s: Array in PLAYER_SHOTS:
		_draw_bolt(s[0], s[1])
	for s: Array in ENEMY_SHOTS:
		_draw_orb(s[0], s[1])


func _draw_bolt(pos: Vector2, angle: float) -> void:
	var colour := Color(0.45, 0.85, 1.0) if _new_bullets else Color(1.0, 0.85, 0.35)
	var tint := Color(1.1, 1.5, 1.8) if _new_bullets else Color(1.7, 1.5, 0.9)
	var design: Dictionary = PixelDesigns.player_bolt(colour) if _new_bullets else _old_bolt(colour)
	PixelShipArt.get_custom("cmp_bolt|%s" % _new_bullets, design, 30.0).draw_at(_canvas, pos, angle, tint)


func _draw_orb(pos: Vector2, data_colour: Color) -> void:
	var r: float = EnemyProjectile.RADIUS
	if _new_bullets:
		var c: Color = EnemyProjectile.warm(data_colour)
		_canvas.draw_circle(pos, r * 2.4, Color(c, 0.22))
		var orb: Dictionary = PixelDesigns.enemy_orb(c)
		PixelShipArt.get_custom("cmp_orb|" + c.to_html(), orb, r * float(orb.span), c.lightened(0.35)) \
				.draw_at(_canvas, pos, 0.0, Color(1.5, 1.5, 1.5))
	else:
		_canvas.draw_circle(pos, r * 2.0, Color(data_colour, 0.18))
		var old := {
			"parts": [PixelDesigns._part(PixelDesigns.ramp_for(data_colour, 1.0, 1.25), 1.0, [], [Rect2(0.1, 0.1, 0.8, 0.8)])],
			"paints": [{"ellipses": [Rect2(0.34, 0.34, 0.32, 0.32)], "color": Color.WHITE}],
			"rim": data_colour.lightened(0.5), "span": 2.4,
		}
		PixelShipArt.get_custom("cmp_old_orb|" + data_colour.to_html(), old, r * 2.4).draw_at(_canvas, pos, 0.0, Color(1.5, 1.5, 1.5))


## The bolt before issue #121 (wider, warm).
func _old_bolt(colour: Color) -> Dictionary:
	var span: float = 30.0
	var map := func(p: Vector2) -> Vector2: return Vector2(0.5 + p.y / span, 0.5 - p.x / span)
	var body := PackedVector2Array([map.call(Vector2(10.0, 0.0)), map.call(Vector2(3.0, -3.5)),
			map.call(Vector2(-14.0, 0.0)), map.call(Vector2(3.0, 3.5))])
	var core := PackedVector2Array([map.call(Vector2(8.0, 0.0)), map.call(Vector2(3.0, -1.6)),
			map.call(Vector2(-7.0, 0.0)), map.call(Vector2(3.0, 1.6))])
	return {
		"parts": [PixelDesigns._part(PixelDesigns.ramp_for(colour, 1.0, 1.2), 0.6, [body])],
		"paints": [{"polys": [core], "color": Color.WHITE}],
		"rim": colour.lightened(0.6), "span": span,
	}


func _save(path: String) -> void:
	var image: Image = root.get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = image.get_data()
	for i: int in data.size():
		if i % 4 != 3:
			data[i] = _srgb[data[i]]
	Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data).save_png(path)
	print("saved ", path)
