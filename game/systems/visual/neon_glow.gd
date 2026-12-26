class_name NeonGlow
extends WorldEnvironment
## Bloom for 2D: turns on HDR for the viewport and builds an Environment
## with glow from NeonPalette. Put one in any scene that should glow (the run,
## the menus). Canvas layers up to glow_max_layer glow; the HUD sits above it
## so text stays sharp.

## Highest CanvasLayer that gets bloom (the world is layer 0).
@export var glow_max_layer: int = 0
## Pixel art scenes: only HDR colours (above 1.0, NeonPalette.glow) bloom, so the sprites and the
## backdrop stay crisp (threshold 1.0, no bloom), like the pixel_hd test room.
@export var pixel_art: bool = false
## Glow intensity multiplier in pixel art scenes.
@export_range(0.0, 1.0) var pixel_glow_scale: float = 0.65


func _ready() -> void:
	var palette: NeonPalette = NeonPalette.current()
	if OS.has_feature("web") or OS.has_feature("mobile"):
		# Web and phones (Compatibility renderer): no HDR 2D, and glow passes are the
		# heaviest cost on phones. Keep only the background colour.
		RenderingServer.set_default_clear_color(palette.background)
		return
	get_viewport().use_hdr_2d = true
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.background_canvas_max_layer = glow_max_layer
	env.glow_enabled = true
	# Pixel art: softer and tighter bloom, so bullet and explosion halos do not
	# wash over the ship (Juan: "el brillo hace que se pierda la nave").
	env.glow_intensity = palette.glow_intensity * (pixel_glow_scale if pixel_art else 1.0)
	env.glow_strength = 1.0
	env.glow_bloom = 0.0 if pixel_art else palette.glow_bloom
	env.glow_hdr_threshold = 1.0 if pixel_art else palette.glow_threshold
	env.glow_hdr_scale = 2.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	# Wide, soft halo: mid levels on, the finest level off (keeps lines crisp).
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 1.0)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(3, 0.8)
	env.set_glow_level(4, 0.2 if pixel_art else 0.5)
	env.set_glow_level(5, 0.0 if pixel_art else 0.2)
	environment = env
	RenderingServer.set_default_clear_color(palette.background)
