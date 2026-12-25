class_name ItemIconDesignsFactions
extends RefCounted
## Detailed icons of the faction items. Same builder and materials as
## ItemIconDesignsFine; BLACK needs ItemIcon._bake to darken tints below v 0.25
## (PixelDesigns.ramp_for(tint, 1.0, 0.5)). The item's own colour is its faction's colour.

const STEEL: Color = Color(0.56, 0.63, 0.74)
const DARK: Color = Color(0.27, 0.31, 0.42)
const BRASS: Color = Color(0.9, 0.66, 0.26)
const RED: Color = Color(0.95, 0.27, 0.25)
const ROCK: Color = Color(0.56, 0.47, 0.4)
const WOOD: Color = Color(0.62, 0.4, 0.22)
const PAPER: Color = Color(0.93, 0.88, 0.74)
const PLUM: Color = Color(0.5, 0.25, 0.7)
const BONE: Color = Color(0.86, 0.78, 0.68)
const BLACK: Color = Color(0.16, 0.15, 0.22)


static func build(id: StringName) -> ItemIconShape:
	var s := ItemIconShape.new().fine()
	match id:
		# --- miners ---------------------------------------------------------------
		&"hard_hat":
			s.solid([-0.72, 0.3, -0.7, -0.1, -0.5, -0.45, -0.2, -0.62, 0.2, -0.62, 0.5, -0.45, 0.7, -0.1, 0.72, 0.3])
			s.solid([-0.16, -0.74, 0.16, -0.74, 0.2, 0.3, -0.2, 0.3])
			s.solid([-0.95, 0.3, 0.95, 0.3, 0.86, 0.52, -0.86, 0.52])
			s.tint(DARK).rect(0.0, -0.12, 0.5, 0.42)
			s.tint(PAPER).bright(_ngon(0.0, -0.12, 0.15, 16))
			s.tint(DARK).detail([-0.5, -0.2, -0.42, 0.22]).detail([0.5, -0.2, 0.42, 0.22])
		&"ore_cart":
			s.tint(ROCK).solid([-0.62, -0.2, -0.4, -0.6, -0.1, -0.45, 0.1, -0.78, 0.42, -0.5, 0.62, -0.2])
			s.untint().bright([-0.4, -0.4, -0.28, -0.5, -0.18, -0.36, -0.3, -0.26]).bright([0.12, -0.55, 0.26, -0.6, 0.3, -0.42, 0.16, -0.38])
			s.solid([-0.82, -0.22, 0.82, -0.22, 0.6, 0.45, -0.6, 0.45])
			s.tint(DARK).solid([-0.4, -0.05, -0.2, -0.05, -0.36, 0.3, -0.52, 0.3]).solid([0.0, -0.05, 0.2, -0.05, 0.04, 0.3, -0.16, 0.3])
			s.solid([0.4, -0.05, 0.6, -0.05, 0.44, 0.3, 0.24, 0.3])
			s.tint(STEEL).rect(0.0, -0.22, 1.74, 0.12).rect(0.0, 0.88, 1.9, 0.1)
			s.disc(-0.4, 0.6, 0.22).disc(0.4, 0.6, 0.22).tint(DARK).disc(-0.4, 0.6, 0.08).disc(0.4, 0.6, 0.08)
		&"sticky_charge":
			for x: float in [-0.42, 0.0, 0.42]:
				s.tint(RED).rect(x, 0.12, 0.36, 1.3)
				s.tint(PAPER).rect(x, -0.5, 0.36, 0.1).rect(x, 0.74, 0.36, 0.1)
			s.tint(DARK).rect(0.0, 0.12, 1.4, 0.5)
			s.untint().rect(0.0, 0.12, 0.8, 0.34)
			s.tint(DARK)
			ItemIconDesignsFine._digit(s, -0.16, 0.12, [1, 0, 0, 0, 0, 0, 0])
			ItemIconDesignsFine._digit(s, -0.16, 0.12, [0, 1, 1, 0, 0, 0, 0])
			ItemIconDesignsFine._digit(s, 0.16, 0.12, [1, 0, 1, 1, 0, 1, 1])
			s.tint(BRASS).line([0.0, -0.55, 0.1, -0.75, 0.4, -0.78]).line([-0.42, -0.55, -0.2, -0.7, 0.0, -0.62])
			s.untint().star(0.55, -0.78, 0.2, 0.08, 6)
		&"mother_lode":
			s.tint(ROCK).solid([-0.9, 0.3, -0.7, -0.4, -0.2, -0.82, 0.4, -0.75, 0.85, -0.25, 0.9, 0.4, 0.45, 0.85, -0.4, 0.88])
			s.solid([-0.7, -0.4, -0.2, -0.82, -0.05, -0.35, -0.42, -0.05]).solid([0.45, 0.85, 0.9, 0.4, 0.5, 0.25, 0.25, 0.55])
			s.untint().solid([-0.55, 0.45, -0.2, 0.05, 0.05, 0.1, 0.35, -0.4, 0.55, -0.35, 0.25, 0.25, 0.0, 0.35, -0.35, 0.7])
			s.bright([-0.42, 0.46, -0.24, 0.2, -0.08, 0.24, -0.28, 0.54]).bright([0.02, 0.16, 0.2, -0.02, 0.24, 0.14, 0.1, 0.26]).bright([0.3, -0.18, 0.42, -0.34, 0.48, -0.26, 0.36, -0.06])
			s.tint(DARK).detail([-0.6, 0.0, -0.42, 0.2, -0.65, 0.35]).detail([0.6, 0.0, 0.5, 0.15])
		# --- carnival -------------------------------------------------------------
		&"prize_ticket":
			s.place(0.0, 0.0, -18.0).tint(PAPER)
			s.solid([-0.9, -0.45, 0.9, -0.45, 0.9, -0.14, 0.78, 0.0, 0.9, 0.14, 0.9, 0.45, -0.9, 0.45, -0.9, 0.14, -0.78, 0.0, -0.9, -0.14])
			s.untint().rect(-0.12, 0.0, 1.0, 0.66).tint(BRASS).star(-0.12, 0.0, 0.3, 0.13, 5)
			s.untint()
			for y: float in [-0.32, -0.12, 0.08, 0.28]:
				s.line([0.52, y, 0.52, y + 0.08])
			s.line([0.64, -0.2, 0.74, -0.2]).line([0.64, 0.2, 0.74, 0.2]).reset()
		&"cotton_candy":
			s.tint(PAPER).solid([-0.2, 0.2, 0.2, 0.2, 0.03, 0.97, -0.03, 0.97])
			s.tint(PLUM).disc(-0.42, 0.02, 0.36).disc(0.42, 0.02, 0.36)
			s.untint().disc(0.0, 0.12, 0.36).disc(-0.36, -0.36, 0.36).disc(0.36, -0.36, 0.36).disc(0.0, -0.6, 0.34).disc(0.0, -0.2, 0.36)
			s.tint(PAPER).detail_arc(0.0, -0.22, 0.2, 180.0, 330.0).detail_arc(-0.38, -0.38, 0.18, 170.0, 300.0).detail_arc(0.38, -0.38, 0.18, 200.0, 340.0)
			s.dot(-0.1, -0.66, 0.05).dot(0.44, 0.02, 0.05).dot(-0.5, -0.04, 0.05)
		&"rubber_ball":
			s.disc(0.2, -0.22, 0.66, 32)
			s.tint(PAPER).solid([-0.42, -0.42, -0.22, -0.7, 0.32, 0.4, 0.06, 0.42]).solid([0.3, -0.87, 0.6, -0.74, 0.84, -0.05, 0.72, 0.16])
			s.tint(BRASS).star(0.2, -0.22, 0.24, 0.11, 5)
			s.tint(STEEL).line([-0.95, 0.9, 0.95, 0.9]).tint(BRASS).line([-0.95, 0.1, -0.62, 0.8, -0.35, 0.5]).line([-0.3, 0.68, 0.0, 0.78]).line([0.3, 0.7, 0.55, 0.62])
		&"ringmaster_hat":
			s.tint(BLACK).solid([-0.55, -0.82, 0.55, -0.82, 0.44, 0.35, -0.44, 0.35])
			s.untint().solid([-0.48, -0.02, 0.48, -0.02, 0.44, 0.35, -0.44, 0.35])
			s.tint(BLACK).solid([-0.95, 0.3, -0.7, 0.42, 0.7, 0.42, 0.95, 0.3, 0.8, 0.66, -0.8, 0.66])
			s.tint(BRASS).star(0.0, 0.16, 0.22, 0.1, 5)
			s.untint().star(-0.74, -0.5, 0.18, 0.06, 4).tint(BRASS).star(0.78, -0.3, 0.2, 0.07, 4).star(0.68, -0.8, 0.12, 0.05, 4)
			s.tint(PAPER).detail([-0.4, -0.7, -0.34, -0.12])
		# --- clockmakers ----------------------------------------------------------
		&"spare_mainspring":
			s.tint(BRASS).disc(0.0, 0.18, 0.74, 32).tint(DARK).disc(0.0, 0.18, 0.6, 32)
			var coil: Array = []
			for i: int in 61:
				var a: float = TAU * i / 20.0
				var r: float = 0.08 + 0.46 * i / 60.0
				coil.append_array([cos(a) * r, 0.18 + sin(a) * r])
			s.untint().line(coil).tint(BRASS).disc(0.0, 0.18, 0.1)
			s.rect(0.0, -0.62, 0.14, 0.22).solid([-0.08, -0.7, -0.42, -0.95, -0.42, -0.6]).solid([0.08, -0.7, 0.42, -0.95, 0.42, -0.6])
		&"pocket_watch":
			s.tint(BRASS).arc(0.0, -0.74, 0.18, 0.0, 360.0).rect(0.0, -0.54, 0.24, 0.16)
			s.disc(0.0, 0.2, 0.74, 32).untint().disc(0.0, 0.2, 0.58, 32)
			s.tint(DARK)
			for i: int in 12:
				var a: float = TAU * i / 12.0
				s.line([cos(a) * 0.46, 0.2 + sin(a) * 0.46, cos(a) * 0.53, 0.2 + sin(a) * 0.53])
			s.line([0.0, 0.2, 0.0, -0.18]).line([0.0, 0.2, 0.26, 0.34]).tint(RED).line([0.0, 0.2, -0.3, 0.42]).dot(0.0, 0.2, 0.06)
			s.tint(BRASS).line([0.18, -0.74, 0.5, -0.9, 0.7, -0.7, 0.92, -0.8])
		&"borrowed_minute":
			s.tint(BRASS).rect(0.0, -0.84, 1.2, 0.18).rect(0.0, 0.84, 1.2, 0.18).rect(-0.52, 0.0, 0.09, 1.5).rect(0.52, 0.0, 0.09, 1.5)
			s.tint(STEEL).solid([-0.4, -0.75, 0.4, -0.75, 0.36, -0.4, 0.07, 0.0, 0.36, 0.4, 0.4, 0.75, -0.4, 0.75, -0.36, 0.4, -0.07, 0.0, -0.36, -0.4])
			s.untint().bright([-0.28, -0.42, 0.28, -0.42, 0.04, -0.08, -0.04, -0.08]).bright([-0.32, 0.7, 0.0, 0.36, 0.32, 0.7]).line([0.0, -0.05, 0.0, 0.4])
			s.tint(RED).disc(0.55, 0.45, 0.36).tint(PAPER).line([0.55, 0.24, 0.55, 0.46, 0.7, 0.56])
		&"midnight_bell":
			s.tint(BRASS).arc(0.0, -0.78, 0.14, 0.0, 360.0)
			s.solid([-0.2, -0.62, 0.2, -0.62, 0.42, -0.35, 0.5, 0.2, 0.76, 0.5, -0.76, 0.5, -0.5, 0.2, -0.42, -0.35])
			s.rect(0.0, 0.54, 1.6, 0.16).tint(DARK).disc(0.0, 0.74, 0.16)
			s.untint().disc(0.0, 0.0, 0.32, 24).tint(DARK).line([0.0, 0.0, 0.0, -0.22]).line([0.03, 0.0, 0.03, -0.16])
			s.untint().arc(0.0, 0.0, 0.86, -40.0, 10.0).arc(0.0, 0.0, 0.86, 170.0, 220.0)
		# --- mycelium -------------------------------------------------------------
		&"cap_shield":
			s.tint(BONE).solid([-0.18, 0.1, 0.18, 0.1, 0.26, 0.9, -0.26, 0.9])
			s.untint().solid([-0.6, 0.12, 0.6, 0.12, 0.3, 0.34, -0.3, 0.34])
			s.tint(BONE).solid([-0.95, 0.12, -0.85, -0.3, -0.5, -0.68, 0.0, -0.82, 0.5, -0.68, 0.85, -0.3, 0.95, 0.12])
			s.untint().bright(_ngon(-0.42, -0.3, 0.14, 12)).bright(_ngon(0.12, -0.5, 0.16, 12)).bright(_ngon(0.52, -0.16, 0.12, 12)).bright(_ngon(-0.02, -0.08, 0.09, 10))
			s.arc(0.0, 0.12, 0.98, 200.0, 250.0).arc(0.0, 0.12, 0.98, 290.0, 340.0)
		&"root_network":
			var nodes: Array[Vector2] = [Vector2(0.0, -0.05), Vector2(-0.68, -0.55), Vector2(0.62, -0.66), Vector2(0.74, 0.35), Vector2(-0.05, 0.78), Vector2(-0.76, 0.3)]
			s.tint(WOOD)
			for i: int in range(1, 6):
				var side: Vector2 = (nodes[i]).orthogonal().normalized() * 0.09
				s.solid([side.x, side.y - 0.05, nodes[i].x, nodes[i].y, -side.x, -side.y - 0.05])
			s.untint()
			for i: int in range(1, 6):
				var next: Vector2 = nodes[i % 5 + 1]
				var bend: Vector2 = (nodes[i] + next) * 0.42
				s.line([nodes[i].x, nodes[i].y, bend.x, bend.y, next.x, next.y])
				s.disc(nodes[i].x, nodes[i].y, 0.17)
			s.tint(BONE).disc(0.0, -0.05, 0.28).untint().dot(0.0, -0.05, 0.12)
		&"fruiting_body":
			s.tint(ROCK).solid([-0.95, 0.72, -0.5, 0.58, 0.5, 0.58, 0.95, 0.72, 0.7, 0.92, -0.7, 0.92])
			for m: Array in [[-0.6, 0.05, 0.55], [0.62, -0.05, 0.6], [0.0, -0.5, 0.95]]:
				s.tint(BONE).solid([m[0] - 0.12 * m[2], m[1], m[0] + 0.12 * m[2], m[1], m[0] + 0.18 * m[2], 0.68, m[0] - 0.18 * m[2], 0.68])
				s.untint().solid([m[0] - 0.62 * m[2], m[1] + 0.14, m[0] - 0.4 * m[2], m[1] - 0.24 * m[2], m[0], m[1] - 0.42 * m[2], m[0] + 0.4 * m[2], m[1] - 0.24 * m[2], m[0] + 0.62 * m[2], m[1] + 0.14])
				s.tint(PAPER).dot(m[0] - 0.2 * m[2], m[1] - 0.08, 0.06).dot(m[0] + 0.22 * m[2], m[1] - 0.1, 0.05)
			s.untint().line([-0.6, 0.74, -0.2, 0.8, 0.2, 0.74, 0.62, 0.8])
		# --- eclipse --------------------------------------------------------------
		&"lantern":
			s.tint(BLACK).arc(0.0, -0.68, 0.24, 180.0, 360.0)
			s.solid([-0.18, -0.7, 0.18, -0.7, 0.5, -0.42, -0.5, -0.42]).rect(0.0, 0.7, 1.0, 0.2).rect(0.0, 0.14, 0.84, 0.96)
			s.tint(BRASS).rect(0.0, 0.14, 0.62, 0.78)
			s.untint().bright([0.0, -0.18, 0.18, 0.14, 0.14, 0.36, -0.14, 0.36, -0.18, 0.14])
			s.tint(BLACK).line([-0.24, -0.26, -0.24, 0.54]).line([0.24, -0.26, 0.24, 0.54])
			s.untint().line([-0.62, 0.1, -0.9, 0.1]).line([0.62, 0.1, 0.9, 0.1]).line([-0.62, -0.2, -0.84, -0.34]).line([0.62, -0.2, 0.84, -0.34]).line([-0.62, 0.4, -0.84, 0.54]).line([0.62, 0.4, 0.84, 0.54])
		&"broken_crown":
			s.tint(BRASS).solid([-0.85, 0.5, -0.92, -0.35, -0.55, 0.05, -0.36, -0.7, -0.08, 0.0, -0.18, 0.2, -0.04, 0.5])
			s.place(0.1, 0.08, 14.0).solid([0.02, 0.45, 0.1, 0.15, 0.0, -0.05, 0.3, -0.66, 0.46, 0.0, 0.82, -0.42, 0.76, 0.45]).reset()
			s.tint(BLACK).solid([-0.85, 0.5, -0.04, 0.5, -0.1, 0.72, -0.8, 0.72])
			s.untint().gem(-0.45, 0.28, 0.2).tint(RED).gem(0.5, 0.32, 0.18)
			s.untint().dot(-0.92, -0.4, 0.07).dot(-0.36, -0.75, 0.07).dot(0.52, -0.5, 0.07).line([0.02, 0.62, 0.1, 0.8]).line([0.0, -0.2, 0.06, -0.4])
		&"own_shadow":
			s.place(-0.22, 0.2).tint(BLACK).solid([0.0, -0.8, 0.2, -0.2, 0.7, 0.3, 0.62, 0.5, 0.2, 0.36, 0.0, 0.6, -0.2, 0.36, -0.62, 0.5, -0.7, 0.3, -0.2, -0.2])
			s.place(0.26, -0.12).tint(STEEL).solid([0.0, -0.8, 0.2, -0.2, 0.7, 0.3, 0.62, 0.5, 0.2, 0.36, 0.0, 0.6, -0.2, 0.36, -0.62, 0.5, -0.7, 0.3, -0.2, -0.2])
			s.untint().bright([0.0, -0.4, 0.09, -0.08, 0.0, 0.08, -0.09, -0.08]).detail([-0.2, 0.2, -0.5, 0.36]).detail([0.2, 0.2, 0.5, 0.36]).reset()
			s.line([-0.92, 0.2, -0.92, 0.5]).line([-0.7, 0.86, -0.4, 0.92])
		&"total_eclipse":
			for i: int in 16:
				var a: float = TAU * i / 16.0
				var reach: float = 0.96 if i % 2 == 0 else 0.8
				s.bright([cos(a - 0.09) * 0.6, sin(a - 0.09) * 0.6, cos(a) * reach, sin(a) * reach, cos(a + 0.09) * 0.6, sin(a + 0.09) * 0.6])
			s.disc(0.0, 0.0, 0.66, 36).tint(BLACK).disc(0.03, 0.03, 0.55, 36)
			s.untint().dot(-0.42, -0.42, 0.13)
		# --- signal ---------------------------------------------------------------
		&"white_noise":
			s.tint(DARK).line([-0.1, -0.6, -0.45, -0.95]).line([0.1, -0.6, 0.45, -0.95])
			s.tint(STEEL).rect(0.0, 0.1, 1.8, 1.3).tint(BLACK).rect(-0.2, 0.1, 1.16, 1.0)
			for i: int in 34:
				var x: float = -0.68 + fmod(i * 0.37, 0.96)
				var y: float = -0.3 + fmod(i * 0.23, 0.82)
				s.tint([PAPER, STEEL][i % 2] if i % 5 != 0 else DARK).bright_rect(x, y, 0.1, 0.05)
			s.untint().bright_rect(-0.3, 0.12, 0.9, 0.08).bright_rect(-0.05, 0.24, 0.6, 0.05).disc(0.65, -0.2, 0.13).disc(0.65, 0.12, 0.13)
			s.tint(DARK).line([0.55, 0.38, 0.76, 0.38]).line([0.55, 0.5, 0.76, 0.5])
		&"homemade_antenna":
			s.tint(WOOD).rect(0.0, 0.84, 1.1, 0.2).tint(STEEL).rect(0.0, 0.1, 0.1, 1.4)
			s.line([-0.6, -0.1, 0.6, -0.1]).line([-0.45, 0.14, 0.45, 0.14]).line([-0.32, 0.38, 0.32, 0.38]).rect(-0.6, -0.1, 0.07, 0.24).rect(0.6, -0.1, 0.07, 0.24)
			s.tint(RED).rect(0.0, 0.56, 0.24, 0.16).tint(BRASS).line([0.12, 0.56, 0.4, 0.62, 0.36, 0.76])
			s.untint().dot(0.0, -0.62, 0.13).arc(0.0, -0.62, 0.32, -50.0, 50.0).arc(0.0, -0.62, 0.32, 130.0, 230.0).arc(0.0, -0.5, 0.62, -45.0, 20.0).arc(0.0, -0.5, 0.62, 160.0, 225.0)
		&"backup_copy":
			s.tint(DARK).solid([-0.9, -0.62, 0.35, -0.62, 0.5, -0.47, 0.5, 0.5, -0.9, 0.5])
			s.place(0.2, 0.2).untint().solid([-0.72, -0.68, 0.5, -0.68, 0.7, -0.48, 0.7, 0.68, -0.72, 0.68])
			s.tint(STEEL).rect(-0.08, -0.45, 0.7, 0.42).tint(DARK).rect(0.1, -0.45, 0.16, 0.3)
			s.tint(PAPER).rect(0.0, 0.3, 1.0, 0.6).tint(BLACK).solid([0.0, 0.06, 0.1, 0.28, 0.34, 0.46, 0.0, 0.4, -0.34, 0.46, -0.1, 0.28]).reset()
			s.untint().line([-0.9, 0.7, -0.66, 0.7]).line([0.62, -0.72, 0.9, -0.72])
		&"unknown_source":
			s.tint(DARK).solid([-0.3, 0.92, 0.3, 0.92, 0.08, 0.1, -0.08, 0.1])
			s.place(-0.02, -0.12, -28.0).tint(STEEL).solid([-0.86, -0.12, 0.86, -0.12, 0.6, 0.3, 0.25, 0.46, -0.25, 0.46, -0.6, 0.3])
			s.tint(BLACK).solid([-0.86, -0.12, -0.5, -0.24, 0.5, -0.24, 0.86, -0.12, 0.5, 0.0, -0.5, 0.0])
			s.tint(STEEL).line([-0.4, -0.14, 0.0, -0.62]).line([0.4, -0.14, 0.0, -0.62]).untint().dot(0.0, -0.64, 0.14).reset()
			s.bright_rect(0.62, -0.72, 0.4, 0.09).bright_rect(0.74, -0.54, 0.34, 0.07).bright_rect(-0.72, 0.42, 0.36, 0.08).bright_rect(-0.6, 0.58, 0.26, 0.06).bright_rect(0.66, 0.4, 0.3, 0.07)
		_:
			return null
	return s


static func _ngon(cx: float, cy: float, r: float, sides: int) -> Array:
	return ItemIconDesignsFine._ngon(cx, cy, r, sides)
