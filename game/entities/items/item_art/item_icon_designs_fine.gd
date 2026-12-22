class_name ItemIconDesignsFine
extends RefCounted
## Detailed item icons: baked at 64 texels, with their own materials (steel,
## brass, glass...) next to the item's colour. Same unit space and builder as
## ItemIconDesigns, which asks here for the ids it does not know.
## Big bodies first, then small ones: later bodies cover earlier ones.

const STEEL: Color = Color(0.56, 0.63, 0.74)
const DARK: Color = Color(0.27, 0.31, 0.42)
const BRASS: Color = Color(0.9, 0.66, 0.26)
const RED: Color = Color(0.95, 0.27, 0.25)
const CYAN: Color = Color(0.3, 0.88, 1.0)
const GREEN: Color = Color(0.4, 0.95, 0.45)
const VIOLET: Color = Color(0.68, 0.42, 1.0)
const PAPER: Color = Color(0.93, 0.88, 0.74)


static func build(id: StringName) -> ItemIconShape:
	var s := ItemIconShape.new().fine()
	match id:
		# --- 1 filler -----------------------------------------------------------
		&"cargo_net":
			# Net full of scrap hanging from a hook.
			s.tint(STEEL).arc(0.0, -0.8, 0.14, 90.0, 380.0).rect(0.0, -0.58, 0.2, 0.14)
			s.untint().solid([-0.2, -0.52, 0.2, -0.52, 0.72, 0.1, 0.78, 0.5, 0.45, 0.9, -0.45, 0.9, -0.78, 0.5, -0.72, 0.1])
			s.tint(STEEL).place(-0.3, 0.25, 20.0).rect(0.0, 0.0, 0.42, 0.34).reset()
			s.tint(BRASS)
			_gear(s, 0.3, 0.42, 0.27, 7)
			s.tint(DARK).disc(0.3, 0.42, 0.09)
			s.tint(RED).place(-0.22, 0.65, -15.0).rect(0.0, 0.0, 0.4, 0.24).reset()
			s.untint()
			for x: float in [-0.66, -0.33, 0.0, 0.33, 0.66]:
				s.line([0.0, -0.52, x, 0.12, x * 0.7, 0.88])
			s.line([-0.72, 0.12, 0.72, 0.12]).line([-0.77, 0.5, 0.77, 0.5])
		&"flight_recorder":
			# Orange crash recorder with a data window.
			s.solid([-0.85, -0.3, -0.6, -0.55, 0.85, -0.55, 0.85, 0.45, 0.6, 0.7, -0.85, 0.7])
			s.solid([-0.85, -0.3, 0.6, -0.3, 0.6, 0.7, -0.85, 0.7])
			s.tint(DARK).rect(-0.14, 0.0, 1.1, 0.36)
			s.tint(GREEN).line([-0.62, 0.02, -0.42, 0.02, -0.34, -0.1, -0.22, 0.13, -0.12, -0.06, -0.04, 0.02, 0.34, 0.02])
			s.tint(PAPER).bright_rect(-0.14, 0.38, 1.1, 0.09).bright_rect(-0.14, 0.55, 0.7, 0.06)
			s.tint(STEEL).line([-0.3, -0.58, -0.3, -0.8, 0.45, -0.8, 0.45, -0.58])
			for corner: Vector2 in [Vector2(-0.76, -0.2), Vector2(0.5, -0.2), Vector2(-0.76, 0.6), Vector2(0.5, 0.6)]:
				s.disc(corner.x, corner.y, 0.055, 8)
		&"flight_medal":
			# Winged medal on a ribbon.
			s.tint(RED).solid([-0.34, -0.95, 0.0, -0.95, 0.12, -0.1, -0.12, -0.1])
			s.tint(CYAN).solid([0.34, -0.95, 0.0, -0.95, -0.12, -0.1, 0.12, -0.1])
			for side: float in [-1.0, 1.0]:
				s.tint(STEEL).solid([side * 0.2, 0.1, side * 0.95, -0.12, side * 0.88, 0.1, side * 0.2, 0.32])
				s.solid([side * 0.2, 0.3, side * 0.84, 0.16, side * 0.72, 0.36, side * 0.2, 0.5])
				s.solid([side * 0.2, 0.48, side * 0.66, 0.42, side * 0.5, 0.6, side * 0.2, 0.68])
			s.untint().disc(0.0, 0.35, 0.46, 28).detail_ring(0.0, 0.35, 0.36, 28)
			s.star(0.0, 0.36, 0.3, 0.13, 5)
		&"launch_catapult":
			# Launch rail with a small ship taking off.
			s.tint(DARK).solid([-0.95, 0.75, 0.6, 0.0, 0.7, 0.2, -0.85, 0.95])
			s.tint(STEEL).solid([-0.95, 0.62, 0.55, -0.1, 0.6, 0.04, -0.9, 0.78])
			for i: int in 5:
				s.tint(DARK).detail([-0.78 + i * 0.3, 0.54 - i * 0.145, -0.72 + i * 0.3, 0.68 - i * 0.145])
			s.tint(STEEL).rect(0.45, 0.55, 0.14, 0.75).rect(-0.45, 0.82, 0.14, 0.22)
			s.place(0.25, -0.28, -26.0).untint()
			s.solid([-0.38, -0.12, 0.25, -0.16, 0.62, 0.0, 0.25, 0.16, -0.38, 0.12])
			s.solid([-0.35, -0.12, -0.5, -0.38, -0.05, -0.14]).solid([-0.35, 0.12, -0.5, 0.36, -0.05, 0.14])
			s.tint(CYAN).bright([0.14, -0.08, 0.34, -0.05, 0.34, 0.05, 0.14, 0.08])
			s.tint(BRASS).bright([-0.4, -0.1, -0.95, 0.0, -0.4, 0.1])
			s.reset()
		&"coolant_tank":
			# Frosted coolant bottle with a gauge and a pipe.
			s.tint(STEEL).rect(-0.1, -0.78, 0.34, 0.2).rect(-0.1, -0.62, 0.5, 0.14)
			s.untint().solid([-0.5, -0.4, -0.35, -0.55, 0.15, -0.55, 0.3, -0.4, 0.3, 0.75, 0.15, 0.92, -0.35, 0.92, -0.5, 0.75])
			s.tint(DARK).rect(-0.1, 0.12, 0.44, 0.9)
			s.untint().bright([-0.28, 0.05, -0.16, 0.0, -0.04, 0.06, 0.08, 0.0, 0.08, 0.53, -0.28, 0.53])
			s.tint(STEEL).line([0.08, -0.78, 0.62, -0.78, 0.62, -0.45]).disc(0.62, -0.2, 0.27)
			s.tint(PAPER).bright(_ngon(0.62, -0.2, 0.18, 16))
			s.tint(RED).line([0.62, -0.2, 0.72, -0.31])
			s.tint(PAPER)
			for angle: int in 3:
				s.place(0.66, 0.55, 60.0 * angle).line([-0.26, 0.0, 0.26, 0.0])
				s.line([-0.2, -0.08, -0.14, 0.0, -0.2, 0.08]).line([0.2, -0.08, 0.14, 0.0, 0.2, 0.08])
			s.reset()
		&"taximeter":
			# Meter with rolling digits, a coin and a small flag.
			s.solid([-0.85, -0.35, -0.7, -0.5, 0.55, -0.5, 0.7, -0.35, 0.7, 0.7, -0.85, 0.7])
			s.tint(DARK).rect(-0.08, -0.12, 1.22, 0.42)
			s.tint(RED)
			_digit(s, -0.48, -0.12, [0, 1, 1, 0, 0, 1, 1])
			_digit(s, -0.08, -0.12, [1, 1, 0, 1, 1, 0, 1])
			_digit(s, 0.32, -0.12, [1, 0, 1, 1, 0, 1, 1])
			s.tint(STEEL).rect(-0.5, 0.38, 0.38, 0.18).rect(-0.05, 0.38, 0.3, 0.18)
			s.tint(BRASS).disc(0.6, 0.55, 0.36).detail_ring(0.6, 0.55, 0.26).bright_rect(0.6, 0.55, 0.08, 0.3)
			s.tint(STEEL).rect(-0.5, -0.65, 0.08, 0.3)
			s.tint(PAPER).solid([-0.46, -0.95, 0.05, -0.88, -0.46, -0.64])
		&"last_bell":
			# Brass boxing bell on a bracket, with its hammer.
			s.tint(DARK).rect(0.0, -0.86, 1.3, 0.16).rect(0.0, -0.7, 0.14, 0.24)
			s.untint().solid([-0.16, -0.62, 0.16, -0.62, 0.42, -0.36, 0.52, 0.2, 0.74, 0.46, -0.74, 0.46, -0.52, 0.2, -0.42, -0.36])
			s.rect(0.0, 0.52, 1.6, 0.14)
			s.detail([-0.48, 0.12, 0.48, 0.12]).detail([-0.44, -0.2, 0.44, -0.2])
			s.tint(STEEL).disc(0.0, 0.7, 0.16)
			s.tint(PAPER).bright([-0.3, -0.32, -0.2, -0.42, -0.26, 0.02, -0.36, 0.05])
			s.tint(RED).arc(0.0, 0.1, 0.92, -28.0, 12.0).arc(0.0, 0.1, 0.92, 168.0, 208.0)
		# --- 2 upgrade ----------------------------------------------------------
		&"return_coil":
			# Coil that feeds power back into a battery cell.
			s.tint(DARK).rect(-0.35, 0.0, 0.42, 1.6)
			s.tint(BRASS)
			for i: int in 6:
				s.place(-0.35, -0.6 + i * 0.24, -8.0).rect(0.0, 0.0, 0.8, 0.15)
			s.reset().tint(STEEL).rect(-0.35, -0.86, 0.72, 0.14).rect(-0.35, 0.86, 0.72, 0.14)
			s.rect(0.62, -0.5, 0.2, 0.12)
			s.untint().rect(0.62, 0.05, 0.5, 1.0)
			s.tint(DARK).rect(0.62, 0.05, 0.32, 0.8)
			s.untint().bright_rect(0.62, 0.3, 0.24, 0.2).bright_rect(0.62, 0.05, 0.24, 0.2)
			s.line([0.0, -0.86, 0.62, -0.86, 0.62, -0.6]).line([0.0, 0.86, 0.62, 0.86, 0.62, 0.58])
		&"gravity_anchor":
			# Ship anchor with a gravity core and field rings.
			s.tint(VIOLET).detail_arc(0.0, 0.15, 0.92, 200.0, 340.0).detail_arc(0.0, 0.15, 0.7, 210.0, 330.0)
			s.tint(STEEL).arc(0.0, -0.76, 0.16, 0.0, 360.0).rect(0.0, 0.1, 0.18, 1.4).rect(0.0, -0.42, 0.8, 0.15)
			s.solid([-0.8, 0.25, -0.62, 0.3, -0.45, 0.6, 0.0, 0.74, 0.45, 0.6, 0.62, 0.3, 0.8, 0.25, 0.68, 0.68, 0.35, 0.9, 0.0, 0.97, -0.35, 0.9, -0.68, 0.68])
			s.solid([-0.95, 0.32, -0.72, 0.02, -0.5, 0.38]).solid([0.95, 0.32, 0.72, 0.02, 0.5, 0.38])
			s.untint().disc(0.0, 0.18, 0.28).dot(0.0, 0.18, 0.17)
		&"scrap_compactor":
			# Press crushing scrap into a cube.
			s.tint(DARK).rect(0.0, 0.84, 1.7, 0.24).rect(-0.76, 0.0, 0.16, 1.5).rect(0.76, 0.0, 0.16, 1.5)
			s.untint().rect(0.0, -0.8, 1.7, 0.24)
			s.tint(STEEL).rect(-0.25, -0.5, 0.14, 0.4).rect(0.25, -0.5, 0.14, 0.4)
			s.untint().rect(0.0, -0.22, 1.24, 0.24)
			for i: int in 5:
				s.tint(DARK).bright([-0.55 + i * 0.24, -0.12, -0.45 + i * 0.24, -0.32, -0.38 + i * 0.24, -0.32, -0.48 + i * 0.24, -0.12])
			s.tint(BRASS).rect(0.0, 0.4, 0.8, 0.62)
			s.tint(STEEL).rect(-0.2, 0.26, 0.34, 0.26).rect(0.22, 0.5, 0.3, 0.32)
			s.tint(RED).rect(-0.18, 0.56, 0.32, 0.18)
			s.tint(PAPER).star(-0.56, 0.24, 0.13, 0.05, 4).star(0.56, 0.3, 0.13, 0.05, 4)
		&"ticket_punch":
			# Hand punch biting a punched card.
			s.tint(PAPER).place(-0.25, 0.3, -12.0).solid([-0.65, -0.45, 0.42, -0.45, 0.62, -0.25, 0.62, 0.45, -0.65, 0.45])
			s.tint(DARK)
			for i: int in 12:
				if i != 5 and i != 8:
					s.rect(-0.48 + (i % 4) * 0.24, -0.22 + (i / 4) * 0.24, 0.1, 0.15)
			s.reset().untint()
			s.solid([0.0, -0.3, 0.75, -0.95, 0.95, -0.8, 0.35, -0.02, 0.1, 0.05])
			s.tint(STEEL).solid([0.05, 0.05, 0.4, -0.05, 0.98, 0.25, 0.92, 0.45, 0.35, 0.28, 0.08, 0.3])
			s.tint(BRASS).disc(0.38, 0.02, 0.13)
			s.untint().star(-0.12, 0.12, 0.2, 0.07, 6)
		&"plasma_wake":
			# Engine nozzle with a burning wake.
			s.tint(BRASS).bright([0.0, -0.3, -0.35, -0.48, -0.5, -0.25, -0.95, -0.35, -0.7, 0.0, -0.98, 0.3, -0.5, 0.25, -0.35, 0.48, 0.0, 0.3])
			s.untint().bright([0.0, -0.22, -0.45, -0.12, -0.72, 0.02, -0.45, 0.12, 0.0, 0.22])
			s.tint(PAPER).bright([0.0, -0.1, -0.35, 0.0, 0.0, 0.1])
			s.tint(DARK).solid([0.3, -0.35, -0.08, -0.55, -0.08, 0.55, 0.3, 0.35])
			s.tint(STEEL).rect(0.42, 0.0, 0.26, 0.84)
			s.untint().solid([0.55, -0.5, 0.8, -0.38, 0.95, -0.15, 0.95, 0.15, 0.8, 0.38, 0.55, 0.5])
			s.tint(DARK).detail([0.1, -0.42, 0.1, 0.42]).detail([0.42, -0.4, 0.42, 0.4])
			s.tint(CYAN).dot(0.76, 0.0, 0.1)
		&"spiked_bumper":
			# Curved ram plate with three spikes and hazard paint.
			for y: float in [-0.52, 0.0, 0.52]:
				var x: float = 0.42 - absf(y) * 0.35
				s.tint(STEEL).solid([x - 0.12, y - 0.2, x + 0.56, y, x - 0.12, y + 0.2])
			s.tint(DARK).rect(-0.62, -0.35, 0.6, 0.16).rect(-0.62, 0.35, 0.6, 0.16).rect(-0.88, 0.0, 0.16, 1.0)
			s.untint().solid([-0.35, -0.95, -0.1, -0.9, 0.2, -0.45, 0.32, 0.0, 0.2, 0.45, -0.1, 0.9, -0.35, 0.95, -0.12, 0.4, -0.05, 0.0, -0.12, -0.4])
			s.tint(DARK).bright([-0.2, -0.75, -0.02, -0.72, 0.08, -0.55, -0.12, -0.58]).bright([-0.03, -0.12, 0.29, -0.1, 0.29, 0.1, -0.03, 0.12])
			s.bright([-0.2, 0.75, -0.02, 0.72, 0.08, 0.55, -0.12, 0.58])
		&"streak_counter":
			# Kill counter: tally marks on a plate and a flame.
			s.tint(DARK).rect(0.0, 0.4, 1.7, 0.95)
			s.tint(STEEL).rect(0.0, 0.4, 1.46, 0.72)
			s.tint(DARK)
			for i: int in 4:
				s.bright_rect(-0.5 + i * 0.2, 0.4, 0.08, 0.5)
			s.tint(RED).bright([-0.66, 0.56, -0.62, 0.66, 0.26, 0.24, 0.22, 0.14]).bright_rect(0.46, 0.4, 0.08, 0.5)
			s.untint().solid([0.0, -0.95, 0.28, -0.62, 0.36, -0.7, 0.42, -0.35, 0.28, -0.05, -0.28, -0.05, -0.42, -0.35, -0.3, -0.6, -0.16, -0.5])
			s.tint(PAPER).bright([0.02, -0.55, 0.18, -0.3, 0.1, -0.1, -0.12, -0.1, -0.18, -0.28])
		# --- 3 key --------------------------------------------------------------
		&"decoy_projector":
			# Projector disc with the hologram of a ship above.
			s.tint(DARK).solid([-0.8, 0.62, 0.8, 0.62, 0.62, 0.95, -0.62, 0.95])
			s.tint(STEEL).solid([-0.8, 0.62, -0.5, 0.46, 0.5, 0.46, 0.8, 0.62, 0.5, 0.76, -0.5, 0.76])
			s.tint(CYAN).bright([-0.34, 0.6, 0.0, 0.52, 0.34, 0.6, 0.0, 0.68])
			s.detail([-0.4, 0.52, -0.85, -0.35]).detail([0.4, 0.52, 0.85, -0.35])
			s.untint().solid([0.0, -0.95, 0.18, -0.45, 0.18, -0.1, 0.62, 0.15, 0.62, 0.3, 0.16, 0.22, 0.0, 0.32, -0.16, 0.22, -0.62, 0.3, -0.62, 0.15, -0.18, -0.1, -0.18, -0.45])
			s.tint(PAPER).bright([0.0, -0.62, 0.09, -0.36, 0.0, -0.18, -0.09, -0.36])
			s.tint(DARK).detail([-0.6, 0.12, 0.6, 0.12]).detail([-0.3, -0.06, 0.3, -0.06])
		&"chrono_brake":
			# Clock squeezed by a brake caliper.
			s.tint(STEEL).disc(-0.08, 0.05, 0.82, 36)
			s.tint(PAPER).bright(_ngon(-0.08, 0.05, 0.64, 32))
			s.tint(DARK)
			for i: int in 12:
				var way: Vector2 = Vector2.from_angle(TAU * i / 12.0)
				s.line([-0.08 + way.x * 0.52, 0.05 + way.y * 0.52, -0.08 + way.x * 0.6, 0.05 + way.y * 0.6])
			s.line([-0.08, 0.05, -0.08, -0.38]).line([-0.08, 0.05, -0.36, 0.22])
			s.tint(RED).dot(-0.08, 0.05, 0.08)
			s.untint().solid([0.42, -0.72, 0.95, -0.6, 0.95, 0.7, 0.42, 0.82, 0.5, 0.4, 0.72, 0.36, 0.72, -0.26, 0.5, -0.3])
			s.tint(DARK).disc(0.84, -0.42, 0.07, 8).disc(0.84, 0.5, 0.07, 8)
		&"laser_guillotine":
			# Guillotine whose blade is a laser edge.
			s.tint(DARK).rect(-0.68, 0.0, 0.18, 1.7).rect(0.68, 0.0, 0.18, 1.7).rect(0.0, 0.88, 1.8, 0.18)
			s.tint(STEEL).rect(0.0, -0.86, 1.6, 0.18)
			s.solid([-0.56, -0.55, 0.56, -0.55, 0.56, -0.05, -0.56, 0.28])
			s.tint(DARK).rect(0.0, -0.42, 0.7, 0.12)
			s.untint().bright([-0.58, 0.24, 0.58, -0.1, 0.58, 0.02, -0.58, 0.36])
			s.line([0.0, -0.76, 0.0, -0.48])
			s.tint(BRASS).solid([-0.56, 0.56, -0.22, 0.56, -0.14, 0.68, 0.14, 0.68, 0.22, 0.56, 0.56, 0.56, 0.56, 0.8, -0.56, 0.8])
			s.untint().star(-0.4, 0.42, 0.14, 0.05, 4)
		&"twin_reactor":
			# Two reactor cells joined by a manifold.
			for side: float in [-1.0, 1.0]:
				s.tint(DARK).rect(side * 0.48, 0.05, 0.66, 1.5)
				s.tint(STEEL).rect(side * 0.48, -0.76, 0.74, 0.2).rect(side * 0.48, 0.82, 0.74, 0.2)
				s.untint().rect(side * 0.48, 0.03, 0.44, 1.12)
				s.bright_rect(side * 0.48, 0.03, 0.2, 0.96)
				s.tint(STEEL).rect(side * 0.48, -0.2, 0.62, 0.08).rect(side * 0.48, 0.28, 0.62, 0.08)
			s.tint(BRASS).rect(0.0, 0.03, 0.34, 0.3).line([-0.48, -0.88, -0.48, -0.95, 0.48, -0.95, 0.48, -0.88])
			s.tint(PAPER).bolt_shape(0.0, 0.03, 0.42)
		&"salvage_drone":
			# Round drone carrying a scrap gear in its claws.
			s.tint(DARK).rect(-0.62, -0.5, 0.5, 0.1).rect(0.62, -0.5, 0.5, 0.1)
			s.tint(STEEL).solid([-0.98, -0.72, -0.3, -0.72, -0.35, -0.62, -0.93, -0.62]).solid([0.98, -0.72, 0.3, -0.72, 0.35, -0.62, 0.93, -0.62])
			s.untint().solid([-0.5, -0.45, -0.25, -0.68, 0.25, -0.68, 0.5, -0.45, 0.5, -0.12, 0.28, 0.1, -0.28, 0.1, -0.5, -0.12])
			s.tint(DARK).disc(0.0, -0.3, 0.25)
			s.tint(CYAN).dot(0.0, -0.3, 0.15)
			s.tint(STEEL).solid([-0.3, 0.05, -0.18, 0.05, -0.42, 0.4, -0.22, 0.72, -0.34, 0.76, -0.58, 0.4])
			s.solid([0.3, 0.05, 0.18, 0.05, 0.42, 0.4, 0.22, 0.72, 0.34, 0.76, 0.58, 0.4])
			s.tint(BRASS)
			_gear(s, 0.0, 0.55, 0.32, 8)
			s.tint(DARK).disc(0.0, 0.55, 0.11)
		&"pocket_hole":
			# Black hole sealed in a glass jar.
			s.tint(STEEL).rect(0.0, -0.8, 0.9, 0.24).rect(0.0, 0.86, 1.2, 0.18)
			s.tint(DARK).solid([-0.42, -0.66, 0.42, -0.66, 0.72, -0.4, 0.72, 0.6, 0.55, 0.78, -0.55, 0.78, -0.72, 0.6, -0.72, -0.4])
			s.untint().place(0.0, 0.08, -18.0)
			s.solid(_ellipse(0.64, 0.24).slice(0, 64)).solid(_ellipse(0.5, 0.15).slice(0, 64))
			s.reset().tint(Color(0.03, 0.02, 0.07)).disc(0.0, 0.08, 0.27, 24)
			s.tint(BRASS).ring(0.0, 0.08, 0.3)
			s.untint().place(0.0, 0.08, -18.0).line(_ellipse(0.64, 0.24).slice(0, 34)).reset()
			s.tint(PAPER).line([-0.58, -0.3, -0.58, 0.1]).line([-0.58, 0.22, -0.58, 0.3])
			s.untint().dot(0.42, -0.3, 0.05).dot(-0.3, 0.5, 0.05).dot(0.3, 0.56, 0.04)
		# --- 4 legendary --------------------------------------------------------
		&"chronos_heart":
			# Mechanical heart around an hourglass.
			s.heart(0.0, 0.05, 1.05)
			s.tint(BRASS)
			_gear(s, -0.52, -0.36, 0.26, 8)
			_gear(s, 0.55, -0.4, 0.21, 7)
			s.tint(DARK).disc(-0.52, -0.36, 0.09).disc(0.55, -0.4, 0.07)
			s.solid([-0.32, -0.42, 0.32, -0.42, 0.32, 0.5, -0.32, 0.5])
			s.tint(BRASS).rect(0.0, -0.44, 0.7, 0.11).rect(0.0, 0.5, 0.7, 0.11)
			s.tint(PAPER).line([-0.22, -0.36, 0.0, 0.03, -0.22, 0.42]).line([0.22, -0.36, 0.0, 0.03, 0.22, 0.42])
			s.tint(CYAN).bright([-0.14, -0.2, 0.14, -0.2, 0.0, 0.03]).bright([0.0, 0.16, 0.2, 0.42, -0.2, 0.42])
			s.tint(STEEL).rect(-0.3, -0.72, 0.18, 0.3).rect(0.28, -0.72, 0.18, 0.3).rect(0.0, -0.62, 0.2, 0.24)
		&"golden_hull":
			# Gold armour plate with a coin set in the middle.
			s.solid([-0.75, -0.75, 0.0, -0.95, 0.75, -0.75, 0.82, 0.1, 0.5, 0.65, 0.0, 0.97, -0.5, 0.65, -0.82, 0.1])
			s.tint(DARK).solid([-0.58, -0.58, 0.0, -0.74, 0.58, -0.58, 0.63, 0.06, 0.38, 0.5, 0.0, 0.76, -0.38, 0.5, -0.63, 0.06])
			s.untint().solid([-0.5, -0.5, -0.05, -0.63, -0.05, 0.0, -0.55, 0.0]).solid([0.5, -0.5, 0.05, -0.63, 0.05, 0.0, 0.55, 0.0])
			s.solid([-0.53, 0.1, -0.05, 0.1, -0.05, 0.62, -0.32, 0.42]).solid([0.53, 0.1, 0.05, 0.1, 0.05, 0.62, 0.32, 0.42])
			s.tint(BRASS).disc(0.0, 0.02, 0.36, 24)
			s.tint(PAPER).detail_ring(0.0, 0.02, 0.27, 20).bright_rect(0.0, 0.02, 0.1, 0.34)
			s.bright([-0.68, -0.66, -0.35, -0.76, -0.66, -0.3])
			for spot: Vector2 in [Vector2(-0.67, -0.1), Vector2(0.67, -0.1), Vector2(0.0, 0.86), Vector2(0.0, -0.84)]:
				s.tint(STEEL).disc(spot.x, spot.y, 0.06, 8)
		&"combat_ai":
			# Processor with an eye, holding a card.
			for i: int in 5:
				var at: float = -0.48 + i * 0.24
				s.tint(BRASS).rect(at, 0.0, 0.1, 1.8).rect(0.0, at, 1.8, 0.1)
			s.tint(DARK).rect(0.0, 0.0, 1.42, 1.42)
			s.tint(STEEL).rect(0.0, 0.0, 1.2, 1.2)
			s.tint(DARK).solid([-0.52, 0.0, -0.2, -0.32, 0.2, -0.32, 0.52, 0.0, 0.2, 0.32, -0.2, 0.32])
			s.untint().disc(0.0, 0.0, 0.27).dot(0.0, 0.0, 0.16)
			s.line([-0.48, -0.48, -0.25, -0.48, -0.18, -0.4]).line([0.48, 0.48, 0.25, 0.48, 0.18, 0.4])
			s.tint(PAPER).bright_rect(0.38, -0.46, 0.22, 0.14)
			s.tint(DARK).bright_rect(0.33, -0.46, 0.05, 0.07).bright_rect(0.43, -0.46, 0.05, 0.07)
			s.tint(GREEN).dot(-0.46, 0.46, 0.07).tint(RED).dot(-0.28, 0.48, 0.05)
		&"star_forge":
			# Anvil under a captive star, sparks flying.
			s.tint(DARK).solid([-0.3, 0.45, 0.3, 0.45, 0.42, 0.75, 0.62, 0.95, -0.62, 0.95, -0.42, 0.75])
			s.tint(STEEL).solid([-0.95, 0.08, -0.5, 0.05, 0.72, 0.05, 0.72, 0.32, 0.3, 0.5, -0.3, 0.5, -0.5, 0.35])
			s.tint(BRASS).disc(0.0, -0.42, 0.5, 28)
			s.untint().star(0.0, -0.42, 0.5, 0.22, 8)
			s.tint(PAPER).bright(_ngon(0.0, -0.42, 0.2, 16))
			s.tint(STEEL).arc(0.0, -0.42, 0.62, 150.0, 210.0).arc(0.0, -0.42, 0.62, -30.0, 30.0)
			s.tint(RED).bright([-0.3, 0.05, 0.3, 0.05, 0.2, 0.14, -0.2, 0.14])
			s.untint().dot(-0.78, -0.12, 0.05).dot(0.8, -0.14, 0.05).dot(0.55, 0.0, 0.04).dot(-0.55, -0.04, 0.04)
		_:
			return null
	return s


static func _ngon(cx: float, cy: float, r: float, sides: int) -> Array:
	var flat: Array = []
	for i: int in sides:
		var angle: float = TAU * i / sides
		flat.append_array([cx + cos(angle) * r, cy + sin(angle) * r])
	return flat


## Closed ellipse outline around the current origin.
static func _ellipse(rx: float, ry: float) -> Array:
	var flat: Array = []
	for i: int in 33:
		var angle: float = TAU * i / 32.0
		flat.append_array([cos(angle) * rx, sin(angle) * ry])
	return flat


static func _gear(s: ItemIconShape, cx: float, cy: float, r: float, teeth: int) -> void:
	var flat: Array = []
	for i: int in teeth * 4:
		var reach: float = r if i % 4 < 2 else r * 0.74
		var angle: float = TAU * (i + 0.5) / (teeth * 4)
		flat.append_array([cx + cos(angle) * reach, cy + sin(angle) * reach])
	s.solid(flat)


## Seven-segment digit: top, upper right, lower right, bottom, lower left,
## upper left, middle.
static func _digit(s: ItemIconShape, cx: float, cy: float, on: Array) -> void:
	var w: float = 0.09
	var h: float = 0.13
	var segments: Array = [
		[-w, -h, w, -h], [w, -h, w, 0.0], [w, 0.0, w, h], [w, h, -w, h],
		[-w, h, -w, 0.0], [-w, 0.0, -w, -h], [-w, 0.0, w, 0.0],
	]
	for i: int in 7:
		if on[i] == 1:
			var seg: Array = segments[i]
			s.line([cx + seg[0], cy + seg[1], cx + seg[2], cy + seg[3]])
