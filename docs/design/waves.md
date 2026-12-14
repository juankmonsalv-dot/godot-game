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
- `DASH`: se acerca; a menos de `dash_range` se para, marca una franja `dash_windup` s y embiste a `dash_speed` durante `dash_distance` px (se para en la pared). Luego se recupera `dash_recover` s.
- `BLINK`: se acerca despacio; cada `blink_interval` s marca un punto a `blink_distance` de la nave, se queda quieto brillando `blink_windup` s y aparece allí.

## Habilidades (sirven con cualquier comportamiento)
- **División** (`split_into`, `split_count`): al morir por un disparo aparecen hijos donde murió. Si muere chocando, no.
- **Escudo** (`shield_max`, `shield_regen_delay`, `shield_regen_rate`): absorbe daño antes que la vida y se recarga si dejas de darle. Premia el fuego continuo.
- **Soltar enemigos** (`spawn_enemy`, `spawn_interval`, `spawn_count`, `spawn_limit`): deja enemigos donde está (minas, perseguidores). Cuentan para el piso.
- **Curar** (`heal_amount`, `heal_interval`, `heal_radius`): cura a los demás enemigos cercanos, nunca por encima de su vida inicial. Se ve un anillo verde.
- **Estallido** (`death_burst_count`, `death_burst_speed`): al morir por un disparo suelta un anillo de balas. Si choca contigo, no.
- **Vida limitada** (`lifetime`): desaparece solo (no cuenta como baja). Parpadea los últimos 2 s.

## Enemigos
| Archivo | Nombre | Comportamiento | Vida | Cómo se juega |
| --- | --- | --- | --- | --- |
| `chaser` | Perseguidor | `CHASE` | 1 | Rápido y frágil |
| `orbiter` | Orbitador | `ORBIT` | 3 | Gira y se cierra |
| `leech` | Sanguijuela espacial | `CHASE` serpenteando | 4 | Al morir se divide en 2 crías |
| `leechling` | Cría de sanguijuela | `CHASE` serpenteando | 1 | Pequeña y rápida |
| `turret` | Torreta | `RANGED` a 420 px | 3 | 1 bala cada 2 s |
| `scatter_turret` | Torreta de dispersión | `RANGED` a 520 px | 5 | Abanico de 5 balas cada 3 s |
| `charger` | Embestidor | `DASH` | 3 | Marca una franja 0,65 s y embiste a 950 px/s: apártate de lado |
| `bomber` | Bombardero | `CHASE` | 2 | Al matarlo suelta 8 balas en anillo: mátalo de lejos |
| `warden` | Acorazado | `CHASE` lento | 4 + escudo 6 | El escudo se recarga si dejas de disparar 1,5 s |
| `blinker` | Parpadeador | `BLINK` | 2 | Cada 3,2 s aparece a 170 px de ti (aviso de 0,7 s) |
| `sniper` | Francotirador | `RANGED` a 700 px, `aim_line` | 2 | Láser visible 1 s y bala a 900 px/s por esa línea |
| `mine_layer` | Minador | `ORBIT` sin cerrarse | 3 | Gira a tu alrededor dejando hasta 10 minas |
| `mine` | Mina | quieta | 1 | 2 de daño al tocarla; desaparece a los 12 s |
| `carrier` | Nodriza | `RANGED` sin disparar | 14 | Suelta 3 perseguidores cada 4 s (máx. 15) |
| `medic` | Reparador | `RANGED` sin disparar a 330 px | 3 | Cura 2 a los enemigos a menos de 240 px cada 2,5 s |
| `spiral_turret` | Torreta espiral | `RANGED` quieta, `ring_pattern` | 8 | 3 balas cada 0,3 s girando: esquiva por los huecos |

Las balas enemigas hacen 1 de daño, se paran en las paredes y desaparecen al terminar la oleada o al morir la nave.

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

## Los 20 pisos
Cada piso normal manda escuadrones durante unos 13 a 18 s; con la limpieza final dura de 20 a 30 s. Los pisos de jefe duran lo que tarde el jefe (objetivo: 90 s o más). La dificultad no sube por duración sino por enemigos: cada piso sube la vida un 6 % y el daño un 5 % respecto al piso 1 (`enemy_health_multiplier`, `enemy_damage_multiplier`). El daño se redondea: un golpe de 1 pasa a 2 desde el piso 11. Cada etapa presenta enemigos nuevos de uno en uno y luego los mezcla. «A / B» = la línea elige al azar.

| Etapa | Vida / daño / velocidad | Pisos |
| --- | --- | --- |
| 1 | ×1 → ×1,36 / ×1 → ×1,3 / ×1 | 1 Primer contacto · 2 Fuego cruzado (bombarderos) · 3 Embestida (embestidores, torretas) · 4 Parpadeo (parpadeadores) · 5 Muralla (acorazados) · 6 Asedio (todo lo anterior) · **7 Jefe: Sanguijuela madre** |
| 2 | ×1,42 → ×1,78 / ×1,35 → ×1,65 / ×1,06 | 8 Mira láser (francotiradores) · 9 Campo minado (minadores) · 10 Reparadores · 11 Nodriza · 12 Espiral (torretas espiral) · 13 Tormenta (mezcla) · **14 Jefe: Fortaleza torreta** |
| 3 | ×1,84 → ×2,14 / ×1,7 → ×1,95 / ×1,12 | 15 Vanguardia · 16 Hangar · 17 Remolino · 18 Fuego total · 19 Última línea · **20 Jefe: Fortaleza reforzada** (6 torretas, 1800 de vida, fases más rápidas) |

El detalle de cada línea está en su `.tres`. En los pisos de jefe, vencerlo termina el piso aunque falten escuadrones. Reglas de jefes: `docs/design/bosses.md`. Tras el piso 20 la lista vuelve a empezar.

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
- `game/tests/enemy_sandbox/enemy_sandbox.tscn` (F6): teclas 1-0 llaman a cada enemigo nuevo junto a la nave (Mayús + número = 3), C limpia, H repara.
- `game/tests/wave_test/wave_test.tscn` (F6): los 20 pisos; N / B saltan al piso siguiente / anterior.
- Pruebas automáticas: `godot --headless --path game -s res://tests/gameplay/enemy_roster_test.gd`.

## Ritmo (decisión de Juan)
Partidas de 20 a 30 minutos, unos 20 pisos en 3 etapas, un jefe al final de cada etapa. Pisos normales de 20 a 30 s y jefes de al menos 90 s (decisión del 2026-12-14). Un piso no tiene que durar más que el anterior: lo que sube es la vida y el daño de los enemigos. Falta un tercer jefe propio para el piso 20 (de momento, la Fortaleza reforzada). El balance está sin jugar a mano: los números son el punto de partida.
