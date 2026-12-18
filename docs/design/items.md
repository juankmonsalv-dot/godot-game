# Objetos pasivos

Issue #10. Objetos al estilo roguelike: una vez recogidos duran toda la run y cambian las balas o los stats de la nave.

## Cuándo aparecen
1. Limpias la oleada → pantalla de recompensa de carta (con el juego en pausa).
2. Al cerrarla, aparecen **2 objetos** flotando en la arena, encima de la nave, con su nombre y efecto escritos debajo.
3. Vuelas sobre uno para recogerlo; el otro desaparece. **Recoger el objeto empieza el siguiente piso.**
- Nunca se ofrece un objeto que ya tienes. Si ya los tienes todos, se salta este paso.
- Rareza 1-4 (Relleno, Mejora, Clave, Legendario): ver la sección "Rarezas" abajo y `docs/design/item_rarity.md`. Las columnas "Rareza" de las tablas antiguas de este documento ya no valen: manda `item_rarity.md` y el campo `rarity` de cada `.tres`.
- Un objeto recién aparecido no se puede recoger durante 0,4 s, para no cogerlo por accidente.

> **Issue #72 (2026-12-15): los objetos ya no son subidas de stats.** Las cartas se ocupan de los números de la nave (daño, cadencia, velocidad); los objetos cambian reglas del juego (oleadas, dinero, ruta, sinergias, balas). Se borraron 21 objetos de solo stats: `afterburner`, `aux_thruster`, `light_alloy`, `spare_core`, `calibrated_sight`, `sharp_rounds`, `hv_rounds`, `coolant`, `hair_trigger`, `light_mag`, `trigger_spring`, `twitchy_trigger`, `fine_powder`, `long_barrel`, `shock_absorber`, `maneuver_fins`, `tuned_engine`, `rail_coil`, `thick_slug`, `phase_drive`, `ballast` (5 de ellos vuelven como cartas en el issue #71). Las tablas de abajo que los nombran quedan como historia. «Parche de casco» (`hull_patch`) se llama ahora **Kit de soldadura** para no chocar con la carta. Ver «Objetos de oleadas y dinero».

## Los 7 objetos iniciales

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Punta de tungsteno | `tungsten_tip` | Común | Las balas atraviesan 1 enemigo más |
| Bobina de riel | `rail_coil` | Común | Balas ×1,5 de velocidad y ×1,25 de alcance |
| Gatillo fino | `hair_trigger` | Común | +25 % de velocidad de ataque |
| Chip buscador | `seeker_chip` | Poco común | Las balas giran hasta 240°/s hacia el enemigo más cercano que tengan delante (radio 450 px) |
| Calibre pesado | `heavy_caliber` | Poco común | Balas ×2 de tamaño (también al impactar), +1 de daño, ×0,8 de velocidad |
| Prisma divisor | `split_prism` | Raro | 3 balas por disparo en abanico (12° entre ellas), −15 % de velocidad de ataque |
| Núcleo de metralla | `shrapnel_core` | Raro | Cada impacto suelta 3 fragmentos en abanico con la mitad de daño (mínimo 1) |

## Objetos de ataque (cambian la forma de disparar)

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Doble cañón | `twin_barrel` | Poco común | Dos balas en paralelo, separadas 14 px (con el Prisma: dos abanicos) |
| Disparo trasero | `rear_guard` | Común | Cada bala sale también hacia atrás, desde la cola de la nave |
| Rebote | `ricochet` | Común | Las balas rebotan 2 veces en las paredes y duran ×1,3; tras rebotar pueden volver a golpear al mismo enemigo |
| Carga | `capacitor` | Poco común | Tras 1,5 s sin disparar, la siguiente ráfaga hace ×5 de daño y sale ×1,8 de grande. Un brillo en la punta de la nave avisa |
| Cadena eléctrica | `arc_coil` | Poco común | Cada impacto salta a 2 enemigos más (radio 170 px, de uno a otro) con la mitad del daño (mínimo 1) |
| Láser continuo | `beam_emitter` | Raro | Cambia las balas por un rayo mientras mantienes el clic. Quema a todos los enemigos que toca, tantas veces por segundo como tu velocidad de ataque, con el daño de una bala. Llega hasta el alcance de las balas o la primera pared |
| Misiles en órbita | `orbit_missiles` | Raro | 2 drones giran alrededor de la nave y, sin que dispares, lanzan 1 misil teledirigido por segundo cada uno al enemigo más cercano (radio 520 px), con la mitad de tu daño |

Sinergias:
- El láser usa la misma ráfaga que las balas: Prisma, Doble cañón y Disparo trasero le añaden rayos. Calibre pesado lo ensancha, Bobina de riel lo alarga y Cadena eléctrica salta desde el enemigo más cercano del rayo. Rastreo, metralla, rebote y carga no le afectan.
- Los misiles de los drones heredan perforar, metralla, rebote y cadena de tus balas.
- Carga se aplica a toda la ráfaga (cada bala del Prisma, del Doble cañón y la trasera).

## Cómo se combinan
- Todo se suma primero y luego se multiplica, así que el orden en que recoges los objetos no importa.
  Ejemplo: daño 1, «+1» y «×2» dan (1 + 1) × 2 = 4 siempre.
- Perforar + metralla: cada enemigo atravesado suelta fragmentos. Los fragmentos no se fragmentan otra vez.
- Las paredes paran cualquier bala, perfore o no.
- Los porcentajes de stats (Gatillo fino, Prisma divisor) se aplican sobre el valor de la nave en ese momento. Se recogen entre pisos, cuando no hay cartas activas.

## Añadir un objeto
1. Crea `game/data/items/<id>.tres` de tipo `ItemData`: nombre, descripción, rareza (0 = Relleno … 3 = Legendario), color.
2. Añade cambios de stats (`StatModifier`: stat + fijo + porcentaje) o de balas (`ProjectileModifier`).
   Si necesita lógica propia (un arma nueva), ponla en una escena y añádela a `attachments`: se crea como hija de la nave al recogerlo (así funcionan el láser, los drones y el brillo de la carga, en `game/entities/player/weapons/`).
3. Añádelo a `game/data/items/item_pool.tres`.
4. Pruébalo en `game/tests/items_sandbox/items_sandbox.tscn` (F6) y pasa `tests/items/items_test.gd`, que valida el catálogo. Los objetos de ataque tienen su prueba en `tests/items/attack_items_test.gd`.
4. Pruébalo en `game/tests/items_sandbox/items_sandbox.tscn` (F6) y pasa `tests/items/items_test.gd`, que valida el catálogo.

## Objetos de defensa y de cartas

Estos objetos tienen lógica propia (no solo cambian stats o balas): usan `ItemData.effects` (ver «Efectos con lógica» abajo).

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Escudo de energía | `energy_shield` | Poco común | Bloquea un golpe entero por piso. Se recarga al empezar cada oleada. Un anillo azul alrededor de la nave muestra que está cargado |
| Nanobots | `nanobots` | Común | Reparas 1 de vida al limpiar cada piso (nunca por encima del máximo) |
| Fase | `phase_drive` | Común | Tras recibir daño eres intangible 1 s en vez de 0,5 s (+0,5 s de invulnerabilidad) |
| Última chispa | `last_spark` | Raro | Una vez por run, un golpe mortal te deja con 1 de vida |
| Batería extra | `extra_battery` | Poco común | +1 de energía máxima para las cartas (3 → 4) |
| Eco | `echo` | Raro | Cada tercera carta que juegas se juega otra vez gratis. El eco no cuenta para el siguiente; la cuenta sigue entre pisos |
| Reciclaje | `recycler` | Común | Al destruir un enemigo, 12 % de probabilidad de recuperar 1 de energía (solo si no la tienes llena) |

- Un golpe bloqueado (escudo, o última chispa con 1 de vida) también da la invulnerabilidad normal, para que tocar a un jefe no gaste el escudo y te golpee en el mismo instante.
- Escudo y última chispa juntos: el escudo siempre se gasta primero, sin importar el orden en que los recogiste.
- Cuando un objeto se activa sale un texto flotante sobre la nave («Escudo», «¡Última chispa!», «+1», «Eco: …», «+1 energía»).

## Efectos con lógica (`ItemEffect`)
- `ItemEffect` (`game/systems/items/item_effect.gd`) es un recurso con los números de balance. Al recoger el objeto, `ItemInventory` llama `attach(inventory)`, que crea un `ItemEffectNode` hijo del inventario: ese nodo guarda el estado de la run (cargas, contadores) y escucha a la partida a través de `inventory.player`, `inventory.card_hand` e `inventory.spawner`.
- Así el `.tres` nunca cambia durante la run y dos runs no se mezclan.
- Efectos de `game/systems/items/effects/`: `EnergyShieldEffect`, `LastSparkEffect`, `FloorHealEffect`, `CardHandStatEffect` (cambia una propiedad de `CardHand` con un `StatModifier`), `CardEchoEffect`, `KillEnergyEffect`.
- La nave tiene `damage_filters` (`func(amount) -> int`) que `take_damage` aplica antes de restar vida, y la señal `damage_blocked(amount)`. `CardHand` tiene `add_energy(amount)`.
- Prueba manual: `game/tests/defense_sandbox/defense_sandbox.tscn` (F6). Prueba automática: `tests/items/defense_items_test.gd`.

## Sinergias entre objetos
- Cada objeto se tiene una sola vez por run (no se repite en las ofertas). Lo que se «apila» son sus efectos: los objetos se combinan entre sí.
- Láser continuo + Doble cañón / Prisma divisor / Disparo trasero: un rayo por cada bala de la ráfaga.
- Láser + Rebote (issue #34): el rayo se refleja en las paredes tantas veces como rebotarían las balas.
- Láser + Cadena eléctrica con 2 o más rayos (issue #34): arcos eléctricos unen las puntas de los rayos (y cierran la figura con 3 o más) y queman lo que los cruza con el daño de la cadena. Además, cada rayo sigue soltando su arco desde el enemigo más cercano.
- Descarga + Pacto de sangre: la onda usa el coste original de la carta, así que no pierde fuerza.
- Fundición + Imán de chatarra / Cazarrecompensas / Apuesta: más chatarra = más energía para las cartas.

## Objetos nuevos: cartas, chatarra, jefes y eventos (issue #34)

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Célula rápida | `quick_cell` | Común | La energía se recarga un 25 % más rápido (3 s → 2,4 s por punto) |
| Descarga | `discharge` | Poco común | Cada carta jugada suelta una onda (radio 210) que hace 1 + coste de la carta de daño |
| Arranque en caliente | `hot_start` | Común | Cada piso empieza con la energía llena |
| Pacto de sangre | `blood_pact` | Raro | Las cartas cuestan 1 menos (mínimo 0); −1 de vida máxima |
| Fundición | `foundry` | Poco común | Cada 5 piezas de chatarra recogidas: +1 de energía |
| Blindaje de chatarra | `scrap_plating` | Común | Cada 20 piezas de chatarra recogidas: reparas 1 |
| Matagigantes | `giant_slayer` | Poco común | Los jefes reciben ×1,5 de daño (las fracciones se acumulan entre golpes) |
| Trofeo | `trophy` | Poco común | Al vencer a un jefe: +1 de vida máxima y reparación total |
| Radar de largo alcance | `long_range_radar` | Común | +25 puntos de probabilidad de evento por piso; si el evento sale bien, el dinero del piso ×1,5 |
| Seguro | `insurance` | Común | Si fallas un evento, cobras 30 de dinero igualmente |
| Onda de rechazo | `repulse_wave` | Poco común | Al recibir daño: borras las balas enemigas en radio 240 y haces 1 de daño a los enemigos cercanos |
| Postquemador | `afterburner` | Común | +20 % de velocidad de movimiento |

- Ganchos: `CardHand.cost_discount`, `start_with_full_energy` y `get_card_cost()` (el HUD muestra el coste rebajado); `ScrapField.pieces_collected(count)`; `Boss.damage_taken_multiplier`; `EnemyProjectilePool.clear_in_radius()`; `ItemInventory.event_chance_bonus`, `event_money_multiplier`, `failed_event_money` (los lee `run.gd`); `Shockwave.blast()` para ondas de daño.
- Prueba automática: `tests/items/more_items_test.gd`.

## Rarezas (implementación)

La lista y los números están en `docs/design/item_rarity.md`. Así funciona en el juego:

- `ItemData.Rarity`: `FILLER` (1, Relleno), `UPGRADE` (2, Mejora), `KEY` (3, Clave), `LEGENDARY` (4, Legendario). Pools hoy: 21 / 22 / 15 / 9 objetos (67 en total, tras el issue #72).
- **Sorteo en dos pasos** (`ItemPool`): primero la rareza con los pesos de la etapa, luego un objeto al azar de esa rareza. Si esa rareza ya no tiene objetos, baja una; si abajo no queda nada, sube.
  - Pesos en `game/data/items/item_pool.tres`: `stage_rarity_weights` (etapa 1: 60/28/10/2, etapa 2: 45/32/18/5, etapa 3: 35/32/23/10). Sin etapa se usa `rarity_weights`.
  - Jefe y Botín de jefe: `boss_rarity_weights` (solo Clave 75 % o Legendario 25 %).
  - Nunca dos legendarios en la misma oferta.
- **Se ve en la arena**: anillo y nombre en el color neón de la rareza (gris, verde, azul, dorado), un rombo por nivel encima del objeto (1 a 4) y el texto "Clave (3) · efecto". El legendario brilla con pulso. En el HUD cada objeto sale en su color, y el aviso al recogerlo también.
- **Mercader**: precio por rareza 30 / 60 / 120 / 220 (+2 por piso).
- **Daño decimal**: el daño de la nave y de las balas es `float` (+0,25 funciona). La vida de enemigos, jefes y objetivos sigue mostrándose entera: la parte decimal se guarda y se suma al siguiente golpe (4 golpes de 1,25 quitan 5 exactos). Fragmentos, arcos y drones hacen como mínimo 1.

### Mecánicas nuevas para los rellenos y mejoras
- `InstantEffect`: al recogerlo repara, da dinero o minerales (Parche, Kit, Monedero, Saco, parte de Casco reforzado). Cuenta como objeto de la run.
- `ScrapFieldStatEffect`: cambia una propiedad de la chatarra (Imán pequeño: radio de recogida).
- `ProjectileModifier`: `crit_chance` (Módulo crítico, ×2), `affix_damage_multiplier` (Mira de cazador), `kinetic_ratio` (Balas cinéticas: compara con la velocidad de bala con la que la nave empezó la run, así sirve para cualquier tipo de nave), `inaccuracy_degrees` (Tormenta de plomo).
- `Player.moving_attack_speed_bonus` (Inercia: cuenta como "moviéndose" por encima de 40 px/s).
- `FloorClearEnergyEffect` (Célula sobrecargada): al limpiar el piso guarda energía para el siguiente (`CardHand.bonus_energy_next_floor`).
- `CardTempoEffect` (Núcleo sobrecargado): cada carta da un buff temporal que se acumula; se borra al acabar el piso.
- `VolatileEffect` (Balas volátiles): los enemigos que matas explotan; las muertes por explosión también explotan (reacción en cadena).
- `DuplicatorEffect` (Duplicador): al recogerlo aparecen hasta 4 de tus objetos (los de mayor rareza primero) y el que recoges cuenta doble (sale "×2" en el HUD). Un objeto se duplica una sola vez y el Duplicador no se duplica a sí mismo.

Prueba: `godot --headless --path game -s res://tests/items/rarity_items_test.gd`.

## Malditos (issue #73)
Familia propia: **un premio grande a cambio de subir la dificultad**. Se ven en **rojo**: el holograma y el icono llevan un anillo rojo con espinas que late, y debajo de la descripción sale la línea "Maldición: …", así se lee el precio **antes** de recogerlo. El aviso al recogerlo también la muestra.

Al recogerlo, su maldición pasa a la lista de efectos activos (a la derecha, como las de los eventos de decisión, en rojo; Tab muestra el detalle). No hay motor nuevo: cada maldito trae una o más `RunCondition` en `ItemData.curses` y el `DecisionDirector` las activa cuando el inventario recibe el objeto.

| Objeto | Rareza | Premio | Maldición |
|---|---|---|---|
| Corona del tirano | Clave (3) | Dinero ×2 en cada piso | Enemigos +25 % de vida el resto de la partida |
| Reloj roto | Mejora (2) | Si limpias el piso en 60 s, recompensa del piso ×2 | Si no, llegan 2 escuadrones de refuerzo del piso |
| Marca de cazador | Clave (3) | Cada jefe vencido suelta un objeto legendario (gratis, directo al inventario) | Jefes +50 % de vida |
| Contrato con el vacío | Legendario (4) | Cada oferta de objetos trae 1 objeto más | Cada piso +10 % de variantes (Sobrecargado, Kamikaze, Titán), acumulativo: 10 %, 20 %, 30 %… |
| Hambre de chatarra | Mejora (2) | La chatarra vale ×3 | −1 de casco **máximo** cada 3 pisos (nunca baja de 1) |
| Gemelo oscuro | Legendario (4) | Tu próximo objeto cuenta doble (como el Duplicador; no dobla otro duplicador) | El siguiente piso, todos los enemigos son Titán (los jefes no cambian) |

Cifras de partida, sin jugar.

### Cómo funciona
- `RunCondition` tiene reglas nuevas (grupo *Item curses*) que también puede usar un evento de decisión: `time_limit` + `time_limit_reward_multiplier` + `reinforcement_squads`, `boss_health_multiplier`, `boss_reward_items` + `boss_reward_min_rarity`, `max_hull_loss` cada `max_hull_loss_every` pisos, `forced_affix` (todo el piso con una variante) y `affix_chance_per_floor` (crece cada piso que la condición lleva activa).
- `DecisionDirector` escucha al inventario (`item_added`) y al spawner (`wave_started`, `boss_spawned`, `boss_defeated`). El reloj corre solo durante la oleada y se detiene con la pausa; la lista de efectos muestra los segundos ("Reloj roto (42 s)"). Señales nuevas: `time_left_changed`, `time_ran_out`, `condition_triggered`.
- Una maldición ganada **a mitad de piso** (por ejemplo desde el panel de Test) empieza a contar en el piso siguiente: el Titán del Gemelo oscuro no se pierde.
- `DuplicateNextEffect` (Gemelo oscuro): espera al siguiente objeto y llama a `ItemInventory.duplicate_item()`.
- Dibujo: `ItemFrame.draw_curse()` (anillo rojo) en el holograma, el HUD y el aviso; `ItemData.CURSE_COLOR`; iconos propios en `ItemIconDesigns`.

Prueba: `godot --headless --path game -s res://tests/items/cursed_items_test.gd`.
## Objetos de oleadas y dinero (issue #72)

Cambian cuántos enemigos vienen y cuánto pagan, no los números de la nave. Cifras de partida, sin balance jugado.

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Cebo de enjambre | `swarm_bait` | Relleno | A los 4 s de cada piso llega un escuadrón extra de 5 perseguidores (`chaser`, 1 de vida base). Cada uno suelta 1 pieza de chatarra seguro, además del sorteo normal |
| Señal pirata | `pirate_signal` | Relleno | En 1 de cada 5 pisos, entre los 3 y 8 s, aparece un pirata (`blinker`, se teletransporta). Si lo derribas en 15 s suelta 6 piezas de chatarra; si escapa se va del campo y te roba un 15 % del dinero (mínimo 5, nunca por debajo de 0) |
| Caja fuerte | `safe_box` | Relleno | Al empezar cada piso ganas 1 de dinero por cada 10 que guardes (usa `CompoundInterestEffect` con su propio texto) |
| Imán de élites | `elite_magnet` | Mejora | +15 % de probabilidad de que un enemigo llegue como variante. En los pisos sin variantes propias (1-3) usa Sobrecargado, Titán y Kamikaze. Cada variante que destruyes suelta 3 piezas de chatarra |
| Oleada doble | `double_wave` | Clave | En los pisos sin jefe, al limpiar la oleada vuelve la misma otra vez («¡Oleada 2!»). Los pisos que la tuvieron pagan ×1,8 de dinero y minerales |

- Nada de esto pasa en pisos cuyo evento genera sus propios enemigos (`TimelineMode.NONE`). Oleada doble tampoco en pisos con jefe ni en los de «sobrevive» (`LOOP`); si un evento o el panel de Test (F3) terminan el piso, termina sin segunda oleada.
- Ganchos nuevos en `WaveSpawner` (grupo «Item effects»): `extra_affix_chance` + `extra_affixes` (se sortean después de la probabilidad propia del piso), `extra_timeline_runs` y la señal `wave_repeated(wave, wave_number)`.
- Efectos nuevos en `game/systems/items/effects/`: `SwarmBaitEffect`, `PirateSignalEffect`, `EliteMagnetEffect`, `DoubleWaveEffect`, y `KillScrapNode`, base común para «este enemigo suelta chatarra si lo matas tú». `CompoundInterestEffect` ganó `label` (texto del aviso).
- Caja fuerte hace lo mismo que Interés compuesto (Mejora, 10 %). Queda así porque lo pide el análisis; si se siente repetido, una de las dos debería cambiar.
- Prueba automática: `godot --headless --path game -s res://tests/items/wave_items_test.gd`.

## Objetos de ruta y tienda (issue #74)

Cambian la ruta (balizas, portales, mapa de la etapa), la tienda y el botín de Tesoro y Élite. Todos usan `RouteEffect` (`systems/items/effects/route_effect.gd`): la parte de ruta va a cada `RunMap` (grupo `run_map`) y la de tienda/botín al `ItemInventory`, que leen `Shop` y `run.gd`. Cifras de partida, sin jugar.

| Objeto | Rareza | Efecto |
|---|---|---|
| Baliza afinada (`tuned_beacon`) | Relleno | Capturas las señales un 30 % más rápido (`RunMap.beacon_speed`). |
| Sonda (`probe`) | Relleno | Al empezar cada etapa, uno de los primeros portales ya muestra a dónde lleva. |
| Diezmo (`tithe`) | Relleno | +20 % de dinero (premios de piso y chatarra); todos los precios de la tienda +10 %. |
| Ganzúa (`lockpick`) | Relleno | Los Tesoros dejan elegir entre 2 objetos. |
| ADN titánico (`titan_dna`) | Legendario | Al acabar cada oleada (normal, élite o jefe) se elige entre 1 objeto más: 3 cartas en vez de 2 (`RouteEffect.offer_bonus_items`). |
| Brújula de mercader (`merchant_compass`) | Mejora | Entre los portales siempre hay uno a Mercader o Taller, y se ve cuál es. Si no lo hay, un lugar se convierte (primero una oleada normal, una élite como último recurso; Taller si vienes de un Mercader). |
| Ruta élite (`elite_route`) | Mejora | +1 Oleada élite en cada mapa de etapa (en la actual, más allá de los portales que ya ves) y los élites dan 1 objeto más para elegir. |
| Socio del mercader (`merchant_partner`) | Mejora | Una vez por etapa, un objeto de la tienda cuesta 0 $ (sale "GRATIS · Socio"). Si no lo compras, espera a la siguiente tienda de la etapa. |

Los dos malditos del lote (Ojo del vacío, Ecos del abismo) llegan sobre el mecanismo de malditos del issue #73.

Prueba: `godot --headless --path game -s res://tests/items/route_items_test.gd`.

### Malditos de ruta (sobre el mecanismo del issue #73)

| Objeto | Rareza | Premio | Maldición |
|---|---|---|---|
| Ojo del vacío (`void_eye`) | Clave | Ves el mapa completo (M) y los portales muestran su lugar. | Los portales cuya señal no descifraste llevan a una Oleada élite. Las señales siguen saliendo en combate; Sonda y Brújula también cuentan como descifradas. |
| Ecos del abismo (`abyss_echoes`) | Relleno | +1 Decisión por etapa (marcada como eco). | Esa decisión siempre es un evento con una opción de maldición (`DecisionPool.pick(cursed_only)`). |

La maldición se lee antes de recoger el objeto (rojo) y queda en la lista de efectos activos.
