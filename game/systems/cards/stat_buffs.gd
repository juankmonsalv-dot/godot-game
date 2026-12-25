class_name StatBuffs
extends Node
## Applies temporary stat changes to the player and undoes them later.
## Each buff remembers exactly how much it added, so it can coexist with
## other changes (talents, items) to the same property.
## add_timed() does the same for any other temporary change (a borrowed item
## effect): it keeps an undo callable and calls it when the time runs out or
## the floor ends.

signal buffs_changed()

class Buff:
	var target: Node
	var stat: StringName
	var delta: float
	var time_left: float  # <= 0 means "until end of floor"
	## Set for add_timed() entries (stat is empty then).
	var undo: Callable

## Timed buffs last this much longer (Player.card_duration_multiplier).
## CardHand sets it before each card is played.
var duration_multiplier: float = 1.0
var _buffs: Array[Buff] = []
var _timed_count: int = 0


func _ready() -> void:
	set_process(false)


func add_buff(target: Node, stat: StringName, flat: float, percent: float, duration: float) -> void:
	if target == null or not (stat in target):
		push_warning("StatBuffs: target has no property '%s'" % stat)
		return
	var current: Variant = target.get(stat)
	# Percent applies to the value without other card buffs, so they add up
	# instead of compounding (two +50 % = +100 %).
	var delta: float = _get_unbuffed(target, stat, float(current)) * percent + flat
	if current is int:
		delta = roundf(delta)
		if delta == 0.0:
			return
	target.set(stat, _add(current, delta))
	var buff := Buff.new()
	buff.target = target
	buff.stat = stat
	buff.delta = delta
	buff.time_left = scaled_duration(duration)
	_buffs.append(buff)
	if duration > 0.0:
		_timed_count += 1
		set_process(true)
	buffs_changed.emit()


## `duration` stretched by duration_multiplier (0 or less stays "until the floor ends").
func scaled_duration(duration: float) -> float:
	return duration * duration_multiplier if duration > 0.0 else duration


## Keeps a temporary change that is not a stat: `undo` is called once, when
## `duration` seconds pass (0 or less = until the floor ends) or on clear().
func add_timed(undo: Callable, duration: float) -> void:
	var buff := Buff.new()
	buff.undo = undo
	buff.time_left = scaled_duration(duration)
	_buffs.append(buff)
	if duration > 0.0:
		_timed_count += 1
		set_process(true)
	buffs_changed.emit()


## Removes every buff, including the ones that last until the end of the floor.
func clear() -> void:
	for buff: Buff in _buffs:
		_revert(buff)
	_buffs.clear()
	_timed_count = 0
	set_process(false)
	buffs_changed.emit()


## Takes the stat buffs off for a moment; resume() puts the same amounts back.
func suspend() -> void:
	_shift(-1.0)


func resume() -> void:
	_shift(1.0)


func _shift(direction: float) -> void:
	for buff: Buff in _buffs:
		if buff.stat != &"" and is_instance_valid(buff.target):
			buff.target.set(buff.stat, _add(buff.target.get(buff.stat), buff.delta * direction))


func get_active_count() -> int:
	return _buffs.size()


func _process(delta: float) -> void:
	# Only runs while timed buffs exist.
	var removed: bool = false
	for i: int in range(_buffs.size() - 1, -1, -1):
		var buff: Buff = _buffs[i]
		if buff.time_left <= 0.0:
			continue
		buff.time_left -= delta
		if buff.time_left <= 0.0:
			_revert(buff)
			_buffs.remove_at(i)
			_timed_count -= 1
			removed = true
	if _timed_count <= 0:
		set_process(false)
	if removed:
		buffs_changed.emit()


func _get_unbuffed(target: Node, stat: StringName, current: float) -> float:
	for buff: Buff in _buffs:
		if buff.target == target and buff.stat == stat:
			current -= buff.delta
	return current


func _revert(buff: Buff) -> void:
	if buff.undo.is_valid():
		buff.undo.call()
	elif is_instance_valid(buff.target):
		buff.target.set(buff.stat, _add(buff.target.get(buff.stat), -buff.delta))


static func _add(value: Variant, delta: float) -> Variant:
	if value is int:
		return int(value) + int(delta)
	return float(value) + delta
