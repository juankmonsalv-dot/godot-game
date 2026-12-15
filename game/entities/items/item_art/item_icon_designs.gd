class_name ItemIconDesigns
extends RefCounted
## The drawing of every item, in unit space (-1..1, y down), built with
## ItemIconShape. Items are pieces of hardware bolted onto the ship, so each
## icon shows the object itself: a grenade launcher looks like one, a shield
## like a shield. Cards are punch cards and never use these.
##
## Add a design: a new `match` branch with the item id (ItemData.id, or
## ItemData.icon when set). Unknown ids get the generic module.


static func has_design(id: StringName) -> bool:
	return _build(id) != null


## The design for `id`, or the generic module when there is none.
static func get_shape(id: StringName) -> ItemIconShape:
	var shape: ItemIconShape = _build(id)
	if shape == null:
		shape = _generic()
	return shape


static func _generic() -> ItemIconShape:
	var s := ItemIconShape.new()
	s.chip(0.0, 0.0, 1.0)
	s.detail_ring(0.0, 0.0, 0.25)
	s.dot(0.0, 0.0, 0.12)
	return s


static func _build(id: StringName) -> ItemIconShape:
	var s := ItemIconShape.new()
	match id:
		# --- engines and movement ---------------------------------------------
		&"afterburner":
			s.bright([0.02, -0.32, 0.5, -0.2, 0.98, 0.0, 0.5, 0.2, 0.02, 0.32])
			s.bright([0.04, -0.16, 0.35, -0.1, 0.62, 0.0, 0.35, 0.1, 0.0, 0.16])
			s.solid([-0.95, -0.5, -0.15, -0.32, -0.15, 0.32, -0.95, 0.5])
			s.rect(-0.08, 0.0, 0.16, 0.8)
			s.detail([-0.75, -0.42, -0.75, 0.42]).detail([-0.5, -0.38, -0.5, 0.38]).detail([-0.28, -0.35, -0.28, 0.35])
		&"aux_thruster":
			s.bright([-0.22, 0.45, 0.22, 0.45, 0.0, 1.0])
			s.solid([-0.3, 0.2, 0.3, 0.2, 0.22, 0.48, -0.22, 0.48])
			s.solid([-0.35, -0.75, 0.35, -0.75, 0.35, 0.22, -0.35, 0.22])
			s.line([-0.35, -0.4, -0.75, -0.4, -0.75, -0.1]).line([0.35, -0.4, 0.75, -0.4, 0.75, -0.1])
			s.detail([-0.35, -0.3, 0.35, -0.3]).dot(0.0, -0.55, 0.09)
		&"tuned_engine":
			var gear: Array = []
			for i: int in 32:
				var angle: float = TAU * (i - 0.5) / 32.0
				var r: float = 0.88 if (i / 2) % 2 == 0 else 0.68
				gear.append_array([cos(angle) * r, sin(angle) * r])
			s.solid(gear)
			s.ring(0.0, 0.0, 0.42).dot(0.0, 0.0, 0.14)
			s.detail([-0.42, 0.0, 0.42, 0.0]).detail([0.0, -0.42, 0.0, 0.42])
		&"maneuver_fins":
			s.solid([-0.95, 0.65, -0.3, -0.8, 0.05, -0.8, -0.1, 0.65])
			s.solid([0.05, 0.65, 0.5, -0.4, 0.82, -0.4, 0.8, 0.65])
			s.rect(0.0, 0.78, 1.95, 0.16)
			s.detail([-0.55, 0.5, -0.12, -0.55]).detail([0.35, 0.5, 0.62, -0.2])
		&"light_alloy":
			s.solid([-0.85, 0.6, -0.55, 0.0, 0.55, 0.0, 0.85, 0.6])
			s.detail([-0.55, 0.0, -0.4, 0.25, 0.4, 0.25, 0.55, 0.0])
			s.arrow(-0.45, -0.15, -0.45, -0.85).arrow(0.0, -0.1, 0.0, -0.95).arrow(0.45, -0.15, 0.45, -0.85)
		&"ballast":
			s.arc(0.0, -0.35, 0.36, 180.0, 360.0)
			s.solid([-0.8, 0.85, -0.55, -0.2, 0.55, -0.2, 0.8, 0.85])
			s.detail([-0.62, 0.3, 0.62, 0.3]).arrow(0.0, 0.45, 0.0, 0.8, 0.14)
		# --- energy, cards and electricity -------------------------------------
		&"arc_coil":
			s.spring(-0.55, -0.85, -0.55, 0.65, 4, 0.22)
			s.rect(-0.55, 0.78, 0.7, 0.2)
			s.dot(-0.55, -0.85, 0.12)
			s.bolt(-0.45, -0.75, 0.6, -0.5, 3, 0.1).bolt(-0.45, -0.75, 0.6, 0.45, 3, 0.1)
			s.ring(0.68, -0.5, 0.16).ring(0.68, 0.48, 0.16)
		&"beam_emitter":
			s.bright_rect(0.38, 0.0, 1.2, 0.16)
			s.solid([-0.98, -0.38, -0.35, -0.38, -0.18, -0.16, -0.18, 0.16, -0.35, 0.38, -0.98, 0.38])
			s.detail([-0.8, -0.38, -0.8, 0.38]).detail([-0.6, -0.38, -0.6, 0.38])
			s.dot(-0.18, 0.0, 0.14)
			s.line([0.3, -0.25, 0.9, -0.25]).line([0.3, 0.25, 0.9, 0.25])
		&"blood_pact":
			var drop: Array = [0.0, -0.95]
			for i: int in 15:
				var angle: float = deg_to_rad(lerpf(-35.0, 215.0, i / 14.0))
				drop.append_array([cos(angle) * 0.58, 0.22 + sin(angle) * 0.58])
			s.solid(drop)
			s.bolt_shape(0.0, 0.2, 0.75)
		&"capacitor":
			s.line([-0.95, 0.0, -0.24, 0.0]).line([0.24, 0.0, 0.95, 0.0])
			s.rect(-0.17, 0.0, 0.14, 1.15).rect(0.17, 0.0, 0.14, 1.15)
			s.bright_rect(0.0, 0.0, 0.08, 0.9)
			s.arc(0.0, 0.0, 0.85, 200.0, 340.0).arc(0.0, 0.0, 0.85, 20.0, 160.0)
		&"discharge":
			s.disc(0.0, 0.0, 0.24).dot(0.0, 0.0, 0.1)
			for i: int in 4:
				var start: float = 90.0 * i + 15.0
				s.arc(0.0, 0.0, 0.55, start, start + 60.0)
				s.arc(0.0, 0.0, 0.88, start - 10.0, start + 70.0)
		&"echo":
			s.disc(-0.62, 0.0, 0.18).dot(-0.62, 0.0, 0.08)
			s.arc(-0.62, 0.0, 0.5, -45.0, 45.0).arc(-0.62, 0.0, 0.9, -42.0, 42.0)
			s.arc(-0.62, 0.0, 1.3, -38.0, 38.0)
			s.detail([-0.95, 0.0, -0.8, 0.0])
		&"emp_pulse":
			s.disc(0.0, 0.0, 0.48).bolt_shape(0.0, 0.0, 0.75)
			s.arc(0.0, 0.0, 0.7, 200.0, 340.0).arc(0.0, 0.0, 0.7, 20.0, 160.0)
			s.arc(0.0, 0.0, 0.95, 215.0, 325.0).arc(0.0, 0.0, 0.95, 35.0, 145.0)
		&"extra_battery":
			s.battery(0.0, 0.0, 1.7, 0.85, 0)
			s.bright_rect(-0.05, 0.0, 0.5, 0.14).bright_rect(-0.05, 0.0, 0.14, 0.5)
		&"quick_cell":
			s.battery(0.0, 0.0, 1.7, 0.85, 0)
			s.bolt_shape(-0.05, 0.0, 0.75)
			s.detail([-0.95, -0.7, -0.55, -0.7]).detail([-0.85, 0.7, -0.45, 0.7])
		&"overclocked_cell":
			s.rect(0.0, 0.15, 0.75, 1.4).rect(0.0, -0.62, 0.3, 0.14)
			s.arrow(0.0, 0.6, 0.0, -0.3, 0.22)
			s.detail([-0.25, 0.65, 0.25, 0.65])
		&"small_condenser":
			s.line([-0.18, 0.4, -0.18, 0.95]).line([0.18, 0.4, 0.18, 0.95])
			s.rect(0.0, -0.1, 0.75, 1.0)
			s.detail_arc(0.0, -0.6, 0.37, 200.0, 340.0)
			s.bright_rect(0.0, 0.18, 0.75, 0.12)
		&"starter_spark":
			s.rect(0.0, -0.82, 0.2, 0.16)
			s.rect(0.0, -0.45, 0.34, 0.6)
			s.solid([-0.4, -0.12, 0.4, -0.12, 0.4, 0.12, -0.4, 0.12])
			s.rect(0.0, 0.3, 0.26, 0.36)
			s.line([0.0, 0.48, 0.0, 0.6, 0.22, 0.6])
			s.star(0.12, 0.8, 0.22, 0.07, 4)
			s.detail([-0.13, 0.2, 0.13, 0.26]).detail([-0.13, 0.32, 0.13, 0.38])
		&"hot_start":
			s.arc(0.0, 0.05, 0.68, -60.0, 240.0)
			s.line([0.0, -0.9, 0.0, -0.05])
			s.bright([-0.18, 0.62, 0.0, 0.2, 0.18, 0.62, 0.0, 0.5])
		&"overcharge_core":
			for i: int in 8:
				var angle: float = TAU * i / 8.0
				var far: float = 0.95 if i % 2 == 0 else 0.75
				s.line([cos(angle) * 0.55, sin(angle) * 0.55, cos(angle) * far, sin(angle) * far])
			s.disc(0.0, 0.0, 0.44).bolt_shape(0.0, 0.0, 0.7)
		&"foundry":
			s.solid([-0.65, -0.75, 0.65, -0.75, 0.5, 0.05, -0.5, 0.05])
			s.bright([-0.58, -0.62, 0.58, -0.62, 0.55, -0.48, -0.55, -0.48])
			s.line([-0.65, -0.55, -0.88, -0.55, -0.88, -0.2, -0.55, -0.2])
			s.dot(0.0, 0.22, 0.07).dot(0.0, 0.4, 0.05)
			s.solid([-0.55, 0.92, -0.38, 0.58, 0.38, 0.58, 0.55, 0.92])
		# --- guns and bullets --------------------------------------------------
		&"calibrated_sight":
			s.ring(0.0, 0.0, 0.8, 28).detail_ring(0.0, 0.0, 0.32)
			s.line([-0.98, 0.0, -0.45, 0.0]).line([0.45, 0.0, 0.98, 0.0])
			s.line([0.0, -0.98, 0.0, -0.45]).line([0.0, 0.45, 0.0, 0.98])
			for i: int in 8:
				var angle: float = TAU * (i + 0.5) / 8.0
				s.detail([cos(angle) * 0.68, sin(angle) * 0.68, cos(angle) * 0.8, sin(angle) * 0.8])
			s.dot(0.0, 0.0, 0.08)
		&"bounty_hunter":
			s.ring(0.0, 0.0, 0.78, 28)
			s.line([-0.98, 0.0, -0.62, 0.0]).line([0.62, 0.0, 0.98, 0.0])
			s.line([0.0, -0.98, 0.0, -0.62]).line([0.0, 0.62, 0.0, 0.98])
			s.star(0.0, 0.03, 0.45, 0.19, 5)
		&"hunter_scope":
			s.rect(0.0, -0.15, 1.3, 0.34)
			s.solid([0.5, -0.32, 0.95, -0.48, 0.95, 0.18, 0.5, 0.02])
			s.rect(-0.75, -0.15, 0.2, 0.5)
			s.line([-0.3, 0.02, -0.3, 0.3]).line([0.25, 0.02, 0.25, 0.3])
			s.bright([0.9, -0.42, 0.98, -0.42, 0.98, 0.12, 0.9, 0.12])
			s.ring(0.0, 0.62, 0.28).detail([-0.28, 0.62, 0.28, 0.62]).detail([0.0, 0.34, 0.0, 0.9])
		&"crit_module":
			s.chip(0.0, 0.0, 1.05)
			s.star(0.0, 0.0, 0.42, 0.14, 8)
		&"seeker_chip":
			s.chip(-0.45, 0.45, 0.72)
			s.line([-0.1, 0.1, 0.0, -0.3, 0.2, -0.55, 0.45, -0.65])
			s.arrow(0.2, -0.55, 0.45, -0.65, 0.18)
			s.ring(0.68, -0.6, 0.26).dot(0.68, -0.6, 0.08)
			s.dot(-0.45, 0.45, 0.12)
		&"fine_powder":
			s.solid([-0.9, 0.8, -0.45, 0.3, 0.0, 0.08, 0.45, 0.3, 0.9, 0.8])
			s.detail([-0.4, 0.55, -0.2, 0.5]).detail([0.1, 0.4, 0.3, 0.48])
			s.dot(-0.3, -0.25, 0.06).dot(0.1, -0.45, 0.05).dot(0.35, -0.15, 0.06).dot(-0.05, -0.75, 0.04)
			s.star(0.55, -0.6, 0.2, 0.06, 4)
		&"hv_rounds":
			s.bullet(0.3, 0.0, 1.15, 0.42)
			s.line([-0.98, -0.28, -0.42, -0.28]).line([-0.85, 0.0, -0.4, 0.0]).line([-0.98, 0.28, -0.42, 0.28])
		&"sharp_rounds":
			s.bullet(-0.05, 0.05, 1.5, 0.36, -45.0)
			s.star(0.55, -0.55, 0.35, 0.06, 4, true, -45.0)
		&"kinetic_rounds":
			s.bullet(-0.35, 0.0, 1.1, 0.42)
			s.arc(0.1, 0.0, 0.45, -55.0, 55.0).arc(0.1, 0.0, 0.7, -50.0, 50.0).arc(0.1, 0.0, 0.95, -45.0, 45.0)
		&"heavy_caliber":
			s.solid([-0.38, -0.1, -0.38, -0.42, -0.2, -0.78, 0.0, -0.92, 0.2, -0.78, 0.38, -0.42, 0.38, -0.1])
			s.rect(0.0, 0.33, 0.72, 0.86)
			s.rect(0.0, 0.83, 0.86, 0.14)
			s.detail([-0.36, 0.05, 0.36, 0.05]).dot(0.0, 0.55, 0.1)
		&"thick_slug":
			var slug: Array = [-0.85, -0.55, 0.15, -0.55]
			for i: int in 11:
				var angle: float = deg_to_rad(lerpf(-90.0, 90.0, i / 10.0))
				slug.append_array([0.15 + cos(angle) * 0.75, sin(angle) * 0.55])
			slug.append_array([-0.85, 0.55])
			s.solid(slug)
			s.detail([-0.55, -0.55, -0.55, 0.55]).detail([-0.4, -0.55, -0.4, 0.55])
		&"tungsten_tip":
			s.bullet(-0.45, 0.0, 0.95, 0.38)
			s.solid([0.05, -0.9, 0.25, -0.9, 0.25, 0.9, 0.05, 0.9])
			s.detail([0.05, -0.2, 0.25, -0.35]).detail([0.05, 0.25, 0.25, 0.15])
			s.bright([0.25, -0.16, 0.85, 0.0, 0.25, 0.16])
			s.line([0.4, -0.35, 0.65, -0.55]).line([0.4, 0.35, 0.65, 0.55])
		&"lead_storm":
			s.bullet(-0.45, -0.55, 0.55, 0.2, -14.0).bullet(0.35, -0.6, 0.55, 0.2, -8.0)
			s.bullet(-0.1, -0.05, 0.6, 0.22, 3.0).bullet(0.6, 0.15, 0.55, 0.2, 10.0)
			s.bullet(-0.6, 0.45, 0.55, 0.2, 6.0).bullet(0.2, 0.62, 0.55, 0.2, 16.0)
		&"rail_coil":
			s.rect(0.0, -0.4, 1.9, 0.14).rect(0.0, 0.4, 1.9, 0.14)
			for x: float in [-0.6, -0.25, 0.1]:
				s.detail_arc(x, 0.0, 0.33, 0.0, 360.0)
			s.bullet(0.6, 0.0, 0.55, 0.26, 0.0, true)
			s.line([-0.98, 0.0, -0.75, 0.0])
		&"split_prism":
			s.line([-0.98, 0.2, -0.3, 0.06])
			s.line([0.32, 0.0, 0.98, -0.5]).line([0.32, 0.0, 0.98, 0.02]).line([0.32, 0.0, 0.98, 0.52])
			s.solid([0.0, -0.75, 0.62, 0.5, -0.62, 0.5])
			s.detail([0.0, -0.75, 0.0, 0.5])
		&"twin_barrel":
			s.rect(0.2, -0.3, 1.3, 0.22).rect(0.2, 0.3, 1.3, 0.22)
			s.rect(-0.7, 0.0, 0.5, 1.05)
			s.rect(0.85, -0.3, 0.12, 0.32).rect(0.85, 0.3, 0.12, 0.32)
			s.star(0.98, -0.3, 0.15, 0.05, 4).star(0.98, 0.3, 0.15, 0.05, 4)
			s.dot(-0.7, 0.0, 0.1)
		&"long_barrel":
			s.rect(0.12, -0.15, 1.6, 0.2)
			s.rect(-0.75, -0.08, 0.42, 0.52)
			s.rect(0.9, -0.15, 0.14, 0.34)
			s.detail([0.0, -0.25, 0.0, -0.05]).detail([0.4, -0.25, 0.4, -0.05])
			s.arrow(-0.3, 0.5, 0.95, 0.5, 0.15).line([-0.3, 0.38, -0.3, 0.62])
		&"glass_cannon":
			s.solid([-0.6, -0.36, 0.85, -0.22, 0.85, 0.22, -0.6, 0.36])
			s.disc(-0.7, 0.0, 0.38)
			s.rect(0.85, 0.0, 0.14, 0.58)
			s.detail([-0.2, -0.32, -0.05, -0.08, -0.22, 0.08, -0.02, 0.32])
			s.detail([0.35, -0.27, 0.45, -0.02, 0.3, 0.12])
			s.dot(-0.7, 0.0, 0.12)
			s.line([-0.4, 0.55, -0.7, 0.9]).line([-0.95, 0.9, -0.45, 0.9])
		&"hair_trigger":
			s.trigger(0.0, 0.0, 1.0)
			s.star(0.3, 0.45, 0.2, 0.05, 4).dot(0.6, 0.25, 0.05)
		&"twitchy_trigger":
			s.trigger(0.0, 0.0, 1.0)
			s.line([0.3, 0.3, 0.42, 0.18, 0.52, 0.38, 0.64, 0.24, 0.74, 0.42])
			s.line([-0.1, 0.45, 0.0, 0.32, 0.1, 0.55, 0.2, 0.42])
		&"trigger_spring":
			s.trigger(0.15, -0.15, 0.8)
			s.spring(-0.9, 0.82, 0.9, 0.82, 6, 0.14)
		&"light_mag":
			s.solid([-0.38, -0.7, 0.28, -0.7, 0.48, 0.85, -0.18, 0.92])
			s.bullet(-0.05, -0.82, 0.28, 0.5, -90.0, true)
			s.detail([-0.32, -0.3, 0.32, -0.3]).detail([-0.28, 0.1, 0.38, 0.1]).detail([-0.24, 0.5, 0.43, 0.5])
			s.line([0.65, -0.4, 0.85, -0.6]).line([0.7, -0.1, 0.95, -0.25])
		&"coolant":
			for i: int in 3:
				var angle: float = PI * i / 3.0 + PI * 0.5
				var tip := Vector2.from_angle(angle) * 0.9
				s.line([-tip.x, -tip.y, tip.x, tip.y])
				for sign: float in [1.0, -1.0]:
					var at: Vector2 = tip * sign * 0.6
					var b1: Vector2 = at + Vector2.from_angle(angle + 0.7) * 0.25 * sign
					var b2: Vector2 = at + Vector2.from_angle(angle - 0.7) * 0.25 * sign
					s.line([b1.x, b1.y, at.x, at.y, b2.x, b2.y])
			s.dot(0.0, 0.0, 0.12)
		&"momentum":
			for x: float in [-0.65, -0.1, 0.45]:
				s.solid([x - 0.2, -0.6, x + 0.1, -0.6, x + 0.45, 0.0, x + 0.1, 0.6, x - 0.2, 0.6, x + 0.15, 0.0])
		&"frenzy":
			s.heart(0.0, 0.0, 1.0, true)
			s.line([-0.98, 0.1, -0.5, 0.1, -0.35, -0.2, -0.15, 0.6, 0.1, -0.85, 0.3, 0.35, 0.45, 0.1, 0.98, 0.1])
		# --- drones and special weapons ------------------------------------------
		&"orbit_missiles":
			s.detail_ring(0.0, 0.0, 0.72, 28)
			s.disc(0.0, 0.0, 0.24).dot(0.0, 0.0, 0.1)
			s.bullet(0.72, 0.1, 0.6, 0.22, 90.0).bullet(-0.72, -0.1, 0.6, 0.22, -90.0)
			s.bright([0.66, -0.25, 0.78, -0.25, 0.72, -0.48]).bright([-0.66, 0.25, -0.78, 0.25, -0.72, 0.48])
		&"shrapnel_core":
			s.disc(0.0, 0.0, 0.38)
			s.detail([-0.2, -0.3, 0.0, -0.05, -0.1, 0.25]).detail([0.0, -0.05, 0.3, 0.05])
			for i: int in 5:
				var angle: float = TAU * i / 5.0 - PI * 0.5
				var at := Vector2.from_angle(angle) * 0.78
				var a: Vector2 = at + Vector2.from_angle(angle) * 0.17
				var b: Vector2 = at + Vector2.from_angle(angle + 2.2) * 0.12
				var c: Vector2 = at + Vector2.from_angle(angle - 2.2) * 0.12
				s.solid([a.x, a.y, b.x, b.y, c.x, c.y])
				var from := Vector2.from_angle(angle) * 0.45
				var to := Vector2.from_angle(angle) * 0.6
				s.detail([from.x, from.y, to.x, to.y])
		&"volatile_rounds":
			s.line([0.32, -0.55, 0.5, -0.8, 0.72, -0.78])
			s.star(0.78, -0.82, 0.22, 0.07, 6)
			s.disc(-0.12, 0.18, 0.62)
			s.place(0.25, -0.3, 45.0).rect(0.0, 0.0, 0.3, 0.2).reset()
			s.detail_arc(-0.12, 0.18, 0.42, 200.0, 250.0)
		&"ricochet":
			s.rect(0.88, 0.1, 0.14, 1.7).rect(-0.05, -0.88, 1.75, 0.14)
			s.line([-0.95, 0.85, 0.8, 0.1, 0.15, -0.8, -0.55, -0.25])
			s.bullet(-0.62, -0.18, 0.35, 0.18, 140.0, true)
			s.star(0.8, 0.1, 0.16, 0.05, 4).star(0.15, -0.8, 0.16, 0.05, 4)
		&"rear_guard":
			s.solid([0.4, 0.0, -0.3, -0.45, -0.12, 0.0, -0.3, 0.45])
			s.bullet(0.75, 0.0, 0.42, 0.2, 0.0, true).bullet(-0.72, 0.0, 0.42, 0.2, 180.0, true)
			s.dot(0.02, 0.0, 0.08)
		&"repulse_wave":
			s.disc(0.0, 0.0, 0.26).dot(0.0, 0.0, 0.1)
			for i: int in 4:
				var angle: float = TAU * i / 4.0 + PI * 0.25
				var from := Vector2.from_angle(angle) * 0.42
				var to := Vector2.from_angle(angle) * 0.95
				s.arrow(from.x, from.y, to.x, to.y, 0.18)
			s.arc(0.0, 0.0, 0.55, -30.0, 30.0).arc(0.0, 0.0, 0.55, 60.0, 120.0)
			s.arc(0.0, 0.0, 0.55, 150.0, 210.0).arc(0.0, 0.0, 0.55, 240.0, 300.0)
		&"radiation":
			s.disc(0.0, 0.0, 0.14)
			for i: int in 3:
				var middle: float = -90.0 + 120.0 * i
				var blade: Array = []
				for j: int in 7:
					var angle: float = deg_to_rad(middle - 30.0 + 60.0 * j / 6.0)
					blade.append_array([cos(angle) * 0.85, sin(angle) * 0.85])
				for j: int in 7:
					var angle: float = deg_to_rad(middle + 30.0 - 60.0 * j / 6.0)
					blade.append_array([cos(angle) * 0.25, sin(angle) * 0.25])
				s.solid(blade)
			s.detail_ring(0.0, 0.0, 0.98, 28)
		&"inverted_gravity":
			s.detail_arc(0.0, 0.45, 0.72, 160.0, 380.0)
			s.disc(0.0, 0.45, 0.42)
			s.detail([-0.35, 0.3, 0.35, 0.3]).detail([-0.4, 0.55, 0.4, 0.55])
			s.arrow(0.0, -0.05, 0.0, -0.95, 0.22)
			s.arrow(-0.6, -0.15, -0.6, -0.65, 0.15).arrow(0.6, -0.15, 0.6, -0.65, 0.15)
		&"sabotage":
			s.place(0.0, 0.0, 45.0)
			var head: Array = []
			for i: int in 15:
				var angle: float = deg_to_rad(lerpf(-60.0, 240.0, i / 14.0))
				head.append_array([cos(angle) * 0.4, -0.5 + sin(angle) * 0.4])
			head.append_array([-0.12, -0.55, 0.12, -0.55])
			s.solid(head)
			s.rect(0.0, 0.3, 0.24, 1.05)
			s.detail_ring(0.0, 0.62, 0.07, 8)
			s.reset()
			s.bolt(-0.85, -0.2, -0.3, -0.75, 2, 0.08)
		# --- defense and repair --------------------------------------------------
		&"energy_shield":
			s.solid([0.0, -0.92, 0.78, -0.62, 0.72, 0.1, 0.0, 0.92, -0.72, 0.1, -0.78, -0.62])
			s.detail([0.0, -0.62, 0.5, -0.42, 0.46, 0.06, 0.0, 0.6, -0.46, 0.06, -0.5, -0.42, 0.0, -0.62])
			s.bolt_shape(0.0, 0.0, 0.6)
		&"last_spark":
			s.heart(0.0, 0.0, 1.0)
			s.star(0.0, 0.0, 0.42, 0.1, 4)
		&"nanobots":
			var body: Array = []
			for i: int in 6:
				var angle: float = TAU * i / 6.0
				body.append_array([-0.15 + cos(angle) * 0.42, 0.15 + sin(angle) * 0.42])
			for i: int in 3:
				var y: float = -0.1 + 0.25 * i
				s.line([-0.5, y, -0.78, y - 0.12, -0.92, y + 0.05]).line([0.2, y, 0.48, y - 0.12, 0.62, y + 0.05])
			s.solid(body)
			s.dot(-0.3, 0.05, 0.07).dot(0.0, 0.05, 0.07)
			s.detail([-0.35, 0.3, 0.05, 0.3])
			s.disc(0.62, -0.62, 0.18).dot(0.62, -0.62, 0.06)
			s.line([0.5, -0.5, 0.42, -0.4]).line([0.75, -0.5, 0.85, -0.4])
		&"phase_drive":
			s.detail([0.25, 0.0, -0.95, -0.5, -0.75, 0.0, -0.95, 0.5, 0.25, 0.0])
			s.detail([0.6, 0.0, -0.6, -0.5, -0.4, 0.0, -0.6, 0.5, 0.6, 0.0])
			s.solid([0.98, 0.0, -0.22, -0.55, -0.02, 0.0, -0.22, 0.55])
			s.dot(0.3, 0.0, 0.09)
		&"shock_absorber":
			s.rect(0.0, -0.78, 1.3, 0.2).rect(0.0, 0.78, 1.3, 0.2)
			s.spring(0.0, -0.68, 0.0, 0.68, 4, 0.4)
			s.detail([-0.1, -0.68, -0.1, 0.2]).detail([0.1, -0.68, 0.1, 0.2])
		&"hull_patch":
			s.detail([-0.98, 0.3, -0.5, 0.05, -0.2, 0.25, 0.1, -0.1, 0.5, 0.15, 0.98, -0.2])
			s.place(0.0, 0.0, -8.0).rect(0.0, 0.0, 1.3, 1.1)
			s.dot(-0.5, -0.4, 0.07).dot(0.5, -0.4, 0.07).dot(-0.5, 0.4, 0.07).dot(0.5, 0.4, 0.07)
			s.detail([-0.3, 0.0, 0.3, 0.0]).detail([0.0, -0.25, 0.0, 0.25])
			s.reset()
		&"reinforced_hull":
			var hex: Array = []
			var inner: Array = []
			for i: int in 6:
				var angle: float = TAU * i / 6.0 + PI / 6.0
				hex.append_array([cos(angle) * 0.9, sin(angle) * 0.9])
				inner.append_array([cos(angle) * 0.6, sin(angle) * 0.6])
			s.solid(hex)
			inner.append_array([inner[0], inner[1]])
			s.detail(inner)
			for i: int in 6:
				var angle: float = TAU * i / 6.0 + PI / 6.0
				s.dot(cos(angle) * 0.75, sin(angle) * 0.75, 0.05)
			s.bright_rect(0.0, 0.0, 0.55, 0.16).bright_rect(0.0, 0.0, 0.16, 0.55)
		&"repair_kit":
			s.line([-0.3, -0.42, -0.3, -0.75, 0.3, -0.75, 0.3, -0.42])
			s.rect(0.0, 0.12, 1.7, 1.1)
			s.bright([-0.12, -0.3, 0.12, -0.3, 0.12, 0.0, 0.42, 0.0, 0.42, 0.24, 0.12, 0.24, 0.12, 0.54,
					-0.12, 0.54, -0.12, 0.24, -0.42, 0.24, -0.42, 0.0, -0.12, 0.0])
			s.detail([-0.85, -0.2, 0.85, -0.2])
		&"scrap_plating":
			s.solid([-0.9, -0.7, -0.05, -0.8, 0.05, -0.05, -0.85, 0.1])
			s.solid([0.05, -0.8, 0.9, -0.6, 0.85, 0.15, 0.05, -0.05])
			s.solid([-0.85, 0.1, 0.85, 0.15, 0.8, 0.85, -0.75, 0.9])
			s.dot(-0.7, -0.55, 0.06).dot(0.7, -0.5, 0.06).dot(-0.6, 0.7, 0.06).dot(0.6, 0.7, 0.06)
			s.detail([-0.4, 0.3, -0.2, 0.45, 0.1, 0.35])
		&"spare_core":
			var nut: Array = []
			for i: int in 6:
				var angle: float = TAU * i / 6.0
				nut.append_array([cos(angle) * 0.88, sin(angle) * 0.88])
			s.solid(nut)
			s.ring(0.0, 0.0, 0.45).dot(0.0, 0.0, 0.2)
		&"duplicator":
			s.rect(-0.22, -0.22, 1.05, 1.05)
			s.rect(0.22, 0.22, 1.05, 1.05)
			s.bright_rect(0.22, 0.22, 0.45, 0.13).bright_rect(0.22, 0.22, 0.13, 0.45)
			s.detail([-0.6, -0.55, -0.3, -0.55])
		# --- money, scrap and luck -------------------------------------------------
		&"coin_pouch":
			s.sack(-0.1, 0.0, 1.0)
			s.disc(0.45, 0.5, 0.36).detail([0.45, 0.28, 0.45, 0.72]).detail_ring(0.45, 0.5, 0.24, 14)
		&"ore_sack":
			s.gem(-0.2, -0.75, 0.5).gem(0.2, -0.7, 0.42)
			s.sack(0.0, 0.1, 0.95)
			s.detail([-0.3, 0.3, -0.1, 0.45]).detail([0.2, 0.25, 0.35, 0.4])
		&"compound_interest":
			for i: int in 3:
				var height: float = 0.38 + 0.3 * i
				var x: float = -0.62 + 0.48 * i
				s.rect(x, 0.85 - height * 0.5, 0.4, height)
				var y: float = 0.85 - height + 0.14
				while y < 0.8:
					s.detail([x - 0.2, y, x + 0.2, y])
					y += 0.14
			s.arrow(-0.85, -0.05, 0.75, -0.85, 0.22)
		&"coupon":
			s.solid([-0.95, 0.0, -0.45, -0.58, 0.9, -0.58, 0.9, 0.58, -0.45, 0.58])
			s.ring(-0.5, 0.0, 0.1, 10)
			s.ring(0.05, -0.22, 0.12, 12).ring(0.55, 0.22, 0.12, 12)
			s.line([0.58, -0.32, 0.02, 0.32])
		&"gamble":
			s.place(-0.3, 0.2, -15.0).rect(0.0, 0.0, 0.95, 0.95)
			s.dot(-0.25, -0.25, 0.08).dot(0.0, 0.0, 0.08).dot(0.25, 0.25, 0.08)
			s.place(0.42, -0.32, 20.0).rect(0.0, 0.0, 0.8, 0.8)
			s.dot(-0.2, -0.2, 0.07).dot(0.2, -0.2, 0.07).dot(-0.2, 0.2, 0.07).dot(0.2, 0.2, 0.07)
			s.reset()
		&"insurance":
			var canopy: Array = []
			for i: int in 13:
				var angle: float = deg_to_rad(lerpf(180.0, 360.0, i / 12.0))
				canopy.append_array([cos(angle) * 0.9, -0.05 + sin(angle) * 0.85])
			canopy.append_array([0.6, -0.18, 0.3, -0.05, 0.0, -0.18, -0.3, -0.05, -0.6, -0.18])
			s.line([0.0, -0.1, 0.0, 0.72])
			s.arc(0.18, 0.72, 0.18, 180.0, 0.0)
			s.solid(canopy)
			s.detail([0.0, -0.9, 0.0, -0.18]).detail([-0.3, -0.83, -0.45, -0.08]).detail([0.3, -0.83, 0.45, -0.08])
		&"boss_loot":
			s.rect(0.0, 0.32, 1.7, 0.95)
			s.solid([-0.85, -0.15, -0.85, -0.45, -0.55, -0.75, 0.55, -0.75, 0.85, -0.45, 0.85, -0.15])
			s.detail([-0.45, -0.75, -0.45, 0.8]).detail([0.45, -0.75, 0.45, 0.8])
			s.bright_rect(0.0, 0.0, 0.26, 0.32)
			s.star(0.0, -0.45, 0.2, 0.08, 5)
		&"trophy":
			s.arc(-0.55, -0.45, 0.25, 90.0, 270.0).arc(0.55, -0.45, 0.25, -90.0, 90.0)
			s.solid([-0.6, -0.85, 0.6, -0.85, 0.48, -0.18, 0.15, 0.12, 0.1, 0.45, 0.35, 0.6, 0.35, 0.85,
					-0.35, 0.85, -0.35, 0.6, -0.1, 0.45, -0.15, 0.12, -0.48, -0.18])
			s.star(0.0, -0.45, 0.25, 0.1, 5)
		&"giant_slayer":
			s.place(0.0, 0.0, 45.0)
			s.solid([0.0, -1.05, 0.14, -0.85, 0.14, 0.35, -0.14, 0.35, -0.14, -0.85])
			s.detail([0.0, -0.85, 0.0, 0.3])
			s.rect(0.0, 0.43, 0.8, 0.15).rect(0.0, 0.7, 0.13, 0.4)
			s.dot(0.0, 0.95, 0.1)
			s.reset()
		&"fear":
			var skull: Array = []
			for i: int in 17:
				var angle: float = deg_to_rad(lerpf(150.0, 390.0, i / 16.0))
				skull.append_array([cos(angle) * 0.75, -0.18 + sin(angle) * 0.75])
			skull.append_array([0.45, 0.35, 0.4, 0.82, -0.4, 0.82, -0.45, 0.35])
			s.solid(skull)
			s.dot(-0.3, -0.12, 0.18).dot(0.3, -0.12, 0.18)
			s.detail([0.0, 0.15, 0.1, 0.32, -0.1, 0.32, 0.0, 0.15])
			s.detail([-0.2, 0.55, -0.2, 0.82]).detail([0.0, 0.55, 0.0, 0.82]).detail([0.2, 0.55, 0.2, 0.82])
		&"mining_contract":
			s.place(0.0, 0.0, 40.0).rect(0.0, 0.25, 0.18, 1.45).reset()
			s.solid([-0.85, -0.25, -0.35, -0.72, 0.15, -0.85, 0.65, -0.72, 0.98, -0.35, 0.55, -0.5, 0.1, -0.58,
					-0.4, -0.45])
			s.gem(0.65, 0.55, 0.45)
		&"ore_detector":
			s.gem(-0.3, 0.3, 1.0)
			s.arc(0.2, -0.3, 0.3, -100.0, 10.0).arc(0.2, -0.3, 0.55, -95.0, 5.0).arc(0.2, -0.3, 0.8, -90.0, 0.0)
		&"scrap_magnet":
			s.magnet(0.0, 0.15, 1.0)
			s.solid([-0.55, -0.85, -0.35, -0.95, -0.3, -0.75])
			s.solid([0.05, -0.98, 0.25, -0.9, 0.12, -0.75, -0.02, -0.8])
			s.solid([0.5, -0.88, 0.7, -0.95, 0.68, -0.72])
		&"small_magnet":
			s.detail_ring(0.0, 0.0, 0.95, 28)
			s.magnet(0.0, 0.2, 0.62)
			s.dot(-0.6, -0.55, 0.05).dot(0.62, -0.5, 0.05)
		&"long_range_radar":
			var dish: Array = []
			for i: int in 13:
				var angle: float = deg_to_rad(lerpf(45.0, 225.0, i / 12.0))
				dish.append_array([-0.15 + cos(angle) * 0.68, -0.1 + sin(angle) * 0.68])
			s.line([-0.25, 0.3, -0.25, 0.85]).rect(-0.25, 0.85, 0.8, 0.14)
			s.solid(dish)
			s.line([-0.15, -0.1, 0.3, -0.55]).dot(0.3, -0.55, 0.09)
			s.arc(0.3, -0.55, 0.3, -90.0, 0.0).arc(0.3, -0.55, 0.55, -85.0, -5.0)
		&"star_map":
			# Folded star chart: three panels, a route between stars, the goal star.
			s.solid([-0.92, -0.62, -0.32, -0.78, -0.32, 0.66, -0.92, 0.8])
			s.solid([-0.32, -0.78, 0.32, -0.64, 0.32, 0.8, -0.32, 0.66])
			s.solid([0.32, -0.64, 0.92, -0.8, 0.92, 0.66, 0.32, 0.8])
			s.detail([-0.8, -0.3, -0.45, -0.38]).detail([0.45, 0.42, 0.8, 0.36])
			s.line([-0.66, 0.45, -0.12, 0.05, 0.18, 0.38, 0.58, -0.32])
			s.dot(-0.66, 0.45, 0.08).dot(-0.12, 0.05, 0.08).dot(0.18, 0.38, 0.08)
			s.star(0.58, -0.36, 0.26, 0.11)
			s.dot(-0.6, -0.5, 0.04).dot(0.05, -0.45, 0.04).dot(0.72, 0.55, 0.04)
		# --- route and shop (issue #74) ------------------------------------------
		&"tuned_beacon":
			# Route beacon mast with a tuning dial and signal arcs.
			s.solid([-0.5, 0.95, 0.5, 0.95, 0.22, 0.6, -0.22, 0.6])
			s.rect(0.0, 0.05, 0.14, 1.1)
			s.dot(0.0, -0.6, 0.13)
			s.arc(0.0, -0.6, 0.35, -150.0, -30.0).arc(0.0, -0.6, 0.6, -145.0, -35.0)
			s.disc(0.45, 0.25, 0.2, 12)
			s.detail([0.45, 0.25, 0.55, 0.1])
		&"probe":
			# Little survey probe: body, two solar wings, a dish looking ahead.
			s.solid([-0.25, -0.3, 0.25, -0.3, 0.32, 0.25, -0.32, 0.25])
			s.solid([-0.95, -0.2, -0.4, -0.2, -0.4, 0.15, -0.95, 0.15])
			s.solid([0.4, -0.2, 0.95, -0.2, 0.95, 0.15, 0.4, 0.15])
			s.detail([-0.77, -0.2, -0.77, 0.15]).detail([-0.58, -0.2, -0.58, 0.15])
			s.detail([0.58, -0.2, 0.58, 0.15]).detail([0.77, -0.2, 0.77, 0.15])
			s.arc(0.0, -0.45, 0.28, 200.0, 340.0)
			s.line([0.0, -0.3, 0.0, -0.62]).dot(0.0, -0.75, 0.07)
			s.bright([-0.12, 0.25, 0.12, 0.25, 0.0, 0.7])
		&"tithe":
			# Coin stack with a slice taken off the top coin.
			s.rect(0.0, 0.7, 1.3, 0.24).rect(0.0, 0.42, 1.3, 0.24).rect(0.0, 0.14, 1.3, 0.24)
			var coin: Array = []
			for i: int in 17:
				var angle: float = deg_to_rad(lerpf(-60.0, 240.0, i / 16.0))
				coin.append_array([cos(angle) * 0.5, -0.4 + sin(angle) * 0.5])
			coin.append_array([0.0, -0.4])
			s.solid(coin)
			s.bright([0.08, -0.48, 0.35, -0.95, 0.55, -0.72])
			s.detail_ring(0.0, -0.4, 0.3, 14)
		&"lockpick":
			# Padlock with a pick in its keyhole.
			s.arc(-0.15, -0.25, 0.38, 180.0, 360.0)
			s.line([-0.53, -0.25, -0.53, 0.0]).line([0.23, -0.25, 0.23, 0.0])
			s.rect(-0.15, 0.4, 1.05, 0.8)
			s.dot(-0.15, 0.3, 0.1)
			s.detail([-0.15, 0.38, -0.15, 0.6])
			s.bright([-0.12, 0.34, 0.75, -0.45, 0.85, -0.38, 0.0, 0.42])
			s.line([0.75, -0.45, 0.9, -0.7])
		&"merchant_compass":
			# Compass whose needle points at a coin.
			s.disc(0.0, 0.05, 0.85, 24)
			s.detail_ring(0.0, 0.05, 0.68, 20)
			s.rect(0.0, -0.85, 0.3, 0.14)
			s.bright([0.0, 0.05, 0.12, 0.0, 0.5, -0.4, 0.0, -0.08])
			s.solid([0.0, 0.05, -0.12, 0.1, -0.45, 0.45, 0.0, 0.18])
			s.dot(0.0, 0.05, 0.08)
			s.ring(0.55, -0.5, 0.18, 12)
		&"elite_route":
			# Route arrow that ends in a spiked elite crest.
			s.line([-0.85, 0.85, -0.45, 0.35, -0.05, 0.55, 0.3, 0.1])
			s.dot(-0.85, 0.85, 0.07).dot(-0.45, 0.35, 0.07).dot(-0.05, 0.55, 0.07)
			s.solid([0.05, -0.05, 0.05, -0.6, 0.25, -0.38, 0.45, -0.85, 0.65, -0.38, 0.85, -0.6, 0.85, -0.05])
			s.bright_rect(0.45, 0.05, 0.8, 0.14)
			s.dot(0.45, -0.3, 0.08)
		&"merchant_partner":
			# Merchant's voucher: a price tag with a hole and a star stamped on it.
			s.solid([-0.9, -0.15, -0.45, -0.65, 0.9, -0.65, 0.9, 0.65, -0.45, 0.65, -0.9, 0.15])
			s.ring(-0.5, 0.0, 0.1, 10)
			s.line([-0.6, 0.0, -0.95, -0.55, -0.75, -0.9])
			s.star(0.3, 0.0, 0.42, 0.18)
			s.detail([-0.2, 0.45, 0.75, 0.45])
		&"void_eye":
			# An eye of the void: almond lids, a dark iris with a star map inside.
			var upper: Array = []
			var lower: Array = []
			for i: int in 13:
				var t: float = lerpf(-1.0, 1.0, i / 12.0)
				upper.append_array([t * 0.95, -0.55 * (1.0 - t * t)])
				lower.append_array([-t * 0.95, 0.55 * (1.0 - t * t)])
			upper.append_array(lower)
			s.solid(upper)
			s.ring(0.0, 0.0, 0.42, 20)
			s.dot(0.0, 0.0, 0.16)
			s.detail([-0.22, -0.18, 0.05, 0.12, 0.24, -0.1]).dot(-0.22, -0.18, 0.04).dot(0.24, -0.1, 0.04)
			s.detail([-0.5, -0.75, -0.4, -0.58]).detail([0.0, -0.85, 0.0, -0.65]).detail([0.5, -0.75, 0.4, -0.58])
		&"abyss_echoes":
			# A dark tuning fork ringing out echoes from the abyss.
			s.solid([-0.42, -0.85, -0.22, -0.85, -0.22, 0.05, 0.22, 0.05, 0.22, -0.85, 0.42, -0.85,
					0.42, 0.2, 0.1, 0.42, -0.1, 0.42, -0.42, 0.2])
			s.rect(0.0, 0.7, 0.16, 0.55)
			s.arc(0.0, -0.4, 0.62, -150.0, -30.0).arc(0.0, -0.4, 0.82, -145.0, -35.0)
			s.detail_arc(0.0, -0.4, 1.0, -140.0, -40.0)
			s.dot(0.0, 0.98, 0.08)
		&"recycler":
			for i: int in 3:
				var start: float = -80.0 + 120.0 * i
				s.arc(0.0, 0.0, 0.68, start, start + 85.0)
				var end_angle: float = deg_to_rad(start + 85.0)
				var tip := Vector2.from_angle(end_angle) * 0.68
				var back := Vector2.from_angle(end_angle - PI * 0.5) * 0.25
				var a: Vector2 = tip + back.rotated(0.6)
				var b: Vector2 = tip + back.rotated(-0.6)
				s.bright([a.x, a.y, tip.x + (tip - a).x * 0.3, tip.y + (tip - a).y * 0.3, b.x, b.y])
			s.dot(0.0, 0.0, 0.12)
		# --- cursed items (red mount, see ItemFrame.draw_curse) -----------------
		&"tyrant_crown":
			# A heavy spiked crown with a band of gems.
			s.solid([-0.85, 0.55, -0.95, -0.55, -0.45, -0.05, 0.0, -0.8, 0.45, -0.05, 0.95, -0.55, 0.85, 0.55])
			s.rect(0.0, 0.66, 1.75, 0.24)
			s.dot(-0.95, -0.62, 0.09).dot(0.0, -0.88, 0.11).dot(0.95, -0.62, 0.09)
			s.gem(0.0, 0.2, 0.38)
			s.dot(-0.5, 0.28, 0.07).dot(0.5, 0.28, 0.07)
			s.detail([-0.8, 0.45, 0.8, 0.45])
		&"broken_clock":
			# A pocket watch with a cracked face, hands stuck near midnight.
			s.rect(0.0, -0.92, 0.28, 0.14)
			s.line([-0.12, -0.82, -0.12, -0.72]).line([0.12, -0.82, 0.12, -0.72])
			s.disc(0.0, 0.1, 0.78, 28)
			s.detail_ring(0.0, 0.1, 0.62)
			for i: int in 12:
				var angle: float = TAU * i / 12.0
				var dir := Vector2.from_angle(angle)
				var inner: float = 0.5 if i % 3 == 0 else 0.56
				s.detail([dir.x * inner, 0.1 + dir.y * inner, dir.x * 0.62, 0.1 + dir.y * 0.62])
			s.line([0.0, 0.1, -0.08, -0.38]).line([0.0, 0.1, 0.32, 0.22])
			s.bright([0.18, -0.62, 0.05, -0.3, 0.22, -0.12, 0.08, 0.12, 0.2, 0.2, 0.32, -0.1, 0.18, -0.3])
			s.dot(0.0, 0.1, 0.08)
		&"hunter_mark":
			# A target reticle on a boss skull, cut by three claw marks.
			s.ring(0.0, 0.0, 0.85, 32)
			s.line([0.0, -0.98, 0.0, -0.6]).line([0.0, 0.6, 0.0, 0.98])
			s.line([-0.98, 0.0, -0.6, 0.0]).line([0.6, 0.0, 0.98, 0.0])
			s.solid([-0.42, -0.1, -0.38, -0.42, 0.0, -0.55, 0.38, -0.42, 0.42, -0.1, 0.25, 0.12, 0.25, 0.35,
					-0.25, 0.35, -0.25, 0.12])
			s.dot(-0.17, -0.18, 0.09).dot(0.17, -0.18, 0.09)
			s.detail([-0.1, 0.35, -0.1, 0.2]).detail([0.1, 0.35, 0.1, 0.2])
			s.bright([-0.62, -0.52, -0.5, -0.58, 0.5, 0.48, 0.42, 0.56])
			s.bright([-0.42, -0.72, -0.3, -0.76, 0.68, 0.28, 0.6, 0.36])
			s.bright([-0.72, -0.28, -0.62, -0.34, 0.3, 0.7, 0.22, 0.76])
		&"void_contract":
			# A rolled contract with a black hole seal and a signature.
			s.solid([-0.62, -0.78, 0.62, -0.78, 0.62, 0.78, -0.62, 0.78])
			s.rect(0.0, -0.84, 1.55, 0.18).rect(0.0, 0.84, 1.55, 0.18)
			s.detail([-0.42, -0.52, 0.42, -0.52]).detail([-0.42, -0.36, 0.3, -0.36])
			s.ring(0.0, 0.05, 0.28, 20)
			s.arc(0.0, 0.05, 0.42, 200.0, 320.0).arc(0.0, 0.05, 0.42, 20.0, 140.0)
			s.dot(0.0, 0.05, 0.08)
			s.line([-0.42, 0.58, -0.25, 0.48, -0.12, 0.62, 0.05, 0.5, 0.2, 0.6, 0.42, 0.52])
		&"scrap_hunger":
			# Jaws with jagged teeth closing on a scrap gear.
			s.solid([-0.95, -0.2, -0.75, -0.75, 0.75, -0.75, 0.95, -0.2])
			s.solid([-0.95, 0.2, -0.75, 0.75, 0.75, 0.75, 0.95, 0.2])
			for i: int in 5:
				var x: float = -0.72 + 0.36 * i
				s.bright([x - 0.14, -0.2, x, 0.02, x + 0.14, -0.2])
				s.bright([x - 0.14 + 0.18, 0.2, x + 0.18, -0.0, x + 0.14 + 0.18, 0.2])
			s.detail([-0.6, -0.5, 0.6, -0.5]).detail([-0.6, 0.5, 0.6, 0.5])
			s.place(0.72, -0.62, 15.0, 0.3)
			var gear: Array = []
			for i: int in 16:
				var angle: float = TAU * (i - 0.5) / 16.0
				var r: float = 0.9 if (i / 2) % 2 == 0 else 0.65
				gear.append_array([cos(angle) * r, sin(angle) * r])
			s.solid(gear)
			s.reset()
		&"dark_twin":
			# A ship and its dark mirror image, joined by a crack of light.
			s.solid([-0.12, -0.9, -0.12, 0.9, -0.85, 0.55, -0.6, 0.0, -0.85, -0.55])
			s.detail([-0.12, -0.9, -0.12, 0.9]).detail([0.12, -0.9, 0.12, 0.9])
			s.line([0.12, -0.9, 0.85, -0.55, 0.6, 0.0, 0.85, 0.55, 0.12, 0.9])
			s.detail([0.3, -0.35, 0.55, -0.2]).detail([0.3, 0.35, 0.55, 0.2])
			s.dot(-0.42, 0.0, 0.1).dot(0.42, 0.0, 0.1)
			s.bright([-0.04, -0.98, 0.04, -0.98, 0.02, 0.98, -0.02, 0.98])
		_:
			return null
	return s
