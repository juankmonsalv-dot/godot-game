class_name ProfileRescale
extends RefCounted
## Upgrades saves written before hull ×60 and damage ×10
## (docs/decisions/0004-hull-300-damage-30.md): the waiting Echoes and the
## best damage and best hit of each ship. The score did not change scale.

const HULL_FACTOR: int = 60
const DAMAGE_FACTOR: int = 10


static func to_v2(data: Dictionary) -> void:
	var stats: Variant = data.get("stats", {})
	if stats is Dictionary:
		for key: Variant in (stats as Dictionary).keys():
			var id: String = str(key)
			if id.begins_with("best_%s_" % RunSummary.DAMAGE) or id.begins_with("best_%s_" % RunSummary.BEST_HIT):
				stats[key] = int(stats[key]) * DAMAGE_FACTOR
	var echoes: Variant = data.get("echoes", [])
	if not echoes is Array:
		return
	for echo: Variant in echoes:
		if not echo is Dictionary:
			continue
		for field: String in ["hull", "shield"]:
			if echo.has(field):
				echo[field] = int(echo[field]) * HULL_FACTOR
		if echo.has("damage"):
			echo["damage"] = float(echo["damage"]) * DAMAGE_FACTOR
