# Oleadas y enemigos

Cada piso es una oleada. Todo son datos (`.tres`): crear enemigos, escuadrones o pisos nuevos no requiere tocar código.

## Tres niveles de datos
1. **Enemigo** (`game/data/enemies/`, tipo `EnemyData`): vida, velocidad, daño por choque, tamaño, color, forma (`look`), comportamiento y habilidades.
2. **Escuadrón** (`game/data/squads/`, tipo `SquadData`): un grupo con nombre que siempre aparece junto, en el mismo punto. Es el catálogo de «qué es una oleada pequeña».
3. **Piso** (`game/data/waves/`, tipo `WaveData`): una línea de tiempo de escuadrones. Cada línea (`WaveSpawn`) dice qué escuadrón, en qué segundo sale (`start_time`), cuántas veces (`times`) y cada cuánto (`interval`).
   - **Líneas al azar:** si la línea tiene `squad_options`, cada vez que sale elige uno de esos escuadrones al azar. Así el mismo piso nunca se juega igual dos veces. Casi todas las líneas de los 20 pisos son así.
   - **Etapa y dificultad:** `stage` (1, 2 o 3) sale en el cartel del piso. `enemy_health_multiplier`, `enemy_damage_multiplier` y `enemy_speed_multiplier` endurecen a todos los enemigos normales del piso (los jefes no cambian).
   - `projectile_reserve`: balas enemigas creadas al empezar el piso, para que las espirales nunca creen nodos en plena pelea.

## Comportamientos
- `CHASE`: va directo hacia la nave. Con `weave_amplitude` > 0 serpentea de lado a lado.
- `ORBIT`: gira alrededor de la nave y se va cerrando (`orbit_close_in_speed` = 0 → gira siempre a la misma distancia).
- `RANGED`: se queda a `preferred_distance` (± `distance_tolerance`) moviéndose de lado y dispara cada `fire_interval` s si la nave está a menos de `fire_range`; antes brilla `fire_windup` s. `burst_count` y `burst_spread_degrees` hacen abanicos. Con `fire_range` = 0 no dispara (nodriza, reparador). Con `aim_line` fija la dirección al empezar a brillar, dibuja la línea y dispara por ella (francotirador). Con `ring_pattern` dispara en todas direcciones y gira `spin_degrees_per_shot` cada vez (espiral). Nunca sale de la arena.
- `BROADSIDE`: navega de costado alrededor de la nave a `preferred_distance` y descarga una andanada por la borda cuando la nave queda a menos de `broadside_degrees` de su costado.
- `BOUNCE`: cruza la arena en línea recta y rebota en los bordes; cada rebote suma `bounce_speed_gain` hasta `bounce_max_speed`.
- `DASH`: se acerca; a menos de `dash_range` se para, marca una franja `dash_windup` s y embiste a `dash_speed` durante `dash_distance` px (se para en la pared). Luego se recupera `dash_recover` s.
- `BLINK`: se acerca despacio; cada `blink_interval` s marca un punto a `blink_distance` de la nave, se queda quieto brillando `blink_windup` s y aparece allí.
- `TRACE`: corre en línea recta por los ejes y cada `trace_turn_interval` s (o al tocar la pared) gira 90° hacia el lado de la nave.
- **Giro limitado** (`turn_rate`, rad/s, sirve con `CHASE`): no puede girar más rápido que eso. Un quiebre a tiempo lo esquiva (misiles) o te deja ponerte a su espalda (bastión).

## Habilidades (sirven con cualquier comportamiento)
- **División** (`split_into`, `split_count`): al morir por un disparo aparecen hijos donde murió. Si muere chocando, no.
- **Escudo** (`shield_max`, `shield_regen_delay`, `shield_regen_rate`): absorbe daño antes que la vida y se recarga si dejas de darle. Premia el fuego continuo.
- **Soltar enemigos** (`spawn_enemy`, `spawn_interval`, `spawn_count`, `spawn_limit`): deja enemigos donde está (minas, perseguidores). Cuentan para el piso.
- **Curar** (`heal_amount`, `heal_interval`, `heal_radius`): cura a los demás enemigos cercanos, nunca por encima de su vida inicial. Se ve un anillo verde.
- **Estallido** (`death_burst_count`, `death_burst_speed`): al morir por un disparo suelta un anillo de balas. Si choca contigo, no.
- **Vida limitada** (`lifetime`): desaparece solo (no cuenta como baja). Parpadea los últimos 2 s.
- **Láser** (`beam_duration`, `beam_length`, `beam_width`, `beam_sweep_degrees`, con `RANGED` + `aim_line`): en vez de balas, tras marcar la línea enciende un haz que gira hacia donde fuiste. Se queda quieto mientras dispara.
- **Valla** (`link_range`, `link_spacing`, `link_damage`): se une con otro del mismo tipo cercano con un láser que daña al cruzarlo; se separan hasta `link_spacing`. Matar a uno rompe la valla.
- **Fase** (`phase_solid_time`, `phase_ghost_time`, `phase_ghost_speed`): alterna entre sólido y fantasma. De fantasma las balas lo atraviesan y no choca; parpadea antes de volver a ser sólido.
- **Escudo frontal** (`guard_degrees`): bloquea todo daño mientras la nave está dentro de ese ángulo de su frente. Aguanta `guard_strength` veces su vida máxima (1 = tanto como su vida): al gastarse se agrieta, se rompe y deja pasar el daño, y vuelve entero tras `guard_recharge_time` (6 s). Si no llega a romperse y pasa ese tiempo sin golpes, también se repara. Se combina con `turn_rate` bajo.
- **Estela** (`trail_duration`, `trail_damage`): deja una línea de neón que daña durante esos segundos. Al matarlo, su estela desaparece.
- **Atracción** (`pull_strength`, `pull_max`): un pozo de gravedad pequeño que atrae la nave y las balas, pero no a otros enemigos (si no, pegaba a su escuadrón en un punto). Nunca traga nada.
- **Garfio** (`hook_*`): tras un aviso lanza un gancho en línea recta; si engancha, arrastra la nave hacia él.
- **Explosión** (`blast_radius`, `blast_damage`, `blast_enemy_damage`): al morir daña a la nave y a los enemigos cercanos, y puede encadenar otras explosiones.
- **Nube al morir** (`cloud_radius`, `cloud_seconds`, `cloud_slow`): deja una nube que frena la nave.
- **Cobertura** (`blocks_bullets`, `contact_harmless`): para las balas de los dos bandos y no hace daño al tocarlo.
- **Revivir** (`revive_seconds`, `revive_health`): suelda el último enemigo caído y lo devuelve con parte de su vida. Se corta matándolo a él.
- **Chatarra** (`scrap_radius`, `scrap_max`): cada enemigo que cae cerca le da un cañón más.
- **Foco de alarma** (`search_*`): un foco que gira; si te ve, los demás enemigos disparan enseguida.
- **Formación** (`formation_size`, `formation_spacing`): vuelan juntos y disparan a la vez.
- **Campo magnético** (`deflect_*`, Arca imán): desvía tus balas entre dos radios. Trabaja `deflect_on_time` s y descansa `deflect_off_time` s (Arca: 3 y 2); al descansar casi no se ve y parpadea justo antes de volver.
- **Zona** (`zone_*`): marca una zona y, tras `zone_warn` s, la convierte en suelo ardiente (`BURN`) o en un muro de luz (`WALL`).

## Variantes (`game/data/enemies/affixes/`, tipo `EnemyAffix`)
El mismo enemigo, mejorado. Se reconocen por un contorno de color.
| Archivo | Nombre | Efecto |
| --- | --- | --- |
| `overcharged` | Sobrecargado | ×1,6 velocidad, dispara ×1,4 más seguido; chispas amarillas |
| `kamikaze` | Kamikaze | Ignora su comportamiento: se lanza contra la nave acelerando hasta ×2,6 con giro limitado (un quiebre tarde lo hace pasar de largo). +60 de daño al chocar y estalla en 8 balas al chocar o al morir |
| `titan` | Titán | ×1,7 tamaño, ×3 vida, ×0,7 velocidad, +60 de daño al chocar y 6 balas extra al morir |

- Fija: `SquadMember.affix` (toda la línea del escuadrón sale así).
- Al azar: `WaveData.affix_chance` (0 a 1, por enemigo) + `WaveData.affixes` (de cuáles elige). Por defecto 0.
- En los pisos (decisión de Juan, 2026-12-14): pisos 4-6 un 4-5 % (Sobrecargado o Kamikaze), 8-13 del 7 al 10 % y 15-19 del 12 al 15 % (también Titán). Pisos 1-3 y de jefe, sin variantes al azar.
- Los escuadrones nuevos entran como opciones extra de líneas que ya existían (mismos tiempos): kamikazes desde el piso 3, sobrecargados en el 4, fantasmas y trazadores en el 5, imán en el 6, bastiones en el 8, barredores en el 9, misiles en el 11, vallas en el 12, titán en el 15.

## Alcance de ataque
La cámara muestra 960 × 540 px, así que 480 px es el borde lateral de la pantalla.
- **Francotiradores** (`sniper` y `javelin`): `fire_range` de 850 y 900, siempre con `aim_line` (línea marcada antes del disparo).
- **Todos los demás**: atacan desde 480 px como máximo; los que se mueven, desde 460 o menos, y se paran dentro de su propio alcance (`preferred_distance` + `distance_tolerance` < `fire_range`). Sus balas se apagan poco después (≤ 1,35 veces el alcance).
- También cumplen el tope `dash_range`, `zone_range` y `jam_range`. Excepciones: el destello del Heraldo (560), que se tapa con rocas; las esquirlas de la Geoda, que solo responde a tus disparos; las balas del Reflejo, que vive al otro lado de la arena, y las pelotas que rebotan del Malabarista.
- Lo comprueba `tests/gameplay/enemy_range_test.gd`; un francotirador nuevo se añade a su lista `SNIPERS`.

## Enemigos
| Archivo | Nombre | Comportamiento | Vida | Cómo se juega |
| --- | --- | --- | --- | --- |
| `chaser` | Perseguidor | `CHASE` | 30 | Rápido y frágil |
| `orbiter` | Orbitador | `ORBIT` | 90 | Gira y se cierra |
| `leech` | Sanguijuela espacial | `CHASE` serpenteando | 120 | Al morir se divide en 2 crías |
| `leechling` | Cría de sanguijuela | `CHASE` serpenteando | 30 | Pequeña y rápida |
| `turret` | Torreta | `RANGED` a 310 px | 90 | 1 bala cada 2 s |
| `scatter_turret` | Torreta de dispersión | `RANGED` a 320 px | 150 | Abanico de 5 balas cada 4,2 s |
| `charger` | Embestidor | `DASH` | 90 | Marca una franja 0,65 s y embiste a 950 px/s: apártate de lado |
| `bomber` | Bombardero | `CHASE` | 60 | Al matarlo suelta 5 balas lentas en anillo: mátalo de lejos |
| `warden` | Acorazado | `CHASE` lento | 120 + escudo 180 | El escudo se recarga si dejas de disparar 1,5 s |
| `blinker` | Parpadeador | `BLINK` | 60 | Cada 4,2 s aparece a 120 px de ti (aviso de 0,9 s) |
| `sniper` | Francotirador | `RANGED` a 560 px (dispara hasta 850), `aim_line` | 60 | Láser visible 1 s y bala a 900 px/s por esa línea |
| `mine_layer` | Minador | `ORBIT` sin cerrarse | 90 | Gira a tu alrededor dejando hasta 10 minas |
| `mine` | Mina | quieta | 30 | 120 de daño al tocarla; desaparece a los 12 s |
| `carrier` | Nodriza | `RANGED` sin disparar | 420 | Suelta 3 perseguidores cada 4 s (máx. 15) |
| `medic` | Reparador | `RANGED` sin disparar a 330 px | 90 | Cura 60 a los enemigos a menos de 240 px cada 2,5 s |
| `spiral_turret` | Torreta espiral | `RANGED` quieta, `ring_pattern` | 240 | 3 balas cada 0,3 s girando: esquiva por los huecos |
| `sweeper` | Barredor | `RANGED` a 300 px, láser | 150 | Marca la línea 1 s y barre con un láser 2,2 s girando 45°/s hacia ti: sal del haz o rodéalo |
| `linker` | Enlazador | `ORBIT` lento, valla | 90 | En pareja, unidos por un láser que daña: no cruces, rompe uno |
| `phaser` | Fantasma de fase | `CHASE` serpenteando | 90 | 1,8 s sólido, 1,6 s fantasma (más rápido e intocable): dispara a tiempo |
| `bulwark` | Bastión | `CHASE` lento, giro 1 rad/s | 270 | Escudo frontal de 130°: rodéalo y pégale por detrás, o rómpelo de frente |
| `missile_pod` | Lanzamisiles | `RANGED` sin disparar a 480 px | 150 | Cada 3,6 s lanza 2 misiles (los tubos brillan antes) |
| `missile` | Misil | `CHASE` a 215 px/s, giro 2,2 rad/s | 30 | Teledirigido pero torpe: quiebra en el último momento. Se apaga a los 4,5 s |
| `tracer` | Trazador | `TRACE` a 240 px/s | 60 | Deja una estela de neón de 2,6 s que daña: te va cerrando el espacio |
| `magnet` | Imán | `RANGED` sin disparar a 320 px | 180 | Atrae la nave (hasta 90 px/s) y curva las balas: mátalo primero |
| `boarder` | Abordador (Piratas) | `RANGED` sin disparar a 300 px | 120 | Lanza un garfio y te arrastra: sal de la línea cuando avise |
| `broadsider` | Cañonero (Piratas) | `BROADSIDE` a 260 px | 260 | 4 balas por la borda: quédate en su proa o su popa |
| `powder_keg` | Polvorín (Piratas) | `CHASE` lento | 90 | Explota al morir y daña a los suyos: reviéntalo lejos de ti y cerca de ellos |
| `spore_larva` | Larva espora (Criaturas) | `CHASE` serpenteando | 100 | Deja una nube que frena 4 s: no la mates encima de ti |
| `urchin` | Erizo (Criaturas) | `BOUNCE` a 190 px/s | 120 | Más rápido con cada rebote: mátalo pronto |
| `salvager` | Reanimador (Derrelictos) | `RANGED` sin disparar a 400 px | 110 | Revive caídos con media vida: mátalo primero |
| `assembler` | Ensamblador (Derrelictos) | `RANGED` a 280 px | 140 | Hasta 4 cañones más si otros caen cerca de él |
| `cargo_pod` | Contenedor (Derrelictos) | `BOUNCE` a 45 px/s | 600 | Inofensivo, para las balas de los dos bandos: úsalo de escudo. Se va a los 22 s |
| `alarm_buoy` | Boya de alarma (Derrelictos) | Quieta | 120 | Su foco avisa a los demás: esquívalo o destrúyela |
| `patroller` | Patrulla (Orden) | `RANGED` a 310 px, en trío | 80 | Los tres disparan a la vez: rompe el trío |
| `inquisitor` | Inquisidor (Orden) | `RANGED` a 330 px | 240 | Marca el suelo bajo la nave y arde 5 s: no te quedes quieto |
| `custodian` | Custodio (Orden) | `RANGED` a 330 px | 240 | Levanta un muro de luz de 5 s que te corta el paso: dos pilones se despliegan y los paneles se encienden desde las puntas; se cierra cuando se juntan en el centro |
| `rock_hauler` | Carretilla (Mineros) | `TRACE`, roca cada 2,2 s | 120 | Cruza la arena y va soltando rocas. Las rocas paran balas de los dos bandos: úsalas para cubrirte. |
| `blaster` | Dinamitero (Mineros) | `RANGED`, carga de 1,5 s cada 4 s | 130 | Pega cargas a la roca más cercana a ti. Estallan en ocho esquirlas. Aléjate del círculo rojo. La explosión también daña a los suyos. |
| `quarry_digger` | Excavadora (Mineros) | `CHASE` lento, escudo frontal de rocas | 340 | Avanza empujando un muro de rocas que para tus balas. Gira lento: rodéala, o rompe el muro con mucho fuego. |
| `mine_cart` | Vagoneta (Mineros) | `DASH` de 900 px con vía | 160 | Dibuja una vía y la recorre a toda velocidad, rompiendo rocas. Sal de la vía: el aviso dura un segundo. |
| `balloon` | Globo (Circo) | `CHASE` flotando, sorpresa | 40 | Puede esconder chatarra o una bomba. Dorado, premio: reviéntalo. Rojo que parpadea, bomba: hazlo de lejos. |
| `juggler` | Malabarista (Circo) | `RANGED` a 300 px, 3 pelotas con 2 rebotes | 130 | Lanza tres pelotas, una a una. Cada una rebota dos veces. Atácalo cuando se quede sin pelotas. |
| `big_top` | Carpa (Circo) | `RANGED`, espiral con 1 rebote | 340 | Suelta pelotas en espiral que rebotan una vez. Gira con la espiral y no te pegues a los bordes. |
| `stunt_cannon` | Cañón de feria (Circo) | `RANGED` a 320 px, lanza acróbatas | 220 | Dispara acróbatas por la línea que marca. Sal de la línea y derriba al acróbata mientras rebota. |
| `acrobat` | Acróbata (Circo) | `BOUNCE`, tras 2 rebotes `CHASE` | 40 | Sale del cañón, rebota dos veces y luego te persigue. Es débil. Se va solo a los nueve segundos. |
| `second_hand` | Segundero (Relojeros) | `RANGED` sin disparar, agujas en espera | 90 | Deja agujas quietas en el aire. Al dar la hora salen todas juntas. Mira las líneas de las agujas y ponte en un hueco antes de la campanada. |
| `pendulum` | Péndulo (Relojeros) | Pendular, radio 210 px | 140 | Se balancea de un pivote. La pesa y la barra dañan. Su arco está dibujado: quédate fuera y dispara cuando pase. |
| `great_dial` | Gran Esfera (Relojeros) | `RANGED` lenta, campanada cada 8 s | 360 | Cuando su manecilla llega a las doce, todos disparan a la vez. Cuenta la vuelta, que dura ocho segundos, y prepárate para esquivar. |
| `hourglass` | Reloj de arena (Relojeros) | `RANGED` a 280 px, rebobina una vez | 180 | La primera vez que lo destruyes vuelve a donde estaba hace tres segundos, con media vida. El aro al final de su rastro te dice dónde volverá. |
| `page_disc` | Paje (Eclipse) | `RANGED` a 290 px, camuflado | 100 | Casi invisible: solo se ve su aro. Sigue el aro. Se ilumina entero antes de disparar. |
| `herald` | Heraldo (Eclipse) | `RANGED` sin disparar, destello cada 9,5 s | 240 | Cuenta tres segundos y lanza un destello que quema todo a su alrededor. Escóndete en la sombra de una roca. Si no hay rocas, él mismo las levanta. |
| `umbra` | Umbra (Eclipse) | `RANGED` a 220 px, oscuridad de 230 px | 360 | Lleva un círculo de oscuridad que esconde a los enemigos. Las coronas y las balas siempre se ven: guíate por ellas. |
| `duelist` | Duelista (Eclipse) | `DASH` con salto previo a 250 px | 180 | Desaparece, aparece cerca de ti y corta en línea recta. Sal de la línea y dispárale mientras se recupera. |
| `echo` | Eco (La Señal) | `RANGED` a 260 px, reaparece | 100 | Vuelve a los tres segundos de caer, mientras quede una Repetidora. Destruye primero la Repetidora. Al volver no da chatarra. |
| `glitcher` | Desfase (La Señal) | Salta cada 0,95 s | 140 | No vuela: salta de un sitio a otro y dispara de a dos. Dispara al contorno: ahí va a aparecer. |
| `repeater` | Repetidora (La Señal) | `RANGED` sin disparar a 520 px | 260 | No ataca. Devuelve a la arena las naves de La Señal que caen. Sus hilos muestran a quién va a devolver. Destrúyela primero. |
| `mirror_feed` | Reflejo (La Señal) | Posición reflejada | 150 | Se mueve al lado opuesto de la arena y dispara cuando tú disparas. Si dejas de disparar, él también. Llévalo contra una esquina. |

Las balas enemigas hacen 60 de daño (120 las pesadas), se paran en las paredes y desaparecen al terminar la oleada o al morir la nave.

## Catálogo de escuadrones
| Archivo | Nombre | Contenido |
| --- | --- | --- |
| `chaser_trio` | Trío de perseguidores | 3 chaser |
| `chaser_pack` | Manada de perseguidores | 5 chaser |
| `chaser_swarm` | Enjambre de perseguidores | 10 chaser |
| `orbiter_pair` | Pareja de orbitadores | 2 orbiter |
| `escort` | Escolta | 2 chaser + 1 orbiter |
| `leech_pair` | Pareja de sanguijuelas | 2 leech |
| `leech_nest` | Nido de sanguijuelas | 3 leech + 4 leechling |
| `turret_pair` | Pareja de torretas | 2 turret (separadas) |
| `siege` | Asedio | 1 scatter_turret + 2 turret + 3 chaser |
| `charger_pair` | Pareja de embestidores | 2 charger |
| `charger_line` | Estampida | 4 charger |
| `bomber_pack` | Bombarderos | 4 bomber |
| `bomber_escort` | Bombarderos escoltados | 2 bomber + 3 chaser |
| `orbit_bombers` | Órbita explosiva | 2 orbiter + 2 bomber |
| `warden_wall` | Muro | 2 warden + 4 chaser |
| `warden_medic` | Bastión | 2 warden + 1 medic |
| `blinker_trio` | Trío de parpadeadores | 3 blinker |
| `blinker_ambush` | Emboscada | 4 blinker + 2 chaser |
| `sniper_pair` | Pareja de francotiradores | 2 sniper (separados) |
| `sniper_nest` | Nido de tiradores | 2 sniper + 1 turret |
| `mine_layer_solo` | Minador | 1 mine_layer |
| `mine_field` | Campo minado | 2 mine_layer + 3 chaser |
| `carrier_solo` | Nodriza | 1 carrier |
| `carrier_fleet` | Flota | 1 carrier + 1 medic + 2 turret |
| `medic_squad` | Patrulla curada | 1 medic + 2 orbiter + 3 chaser |
| `leech_medic` | Criadero | 3 leech + 1 medic |
| `spiral_turret_solo` | Espiral | 1 spiral_turret + 3 chaser |
| `spiral_cross` | Doble espiral | 2 spiral_turret (separadas) |
| `chaos` | Caos | 1 charger + 1 bomber + 1 blinker + 2 chaser |
| `sweeper_pair` | Barredores | 2 sweeper |
| `sweeper_cover` | Barredor con escolta | 1 sweeper + 4 chaser |
| `linker_fence` | Vallas | 4 linker (2 parejas) |
| `phaser_pack` | Fantasmas | 4 phaser |
| `bulwark_line` | Línea de bastiones | 2 bulwark + 2 sniper |
| `missile_battery` | Batería | 2 missile_pod |
| `tracer_trio` | Trazadores | 3 tracer |
| `magnet_trap` | Trampa magnética | 1 magnet + 3 bomber |
| `phantom_mix` | Fantasmas y trazadores | 2 phaser + 2 tracer |
| `overcharged_pack` | Sobrecargados | 6 chaser Sobrecargados |
| `kamikaze_wing` | Kamikazes | 5 chaser Kamikaze |
| `titan_charger` | Titán embestidor | 1 charger Titán + 3 chaser Sobrecargados |
| `overcharged_snipers` | Francotiradores sobrecargados | 3 sniper Sobrecargados |
| `boarder_raid` | Abordaje | 2 boarder + 1 scrapper |
| `broadsider_solo` | Cañonero | 1 broadsider |
| `powder_keg_convoy` | Convoy de pólvora | 2 powder_keg + 2 scrapper |
| `spore_larva_brood` | Larvas espora | 3 spore_larva |
| `urchin_roll` | Erizos rodantes | 2 urchin |
| `salvager_crew` | Cuadrilla de rescate | 1 salvager + 2 turret |
| `assembler_scrapyard` | Desguace | 1 assembler + 1 cargo_pod + 2 dead_turret |
| `alarm_buoy_post` | Puesto de alarma | 1 alarm_buoy + 2 turret |
| `patroller_wing` | Patrulla en trío | 3 patroller |
| `inquisitor_trial` | Juicio del Inquisidor | 1 inquisitor + 2 chaser |
| `custodian_gate` | Custodio del muro | 1 custodian + 3 patroller |
| `rock_hauler_pair` | Carretillas | 2 rock_hauler |
| `blast_crew` | Cuadrilla de voladura | 1 rock_hauler + 1 blaster |
| `mine_cart_run` | Vagonetas | 2 mine_cart |
| `quarry_front` | Frente de cantera | 1 quarry_digger + 1 blaster + 1 rock_hauler |
| `balloon_bunch` | Racimo de globos | 4 balloon |
| `juggler_act` | Número de malabares | 1 juggler + 2 balloon |
| `stunt_show` | Hombre bala | 1 stunt_cannon + 2 balloon |
| `big_top_show` | Gran función | 1 big_top + 1 juggler + 2 balloon |
| `second_hand_trio` | Segunderos | 3 second_hand |
| `pendulum_sweep` | Péndulos | 1 pendulum + 1 second_hand |
| `hourglass_pair` | Relojes de arena | 1 hourglass + 2 second_hand |
| `great_dial_hour` | La hora en punto | 1 great_dial + 2 second_hand + 1 hourglass |
| `page_disc_court` | Pajes | 3 page_disc |
| `duelist_challenge` | Duelo | 1 duelist + 2 page_disc |
| `herald_dawn` | Anuncio del Heraldo | 1 herald + 2 page_disc |
| `umbra_night` | Noche de Umbra | 1 umbra + 2 page_disc + 1 duelist |
| `echo_trio` | Ecos | 3 echo |
| `glitcher_burst` | Desfases | 2 glitcher |
| `mirror_feed_duo` | Reflejo y ecos | 1 mirror_feed + 2 echo |
| `repeater_network` | Red repetidora | 1 repeater + 3 echo |
| `repeater_mix` | Retransmisión | 1 repeater + 1 glitcher + 1 echo + 1 mirror_feed |

## Una temática por etapa
Al empezar la partida cada etapa (pisos 1-7, 8-14 y 15-20) recibe una temática y todos sus pisos traen solo sus enemigos, hasta su jefe (issue 306, decisión de Juan). Solo entran las que tienen jefe:

| Etapa | Pisos | Salen | Esperan jefe |
| --- | --- | --- | --- |
| 1 | 1-7 | Criaturas, Piratas | Derrelictos, Mineros, Circo |
| 2 | 8-14 | Orden, Culto | Nebulosa, Relojeros |
| 3 | 15-20 | Titanes | Máquinas, Eclipse, La Señal |

Los escuadrones de la tabla de pisos marcan cuánta amenaza llega y cuándo; la temática pone las naves. Todas las temáticas siguen saliendo en los pisos sin fin y en la etapa secreta. Orbitador, reparador y nodriza no son de ninguna temática y por ahora solo aparecen en el panel Test.

## Los 20 pisos
Cada piso normal manda escuadrones durante unos 13 a 18 s; con la limpieza final dura de 20 a 30 s. Los pisos de jefe duran lo que tarde el jefe (objetivo: 90 s o más). La dificultad no sube por duración sino por enemigos: cada piso sube la vida un 6 % y el daño un 5 % respecto al piso 1 (`enemy_health_multiplier`, `enemy_damage_multiplier`). El daño se redondea: un golpe de 1 pasa a 2 desde el piso 11. Cada etapa presenta enemigos nuevos de uno en uno y luego los mezcla. «A / B» = la línea elige al azar.

**Probabilidad de escuadrón** (`WaveData.squad_chance`): cada salida de la línea de tiempo trae un escuadrón completo con esta probabilidad; si no, llega un grupo suelto de 1 nave (35 %: 2) de un solo tipo, distinto al del grupo suelto anterior. Los pisos 1 y 2 son para aprender: pocas naves, mezcladas, y su temática solo aporta enemigos de amenaza 2 o menos (`max_theme_threat`; si así no hay dos tipos, el límite sube).

| Piso | 1 | 2 | 3 | 4 | 5 | 6 | 7 en adelante |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Escuadrón | 0 % | 25 % | 50 % | 65 % | 80 % | 90 % | 100 % |

**Tamaño del escuadrón:** cada enemigo tiene su máximo (`EnemyData.max_squad_size`: perseguidor 10, orbitador 5, francotirador 3, nodriza 1…) y cada piso usa un porcentaje de él (`WaveData.squad_size`). El 100 % es el máximo; del piso 15 en adelante lo pasa.

| Piso | 1 | 2 | 3 | 4 | 5 | 6 | 8 | 9-10 | 11 | 12 | 13 | 15 | 16 | 17 | 18 | 19 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Tamaño | 0 % | 10 % | 15 % | 20 % | 30 % | 35 % | 45 % | 50 % | 65 % | 80 % | 95 % | 125 % | 145 % | 160 % | 180 % | 200 % |

- En un escuadrón mixto, cada tipo aporta la parte que tiene en el catálogo: con 2 perseguidores + 1 orbitador, dos tercios del máximo del perseguidor y un tercio del máximo del orbitador.
- Un escuadrón trae al menos 2 naves y al menos una de cada tipo; los tipos con máximo 1 (`carrier`, `ark`, `dreadnought`…) vienen solos.
- Los pisos de jefe (7, 14 y 20) usan las cantidades del catálogo.

Objetos, decisiones y eventos la empeoran con `extra_squad_chance` (Apuesta +50 %, Desguace de naves +60 %, Sobrevivir +30 %, Portal inestable +50 %): primero sube la probabilidad del piso y lo que pase del 100 % es la probabilidad de un segundo escuadrón. Las emboscadas de misión siempre traen escuadrones (del tamaño del piso); los refuerzos de decisiones y el Cebo de enjambre no cambian.

| Etapa | Vida / daño / velocidad | Pisos |
| --- | --- | --- |
| 1 | ×1 → ×1,36 / ×1 → ×1,3 / ×1 | 1 Primer contacto · 2 Fuego cruzado (bombarderos) · 3 Embestida (embestidores, torretas) · 4 Parpadeo (parpadeadores) · 5 Muralla (acorazados) · 6 Asedio (todo lo anterior) · **7 Jefe** |
| 2 | ×1,42 → ×1,78 / ×1,35 → ×1,65 / ×1,06 | 8 Mira láser (francotiradores) · 9 Campo minado (minadores) · 10 Reparadores · 11 Nodriza · 12 Espiral (torretas espiral) · 13 Tormenta (mezcla) · **14 Jefe** |
| 3 | ×1,84 → ×2,14 / ×1,7 → ×1,95 / ×1,12 | 15 Vanguardia · 16 Hangar · 17 Remolino · 18 Fuego total · 19 Última línea · **20 Jefe final** |

El detalle de cada línea está en su `.tres`. En los pisos de jefe, vencerlo termina el piso aunque falten escuadrones. Reglas de jefes: `docs/design/bosses.md`. Tras el piso 20 la lista vuelve a empezar, salvo que se abra la etapa secreta (pisos 21 a 24, `docs/design/secret-stage.md`).

## Cómo aparecen
- Cada escuadrón elige un punto al azar en un anillo alrededor de la nave (entre `spawn_radius_min` y `spawn_radius_max` del piso, 450–600 px por defecto) y dentro de la arena.
- Sus miembros se reparten en un círculo de radio `spread` alrededor de ese punto.
- Si la nave está en una esquina, el escuadrón sale hacia el centro de la arena, nunca encima de la nave.
- Los enemigos se reutilizan (pool): no se crean ni se borran nodos durante la partida.

## Crear contenido
- **Escuadrón nuevo:** duplica un archivo de `game/data/squads/`, cambia `id`, `display_name` y la lista `members` (enemigo + cantidad).
- **Piso nuevo:** duplica un `game/data/waves/floor_XX.tres`, cambia `display_name`, `stage`, los multiplicadores y `spawns` (en cada línea, `squad_options` con uno o varios escuadrones). Luego añádelo a la lista `floors` de `game/levels/run/run.tscn`.
- **Enemigo nuevo:** duplica el `.tres` más parecido de `game/data/enemies/` (tabla de arriba) y cambia sus valores. Se pueden combinar habilidades: p. ej. un acorazado que se divide o un parpadeador que estalla.

## Probar
- `game/tests/enemy_sandbox/enemy_sandbox.tscn` (F6): teclas 1-0 llaman a un enemigo de la página (Mayús + número = 3), Tab cambia de página (empieza en la de los más nuevos), V elige variante (normal, Sobrecargado, Kamikaze, Titán), C limpia, H repara.
- `game/tests/wave_sandbox/wave_sandbox.tscn` (F6): los 20 pisos; N / B saltan al piso siguiente / anterior.
- Pruebas automáticas: `godot --headless --path game -s res://tests/gameplay/enemy_roster_test.gd` y `res://tests/gameplay/enemy_variants_test.gd` (enemigos nuevos, variantes y carga de ~200); `res://tests/gameplay/squad_chance_test.gd` (probabilidad de escuadrón por piso).

## Ritmo (decisión de Juan)
Partidas de 20 a 30 minutos, unos 20 pisos en 3 etapas, un jefe al final de cada etapa. Pisos normales de 20 a 30 s y jefes de al menos 90 s (decisión del 2026-12-14). Un piso no tiene que durar más que el anterior: lo que sube es la vida y el daño de los enemigos. Falta un tercer jefe propio para el piso 20 (de momento, la Fortaleza reforzada). El balance está sin jugar a mano: los números son el punto de partida.

## Modificadores de dificultad (issue #63)
Se prueban desde el modo Test, en la pestaña **Modificadores** del panel de depuración. Fuera del modo Test todo queda neutro (`DifficultyModifiers.reset()` al salir), así que el juego normal no cambia.
- **Puntería predictiva:** probabilidad de que cada tirador apunte hacia donde irá la nave cuando llegue la bala, en vez de a donde está. Los francotiradores fijan la línea apuntando a donde estarás al disparar. Como unos apuntan a ti y otros por delante, dar vueltas ya no esquiva todo.
- **Velocidad de balas** y **cadencia de disparo** de los enemigos (los jefes no cambian).
- **Curva por piso:** en vez de los deslizadores, usa los datos de cada piso: `WaveData.enemy_predictive_chance` (5 % en el piso 1 a 85 % en el 20), `enemy_projectile_speed_multiplier` (×1 a ×1,475) y `enemy_fire_rate_multiplier` (×1 a ×1,38).
- **Enemigos:** vida, velocidad y daño (encima de los del piso) y probabilidad extra de escuadrón (pasado el 100 %, escuadrones dobles).
- **Nave y arena:** velocidad de la nave, tamaño de la arena y obstáculos (rocas que paran balas y nave; aparecen al empezar cada piso y se quitan al limpiarlo). Solo existen en el panel por ahora; si gustan, pasan a ser parte de los pisos.
- Prueba: `res://tests/gameplay/difficulty_test.gd` y `res://tests/debug_panel/debug_panel_test.gd`.
