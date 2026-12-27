class_name BackdropPreview
extends SubViewport
## A still picture of a backdrop look, as the middle of the arena sees it (the wormhole shows the
## next stage with it). Painted once: it costs nothing after its first frame.
## PixelBackdrop.make_next_preview builds it.

const Art := preload("res://systems/visual/pixel_backdrop/pixel_backdrop_art.gd")
const NEBULA_SHADER: Shader = preload("res://systems/visual/pixel_backdrop/nebula.gdshader")
const NEBULA_KEYS: Array[String] = ["space_color", "cold_dark", "cold_light", "warm_dark",
		"warm_light", "hot", "density_bias", "cloud_scale"]
## Backdrop pixels of a 1080p screen.
const SIZE := Vector2i(960, 540)

var painted: bool = false
## Where the biggest piece of the scenery is (UV), as far as a sphere of FOCUS_RADIUS fits.
var focus: Vector2 = Vector2(0.5, 0.5)

const FOCUS_RADIUS: float = 255.0


func setup(look: Dictionary, textures_path: String, tint: Color) -> void:
	painted = look.has("layers")
	size = SIZE
	disable_3d = true
	use_hdr_2d = false
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var nebula := ColorRect.new()
	nebula.size = Vector2(SIZE)
	var material := ShaderMaterial.new()
	material.shader = NEBULA_SHADER
	for key: String in NEBULA_KEYS:
		material.set_shader_parameter(key, look[key])
	material.set_shader_parameter(&"dither", look.get("dither", 0.9))
	material.set_shader_parameter(&"painted", painted)
	nebula.material = material
	add_child(nebula)
	var stars := MeshInstance2D.new()
	stars.mesh = Art.texel_mesh(Art.stars(SIZE, 260, 11, false), SIZE, Vector2i.ONE)
	add_child(stars)
	var biggest: int = 0
	for layer: Dictionary in look.get("layers", []):
		var sprite := Sprite2D.new()
		sprite.texture = load(textures_path % layer.texture)
		sprite.position = (Vector2(SIZE) * 0.5 + layer.at).floor()
		sprite.modulate = tint
		add_child(sprite)
		var area: int = sprite.texture.get_width() * sprite.texture.get_height()
		if area > biggest:
			biggest = area
			var room: Vector2 = Vector2(SIZE) * 0.5 - Vector2.ONE * FOCUS_RADIUS
			focus = Vector2(0.5, 0.5) + Vector2(layer.at).clamp(-room, room) / Vector2(SIZE)
