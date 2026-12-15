extends RefCounted
## Shape designs for the pixel art test room (issue #67). Unit coordinates 0..1, nose pointing up.
## Each part: "polys" and/or "ellipses", a colour "ramp" (dark -> light), "k" = dome height and
## optional "lift" (drawn raised on top, like a canopy). See pixel_baker.gd for the recipe.

const HULL := ["#2a5fae", "#3574c4", "#4189d8", "#55a2ea", "#84c6ff", "#d4f0ff"]
const WING := ["#2e4a8e", "#3a5ca6", "#4870bc", "#5a88d2", "#86aee6", "#d6e8ff"]
const POD := ["#4a2e6a", "#5e3a80", "#764c98", "#8e62b0", "#c07acc", "#f0c8f4"]
const GLASS := ["#04202a", "#0a4a5a", "#12808e", "#2ed0d8", "#9cfbff", "#ffffff"]
const CRIMSON := ["#1c0410", "#4a0a26", "#8a1440", "#d02a5a", "#ff6f8c", "#ffd6de"]
const AMBER := ["#2a1400", "#6a3800", "#b86a00", "#ffb020", "#ffe27a", "#ffffff"]
const TOXIC := ["#04180e", "#0a3a22", "#13663a", "#25a055", "#6fe08a", "#d8ffd8"]
const STEEL := ["#101018", "#24263a", "#3c4260", "#5e6a8e", "#9aa8c8", "#e6ecff"]
const EMBER := ["#1e0a04", "#4a1a08", "#8a3410", "#d0601c", "#ffa048", "#ffe2b8"]
const ORB := ["#2a0626", "#5e0e52", "#9a1e83", "#d63fb8", "#ff8fe6", "#ffe4fa"]


static func player() -> Dictionary:
	return {
		"name": "Jugador",
		"parts": [
			_part(WING, 0.35, [
				_poly([0.40, 0.40, 0.06, 0.72, 0.08, 0.80, 0.40, 0.70]),
				_poly([0.60, 0.40, 0.94, 0.72, 0.92, 0.80, 0.60, 0.70]),
			]),
			_part(POD, 0.8, [], [Rect2(0.16, 0.52, 0.12, 0.34), Rect2(0.72, 0.52, 0.12, 0.34)]),
			_part(HULL, 1.0, [_poly([0.5, 0.04, 0.6, 0.30, 0.62, 0.70, 0.56, 0.88, 0.44, 0.88, 0.38, 0.70, 0.40, 0.30])]),
			_part(GLASS, 1.2, [], [Rect2(0.455, 0.26, 0.09, 0.2)], 0.3),
		],
		"paints": [
			{"polys": [_poly([0.49, 0.48, 0.51, 0.48, 0.51, 0.86, 0.49, 0.86])], "part": 2, "darken": true},
			{"polys": [_poly([0.0, 0.62, 0.30, 0.62, 0.30, 0.69, 0.0, 0.69]),
					_poly([0.70, 0.62, 1.0, 0.62, 1.0, 0.69, 0.70, 0.69])], "part": 0, "color": Color("#ff4fd8")},
			{"polys": [_poly([0.40, 0.74, 0.43, 0.74, 0.43, 0.82, 0.40, 0.82]),
					_poly([0.57, 0.74, 0.60, 0.74, 0.60, 0.82, 0.57, 0.82])], "part": 2, "darken": true},
		],
		"lights": [{"pos": Vector2(0.13, 0.73), "color": Color("#ffe65c")}, {"pos": Vector2(0.87, 0.73), "color": Color("#ffe65c")}],
		"engines": [Vector2(0.22, 0.87), Vector2(0.78, 0.87), Vector2(0.5, 0.89)],
		"rim": Color("#5ff6ff"),
		"contrast": 0.5,  # Juan: light blue and a slightly darker blue, never near-black
		"glow": Color(1.0, 0.55, 0.2),
	}


## Fast dart that rushes the player.
static func chaser() -> Dictionary:
	return {
		"name": "Perseguidor",
		"parts": [
			_part(CRIMSON, 1.0, [_poly([0.5, 0.04, 0.70, 0.55, 0.88, 0.88, 0.5, 0.72, 0.12, 0.88, 0.30, 0.55])]),
			_part(AMBER, 1.2, [], [Rect2(0.42, 0.30, 0.16, 0.2)], 0.3),
		],
		"paints": [{"polys": [_poly([0.18, 0.74, 0.32, 0.64, 0.34, 0.70, 0.22, 0.80]),
				_poly([0.82, 0.74, 0.68, 0.64, 0.66, 0.70, 0.78, 0.80])], "part": 0, "darken": true}],
		"engines": [Vector2(0.5, 0.74)],
		"rim": Color("#ff4fd8"),
		"glow": Color(1.0, 0.25, 0.45),
	}


## Long-range shooter with a long barrel.
static func sniper() -> Dictionary:
	return {
		"name": "Francotirador",
		"parts": [
			_part(TOXIC, 0.5, [_poly([0.42, 0.52, 0.22, 0.56, 0.22, 0.70, 0.42, 0.74]), _poly([0.58, 0.52, 0.78, 0.56, 0.78, 0.70, 0.58, 0.74])]),
			_part(TOXIC, 0.8, [], [Rect2(0.12, 0.44, 0.16, 0.38), Rect2(0.72, 0.44, 0.16, 0.38)]),
			_part(STEEL, 1.0, [_poly([0.5, 0.02, 0.55, 0.22, 0.58, 0.60, 0.66, 0.92, 0.34, 0.92, 0.42, 0.60, 0.45, 0.22])]),
			_part(GLASS, 1.2, [], [Rect2(0.45, 0.46, 0.1, 0.16)], 0.3),
		],
		"paints": [{"polys": [_poly([0.47, 0.04, 0.53, 0.04, 0.53, 0.30, 0.47, 0.30])], "part": 2, "darken": true}],
		"engines": [Vector2(0.2, 0.82), Vector2(0.8, 0.82)],
		"rim": Color("#9dff5c"),
		"glow": Color(0.5, 1.0, 0.3),
	}


## Heavy armoured ship with a front shield.
static func bulwark() -> Dictionary:
	return {
		"name": "Baluarte",
		"parts": [
			_part(EMBER, 1.0, [_poly([0.5, 0.14, 0.84, 0.32, 0.88, 0.72, 0.5, 0.92, 0.12, 0.72, 0.16, 0.32])]),
			_part(STEEL, 0.7, [_poly([0.16, 0.18, 0.5, 0.03, 0.84, 0.18, 0.76, 0.28, 0.5, 0.17, 0.24, 0.28])]),
			_part(AMBER, 1.2, [], [Rect2(0.38, 0.42, 0.24, 0.24)], 0.3),
		],
		"paints": [
			{"polys": [_poly([0.2, 0.70, 0.36, 0.78, 0.35, 0.81, 0.19, 0.73]), _poly([0.8, 0.70, 0.64, 0.78, 0.65, 0.81, 0.81, 0.73])], "part": 0, "darken": true},
			{"polys": [_poly([0.18, 0.40, 0.26, 0.38, 0.26, 0.56, 0.18, 0.58]), _poly([0.82, 0.40, 0.74, 0.38, 0.74, 0.56, 0.82, 0.58])], "part": 0, "color": Color("#ffd23a")},
		],
		"lights": [{"pos": Vector2(0.5, 0.86), "color": Color("#ff4fd8")}],
		"engines": [Vector2(0.36, 0.88), Vector2(0.64, 0.88)],
		"rim": Color("#ffb04a"),
		"glow": Color(1.0, 0.5, 0.15),
	}


## Floating mine: a sphere with spikes (round, so turning barely changes it).
static func mine() -> Dictionary:
	return {
		"name": "Mina",
		"parts": [
			_part(STEEL, 0.6, [_poly([0.5, 0.0, 0.58, 0.2, 0.42, 0.2]), _poly([0.5, 1.0, 0.42, 0.8, 0.58, 0.8]),
					_poly([0.0, 0.5, 0.2, 0.42, 0.2, 0.58]), _poly([1.0, 0.5, 0.8, 0.58, 0.8, 0.42])]),
			_part(ORB, 1.0, [], [Rect2(0.12, 0.12, 0.76, 0.76)]),
		],
		"paints": [
			{"ellipses": [Rect2(0.36, 0.36, 0.28, 0.28)], "part": 1, "color": Color("#ff4fd8")},
			{"ellipses": [Rect2(0.41, 0.41, 0.18, 0.18)], "part": 1, "color": Color("#1a0418")},
		],
		"rim": Color("#ff8fe6"),
		"glow": Color(1.0, 0.3, 0.85),
	}


static func _part(ramp: Array, k: float, polys: Array, ellipses: Array = [], lift: float = 0.0) -> Dictionary:
	return {"ramp": PackedColorArray(ramp.map(func(h: String) -> Color: return Color(h))),
			"k": k, "polys": polys, "ellipses": ellipses, "lift": lift}


static func _poly(xy: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in range(0, xy.size(), 2):
		points.append(Vector2(xy[i], xy[i + 1]))
	return points
