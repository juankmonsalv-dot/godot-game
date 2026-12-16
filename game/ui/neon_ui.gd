class_name NeonUi
extends RefCounted
## Neon look for the in-game UI, built from NeonPalette so the HUD, cards and
## screens follow the same colors: hud_theme() for the HUD, card_style() for
## a card's frame, and small entry animations (pop_in, stagger_in).
## Menus keep ui/menus/neon_theme.tres (same cyan / magenta).

## Pixel font of the HUD (Jersey 10, OFL): blocky like the sprites but easy
## to read in Spanish (accents, ñ, ¿).
const PIXEL_FONT: Font = preload("res://assets/fonts/jersey_10/jersey_10_hud.ttf")

static var _hud_theme: Theme


## Theme for the run HUD: outlined text (readable over the grid), neon bars
## and dark panels with a bright edge.
static func hud_theme() -> Theme:
	if _hud_theme != null:
		return _hud_theme
	var palette: NeonPalette = NeonPalette.current()
	var theme := Theme.new()
	theme.default_font = PIXEL_FONT
	theme.set_color(&"font_color", &"Label", palette.text)
	theme.set_color(&"font_outline_color", &"Label", Color(palette.background, 0.9))
	theme.set_constant(&"outline_size", &"Label", 5)
	theme.set_color(&"default_color", &"RichTextLabel", palette.text)
	theme.set_color(&"font_outline_color", &"RichTextLabel", Color(palette.background, 0.9))
	theme.set_constant(&"outline_size", &"RichTextLabel", 5)
	theme.set_stylebox(&"background", &"ProgressBar", panel_style(palette.primary, 0.5, 0))
	theme.set_stylebox(&"fill", &"ProgressBar", bar_fill(palette.primary))
	theme.set_stylebox(&"panel", &"PanelContainer", panel_style(palette.primary, 0.6, 0))
	var card: StyleBoxFlat = card_style(palette.primary)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		theme.set_stylebox(state, &"Button", card)
	theme.set_color(&"font_color", &"Button", palette.text)
	_hud_theme = theme
	return theme


## Dark panel with a neon edge. border_alpha dims the edge.
static func panel_style(edge: Color, border_alpha: float = 1.0, corner: int = 6) -> StyleBoxFlat:
	var palette: NeonPalette = NeonPalette.current()
	var style := StyleBoxFlat.new()
	style.bg_color = palette.panel
	style.border_color = Color(edge, border_alpha)
	style.set_border_width_all(2)
	style.set_corner_radius_all(corner)
	style.shadow_color = Color(edge, 0.25 * border_alpha)
	style.shadow_size = 6
	style.set_content_margin_all(4)
	return style


## Bright bar fill (energy, health).
static func bar_fill(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(0)
	style.shadow_color = Color(color, 0.5)
	style.shadow_size = 8
	return style


## A card's frame: dark inside, edge in the card type's color.
static func card_style(edge: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = panel_style(edge, 0.9, 8)
	style.shadow_size = 10
	return style


## Grows from a little smaller and fades in (banners, toasts, panels).
static func pop_in(control: Control, time: float = 0.25) -> void:
	if control == null or not control.is_inside_tree():
		return
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2(0.85, 0.85)
	control.modulate.a = 0.0
	var tween: Tween = control.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(control, "scale", Vector2.ONE, time)
	tween.tween_property(control, "modulate:a", 1.0, time * 0.6)


## Fades and grows each control in, one after another (menu buttons).
## Safe inside containers (only scale and alpha change) and while paused.
static func stagger_in(controls: Array[Control], step: float = 0.07) -> void:
	for i: int in controls.size():
		var control: Control = controls[i]
		if control == null or not control.is_inside_tree() or not control.visible:
			continue
		control.pivot_offset = control.size * 0.5
		control.modulate.a = 0.0
		control.scale = Vector2(0.9, 0.9)
		var tween: Tween = control.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.tween_property(control, "scale", Vector2.ONE, 0.3).set_delay(step * i)
		tween.tween_property(control, "modulate:a", 1.0, 0.2).set_delay(step * i)
