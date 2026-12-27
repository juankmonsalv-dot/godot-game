class_name PixelBackdrop
extends CanvasLayer
## Pixel art space behind the run, one scenery per stage (Juan: no grid floor; planets,
## nebulas, stations instead). Drawn at half resolution (PixelArt.BACKDROP_PIXEL) in a
## SubViewport and scaled up by a whole number with nearest filtering, like the pixel_hd room.
##
## Layers, far to near, each moving with the camera by its own parallax factor:
##   nebula (shader) · far stars · big body (planet / star) · station · near stars · rocks · dust
## Stage 1 "Cinturón de hielo": blue nebula, ringed ice planet, asteroids.
## Stage 2 "Nebulosa magenta": thick magenta clouds, an old station, drifting wrecks.
## Stage 3 "Junto a la estrella": orange star with a rippling corona, burning rocks.
## Each portal jump (travel) moves to another "sector" of the stage: the big pieces fade out
## while the ship is in the tunnel and come back rearranged around the new arena (Art.sector_look).
## With enemy themes on (the run), each arena shows a painted scene picked by the floor's theme
## instead (issue #190): Picker chooses it, Scenes lists its layers, each with its own factor.

const NEBULA_SHADER: Shader = preload("res://systems/visual/pixel_backdrop/nebula.gdshader")
const BODY_SHADER: Shader = preload("res://systems/visual/pixel_backdrop/body.gdshader")
const VIEW_SHADER: Shader = preload("res://systems/visual/pixel_backdrop/view.gdshader")
const Art := preload("res://systems/visual/pixel_backdrop/pixel_backdrop_art.gd")
const Scenes := preload("res://systems/visual/pixel_backdrop/backdrop_scenes.gd")
const Picker := preload("res://systems/visual/pixel_backdrop/backdrop_picker.gd")
const SCENE_TEXTURES: String = "res://assets/textures/backdrops/%s.png"
## Painted scenes are a bit dimmer than anything you can hit.
const SCENE_TINT := Color(0.88, 0.88, 0.92)
## Stages with one fixed painted scene, whatever the floor's theme.
const STAGE_SCENES := {4: &"signal_origin"}
const LAST_STAGE: int = 4
## Seconds of the change when a floor starts without a portal jump (first floor of a stage).
const SWAP_TIME: float = 1.2

## Light mode: the scenery is laid out as on a PC (this many rows) but painted with fewer,
## whatever resolution WebPerformance picks: a phone cannot afford more backdrop than a PC.
const LAYOUT_ROWS: float = 1080.0 / PixelArt.BACKDROP_PIXEL
const LIGHT_ROWS: float = 360.0
const STAR_TILE := Vector2i(512, 512)
const ROCK_TILE := Vector2(1400.0, 900.0)
const FAR_STARS: float = 0.04
const NEBULA: float = 0.08
## Planet and station move more than the stars behind them (and less than the near stars in
## front), so they read as far objects the ship flies past instead of a sticker on the screen.
const BODY: float = 0.2
const STATION: float = 0.3
const NEAR_STARS: float = 0.35
const ROCKS: float = 0.45
const DUST: float = 0.85
## Calm zone around the player's ship (issue #121): how much the backdrop darkens and loses
## colour there. 0 turns it off.
const CALM_DIM: float = 0.3
const CALM_DESATURATE: float = 0.3

## The nebula is the most expensive picture of the game (15 octaves of noise per pixel: about 80 %
## of a frame on a phone). It only slides slowly, so in the browser and in light mode it is painted
## once into its own texture, this much bigger on every side (backdrop pixels), and that texture
## slides instead. It is painted again when the camera leaves the margin or the colours change.
const NEBULA_MARGIN: int = 128
## While the colours blend (portal jump) a cached nebula is painted once every this many frames.
const NEBULA_BLEND_FRAMES: int = 3

## Off turns the calm zone off everywhere (before/after captures).
static var calm_enabled: bool = true
## Extra distance (world px) the layers have flown by with the camera still: the chase
## locks the camera and slides this so space keeps passing behind the ship.
static var drift: Vector2 = Vector2.ZERO

## Optional: switches to each floor's stage when a wave starts.
@export var spawner: WaveSpawner

var _sub := SubViewport.new()
var _view := TextureRect.new()
var _nebula := ColorRect.new()
## Where the nebula is painted, and the sprite that shows it in _sub.
var _nebula_sub := SubViewport.new()
var _nebula_sprite := Sprite2D.new()
var _nebula_cached: bool = OS.has_feature("web") or PerformanceProfile.is_light()
## Scroll of the painted nebula's top-left corner, and whether it must be painted again.
var _nebula_origin: Vector2 = Vector2.ZERO
var _nebula_dirty: bool = true
var _nebula_wait: int = 0
var _nebula_clock: float = 0.0
var _nebula_material := ShaderMaterial.new()
var _far_stars := MeshInstance2D.new()
var _body := ColorRect.new()
var _body_material := ShaderMaterial.new()
var _station := Sprite2D.new()
## Layers of the painted scene, far to near (empty with the stage's built-in scenery).
var _scene_layers := Node2D.new()
var _near_stars := MeshInstance2D.new()
var _rocks := Node2D.new()
var _dust := MeshInstance2D.new()
## Times the star tile is repeated on each axis.
var _star_copies: Vector2i = Vector2i.ZERO
var _rock_homes: Array[Vector2] = []
var _stage: int = 0
## Size the scenery is laid out for, in backdrop pixels.
var _size: Vector2i = Vector2i.ONE
## Screen pixels per backdrop pixel (whole on a PC).
var _pixel: float = PixelArt.BACKDROP_PIXEL
var _stretch: float = 1.0
var _look: Dictionary = {}
## Sector of the stage (0 = its first arena; +1 per portal jump).
var _sector: int = 0
## World point the big pieces are laid out around (the current arena's middle).
var _origin: Vector2 = Vector2.ZERO
var _picker := Picker.new()
## The scene of the next arena is already picked (make_next_preview): travel() keeps it.
var _next_picked: bool = false
## Painted scene on show (Picker.CLASSIC = the stage's built-in scenery) and its theme.
var _scene: StringName = Picker.CLASSIC
var _theme_id: StringName = &""
## Opacity of the big pieces (planet, station, rocks) during a jump.
var _fade: float = 1.0
var _travel_tween: Tween
var _nebula_from: Dictionary = {}
var _view_material := ShaderMaterial.new()
## Node the calm zone follows (the first node in group "player" when not set).
var _focus: Node2D


func _ready() -> void:
	layer = -100
	_sub.disable_3d = true
	_sub.use_hdr_2d = false  # plain sRGB picture; the main screen is HDR for the glow
	_sub.snap_2d_transforms_to_pixel = true
	_sub.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_sub.canvas_item_default_texture_repeat = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_REPEAT_ENABLED
	_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_sub)

	_nebula_material.shader = NEBULA_SHADER
	_nebula.material = _nebula_material
	_nebula_sub.disable_3d = true
	_nebula_sub.use_hdr_2d = false
	_nebula_sub.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_nebula_sub.add_child(_nebula)
	_sub.add_child(_nebula_sub)
	_nebula_sprite.centered = false
	_nebula_sprite.texture = _nebula_sub.get_texture()
	_sub.add_child(_nebula_sprite)
	_sub.add_child(_far_stars)
	_body_material.shader = BODY_SHADER
	_body.material = _body_material
	_sub.add_child(_body)
	_sub.add_child(_station)
	_sub.add_child(_scene_layers)
	_sub.add_child(_near_stars)
	_sub.add_child(_rocks)
	_sub.add_child(_dust)

	_view_material.shader = VIEW_SHADER
	_view_material.set_shader_parameter(&"dim", CALM_DIM)
	_view_material.set_shader_parameter(&"desaturate", CALM_DESATURATE)
	_view.material = _view_material
	_view.texture = _sub.get_texture()
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_view.stretch_mode = TextureRect.STRETCH_SCALE
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)

	get_tree().root.size_changed.connect(_layout)
	_layout()
	set_stage(1)
	if spawner != null:
		spawner.wave_started.connect(_on_wave_started)
		_open_scene.call_deferred()  # after the run turns the themes on


## Switches the scenery to a stage (1-4), at its first sector.
func set_stage(stage: int) -> void:
	stage = clampi(stage, 1, LAST_STAGE)
	if stage == _stage:
		return
	_stage = stage
	_sector = 0
	_apply_look(_get_look())


## The next portal jump arrives at `stage` (the rift): the scenery changes in the tunnel.
func set_next_stage(stage: int) -> void:
	_stage = clampi(stage, 1, LAST_STAGE)
	_sector = 0


## Shows a painted scene right away (Picker.CLASSIC = the stage's built-in scenery).
func show_scene(scene: StringName) -> void:
	_scene = scene
	_apply_look(_get_look())


func get_scene_name() -> StringName:
	return _scene


## A picture of the scenery the next travel() arrives at, in `stage` (the wormhole after a boss).
## From here on that scene is decided; the arena on show does not change until travel().
func make_next_preview(stage: int) -> BackdropPreview:
	set_next_stage(stage)
	_pick_next_scene()
	_next_picked = true
	var preview := BackdropPreview.new()
	preview.setup(_get_look(), SCENE_TEXTURES, SCENE_TINT)
	return preview


func _pick_next_scene() -> void:
	var theme: EnemyTheme = spawner.peek_theme(maxi(_stage, 1)) if spawner != null else null
	if STAGE_SCENES.has(_stage):
		_scene = STAGE_SCENES[_stage]
	elif theme != null:
		_pick_scene(theme)


## A scene of the theme; its squads will come more often on that floor.
func _pick_scene(theme: EnemyTheme) -> void:
	_theme_id = theme.id
	_scene = _picker.pick(_theme_id)
	spawner.favored_squads = Picker.get_squads(_theme_id, _scene)


## The first floor's scene, before its wave starts.
func _open_scene() -> void:
	var theme: EnemyTheme = spawner.peek_theme(_stage)
	if theme != null and _theme_id == &"":
		_pick_scene(theme)
		show_scene(_scene)


## Floors reached through a portal already show their scene (travel); the others change here.
func _on_wave_started(wave: WaveData) -> void:
	var stage: int = clampi(wave.stage, 1, LAST_STAGE)
	if STAGE_SCENES.has(stage):
		if stage != _stage or _scene != STAGE_SCENES[stage]:
			_stage = stage
			_scene = STAGE_SCENES[stage]
			_change_look(_origin, SWAP_TIME)
		return
	var theme: EnemyTheme = spawner.current_theme
	if theme == null:
		if wave.stage != _stage:
			_scene = Picker.CLASSIC
			_theme_id = &""
		set_stage(wave.stage)
		return
	if stage == _stage and theme.id == _theme_id:
		return
	if stage != _stage:
		_stage = stage
		_sector = 0
	_pick_scene(theme)
	_change_look(_origin, SWAP_TIME)


## The ship jumps to the arena centered on `origin`: over `duration` seconds the big
## pieces fade out, come back laid out for the next sector around `origin`, and the
## nebula blends into the new sector's tint.
func travel(origin: Vector2, duration: float) -> void:
	_sector += 1
	if not _next_picked:
		_pick_next_scene()
	_next_picked = false
	_change_look(origin, duration)


## Fades the big pieces out, swaps them for the current scene around `origin` and fades them in.
func _change_look(origin: Vector2, duration: float) -> void:
	if _travel_tween != null:
		_travel_tween.kill()
	var look: Dictionary = _get_look()
	_nebula_from = _look.duplicate()
	_travel_tween = create_tween()
	_travel_tween.tween_method(_set_fade, _fade, 0.0, duration * 0.45)
	_travel_tween.tween_callback(func() -> void:
		_origin = origin
		_apply_look(look, false))
	_travel_tween.tween_method(_blend_nebula.bind(look), 0.0, 1.0, duration * 0.55)
	_travel_tween.parallel().tween_method(_set_fade, 0.0, 1.0, duration * 0.55)


## What to draw: the painted scene, or the stage's scenery for this sector.
func _get_look() -> Dictionary:
	var look: Dictionary = Art.sector_look(Picker.STAGE_SCENES.get(_scene, maxi(_stage, 1)), _sector)
	if not Scenes.SCENES.has(_scene):
		return look
	var scene: Dictionary = Scenes.SCENES[_scene]
	var sky: Array = scene.sky
	return {
		"space_color": Color(sky[0]), "cold_dark": Color(sky[1]), "cold_light": Color(sky[2]),
		"warm_dark": Color(sky[1]).lerp(Color(sky[2]), 0.4), "warm_light": Color(sky[3]),
		"hot": Color(sky[3]).lightened(0.12), "dither": 0.0,
		"density_bias": 0.0, "cloud_scale": 260.0, "dust": look.dust, "layers": scene.layers,
	}


func get_sector() -> int:
	return _sector


func _apply_look(look: Dictionary, set_nebula: bool = true) -> void:
	_look = look
	if set_nebula:
		_blend_nebula(1.0, look)
	_nebula_material.set_shader_parameter(&"dither", _look.get("dither", 0.9))
	var painted: bool = _look.has("layers")
	_nebula_material.set_shader_parameter(&"painted", painted)
	_view_material.set_shader_parameter(&"painted", painted)
	_dust.modulate = _look.dust
	_build_scene_layers()
	_body.visible = _look.has("body")
	_station.texture = null
	for child: Node in _rocks.get_children():
		_rocks.remove_child(child)
		child.queue_free()
	_rock_homes.clear()
	if not _look.has("body"):
		_set_fade(_fade)
		return
	var body: Dictionary = _look.body
	_body_material.set_shader_parameter(&"cracks", 0.0)
	for key: String in body:
		if key != "anchor":
			_body_material.set_shader_parameter(key, body[key])
	_body.size = Vector2.ONE * float(body.canvas)
	if _look.has("station"):
		_station.texture = ImageTexture.create_from_image(Art.station(_look.station))
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + _stage + int(_look.get("rock_seed", 0)) * 37
	var textures: Array[Texture2D] = []
	for i: int in 5:
		textures.append(ImageTexture.create_from_image(Art.rock(_look.rock, rng.randi_range(8, 22), _stage * 100 + i)))
	for i: int in int(_look.rock_count):
		var rock := Sprite2D.new()
		rock.texture = textures[i % textures.size()]
		rock.rotation = rng.randf_range(0.0, TAU)
		_rocks.add_child(rock)
		_rock_homes.append(Vector2(rng.randf_range(0.0, ROCK_TILE.x), rng.randf_range(0.0, ROCK_TILE.y)))
	# Background pieces are dimmer than anything you can hit, so they never read as enemies.
	_rocks.modulate = Color(0.55, 0.55, 0.65)
	_station.modulate = Color(0.75, 0.75, 0.85)
	_set_fade(_fade)


func _build_scene_layers() -> void:
	for child: Node in _scene_layers.get_children():
		_scene_layers.remove_child(child)
		child.queue_free()
	for layer: Dictionary in _look.get("layers", []):
		var sprite := Sprite2D.new()
		sprite.texture = load(SCENE_TEXTURES % layer.texture)
		_scene_layers.add_child(sprite)


func _set_fade(value: float) -> void:
	_fade = value
	_body_material.set_shader_parameter(&"fade", value)
	_rocks.modulate.a = value
	_station.modulate.a = value
	_scene_layers.modulate = Color(SCENE_TINT, value)


## Nebula colours between the last look (_nebula_from) and `look`.
func _blend_nebula(weight: float, look: Dictionary) -> void:
	for key: String in ["space_color", "cold_dark", "cold_light", "warm_dark", "warm_light", "hot", "density_bias", "cloud_scale"]:
		var value: Variant = look[key]
		if weight < 1.0 and _nebula_from.has(key):
			value = lerp(_nebula_from[key], look[key], weight)
		_nebula_material.set_shader_parameter(key, value)
	_nebula_dirty = true


## Star layers big enough for the screen plus the tile they slide over.
func _build_stars() -> void:
	var copies: Vector2i = Vector2i((Vector2(_size) / Vector2(STAR_TILE)).ceil()) + Vector2i.ONE
	if copies == _star_copies:
		return
	_star_copies = copies
	var texel: float = LAYOUT_ROWS / LIGHT_ROWS if PerformanceProfile.is_light() else 1.0
	_far_stars.mesh = Art.texel_mesh(Art.stars(STAR_TILE, 260, 11, false), STAR_TILE, copies, texel)
	_near_stars.mesh = Art.texel_mesh(Art.stars(STAR_TILE, 70, 23, true), STAR_TILE, copies, texel)
	_dust.mesh = Art.texel_mesh(Art.dust(STAR_TILE, 90, 31), STAR_TILE, copies, texel)


## Where a star layer goes so its tile shows from `scroll` at the screen's corner.
static func _tile_position(scroll: Vector2) -> Vector2:
	return -scroll.floor().posmodv(Vector2(STAR_TILE))


func _layout() -> void:
	var window: Vector2i = get_tree().root.size
	_pixel = maxf(1.0, roundf(window.y / (1080.0 / PixelArt.BACKDROP_PIXEL)))
	if PerformanceProfile.is_light():
		_pixel = window.y / LAYOUT_ROWS
	elif OS.has_feature("web"):
		_pixel = maxf(_pixel, PixelArt.BACKDROP_PIXEL)  # a small browser window is not a reason to draw more
	_size = Vector2i(ceili(float(window.x) / _pixel), ceili(float(window.y) / _pixel))
	var shrink: float = LAYOUT_ROWS / LIGHT_ROWS if PerformanceProfile.is_light() else 1.0
	_sub.size = Vector2i((Vector2(_size) / shrink).ceil())
	_sub.size_2d_override = _size if shrink > 1.0 else Vector2i.ZERO
	_sub.size_2d_override_stretch = shrink > 1.0
	_sub.snap_2d_transforms_to_pixel = shrink == 1.0
	if shrink > 1.0:
		_sub.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	_stretch = maxf(get_tree().root.get_final_transform().get_scale().x, 0.001)
	_view.position = Vector2.ZERO
	_view.size = Vector2(_size) * _pixel / _stretch
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if shrink == 1.0 \
			else CanvasItem.TEXTURE_FILTER_LINEAR
	_nebula_sub.size = _size + Vector2i.ONE * 2 * _get_nebula_margin()
	_nebula.size = Vector2(_nebula_sub.size)
	_nebula_dirty = true
	_nebula_wait = 0
	_build_stars()
	_view_material.set_shader_parameter(&"aspect", float(window.x) / maxf(float(window.y), 1.0))


func _get_nebula_margin() -> int:
	return NEBULA_MARGIN if _nebula_cached else 0


## Slides the painted nebula to `scroll` (its top-left corner on screen, in backdrop pixels) and
## paints it again when needed. Without the cache (PC) it is painted every frame, as always.
func _update_nebula(scroll: Vector2, delta: float) -> void:
	scroll = scroll.floor()
	_nebula_wait -= 1
	var margin := Vector2.ONE * float(_get_nebula_margin())
	var slid: Vector2 = scroll - margin - _nebula_origin
	var is_outside: bool = absf(slid.x) > margin.x or absf(slid.y) > margin.y
	if not _nebula_cached:
		_nebula_clock += delta
	if not _nebula_cached or is_outside or (_nebula_dirty and _nebula_wait <= 0):
		_nebula_dirty = false
		_nebula_wait = NEBULA_BLEND_FRAMES
		_nebula_origin = scroll - margin
		_nebula_material.set_shader_parameter(&"scroll", _nebula_origin)
		_nebula_material.set_shader_parameter(&"clock", _nebula_clock)
		_nebula_sub.render_target_update_mode = SubViewport.UPDATE_ONCE
	_nebula_sprite.position = _nebula_origin - scroll


func _process(delta: float) -> void:
	# Camera's top-left corner in backdrop pixels (world units × zoom × window stretch / pixel).
	var base: Vector2 = -get_viewport().canvas_transform.origin * _stretch / _pixel
	if drift != Vector2.ZERO:
		base += drift * get_viewport().canvas_transform.get_scale().x * _stretch / _pixel
	var size := Vector2(_size)
	_update_nebula(base * NEBULA, delta)
	_far_stars.position = _tile_position(base * FAR_STARS)
	_near_stars.position = _tile_position(base * NEAR_STARS)
	_dust.position = _tile_position(base * DUST)
	# Big pieces sit at their anchor when the camera looks at the arena's middle (_origin).
	var zoom: float = get_viewport().canvas_transform.get_scale().x
	var center: Vector2 = base + size * 0.5 - _origin * zoom * _stretch / _pixel
	var layers: Array = _look.get("layers", [])
	for i: int in layers.size():
		var sprite: Sprite2D = _scene_layers.get_child(i)
		sprite.position = (size * 0.5 + layers[i].at - center * float(layers[i].factor)).floor()
	if _look.has("body"):
		var anchor: Vector2 = _look.body.anchor
		_body.position = (size * anchor - Vector2.ONE * float(_look.body.canvas) * 0.5 - center * BODY).floor()
	if _station.texture != null:
		_station.position = (size * Vector2(_look.station_anchor) - center * STATION).floor()
	var shift: Vector2 = -base * ROCKS
	var margin := Vector2(60.0, 60.0)
	for i: int in _rock_homes.size():
		var at: Vector2 = _rock_homes[i] + shift
		at = Vector2(fposmod(at.x, ROCK_TILE.x), fposmod(at.y, ROCK_TILE.y)) - margin
		var rock: Sprite2D = _rocks.get_child(i)
		rock.position = at.floor()
		rock.visible = at.x < size.x + margin.x and at.y < size.y + margin.y
	_update_calm()


func _update_calm() -> void:
	if not calm_enabled:
		_focus = null
		_view_material.set_shader_parameter(&"dim", 0.0)
		_view_material.set_shader_parameter(&"desaturate", 0.0)
		return
	if not is_instance_valid(_focus):
		_focus = get_tree().get_first_node_in_group(&"player") as Node2D
		if _focus == null:
			_view_material.set_shader_parameter(&"dim", 0.0)
			_view_material.set_shader_parameter(&"desaturate", 0.0)
			return
		_view_material.set_shader_parameter(&"dim", CALM_DIM)
		_view_material.set_shader_parameter(&"desaturate", CALM_DESATURATE)
	var screen: Vector2 = get_viewport().canvas_transform * _focus.global_position
	_view_material.set_shader_parameter(&"focus", screen / get_viewport().get_visible_rect().size)
