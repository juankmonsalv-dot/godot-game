class_name PerformanceProfile
extends RefCounted
## Light mode for phones and tablets in the browser (issue: rendimiento web en móvil).
## On a PC (desktop or web) nothing changes.
##
## Who decides: the page's head script (game/export_presets.cfg, html/head_include) looks at
## the browser (Android, iPhone, iPad) and the URL, sets window.__lightMode and, when on,
## sizes the canvas (window.__renderScale, from window.__renderHeight) and stretches it to the screen.
## Godot reads that flag here, so both halves always agree.
##
## URL switches, to measure before/after on any device:
##   ?light=1  force light mode (also on a PC browser) · ?light=0  force it off
##   ?scale=0.5  fixed render scale in light mode (0.4 up to the screen density); without it
##               the page aims at 720 px on the short side and WebPerformance lowers that
##               while the FPS stays low
##   ?fps=1  small FPS counter in the corner (also in the normal game, not only Test)
## Native Android/iOS builds count as light too. Everything here is read once and cached.

## Share of particles kept in light mode (pools, amounts).
const LIGHT_PARTICLES: float = 0.5

static var _checked: bool = false
static var _light: bool = false
static var _render_scale: float = 1.0
static var _show_fps: bool = false


## True on phones/tablets: fewer particles, coarser backdrop, lower render resolution.
static func is_light() -> bool:
	_check()
	return _light


## Share of particles to keep: 1.0 on a PC, LIGHT_PARTICLES in light mode.
static func particle_scale() -> float:
	return LIGHT_PARTICLES if is_light() else 1.0


## `amount` scaled by particle_scale(), never below `minimum`.
static func particles(amount: int, minimum: int = 1) -> int:
	return maxi(minimum, roundi(amount * particle_scale()))


## Canvas resolution share of the CSS size set by the page (1.0 off the web or out of light
## mode). Read live: WebPerformance can lower it while playing.
static func render_scale() -> float:
	_check()
	if _light and OS.has_feature("web"):
		_render_scale = float(JavaScriptBridge.eval("Number(window.__renderScale) || 1", true))
	return _render_scale


## True when the URL asks for the FPS counter (?fps=1).
static func wants_fps_counter() -> bool:
	_check()
	return _show_fps


## Tests and the debug panel: force a mode (call before scenes that read it are built).
static func force_light(enabled: bool) -> void:
	_checked = true
	_light = enabled


static func _check() -> void:
	if _checked:
		return
	_checked = true
	if OS.has_feature("web"):
		_light = _js_bool("window.__lightMode === true")
		if _light:
			_render_scale = float(JavaScriptBridge.eval("Number(window.__renderScale) || 1", true))
		_show_fps = _js_bool("new URLSearchParams(location.search).get('fps') === '1'")
	else:
		_light = OS.has_feature("mobile")


## JavaScriptBridge.eval hands JS booleans back as ints on 4.3, and `int == true` is a runtime
## error (that silently kept light mode off), so the page answers 1 or 0.
static func _js_bool(expression: String) -> bool:
	return int(JavaScriptBridge.eval("(%s) ? 1 : 0" % expression, true)) == 1
