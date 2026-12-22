class_name BeaconKind
extends RefCounted
## The kinds of route beacon (Juan, 2026-12-21). A special one takes the place of a normal beacon
## and still reveals its portal; what else it does is in BeaconEffects.

enum Type { NORMAL, DRIFTER, GUARDED, PULSE, AID, CORSAIR }

const SPECIALS: Array[Type] = [Type.DRIFTER, Type.GUARDED, Type.PULSE, Type.AID, Type.CORSAIR]
## These bring extra enemies: at most one per floor and never with a boss.
const HOSTILE: Array[Type] = [Type.GUARDED, Type.CORSAIR]

const IDS: Dictionary = {
	Type.DRIFTER: &"drifter",
	Type.GUARDED: &"guarded",
	Type.PULSE: &"pulse",
	Type.AID: &"aid",
	Type.CORSAIR: &"corsair",
}
const LABELS: Dictionary = {
	Type.NORMAL: "Señal sin descifrar",
	Type.DRIFTER: "Señal errante",
	Type.GUARDED: "Señal blindada",
	Type.PULSE: "Señal de pulso",
	Type.AID: "Señal de auxilio",
	Type.CORSAIR: "Señal corsaria",
}
const COLORS: Dictionary = {
	Type.NORMAL: Color(0.55, 1.0, 0.75),
	Type.DRIFTER: Color(0.55, 0.85, 1.0),
	Type.GUARDED: Color(1.0, 0.8, 0.35),
	Type.PULSE: Color(1.0, 0.55, 0.9),
	Type.AID: Color(0.5, 1.0, 0.6),
	Type.CORSAIR: Color(1.0, 0.6, 0.35),
}


## One kind per beacon: each is special with `chance`; no special repeats on the same floor.
static func roll(count: int, chance: float, allow_hostile: bool, rng: RandomNumberGenerator) -> Array[Type]:
	var kinds: Array[Type] = []
	var left: Array[Type] = SPECIALS.duplicate()
	if not allow_hostile:
		_drop_hostile(left)
	for i: int in count:
		if left.is_empty() or rng.randf() >= chance:
			kinds.append(Type.NORMAL)
			continue
		var kind: Type = left[rng.randi_range(0, left.size() - 1)]
		left.erase(kind)
		if kind in HOSTILE:
			_drop_hostile(left)
		kinds.append(kind)
	return kinds


static func _drop_hostile(kinds: Array[Type]) -> void:
	for kind: Type in HOSTILE:
		kinds.erase(kind)
