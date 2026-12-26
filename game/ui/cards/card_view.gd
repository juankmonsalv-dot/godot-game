class_name CardView
extends Button
## Shows one card as a neon punch card. Used by the hand HUD (CardHandView)
## and the reward screen. It is a Button so it can be clicked or picked with
## the keyboard.
##
## Animations move the inner Body node (not the Button), so they also work
## inside containers. All of them are Tweens; nothing runs per frame at rest.

const TYPE_COLORS: Array[Color] = [
	Color(1.0, 0.35, 0.3),  # ATTACK
	Color(0.3, 0.7, 1.0),  # DEFENSE
	Color(0.35, 1.0, 0.55),  # MOVEMENT
	Color(0.8, 0.45, 1.0),  # POWER
	Color(1.0, 0.82, 0.3),  # UTILITY
]
const TYPE_NAMES: Array[String] = ["ATAQUE", "DEFENSA", "MOVIMIENTO", "PODER", "UTILIDAD"]
## How far below its slot a card starts when it is inserted.
const INSERT_OFFSET: float = 70.0

var card: CardData

var _playable: bool = true
var _jammed: bool = false
var _cooling: bool = false
var _cost_short: bool = false
var _body_tween: Tween
var _fx_tween: Tween
var _jam_tween: Tween
var _cost_tween: Tween

@onready var _body: Control = %Body
@onready var _face: PunchCardFace = %Face
@onready var _fx: CardFx = %Fx
@onready var _margin: Control = $Body/Margin
@onready var _key_label: Label = %KeyLabel
@onready var _cost_label: Label = %CostLabel
@onready var _name_label: Label = %NameLabel
@onready var _type_label: Label = %TypeLabel
@onready var _description_label: Label = %DescriptionLabel


func _ready() -> void:
	# The punch card face is the whole look: no Button frame.
	var none := StyleBoxEmpty.new()
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"focus", &"hover_pressed"]:
		add_theme_stylebox_override(state, none)
	mouse_entered.connect(set_highlighted.bind(true))
	mouse_exited.connect(set_highlighted.bind(false))
	focus_entered.connect(set_highlighted.bind(true))
	focus_exited.connect(set_highlighted.bind(false))
	var palette: NeonPalette = NeonPalette.current()
	_cost_label.add_theme_color_override(&"font_color", palette.accent)


## key_hint is shown in the corner (Q, E, R). Pass "" to hide it.
## cost: what the card costs now (items can lower it); -1 = its base cost.
func set_card(new_card: CardData, key_hint: String = "", cost: int = -1) -> void:
	card = new_card
	if not is_node_ready():
		await ready
	_key_label.text = key_hint
	_key_label.visible = key_hint != ""
	_face.empty = card == null
	if card == null:
		_cost_label.text = ""
		_name_label.text = ""
		_type_label.text = ""
		_description_label.text = ""
		_face.edge_color = Color(0.3, 0.3, 0.3)
		_face.max_uses = 1
		return
	_cost_label.text = str(card.cost if cost < 0 else cost)
	_name_label.text = card.display_name
	_type_label.text = _type_text()
	_description_label.text = card.description
	var color: Color = type_color(card)
	_face.edge_color = color
	_face.set_pattern_seed(String(card.id) + card.display_name)
	_name_label.add_theme_color_override(&"font_color", color.lightened(0.45))
	_fx.accent = color.lightened(0.3)
	var uses: int = get_card_uses(card)
	_face.max_uses = uses
	_face.uses_left = uses


## Uses before the card goes back to the deck (CardData.uses when it exists).
static func get_card_uses(data: CardData) -> int:
	if data == null or not (&"uses" in data):
		return 1
	return maxi(1, int(data.get(&"uses")))


static func type_color(data: CardData) -> Color:
	return TYPE_COLORS[data.card_type] if data != null else Color(0.3, 0.3, 0.3)


## Use holes still open. Called by the hand after each use.
func set_uses_left(uses_left: int) -> void:
	if not is_node_ready():
		await ready
	_face.uses_left = uses_left


## Dims the card when it cannot be played (energy, cooldown). Turning playable
## again sends a short ring so the player notices the card is ready.
func set_playable(playable: bool, cost_short: bool = false) -> void:
	var palette: NeonPalette = NeonPalette.current()
	if cost_short != _cost_short and is_node_ready():
		_cost_short = cost_short
		_cost_label.add_theme_color_override(&"font_color", palette.danger if cost_short else palette.accent)
	if playable == _playable:
		return
	_playable = playable
	modulate.a = 1.0 if playable else 0.5
	if playable and card != null and not _cooling and is_node_ready():
		_play_ring(palette.text, 0.35)


## Solar storm: the card cannot be played for a while. Static flickers over it.
func set_jammed(jammed: bool) -> void:
	if not is_node_ready():
		await ready
	if jammed == _jammed:
		return
	_jammed = jammed
	if _jam_tween != null:
		_jam_tween.kill()
	self_modulate = Color(1.0, 0.55, 0.45) if jammed else Color.WHITE
	_type_label.text = "INTERFERENCIA" if jammed else _type_text()
	if jammed:
		_jam_tween = create_tween().set_loops()
		_jam_tween.tween_property(_face, "interference", 1.0, 0.6).from(0.05)
	else:
		_face.interference = 0.0


## Cooldown left (seconds) out of total. Ending it plays the "ready" ring.
func set_cooldown(seconds_left: float, total: float) -> void:
	if not is_node_ready():
		return
	var cooling: bool = seconds_left > 0.0 and total > 0.0
	_fx.cooldown = clampf(seconds_left / total, 0.0, 1.0) if cooling else 0.0
	_fx.cooldown_seconds = seconds_left
	if cooling != _cooling:
		_cooling = cooling
		# Text fades back so the countdown on the veil reads clearly.
		_margin.modulate.a = 0.12 if cooling else 1.0
		if not cooling and card != null:
			play_ready()


## The card slides up into its reader slot (draw).
func play_insert(delay: float = 0.0) -> void:
	if not is_node_ready():
		await ready
	_kill_body()
	_body.position = Vector2(0.0, INSERT_OFFSET)
	_body.modulate.a = 0.0
	_body_tween = create_tween().set_parallel()
	_body_tween.tween_property(_body, "position", Vector2.ZERO, 0.32) \
			.set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_body_tween.tween_property(_body, "modulate:a", 1.0, 0.18).set_delay(delay)
	_flash(Color.WHITE, 0.5, 0.3, delay + 0.2)


## The reader reads the card (use): scan line, flash and a little kick.
## uses_left >= 0 punches a use hole at the same time.
func play_read(uses_left: int = -1) -> void:
	if not is_node_ready():
		return
	var color: Color = type_color(card).lightened(0.4)
	_fx.scan_color = color
	_kill_body()
	_body.position = Vector2.ZERO
	_body_tween = create_tween().set_parallel()
	_body_tween.tween_property(_fx, "scan", 1.0, 0.22).from(0.0)
	_body_tween.tween_property(_fx, "scan", -1.0, 0.0).set_delay(0.22)
	_body_tween.tween_property(_body, "position:y", -10.0, 0.08).set_ease(Tween.EASE_OUT)
	_body_tween.tween_property(_body, "position:y", 0.0, 0.25).set_delay(0.08) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_flash(color, 0.9, 0.35)
	if uses_left >= 0:
		_face.uses_left = uses_left
		_body_tween.tween_property(_face, "punch_burst", 0.0, 0.4).from(1.0)


## The card cannot be played: shake. Red flash for energy, dim for the rest.
func play_reject(reason: StringName) -> void:
	if not is_node_ready():
		return
	var palette: NeonPalette = NeonPalette.current()
	_kill_body()
	_body.position = Vector2.ZERO
	_body_tween = create_tween()
	for offset: float in [9.0, -7.0, 5.0, -3.0, 0.0]:
		_body_tween.tween_property(_body, "position:x", offset, 0.045)
	match reason:
		&"no_energy":
			_flash(palette.danger, 0.6, 0.3)
			_pulse_cost()
		&"cooldown", &"jammed":
			_flash(palette.danger, 0.35, 0.25)
		_:
			_flash(palette.text_dim, 0.25, 0.2)


## Cooldown over or the card can be played again: ring out of the card.
func play_ready() -> void:
	if not is_node_ready():
		return
	var color: Color = type_color(card).lightened(0.5)
	_play_ring(color, 0.45)
	_flash(color, 0.45, 0.3)


## Position of the card body (it may be mid-animation), for ghosts.
func get_body_global_position() -> Vector2:
	return _body.global_position if is_node_ready() else global_position


## "MOVIMIENTO · 3 usos · recarga 4 s" when CardData can describe its reuse.
func _type_text() -> String:
	if card == null:
		return ""
	var text: String = TYPE_NAMES[card.card_type]
	if card.has_method(&"get_reuse_text"):
		var reuse: String = str(card.call(&"get_reuse_text"))
		if reuse != "":
			text += " · " + reuse
	return text


func _play_ring(color: Color, time: float) -> void:
	_fx.ring_color = color
	var tween: Tween = create_tween()
	tween.tween_property(_fx, "ring", 1.0, time).from(0.01).set_ease(Tween.EASE_OUT)


func _flash(color: Color, amount: float, time: float, delay: float = 0.0) -> void:
	if _fx_tween != null:
		_fx_tween.kill()
	_fx.flash_color = color
	_fx_tween = create_tween()
	if delay > 0.0:
		_fx_tween.tween_interval(delay)
	_fx_tween.tween_property(_fx, "flash", 0.0, time).from(amount)


func _pulse_cost() -> void:
	if _cost_tween != null:
		_cost_tween.kill()
	_cost_label.pivot_offset = _cost_label.size * 0.5
	_cost_tween = create_tween()
	_cost_tween.tween_property(_cost_label, "scale", Vector2(1.6, 1.6), 0.08)
	_cost_tween.tween_property(_cost_label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)


func _kill_body() -> void:
	if _body_tween != null:
		_body_tween.kill()
		_body.modulate.a = 1.0
		_fx.scan = -1.0


## Pointer, focus or finger on the card.
func set_highlighted(value: bool) -> void:
	_face.hovered = value and not disabled
