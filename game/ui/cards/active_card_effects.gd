class_name ActiveCardEffects
extends Control
## Small tags above the hand, one per card effect still running ("the card is
## working"): the card's name in its color and a bar that empties with the time
## left. Floor-long effects show "piso" instead of a bar. Tags slide in, blink
## in their last second and fade out. One draw call per frame, only while a tag
## is visible.

const TAG_SIZE := Vector2(190.0, 30.0)
const TAG_GAP: float = 8.0
const FADE_TIME: float = 0.25

class Tag:
	var card: CardData
	var play_id: int
	## Seconds; <= 0 = until the floor ends.
	var duration: float
	var time_left: float
	var appear: float = 0.0
	var ending: bool = false

var _card_hand: CardHand
var _tags: Array[Tag] = []
var _next_id: int = -1
var _uses_api: bool = false
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0.0, TAG_SIZE.y)
	_font = ThemeDB.fallback_font
	set_process(false)


func bind(card_hand: CardHand) -> void:
	_card_hand = card_hand
	_uses_api = card_hand.has_signal(&"card_effect_started")
	if _uses_api:
		card_hand.connect(&"card_effect_started", _on_effect_started)
		card_hand.connect(&"card_effect_ended", _on_effect_ended)
	else:
		# Before CardHand had effect signals: guess the duration from the card.
		card_hand.card_played.connect(_on_card_played_fallback)


func get_tag_count() -> int:
	return _tags.size()


func _on_effect_started(card: CardData, play_id: int, duration: float) -> void:
	var tag := Tag.new()
	tag.card = card
	tag.play_id = play_id
	tag.duration = duration
	tag.time_left = duration
	_tags.append(tag)
	set_process(true)


func _on_effect_ended(_card: CardData, play_id: int) -> void:
	for tag: Tag in _tags:
		if tag.play_id == play_id:
			tag.ending = true


func _on_card_played_fallback(card: CardData, _slot: int) -> void:
	var duration: float = 0.0
	for effect: CardEffect in card.effects:
		if effect is StatBuffEffect:
			var buff_time: float = (effect as StatBuffEffect).duration
			if buff_time <= 0.0:
				duration = -1.0
				break
			duration = maxf(duration, buff_time)
	if duration != 0.0:
		_on_effect_started(card, _next_id, duration)
		_next_id -= 1


func _process(delta: float) -> void:
	# Fallback only: floor-long effects end when the hand stops (end of floor).
	var floor_over: bool = not _uses_api and _card_hand != null and not _card_hand.is_processing()
	for i: int in range(_tags.size() - 1, -1, -1):
		var tag: Tag = _tags[i]
		if tag.duration > 0.0:
			tag.time_left = maxf(0.0, tag.time_left - delta)
			if tag.time_left <= 0.0 and not _uses_api:
				tag.ending = true
		elif floor_over:
			tag.ending = true
		if tag.ending:
			tag.appear -= delta / FADE_TIME
			if tag.appear <= 0.0:
				_tags.remove_at(i)
		else:
			tag.appear = minf(1.0, tag.appear + delta / FADE_TIME)
	queue_redraw()
	if _tags.is_empty():
		set_process(false)


func _draw() -> void:
	var palette: NeonPalette = NeonPalette.current()
	var x: float = 0.0
	for tag: Tag in _tags:
		var appear: float = clampf(tag.appear, 0.0, 1.0)
		var eased: float = 1.0 - pow(1.0 - appear, 3.0)
		var rect := Rect2(Vector2(x, 12.0 * (1.0 - eased)), TAG_SIZE)
		var color: Color = CardView.type_color(tag.card).lightened(0.3)
		var alpha: float = eased
		if tag.duration > 0.0 and tag.time_left < 1.0 and not tag.ending:
			# Blink in the last second.
			alpha *= 0.55 + 0.45 * absf(cos(tag.time_left * TAU * 2.0))
		_draw_tag(rect, tag, Color(color, alpha), palette, alpha)
		x += (TAG_SIZE.x + TAG_GAP) * eased


func _draw_tag(rect: Rect2, tag: Tag, color: Color, palette: NeonPalette, alpha: float) -> void:
	var cut: float = 8.0
	var points := PackedVector2Array([
		rect.position + Vector2(cut, 0.0), Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y), rect.position + Vector2(0.0, cut),
		rect.position + Vector2(cut, 0.0),
	])
	draw_colored_polygon(points.slice(0, 5), Color(0.04, 0.06, 0.13, 0.9 * alpha))
	draw_polyline(points, color, 1.5)
	var name_text: String = tag.card.display_name
	draw_string(_font, rect.position + Vector2(10.0, 17.0), name_text, HORIZONTAL_ALIGNMENT_LEFT,
			TAG_SIZE.x - 56.0, 13, Color(palette.text, alpha))
	var right: String = "piso" if tag.duration <= 0.0 else "%.0f s" % ceilf(tag.time_left)
	var right_size: Vector2 = _font.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	draw_string(_font, Vector2(rect.end.x - right_size.x - 8.0, rect.position.y + 17.0), right,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)
	var bar := Rect2(rect.position.x + 8.0, rect.end.y - 6.0, rect.size.x - 16.0, 2.0)
	if tag.duration > 0.0:
		draw_rect(bar, Color(color, 0.2 * alpha))
		bar.size.x *= tag.time_left / tag.duration
	draw_rect(bar, color)
