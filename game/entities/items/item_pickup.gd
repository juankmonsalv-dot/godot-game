class_name ItemPickup
extends Area2D
## An item lying in the arena. The ship takes it by flying into it.
## Collision: no layer, mask 1 (only notices the player). Bullets ignore it.
##
## Look: a hologram of the item's hardware (ItemIcon) floating over a small
## projector, inside the rarity's mount (ItemFrame). Items are equipment, not
## cards: nothing here is a card or a rectangle.
## Animations by rarity (docs/design/item-visuals.md):
##   appear   1 pop · 2 scan line · 3 beam drop + shock ring · 4 golden warp
##   taken    the hologram flies into the ship and bursts in the rarity colour
##   dismiss  the others switch off like a screen (squash to a line)

signal collected(pickup: ItemPickup)

enum Leave { NONE, TAKEN, DISMISSED }

const RADIUS: float = 26.0
## Half-width of the icon in pixels.
const ICON_SIZE: float = 24.0
const BOB_HEIGHT: float = 5.0
const BOB_SPEED: float = 3.0
## Seconds before it can be taken, so it is never grabbed by accident on spawn.
const ARM_DELAY: float = 0.4
## Seconds the appear animation lasts, per rarity (1-4).
const APPEAR_TIME: Array[float] = [0.35, 0.55, 0.85, 1.4]
const TAKE_TIME: float = 0.42
const DISMISS_TIME: float = 0.28
## Where the projector sits under the icon.
const PAD_Y: float = 58.0

@export var item: ItemData

var _time: float = 0.0
var _taken: bool = false
var _leave: Leave = Leave.NONE
var _leave_time: float = 0.0
var _target: Node2D
var _target_local: Vector2 = Vector2.ZERO
var _burst_done: bool = false
var _warp_done: bool = false

@onready var _name_label: Label = $NameLabel
@onready var _description_label: Label = $DescriptionLabel
## Built in code when the scene has none (the merchant's ShopPickup).
@onready var _curse_label: Label = _get_curse_label()


func _ready() -> void:
	if item == null:
		push_error("ItemPickup: no item assigned")
		return
	_name_label.text = item.display_name
	_name_label.modulate = item.get_rarity_color()
	_description_label.text = "%s · %s" % [item.get_rarity_label(), item.description]
	# Cursed: the price is read before the item is taken.
	_curse_label.visible = item.is_cursed()
	_curse_label.text = "Maldición: %s" % item.get_curse_text() if item.is_cursed() else ""
	_curse_label.add_theme_color_override(&"font_color", ItemData.CURSE_COLOR)
	if item.is_cursed():
		_place_curse_label.call_deferred()
	_set_labels_alpha(0.0)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if item == null:
		return
	var was_armed: bool = _time >= ARM_DELAY
	_time += delta
	if _leave != Leave.NONE:
		_leave_time += delta
		_update_leaving()
		queue_redraw()
		return
	if not was_armed and _time >= ARM_DELAY:
		# The ship may already be on top of it: entering again is not needed.
		for body: Node2D in get_overlapping_bodies():
			_on_body_entered(body)
	var appear: float = get_appear_progress()
	_set_labels_alpha(clampf(appear * 1.6 - 0.6, 0.0, 1.0))
	if item.rarity >= ItemData.Rarity.LEGENDARY and not _warp_done and appear >= 0.5:
		_warp_done = true
		NeonFx.shake(0.25)
		NeonFx.ring(global_position, item.get_rarity_color(), 150.0)
	queue_redraw()


func _get_curse_label() -> Label:
	var label: Label = get_node_or_null(^"CurseLabel") as Label
	if label != null:
		return label
	label = Label.new()
	label.name = &"CurseLabel"
	label.visible = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", 13)
	label.position = Vector2(-115.0, _description_label.position.y + _description_label.size.y)
	label.size = Vector2(230.0, 50.0)
	add_child(label)
	return label


## The curse line goes right under the description, however many lines it has.
func _place_curse_label() -> void:
	var lines: int = maxi(1, _description_label.get_line_count())
	_curse_label.position.y = _description_label.position.y + 4.0 \
			+ float(lines * _description_label.get_line_height())


## 0 when it just spawned, 1 once the appear animation of its rarity ended.
func get_appear_progress() -> float:
	if item == null:
		return 1.0
	return clampf(_time / APPEAR_TIME[clampi(item.rarity, 0, 3)], 0.0, 1.0)


## True once it was taken or dismissed (it only finishes its animation).
func is_leaving() -> bool:
	return _leave != Leave.NONE


## Takes the item (also used by tests). Emits collected only once.
func collect() -> void:
	if _taken:
		return
	_taken = true
	_start_leaving(Leave.TAKEN)
	collected.emit(self)


## Another item was chosen: switch off and vanish without giving anything.
func dismiss() -> void:
	if _leave != Leave.NONE:
		return
	_start_leaving(Leave.DISMISSED)


func _start_leaving(mode: Leave) -> void:
	_leave = mode
	_leave_time = 0.0
	set_deferred(&"monitoring", false)
	if mode == Leave.TAKEN and _target == null:
		_target_local = Vector2.ZERO


func _update_leaving() -> void:
	var duration: float = TAKE_TIME if _leave == Leave.TAKEN else DISMISS_TIME
	var t: float = clampf(_leave_time / duration, 0.0, 1.0)
	_set_labels_alpha(maxf(0.0, 1.0 - t * 3.0))
	if _leave == Leave.TAKEN:
		if is_instance_valid(_target):
			_target_local = to_local(_target.global_position)
		if t >= 0.8 and not _burst_done:
			_burst_done = true
			var at: Vector2 = to_global(_target_local)
			NeonFx.ring(at, item.get_rarity_color(), 40.0 + 25.0 * item.rarity)
			NeonFx.explosion(at, item.color, 10.0 + 4.0 * item.rarity)
	if t >= 1.0:
		queue_free()


func _set_labels_alpha(alpha: float) -> void:
	_name_label.modulate.a = alpha
	_description_label.modulate.a = alpha * 0.75
	_curse_label.modulate.a = alpha


func _draw() -> void:
	if item == null:
		return
	var center := Vector2(0.0, sin(_time * BOB_SPEED) * BOB_HEIGHT)
	match _leave:
		Leave.TAKEN:
			_draw_taken(center)
		Leave.DISMISSED:
			_draw_dismissed(center)
		_:
			_draw_present(center)


## Normal look plus the appear animation of its rarity.
func _draw_present(center: Vector2) -> void:
	var p: float = get_appear_progress()
	var rarity: int = item.rarity
	var rarity_color: Color = item.get_rarity_color()
	var scale_x: float = 1.0
	var scale_y: float = 1.0
	var spread: float = 1.0
	var frame_alpha: float = p
	match rarity:
		ItemData.Rarity.FILLER:
			scale_x = _ease_out_back(p)
			scale_y = scale_x
		ItemData.Rarity.UPGRADE:
			# Scan: the hologram is printed from top to bottom.
			scale_y = clampf(p * 1.25, 0.0, 1.0)
			spread = lerpf(2.2, 1.0, _ease_out(p))
		ItemData.Rarity.KEY:
			# A beam drops from above, then the item pops out of a shock ring.
			var landed: float = clampf((p - 0.4) / 0.6, 0.0, 1.0)
			_draw_beam(center, rarity_color, 1.0 - absf(p - 0.4) * 2.2, 10.0)
			if p > 0.4:
				_draw_shock(center, rarity_color, landed, RADIUS * 3.2)
			scale_x = _ease_out_back(landed)
			scale_y = scale_x
			frame_alpha = landed
		_:
			# Golden warp: a pillar of light, sparks spiral in, then a flash.
			var landed: float = clampf((p - 0.5) / 0.5, 0.0, 1.0)
			_draw_beam(center, rarity_color, minf(1.0, p * 3.0) * (1.0 - landed), 18.0 * (1.0 - p * 0.6))
			if p < 0.5:
				_draw_spiral(center, rarity_color, p / 0.5)
			else:
				_draw_shock(center, rarity_color, landed, RADIUS * 5.0)
				_draw_shock(center, item.color, clampf(landed * 1.4, 0.0, 1.0), RADIUS * 3.0)
				draw_circle(center, RADIUS * 2.0 * (1.0 - landed), ItemIcon.glow(Color(rarity_color, 0.5 * (1.0 - landed)), self, 1.3))
			scale_x = lerpf(1.6, 1.0, _ease_out(landed)) if landed > 0.0 else 0.0
			scale_y = scale_x
			frame_alpha = landed
	_draw_projector(center, rarity_color, frame_alpha)
	ItemFrame.draw_slot(self, center, ICON_SIZE * 1.3, rarity, _time, frame_alpha, spread)
	if item.is_cursed():
		ItemFrame.draw_curse(self, center, ICON_SIZE * 1.3 * spread, _time, frame_alpha)
	if scale_x > 0.01 and scale_y > 0.01:
		var top: float = center.y - ICON_SIZE
		var icon_center := Vector2(center.x, top + ICON_SIZE * scale_y)
		draw_set_transform(icon_center, 0.0, Vector2(scale_x, scale_y))
		ItemIcon.draw_item(self, item, Vector2.ZERO, ICON_SIZE)
		draw_set_transform(Vector2.ZERO)
		if rarity == ItemData.Rarity.UPGRADE and scale_y < 1.0:
			var y: float = top + ICON_SIZE * 2.0 * scale_y
			draw_line(Vector2(-ICON_SIZE * 1.4, y), Vector2(ICON_SIZE * 1.4, y), ItemIcon.glow(rarity_color, self, 1.2), 2.0)


## The hologram flies into the ship, shrinking, leaving a flash behind.
func _draw_taken(center: Vector2) -> void:
	var t: float = clampf(_leave_time / TAKE_TIME, 0.0, 1.0)
	var rarity_color: Color = item.get_rarity_color()
	_draw_shock(center, rarity_color, clampf(t * 1.6, 0.0, 1.0), RADIUS * (2.0 + item.rarity))
	if item.rarity >= ItemData.Rarity.KEY:
		for i: int in 6 + 2 * item.rarity:
			var angle: float = TAU * i / (6.0 + 2.0 * item.rarity)
			var from: Vector2 = center + Vector2.from_angle(angle) * RADIUS * (0.8 + t * 2.5)
			var to: Vector2 = center + Vector2.from_angle(angle) * RADIUS * (1.2 + t * 3.5)
			draw_line(from, to, ItemIcon.glow(Color(rarity_color, 1.0 - t), self, 1.2), 2.0, true)
	var move: float = t * t
	var at: Vector2 = center.lerp(_target_local, move)
	var s: float = lerpf(1.25, 0.35, move)
	draw_line(center, at, ItemIcon.glow(Color(item.color, 0.5 * (1.0 - t)), self), ICON_SIZE * 0.5 * (1.0 - t), true)
	draw_set_transform(at, 0.0, Vector2(s, s))
	ItemIcon.draw_item(self, item, Vector2.ZERO, ICON_SIZE, 1.0 - maxf(0.0, t - 0.8) * 5.0)
	draw_set_transform(Vector2.ZERO)


## Switches off like an old screen: squashes to a bright line and fades.
func _draw_dismissed(center: Vector2) -> void:
	var t: float = clampf(_leave_time / DISMISS_TIME, 0.0, 1.0)
	var rarity_color: Color = item.get_rarity_color()
	ItemFrame.draw_slot(self, center, ICON_SIZE * 1.3, item.rarity, _time, 1.0 - t, 1.0 + t * 0.8, false)
	var squash: float = maxf(0.04, 1.0 - t * 1.6)
	draw_set_transform(center, 0.0, Vector2(1.0 + t * 0.4, squash))
	ItemIcon.draw_item(self, item, Vector2.ZERO, ICON_SIZE, 1.0 - t)
	draw_set_transform(Vector2.ZERO)
	var width: float = ICON_SIZE * 1.4 * (1.0 - t)
	draw_line(center - Vector2(width, 0.0), center + Vector2(width, 0.0), ItemIcon.glow(Color(rarity_color, 1.0 - t), self, 1.2), 2.0)


## Small projector under the item and the faint light cone that holds it.
func _draw_projector(center: Vector2, color: Color, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var pad := Vector2(0.0, PAD_Y)
	var half: float = RADIUS * 0.75
	draw_colored_polygon(PackedVector2Array([pad + Vector2(-half * 0.5, 0.0), center + Vector2(-ICON_SIZE * 1.1, 0.0),
			center + Vector2(ICON_SIZE * 1.1, 0.0), pad + Vector2(half * 0.5, 0.0)]), Color(color, 0.07 * alpha))
	draw_set_transform(pad, 0.0, Vector2(1.0, 0.3))
	draw_arc(Vector2.ZERO, half, 0.0, TAU, 24, ItemIcon.glow(Color(color, 0.8 * alpha), self, 0.7), 2.5, true)
	draw_set_transform(Vector2.ZERO)


func _draw_beam(center: Vector2, color: Color, alpha: float, width: float) -> void:
	if alpha <= 0.0:
		return
	var top := Vector2(center.x, -1200.0)
	draw_colored_polygon(PackedVector2Array([top + Vector2(-width, 0.0), top + Vector2(width, 0.0),
			center + Vector2(width * 0.6, 0.0), center + Vector2(-width * 0.6, 0.0)]),
			ItemIcon.glow(Color(color, 0.4 * alpha), self, 0.5))
	draw_line(top, center, ItemIcon.glow(Color(1.0, 1.0, 1.0, alpha), self, 0.6), maxf(2.0, width * 0.2))


func _draw_shock(center: Vector2, color: Color, t: float, radius: float) -> void:
	if t <= 0.0 or t >= 1.0:
		return
	var r: float = radius * _ease_out(t)
	draw_arc(center, r, 0.0, TAU, 40, ItemIcon.glow(Color(color, 1.0 - t), self, 1.2), 3.0 * (1.0 - t) + 1.0, true)


func _draw_spiral(center: Vector2, color: Color, t: float) -> void:
	for i: int in 10:
		var angle: float = TAU * i / 10.0 + t * 5.0
		var r: float = lerpf(170.0, 6.0, t) * (0.8 + 0.2 * float(i % 2))
		draw_circle(center + Vector2.from_angle(angle) * r, 3.0 + 2.0 * t, ItemIcon.glow(Color(color, 0.4 + 0.6 * t), self, 1.3))


static func _ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)


static func _ease_out_back(t: float) -> float:
	var x: float = clampf(t, 0.0, 1.0)
	var c: float = 1.70158
	return 1.0 + (c + 1.0) * pow(x - 1.0, 3.0) + c * pow(x - 1.0, 2.0)


func _on_body_entered(body: Node2D) -> void:
	if _time >= ARM_DELAY and _leave == Leave.NONE and body is Player:
		_target = body
		collect()
