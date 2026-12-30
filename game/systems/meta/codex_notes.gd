class_name CodexNotes
extends RefCounted
## Texts of the codex: what each enemy or boss does, how to beat it, and the
## notes of its technical plan. A new enemy works without touching this file
## (texts come from its data); add a line to ENEMIES for a hand-written one.

## id: [what it does, how to beat it].
const ENEMIES: Dictionary = {
	&"acolyte": ["Se queda lejos y vuelve intangibles a sus aliados por un momento.", "Es lento. Ve por él primero, antes que por los que protege."],
	&"acrobat": ["Sale del cañón, rebota dos veces y luego te persigue.", "Es débil. Se va solo a los nueve segundos."],
	&"alarm_buoy": ["No ataca. Su foco gira y, si te ve, los demás disparan enseguida.", "Esquiva la luz o destrúyela primero."],
	&"anemone": ["No se mueve. Suelta balas en espiral y te frena si te acercas.", "Dispárale desde fuera del círculo que te frena."],
	&"ark": ["Desvía tus balas cuando le disparas de lejos.", "Pégate a ella: de cerca su campo no funciona."],
	&"arrow_satellite": ["Da vueltas rápido a tu alrededor y dispara de a tres.", "Dispara hacia donde va, no hacia donde está."],
	&"assembler": ["Dispara de lejos y suma cañones con los enemigos que caen cerca de él.", "Derríbalo primero: puede llegar a cuatro cañones más."],
	&"balloon": ["Puede esconder chatarra o una bomba.", "Dorado, premio: reviéntalo. Rojo que parpadea, bomba: hazlo de lejos."],
	&"battering_ram": ["Embiste con un escudo al frente que bloquea tus balas.", "Esquiva la embestida y dispárale por detrás."],
	&"big_top": ["Suelta pelotas en espiral que rebotan una vez.", "Gira con la espiral y no te pegues a los bordes."],
	&"blaster": ["Pega cargas a la roca más cercana a ti. Estallan en ocho esquirlas.", "Aléjate del círculo rojo. La explosión también daña a los suyos."],
	&"blinker": ["Se teletransporta cerca de ti.", "Mira la marca en el piso: ahí va a aparecer."],
	&"boarder": ["Lanza un garfio en línea recta y te arrastra hacia él.", "Sal de la línea cuando avise."],
	&"bomber": ["Te persigue y suelta cinco balas al morir.", "Derríbalo de lejos y aléjate de la explosión."],
	&"broadsider": ["Navega de costado y dispara cuatro balas por la borda.", "Quédate en su proa o en su popa: por ahí no dispara."],
	&"bulwark": ["Avanza con un escudo al frente.", "Gira muy lento. Rodéalo y dispárale por detrás."],
	&"cargo_pod": ["No hace daño. Para las balas de los dos bandos y se va solo.", "Úsalo de escudo."],
	&"carrier": ["Nave enorme que suelta grupos de enemigos pequeños.", "Concentra el fuego en ella: mientras viva, llegan más."],
	&"centurion": ["Escolta a los suyos y les da escudo.", "Al caer él, los escudos que dio se apagan."],
	&"charger": ["Se detiene, marca una línea y embiste.", "Sal de la línea y dispárale mientras se recupera."],
	&"chaser": ["Vuela directo hacia ti.", "Es débil. No dejes que se junten varios."],
	&"comet": ["Cruza toda la arena de un golpe y deja una estela que quema.", "Muévete de lado cuando brille y no cruces la estela."],
	&"corsair": ["Dispara andanadas por los costados y te lanza el ancla con una cadena.", "Quédate delante o detrás del barco y sal de la franja roja cuando marque el ancla."],
	&"custodian": ["Levanta un muro de luz que te corta el paso.", "Rodea el muro o derríbalo a él: el muro cae también."],
	&"dead_turret": ["Parece chatarra, pero dispara si te acercas.", "Su alcance es corto. Dispárale de lejos."],
	&"dish_antenna": ["No ataca. Hace que las máquinas cercanas disparen más rápido.", "Destrúyela antes de pelear con las demás."],
	&"dreadnought": ["Acorazado con dos torretas encima.", "Si cae una torreta, la otra dispara más rápido. Termínala enseguida."],
	&"dreadnought_turret": ["Va montada sobre el Dreadnought y dispara de lejos.", "Tiene poca vida. Quítala antes de ir por el casco."],
	&"driller": ["Rompe las rocas a su paso y te deja sin refugio.", "No te escondas: gira a su alrededor."],
	&"duelist": ["Desaparece, aparece cerca de ti y corta en línea recta.", "Sal de la línea y dispárale mientras se recupera."],
	&"echo": ["Vuelve a los tres segundos de caer, mientras quede una Repetidora.", "Destruye primero la Repetidora. Al volver no da chatarra."],
	&"forge": ["Fabrica torretas y lanza un martillo donde estás.", "Sal del círculo rojo y dispara al horno abierto: recibe el doble."],
	&"fortress": ["Cuatro torretas protegen su núcleo.", "Quita las torretas. Sin ellas, el núcleo queda expuesto."],
	&"fortress_elite": ["Una Fortaleza con más torretas y ataques más rápidos.", "Igual que la otra, pero guarda tus cartas para el núcleo."],
	&"geode": ["No se mueve. Cada golpe que recibe te devuelve un fragmento.", "Dispárale en movimiento o usa golpes fuertes."],
	&"glitcher": ["No vuela: salta de un sitio a otro y dispara de a dos.", "Dispara al contorno: ahí va a aparecer."],
	&"great_dial": ["Cuando su manecilla llega a las doce, todos disparan a la vez.", "Cuenta la vuelta, que dura ocho segundos, y prepárate para esquivar."],
	&"herald": ["Cuenta tres segundos y lanza un destello que quema todo a su alrededor.", "Escóndete en la sombra de una roca. Si no hay rocas, él mismo las levanta."],
	&"hourglass": ["La primera vez que lo destruyes vuelve a donde estaba hace tres segundos, con media vida.", "El aro al final de su rastro te dice dónde volverá."],
	&"inquisitor": ["Marca el suelo bajo tu nave y lo deja ardiendo.", "No te quedes quieto y sal del círculo antes de que arda."],
	&"ironclad": ["Te atrae con su imán y dispara balas pesadas.", "Aléjate del imán. Sus balas quitan 120 de casco."],
	&"jammer": ["Bloquea una de tus cartas por unos segundos.", "Tiene poca vida. Búscalo primero."],
	&"javelin": ["Dispara un lanzazo muy rápido que atraviesa rocas.", "Marca la línea antes de disparar. Sal de ella."],
	&"juggler": ["Lanza tres pelotas, una a una. Cada una rebota dos veces.", "Atácalo cuando se quede sin pelotas."],
	&"laser_spar": ["Gira con un láser que sale por los dos lados.", "Muévete en el mismo sentido en que gira."],
	&"leech": ["Zigzaguea hacia ti y al morir se parte en dos crías.", "Guarda espacio para las crías."],
	&"leechling": ["Cría rápida que sale de una sanguijuela.", "Un golpe basta. Retrocede y dispara."],
	&"linker": ["Tiende una cerca de láser con otro igual.", "Derriba a uno y la cerca desaparece."],
	&"living_hole": ["Se traga tus balas y las devuelve en un anillo.", "Deja de disparar un momento y esquiva el anillo."],
	&"magnet": ["Atrae tu nave y las balas.", "Vuela de lado, no en contra, y destrúyelo pronto."],
	&"manta": ["Dispara un muro de cinco balas.", "Pasa por los huecos o rodéala: es muy lenta."],
	&"medic": ["Cura a los enemigos que tiene cerca.", "Acaba con él primero o la pelea no termina."],
	&"mine": ["Espera quieta y estalla si la tocas.", "Dispárale de lejos o espera: desaparece sola."],
	&"mine_cart": ["Dibuja una vía y la recorre a toda velocidad, rompiendo rocas.", "Sal de la vía: el aviso dura un segundo."],
	&"mine_layer": ["Da vueltas y deja minas en el camino.", "Síguelo de lado, nunca por detrás."],
	&"mirror": ["Copia tu nave y en la fase 3 se parte en dos.", "Aléjate del cono que marca. Las dos mitades comparten la vida: dispara a la que tengas más cerca."],
	&"mirror_feed": ["Se mueve al lado opuesto de la arena y dispara cuando tú disparas.", "Si dejas de disparar, él también. Llévalo contra una esquina."],
	&"missile": ["Te sigue por unos segundos.", "Gira de golpe: no puede doblar tan rápido."],
	&"missile_pod": ["Lanza misiles de dos en dos.", "Derriba los misiles y acércate entre tandas."],
	&"monolith": ["No se mueve. Dibuja runas bajo tu nave que explotan.", "No te quedes quieto. Las runas quitan 120 de casco."],
	&"mother_leech": ["Se parte en cuerpos más pequeños y suelta crías.", "Esquiva sus embestidas y reparte el daño entre los cuerpos."],
	&"node_station": ["Fabrica drones desde lejos.", "Al destruirla, sus drones también caen."],
	&"oracle": ["Sus espejos te devuelven las balas y desde la fase 2 crea copias.", "Rompe primero los espejos. El verdadero es el único con sombra."],
	&"orbiter": ["Gira a tu alrededor y se va cerrando.", "Rompe el círculo volando hacia un lado."],
	&"page_disc": ["Casi invisible: solo se ve su aro.", "Sigue el aro. Se ilumina entero antes de disparar."],
	&"patroller": ["Vuela en trío y los tres disparan a la vez.", "Derriba a uno para romper la andanada."],
	&"pendulum": ["Se balancea de un pivote. La pesa y la barra dañan.", "Su arco está dibujado: quédate fuera y dispara cuando pase."],
	&"phaser": ["Se vuelve fantasma y tus balas lo atraviesan.", "Espera a que se vea sólido para disparar."],
	&"plasma_sail": ["Flota lento y deja una estela que quema.", "No cruces por detrás. Dispárale de frente."],
	&"powder_keg": ["Te persigue lento y explota al morir. También daña a los suyos.", "Reviéntalo lejos de ti y cerca de los demás."],
	&"quarry_digger": ["Avanza empujando un muro de rocas que para tus balas.", "Gira lento: rodéala, o rompe el muro con mucho fuego."],
	&"repeater": ["No ataca. Devuelve a la arena las naves de La Señal que caen.", "Sus hilos muestran a quién va a devolver. Destrúyela primero."],
	&"ringed_star": ["Su anillo giratorio bloquea tus balas.", "Dispara cuando el hueco del anillo te mire."],
	&"rock_hauler": ["Cruza la arena y va soltando rocas.", "Las rocas paran balas de los dos bandos: úsalas para cubrirte."],
	&"rotor_drone": ["Dron muy rápido que dispara mientras gira.", "Tiene poca vida. Usa armas de área."],
	&"salvager": ["No dispara. Revive a los caídos con parte de su vida.", "Acaba con él primero."],
	&"scatter_turret": ["Dispara cinco balas en abanico.", "Quédate lejos: ahí los huecos son más grandes."],
	&"scrapper": ["Te persigue y estalla en chatarra al morir.", "No lo derribes pegado a ti."],
	&"second_hand": ["Deja agujas quietas en el aire. Al dar la hora salen todas juntas.", "Mira las líneas de las agujas y ponte en un hueco antes de la campanada."],
	&"shieldbearer": ["Da escudo a los que tiene cerca.", "Derríbalo primero o tus balas no harán nada."],
	&"siphon": ["Te roba energía mientras gira cerca.", "Aléjate de su alcance antes de usar cartas."],
	&"sniper": ["Apunta con una línea y dispara muy rápido.", "Muévete de lado cuando la línea se quede fija."],
	&"spiral_turret": ["No se mueve. Dispara en espiral sin parar.", "Gira en el mismo sentido que las balas."],
	&"spore_larva": ["Serpentea hacia ti y al morir deja una nube que te frena.", "No la derribes encima de ti."],
	&"stunt_cannon": ["Dispara acróbatas por la línea que marca.", "Sal de la línea y derriba al acróbata mientras rebota."],
	&"swarmling": ["Muy débil, pero viene en enjambre.", "Usa armas de área y no te dejes rodear."],
	&"sweeper": ["Barre la arena con un láser largo.", "Cruza al otro lado antes de que empiece a girar."],
	&"tracer": ["Dobla en ángulos rectos y deja una estela que quema.", "No te encierres entre sus líneas."],
	&"turret": ["Mantiene la distancia y dispara a tu posición.", "Muévete siempre de lado."],
	&"umbra": ["Lleva un círculo de oscuridad que esconde a los enemigos.", "Las coronas y las balas siempre se ven: guíate por ellas."],
	&"urchin": ["Cruza la arena y rebota en los bordes, cada vez más rápido.", "Derríbalo pronto, antes de que acelere."],
	&"veiled": ["Casi invisible hasta que va a disparar.", "Se muestra al cargar. Ese es tu momento."],
	&"wallbreaker": ["Embiste, y al chocar suelta un anillo de balas.", "No pelees junto al borde de la arena."],
	&"warden": ["Tiene un escudo que se recarga solo.", "No dejes de dispararle hasta que caiga."],
	&"wraith": ["Salta cerca de ti y dispara tres veces en abanico.", "Aléjate de la marca y dispárale al aparecer."],
	&"dredger": ["Te arrastra con un cono de succión y se blinda con la chatarra que traga.", "Destruye la chatarra antes de que llegue. Con la compuerta abierta recibe el doble de daño."],
	&"borer": ["Marca un túnel y embiste por él. También hace caer rocas y deja dinamita que parpadea.", "Sal de la franja antes de la embestida. Si revientas la dinamita a su lado, el daño es para ella."],
	&"ringmaster": ["Hace malabares con pelotas que rebotan, suelta globos y te sigue con focos.", "El camino de las pelotas se dibuja antes. Los globos rayados que tiemblan son bombas; los dorados dan energía."],
	&"medusa": ["Se esconde en la niebla, donde casi no recibe daño. La niebla violeta te roba energía de cartas.", "Cruza sus anillos por el hueco: al lanzarlos queda a la vista unos segundos."],
	&"midnight": ["Fuera de su esfera recibes daño, y la esfera se encoge en cada fase. Al dar la hora salen las agujas y barre la manecilla.", "Pelea cerca de él. La línea dorada avisa cuándo suena. Tras la duodécima campanada descansa y recibe el doble de daño."],
	&"orbital": ["Una cadena de engranajes. Al romper uno se parte en dos y la cola sigue sola.", "La cabeza está blindada hasta que rompas tres engranajes."],
	&"king": ["Apaga la arena. Con su escudo casi no recibe daño, y su destello golpea a quien no esté en la sombra.", "Dispara a los faroles: con tres encendidos pierde el escudo. Cuando suene la campana, entra en el círculo violeta."],
	&"source": ["Repite ataques de otros jefes. Una silueta magenta enseña cuál viene.", "Rompe primero sus dos antenas, que la curan. Desde la fase 2 cada ataque se repite en el mismo sitio."],
	&"singular": ["No se mueve: te arrastra hacia él. Sus anillos paran tus balas y suelta espirales.", "Dispara por los huecos cuando los anillos se alinean contigo y aléjate cuando el círculo se cierre."],
	&"ship_echo": ["La nave con la que ganaste otra partida, con sus objetos y su habilidad.", "Recuerda cómo disparaba esa nave. Ataca cuando recargue y, si gana escudo, rómpelo primero."],
}
const HAZARDS: Dictionary = {
	&"meteor": ["Roca de una lluvia de meteoritos.", "Se parte al dispararle. Rompe las grandes de lejos."],
	&"cargo_train": ["Un tren de carga que cruza la arena sin frenar.", "Sal de la vía cuando parpadee y dispara a los vagones, no a la locomotora."],
	&"frigate_assault": ["La fragata del evento, con cañones que giran hacia ti.", "Destruye sus cañones uno a uno y no te quedes quieto delante."],
	&"black_hole": ["Un agujero negro que atrae naves y balas. Quien cae dentro no sale.", "No cruces el anillo rojo: ahí tira más fuerte que tus motores."],
}
const THREAT_NAMES: Array[String] = ["Ninguna", "Baja", "Media", "Alta", "Extrema"]


## [what it does, how to beat it] for an enemy, boss or hazard id.
static func texts(id: StringName, enemy: EnemyData = null) -> Array:
	if ENEMIES.has(id):
		return ENEMIES[id]
	if HAZARDS.has(id):
		return HAZARDS[id]
	if enemy == null:
		return ["", ""]
	var notes: Array = _enemy_notes(enemy)
	return [notes[0][1], notes[1][1]]


static func threat_name(threat: int) -> String:
	return THREAT_NAMES[clampi(threat, 0, THREAT_NAMES.size() - 1)]


## Up to four notes of an entry's technical plan, as [title, text, spot]:
## spot is &"front", &"core", &"engine" or &"hull" (where the line points).
static func plan(entry: Dictionary) -> Array:
	var resource: Resource = entry["resource"]
	if resource is EnemyData:
		return _enemy_notes(resource as EnemyData)
	if resource is BossData:
		return _boss_notes(resource as BossData)
	if resource is ShipData:
		return _ship_notes(resource as ShipData)
	return []


static func _enemy_notes(e: EnemyData) -> Array:
	return [_weapon(e), _special(e), _engine(e), _hull(e)]


static func _weapon(e: EnemyData) -> Array:
	if e.rune_radius > 0.0:
		return ["Runas", "Explotan bajo tu nave tras %s s. Quitan %d de casco." % [_num(e.rune_delay), e.projectile_damage], &"front"]
	if e.beam_duration > 0.0:
		return ["Láser", "Dura %s s y alcanza %d de distancia." % [_num(e.beam_duration), int(e.beam_length)], &"front"]
	if e.behavior == EnemyData.Behavior.DASH:
		return ["Embestida", "Brilla %s s y sale a %d de velocidad." % [_num(e.dash_windup), int(e.dash_speed)], &"front"]
	var fires: bool = (e.behavior == EnemyData.Behavior.RANGED and e.fire_range > 0.0 and e.boost_radius <= 0.0) or e.orbit_fires or e.blink_fires
	if fires:
		var shots: String = "una bala" if e.burst_count == 1 else "%d balas" % e.burst_count
		var shape: String = ""
		if e.ring_pattern:
			shape = " en espiral"
		elif e.burst_line_spacing > 0.0:
			shape = " en muro"
		elif e.burst_count > 1:
			shape = " en abanico"
		var pace: float = e.blink_interval if e.blink_fires else e.fire_interval
		return ["Cañón" if e.burst_count == 1 else "Cañones", "Dispara %s%s cada %s s. Quita %d de casco." % [shots, shape, _num(pace), e.projectile_damage], &"front"]
	if e.spawn_enemy != null:
		return ["Bahía de salida", "Suelta %d cada %s s." % [e.spawn_count, _num(e.spawn_interval)], &"front"]
	if e.contact_damage <= 0:
		return ["Sin armas", "Tocarla no te hace daño.", &"front"]
	return ["Choque", "No dispara. Si te toca, quita %d de casco." % e.contact_damage, &"front"]


static func _special(e: EnemyData) -> Array:
	var spot: StringName = &"core"
	if e.mount_enemy != null:
		return ["Torretas", "Lleva %d encima. Si cae una, la otra se acelera." % e.mount_count, spot]
	if e.boost_radius > 0.0:
		return ["Antena", "Acelera los disparos de sus aliados ×%s." % _num(e.boost_fire_rate), spot]
	if e.heal_as_phase_seconds > 0.0:
		return ["Rito", "Vuelve intangible a un aliado por %s s." % _num(e.heal_as_phase_seconds), spot]
	if e.heal_amount > 0:
		return ["Escudo prestado" if e.heal_as_shield else "Reparación", "Da %d de %s cada %s s." % [e.heal_amount, "escudo" if e.heal_as_shield else "vida", _num(e.heal_interval)], spot]
	if e.swallow_interval > 0.0:
		return ["Boca de gravedad", "Traga tus balas y las suelta cada %s s." % _num(e.swallow_interval), spot]
	if e.deflect_turn_degrees > 0.0:
		var pause: String = " Descansa %s s cada %s s." % [_num(e.deflect_off_time), _num(e.deflect_on_time)] if e.deflect_off_time > 0.0 else ""
		return ["Campo magnético", "Desvía tus balas, salvo a menos de %d.%s" % [int(e.deflect_inner_radius), pause], spot]
	if e.pull_strength > 0.0:
		return ["Imán", "Atrae tu nave hacia él.", spot]
	if e.jam_interval > 0.0:
		return ["Interferencia", "Bloquea una carta por %s s." % _num(e.jam_seconds), spot]
	if e.drain_rate > 0.0:
		return ["Sifón", "Roba energía a menos de %d." % int(e.drain_range), spot]
	if e.retaliate:
		return ["Cristal vivo", "Cada golpe te devuelve un fragmento.", spot]
	if e.ring_guard_degrees > 0.0:
		return ["Anillo", "Gira y bloquea balas. Tiene dos huecos.", spot]
	if e.guard_degrees > 0.0:
		return ["Escudo frontal", "Bloquea de frente. Se rompe con mucho daño y vuelve en %s s." % _num(e.guard_recharge_time), &"front"]
	if e.shield_max > 0:
		return ["Escudo", "%d puntos. Se recarga tras %s s sin golpes." % [e.shield_max, _num(e.shield_regen_delay)], spot]
	if e.phase_ghost_time > 0.0:
		return ["Fase", "Sólido %s s, fantasma %s s." % [_num(e.phase_solid_time), _num(e.phase_ghost_time)], spot]
	if e.cloak_alpha > 0.0:
		return ["Camuflaje", "Solo se ve al cargar un disparo.", spot]
	if e.slow_radius > 0.0:
		return ["Zona densa", "Te frena a menos de %d." % int(e.slow_radius), spot]
	if e.link_range > 0.0:
		return ["Enlace", "Tiende un láser con otro igual.", spot]
	if e.trail_duration > 0.0:
		return ["Estela", "Quema durante %s s." % _num(e.trail_duration), &"engine"]
	if e.impact_burst_count > 0:
		return ["Impacto", "Al chocar suelta %d balas." % e.impact_burst_count, spot]
	if e.breaks_rocks:
		return ["Taladro", "Rompe todas las rocas que toca.", &"front"]
	if e.projectile_pierces_rocks:
		return ["Punta de lanza", "Atraviesa rocas y paredes.", spot]
	if e.split_into != null:
		return ["Se divide", "Al morir salen %d más pequeños." % e.split_count, spot]
	if e.death_burst_count > 0:
		return ["Carga inestable", "Al morir suelta %d balas." % e.death_burst_count, spot]
	if e.behavior == EnemyData.Behavior.BLINK:
		return ["Salto", "Aparece junto a ti cada %s s." % _num(e.blink_interval), spot]
	if e.aim_line:
		return ["Mira", "Fija la línea %s s antes de disparar." % _num(e.fire_windup), spot]
	if e.lifetime > 0.0:
		return ["Vida corta", "Desaparece sola a los %s s." % _num(e.lifetime), spot]
	if e.fire_windup > 0.0 and e.behavior == EnemyData.Behavior.RANGED and e.fire_range > 0.0:
		return ["Carga visible", "Brilla %s s antes de disparar." % _num(e.fire_windup), spot]
	return ["En grupo", "Llega en escuadrones de hasta %d." % e.max_squad_size, spot]


static func _engine(e: EnemyData) -> Array:
	if e.speed <= 0.0:
		return ["Sin motor", "No se mueve de su lugar.", &"engine"]
	if e.turn_rate > 0.0 and e.turn_rate < 3.0:
		return ["Giro lento", "Velocidad %d, pero le cuesta girar." % int(e.speed), &"engine"]
	if e.speed < 70.0:
		return ["Motor lento", "Velocidad %d. Puedes rodearla." % int(e.speed), &"engine"]
	if e.speed < 140.0:
		return ["Motor medio", "Velocidad %d." % int(e.speed), &"engine"]
	return ["Motor rápido", "Velocidad %d. Apunta por delante." % int(e.speed), &"engine"]


static func _hull(e: EnemyData) -> Array:
	var title: String = "Casco frágil" if e.max_health <= 60 else ("Casco medio" if e.max_health < 200 else "Casco grueso")
	return [title, "%d de vida en el primer piso." % e.max_health, &"hull"]


static func _boss_notes(boss: BossData) -> Array:
	var phases: int = boss.phase_thresholds.size() + 1
	var notes: Array = [
		["Armas", "Sus balas quitan %d de casco. Tocarlo quita %d." % [boss.projectile_damage, boss.contact_damage], &"front"],
		["Fases", "Tiene %d. En cada una ataca más rápido." % phases, &"core"],
	]
	var turrets: Variant = boss.get(&"turret_count")
	var brood: Variant = boss.get(&"brood_count")
	if turrets != null:
		notes.append(["Torretas", "%d torretas de %d de vida cada una." % [turrets, boss.get(&"turret_health")], &"engine"])
	elif brood != null:
		notes.append(["Nido", "Suelta %d crías cada %s s." % [brood, _num(boss.get(&"brood_interval"))], &"engine"])
	notes.append(["Casco", "%d de vida en total." % boss.max_health, &"hull"])
	return notes


static func _ship_notes(ship: ShipData) -> Array:
	var notes: Array = [[ship.weapon_name if ship.weapon_name != "" else "Arma", "%s de daño, %s disparos por segundo." % [_num(ship.damage), _num(ship.attack_speed)], &"front"]]
	if ship.ability != null:
		notes.append([ship.ability.display_name, "%s Recarga: %s s." % [ship.ability.description, _num(ship.ability.cooldown)], &"core"])
	notes.append(["Motor", "Velocidad %d." % int(ship.move_speed), &"engine"])
	notes.append(["Casco", "%d de vida." % ship.max_hp, &"hull"])
	return notes


## 2.0 -> "2", 0.35 -> "0,35".
static func _num(value: float) -> String:
	return String.num(value, 2).trim_suffix(".0").replace(".", ",")
