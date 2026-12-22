class_name SubstatSheet
extends RefCounted
## The niche stats of the ship (docs/design/substats.md) in one place: their
## Spanish names, default values and how to write them. Item cards use it for
## their amber substat line, the pause menu for its Estadísticas list.
## Add a substat: a property on Player (or ScrapField) and an entry here.

## Amber of the substat line on item cards.
const COLOR: Color = Color(1.0, 0.72, 0.28)

enum Kind { MULTIPLIER, CHANCE, FLAT, SECONDS }

## stat -> [name, default value, Kind]. pickup_radius lives on the ScrapField.
const ENTRIES: Dictionary = {
	&"blast_radius_multiplier": ["radio de explosión", 1.0, Kind.MULTIPLIER],
	&"chain_reaction_chance": ["reacción en cadena", 0.0, Kind.CHANCE],
	&"knockback": ["empuje", 0.0, Kind.FLAT],
	&"card_duration_multiplier": ["duración de cartas", 1.0, Kind.MULTIPLIER],
	&"invulnerability_time": ["invulnerabilidad", 0.5, Kind.SECONDS],
	&"crit_chance": ["crítico", 0.0, Kind.CHANCE],
	&"crit_multiplier": ["daño crítico", 2.0, Kind.MULTIPLIER],
	&"max_shield": ["escudo", 0.0, Kind.FLAT],
	&"shield_recharge_delay": ["espera del escudo", 6.0, Kind.SECONDS],
	&"pickup_radius": ["radio de recogida", 34.0, Kind.MULTIPLIER],
}


static func is_substat(stat: StringName) -> bool:
	return ENTRIES.has(stat)


## "+35 % radio de explosión" for one modifier, "" if it is not a substat.
static func describe_modifier(modifier: StatModifier) -> String:
	if modifier == null or not ENTRIES.has(modifier.stat):
		return ""
	var entry: Array = ENTRIES[modifier.stat]
	var kind: int = entry[2]
	var parts: PackedStringArray = PackedStringArray()
	if not is_zero_approx(modifier.percent):
		parts.append("%s\u00a0%%" % _signed(modifier.percent * 100.0))
	if not is_zero_approx(modifier.flat):
		match kind:
			Kind.MULTIPLIER, Kind.CHANCE:
				parts.append("%s\u00a0%%" % _signed(modifier.flat * 100.0))
			Kind.SECONDS:
				parts.append("%s\u00a0s" % _signed(modifier.flat))
			_:
				parts.append(_signed(modifier.flat))
	if parts.is_empty():
		return ""
	var joiner: String = " de " if kind == Kind.FLAT or kind == Kind.SECONDS else " "
	return " y ".join(parts) + joiner + String(entry[0])


## Substat lines of an item, one per line ("" if it has none).
static func describe_item(item: ItemData) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for modifier: StatModifier in item.stat_modifiers:
		var text: String = describe_modifier(modifier)
		if text != "":
			lines.append(text)
	for effect: ItemEffect in item.effects:
		if effect is ScrapFieldStatEffect:
			var text: String = describe_modifier((effect as ScrapFieldStatEffect).modifier)
			if text != "":
				lines.append(text)
	return "\n".join(lines)


## "Radio de explosión: 135 %" for each substat away from its default.
## `scrap_field` may be null.
static func describe_ship(player: Node, scrap_field: Node) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for stat: StringName in ENTRIES:
		var holder: Node = scrap_field if stat == &"pickup_radius" else player
		if holder == null or not (stat in holder):
			continue
		var entry: Array = ENTRIES[stat]
		var value: float = float(holder.get(stat))
		if stat == &"crit_chance" and holder is Player:
			# Items and talents also add chance through bullet modifiers.
			value = (holder as Player).get_projectile_stats().crit_chance
		var default: float = entry[1]
		if is_equal_approx(value, default):
			continue
		var shown: String
		match int(entry[2]):
			Kind.MULTIPLIER:
				shown = "%s\u00a0%%" % format_number(value / default * 100.0 if stat == &"pickup_radius" else value * 100.0)
			Kind.CHANCE:
				shown = "%s\u00a0%%" % format_number(value * 100.0)
			Kind.SECONDS:
				shown = "%s\u00a0s" % format_number(value)
			_:
				shown = format_number(value)
		lines.append("%s: %s" % [_capitalized(String(entry[0])), shown])
	return lines


static func _capitalized(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


static func _signed(value: float) -> String:
	return ("+" if value >= 0.0 else "−") + format_number(absf(value))


## Spanish number: decimal comma, no trailing ",0".
static func format_number(value: float) -> String:
	return String.num(snappedf(value, 0.1), 1).trim_suffix(".0").replace(".", ",")
