# Contratos

Acuerdos entre piezas. Solo Arquitectura edita este archivo. Si una pieza necesita algo de otra, lo pide aquí.

## Autoload `Game` (`game/autoload/game.gd`)
- `func change_screen(screen_name: String) -> void`: cambia a una pantalla de `Game.SCREENS` (`"main_menu"`, `"run"`). Quita la pausa y sale del modo Test.
- `signal screen_changed(screen_name: String)`: se emite después de cambiar. `current_screen` dice dónde estamos (`"test"` en modo Test).
- `func start_test() -> bool`: abre la escena de `test_config` con el panel de depuración encima (`is_test_mode = true`). Devuelve `false` si no hay escena configurada o no existe.
- `test_config: TestLaunchConfig`, cargado de `game/tests/test_launch/test_launch.tres` (`scene_path`, `button_text`, `note`). Para probar otra cosa se edita ese recurso.
- `func quit() -> void`.

## Menú principal (`game/ui/menus/main_menu/main_menu.tscn`, escena principal)
Jugar → `Game.change_screen("run")`; Opciones → `OptionsMenu`; Salir → `Game.quit()`; Test → `Game.start_test()` (si está vacío, aviso en pantalla).
Estilo compartido: `game/ui/menus/neon_theme.tres` (variaciones `TestButton`, `DebugButton`, `DebugPanel`).

## Autoload `Settings` (`game/autoload/settings.gd`)
- `master_volume`, `music_volume`, `sfx_volume: float` (0 a 1), `fullscreen: bool`. Se cargan y aplican al arrancar desde `user://settings.cfg`.
- `set_master_volume(value)`, `set_music_volume(value)` (bus Music), `set_sfx_volume(value)` (buses SFX y UI), `set_fullscreen(enabled)` → `signal settings_changed()`; `save_settings()`; `apply_volumes()` (lo llama `Audio` al crear sus buses).

## Autoload `Audio` (`game/autoload/audio.gd`)
Todo el sonido pasa por aquí. Diseño y lista de sonidos: `docs/design/audio.md`.
- Buses (los crea al arrancar): `Music`, `SFX`, `UI` → `Master` (con limitador). El volumen lo pone `Settings`.
- Banco: `SoundBank` (`game/data/audio/sound_bank.tres`) = lista de `SoundData` (`game/systems/audio/`): `id`, `streams` (variantes al azar), `bus`, `volume_db`, `pitch_jitter`, `max_voices`, `min_interval`, `positional`, `loop`.
- `play(id, volumen_extra_db = 0, tono = 1)`, `play_at(id, posición_global, …)` (si el sonido es `positional`, suena desde ahí). Pool fijo: 32 voces con posición + 16 sin posición; `max_voices` por sonido (roba la copia más vieja) y `min_interval` (descarta). Nunca crea reproductores al disparar.
- `resolve(id, variante) -> StringName`: `"<id>_<variante>"` si existe, si no `id` (sonidos por enemigo, jefe, carta, evento…). `has_sound(id)`, `register_sound(data)`.
- Bucles atados a un dueño: `start_loop(id, dueño, volumen_extra_db, fundido)`, `stop_loop(dueño, fundido)`, `set_loop_volume`, `set_loop_pitch`, `is_loop_playing`. Si el dueño se libera, el bucle se apaga solo.
- Música: `play_music(id, fundido = 1.2)` (fundido cruzado; la misma pista no reinicia), `stop_music(fundido)`, `current_music`, `set_music_muffled(bool)` → `signal music_changed(id)`.
- `stop_effects()` (efectos y bucles, no la música). Contadores para pruebas: `play_counts`, `dropped_count`, `stolen_count`, `get_active_voice_count()`, `get_voice_capacity()`.
- Desde scripts con `class_name` (compilan antes que los autoloads): `Sfx.play(id)`, `Sfx.play_at(id, posición)`, `Sfx.play_variant_at(id, variante, posición)` (`game/systems/audio/sfx.gd`). No hacen nada si no hay `Audio`.
- Ganchos: `AudioHooks` (`game/systems/audio/audio_hooks.gd`, hijo de `Audio`) escucha `SceneTree.node_added` y conecta las señales de las piezas que conoce (nave, `WaveSpawner`, jefes, cartas, objetos, chatarra, eventos, decisiones, menús, botones). Una pieza nueva con sonido se añade allí; solo lo que no tiene señal lleva una línea `Sfx.play_at(...)` en su script (balas, láser, drones, disparos y movimientos enemigos, avisos de jefe).
- `OptionsMenu` (`game/ui/menus/options/options_menu.tscn`): `open()`, `close()` (guarda) → `signal closed()`. Funciona en pausa (sirve para un futuro menú de pausa).

## Panel de depuración (`game/ui/debug/`, `DebugPanel`)
Solo en modo Test (lo crea `Game` como hijo suyo; sobrevive a recargar la escena). Es opcional: `Game` lo carga solo si `res://ui/debug/debug_panel.tscn` existe, y ningún otro archivo del juego lo usa. Quitarlo = borrar `game/ui/debug/` y `game/tests/debug_panel/`.
F1 lo oculta. Pestañas General (F2 oro, F3 pasar oleada, F4 invencible, F5 reparar, F6 energía, F7 matar a todos, F8 velocidad, F9 hitboxes, F11 estadísticas, F10 menú), Objetos, Cartas, Eventos, Enemigos y Pisos. Las listas se leen de `game/data/` por clase. Detalle en `game/ui/debug/README.md`.
Añadir una acción: una línea `add_action(texto, tecla, función)` en `_register_actions()`; la función devuelve el texto de estado.

## Autoload `GameState` (`game/autoload/game_state.gd`)
Estado de la run en curso. Decisión: el dinero y los minerales viven aquí porque los leen el HUD, la recompensa y, más adelante, la tienda y la metaprogresión.
- `var floor_number: int` (empieza en 1), `var money: int`, `var minerals: int`.
- `func reset() -> void`: deja todo como al empezar una run. Emite `state_reset`, `floor_changed` y `loot_changed`.
- `func add_loot(money_amount: int, minerals_amount: int) -> void` → `signal loot_changed(money: int, minerals: int)`.
- `func advance_floor() -> void` → `signal floor_changed(floor_number: int)`.

## Acciones de control (`project.godot`)
| Acción | Teclas |
| --- | --- |
| `move_up` / `move_down` / `move_left` / `move_right` | W S A D y flechas (tecla física, sirve en cualquier distribución de teclado) |
| `shoot` | clic izquierdo (mantener = ráfaga) |
| `card_1` / `card_2` / `card_3` | Q / E / R |

Ningún script crea acciones en tiempo de ejecución: si falta una, se añade aquí y en `project.godot`.

## Capas físicas (2D)
| Capa | Nombre | Quién está | Detecta (máscara) |
| --- | --- | --- | --- |
| 1 | `player` | Nave (`CharacterBody2D`) | 5 (choca con las paredes) |
| 2 | `enemies` | Enemigos (`Area2D`) | 1 (choque con la nave) |
| 3 | `player_projectiles` | Reservada (las balas no son cuerpos, ver abajo) | — |
| 4 | `enemy_projectiles` | Reservada (las balas enemigas tampoco son cuerpos, ver abajo) | — |
| 5 | `world` | Paredes de la arena (`StaticBody2D`) | — |

Las balas del jugador barren su círculo de impacto cada frame por el tramo que recorren (máscara 2 + 5), así nunca atraviesan un enemigo aunque vayan muy rápido, las grandes golpean con todo su tamaño, y se paran en las paredes.
Las balas enemigas (`EnemyProjectile`) lanzan un rayo cada frame con máscara 1 + 5: dañan a la nave con `take_damage` y se paran en las paredes.
Los objetos en el suelo (`ItemPickup`) no tienen capa (nadie los golpea) y su máscara es 1: solo notan la nave.

## Nave `Player` (`game/entities/player/player.tscn`, grupo `player`)
- Stats modificables en tiempo real: `max_hp`, `hp`, `move_speed`, `acceleration`, `damage`, `attack_speed` (disparos por segundo), `projectile_speed`, `projectile_lifetime`, `invulnerability_time`.
- `func take_damage(amount: int) -> void`, `func heal(amount: int) -> void`.
- Señales: `hp_changed(hp: int, max_hp: int)`, `died()`, `shot_fired()`.
- `projectile_parent`: nodo donde se crean las balas (si está vacío, la escena actual).
- Balas: `projectile_modifiers: Array[ProjectileModifier]`, `add_projectile_modifier()`, `remove_projectile_modifier()`, `get_projectile_stats() -> ProjectileStats`.
  Tubería: stats de la nave → suma lo fijo de cada modificador → multiplica → `ProjectileStats` → una ráfaga de `count` balas en abanico. `shot_fired` se emite una vez por ráfaga.

## Balas del jugador (`PlayerProjectile`)
- `setup(posición, dirección, velocidad, daño, vida)` para una bala simple; `setup_with_stats(posición, dirección, stats)` para todo lo demás (copia los stats).
- `ProjectileStats`: `damage`, `speed`, `lifetime`, `size`, `pierce`, `count`, `spread_degrees`, `homing_turn_rate`, `fragments`, `fragment_damage_ratio`, `barrels`, `rear_shot`, `bounces`, `chain_jumps`, `chain_range`, `chain_damage_ratio`, `charge_time`, `charge_damage_multiplier`.
- `Player.get_volley(stats) -> Array[Transform2D]`: de dónde sale y hacia dónde va cada bala de una ráfaga (origen + eje x). La usan las balas y el láser.
- `Player.bullet_weapon_enabled`: en `false` el clic no dispara balas (lo pone el láser). `Player.is_shot_charged()`: la próxima ráfaga va cargada.
- Armas con lógica propia (`game/entities/player/weapons/`): `LaserBeam`, `OrbitDrones`, `ChargeGlow` son hijos de la nave; `ChainLightning.strike(padre, origen, rid_origen, stats)` hace el daño del arco y deja el destello.
- Nunca golpean dos veces al mismo enemigo. El rastreo solo busca en la capa 2 y descarta enemigos ocultos (en el pool).

## Cualquier cosa que reciba daño
Tiene `func take_damage(amount: int) -> void`. Las balas y los choques solo usan eso.

## Oleadas (`game/systems/waves/`)
- Datos: `EnemyData` (un tipo de enemigo) → `SquadData` (escuadrón con nombre: lista de `SquadMember` = enemigo + cantidad) → `WaveData` (un piso: lista de `WaveSpawn` = escuadrón + `start_time` + `times` + `interval`).
- `WaveSpawn.squad_options`: si no está vacío, cada salida elige uno al azar (`pick_squad(rng)`); `get_choices()`, `has_squads()`. `get_total_enemies()` da la media si hay opciones.
- `WaveData.stage` (1-3, sale en el cartel), `enemy_health_multiplier` y `enemy_speed_multiplier` (para enemigos normales, no jefes), `projectile_reserve` (balas creadas al empezar el piso).
- `WaveSpawner.start_wave(wave: WaveData, target: Node2D)`, `stop_wave()`, `spawn_bounds: Rect2` (zona donde pueden aparecer).
- Señales: `wave_started(wave)`, `squad_spawned(squad, position)`, `enemy_died(enemy_data, position, killed_by_player)`, `wave_cleared(wave)`.
- Enemigo (`Enemy`, `Area2D` capa 2, máscara 1): al tocar la nave llama su `take_damage(contact_damage)` y desaparece (`killed_by_player = false`). Mientras está en el pool su forma de colisión está desactivada.
- Comportamientos de `EnemyData`: `CHASE`, `ORBIT`, `RANGED` (mantiene distancia y dispara), `DASH` (avisa y embiste), `BLINK` (avisa y se teletransporta), `TRACE` (líneas rectas con giros de 90°). `RANGED`, `DASH`, `BLINK` y `TRACE` no salen de `spawn_bounds`.
- Variantes: `EnemyAffix` (`game/entities/enemies/enemy_affix.gd`, datos en `game/data/enemies/affixes/`). `SquadMember.affix` la fija para una línea; `WaveData.affix_chance` + `affixes` (`roll_affix(rng)`) la sortean por enemigo. `Enemy.affix` dice cuál lleva (null = normal).
- Láser, valla y estela (`Enemy`) dañan al objetivo con `take_damage` comprobando la distancia a un segmento, como mucho cada 0,5 s. Un fantasma (`Enemy.is_ghost()`) pasa a capa 0: balas y rastreo no lo ven. Los imanes añaden un pozo a `GravityField` con radio de muerte 0 (los pozos con radio 0 nunca tragan).
- `Enemy.activate(data, target, position, projectiles, health_scale, speed_scale, damage_scale, affix)`; `max_health`, `shield`, `heal(amount)`.
- Habilidades que necesitan a otros enemigos van por señales que atiende el `WaveSpawner` (diferido, nunca en mitad de un paso de física): `spawn_requested(enemy_data, count, center)` (minas, perseguidores de la nodriza; cuentan en `alive_count`) y `heal_requested(source, center, radius, amount)` (cura a los enemigos activos del radio, menos a quien cura).
- Estallido al morir (`death_burst_count`) y vida limitada (`lifetime`, muere con `killed_by_player = false`) los resuelve el propio `Enemy`.
- División: si `EnemyData.splits()`, al morir por el jugador el spawner suelta `split_count` enemigos `split_into` en ese punto **antes** de emitir `enemy_died`; cuentan en `alive_count` y `wave_cleared` los espera.
- Balas enemigas: en pool dentro del `WaveSpawner` (`EnemyProjectilePool`); `get_projectile_count()` dice cuántas vuelan. Se borran al emitir `wave_cleared` y en `stop_wave()`.

## Jefes (`game/entities/bosses/`)
- Datos: `BossData` (nombre, escena, vida, `phase_thresholds`, `phase_tempo_step`, color, daño por choque, `intro_time`, balas). Cada jefe lo extiende con sus ataques: `MotherLeechData`, `FortressData`. Instancias en `game/data/bosses/`.
- Un piso trae jefe con `WaveData.boss` + `boss_start_time`; `WaveData.has_boss()`.
- `Boss` (`Node2D`, base de `MotherLeech` y `Fortress`): `setup(data, target, projectiles, bounds)` y `start(position)` (los llama el `WaveSpawner`), `apply_damage(amount)`, `health`, `max_health`, `phase` (0, 1, 2), `is_fighting`, `is_defeated`, `get_tempo()`.
  - Señales: `health_changed(health, max_health)`, `phase_changed(phase)`, `defeated(boss)`, `minions_requested(enemy_data, count, center)`.
  - Todas sus piezas se crean al aparecer (nada se crea en mitad de la pelea). Tras `defeated` se libera sola después de su explosión (`Boss.DEATH_TIME`).
- `BossPart` (`Area2D`, capa 2, máscara 1): lo que las balas golpean y la nave choca. `take_damage(amount)` → `signal hit(part, amount)`; el jefe decide qué hace el daño. Con `shielded` las balas se paran en ella sin hacer daño. Mientras la nave la toca, le hace `contact_damage` (la invulnerabilidad de la nave marca el ritmo).
- `AttackTelegraph`: avisos en coordenadas globales `warn_line`, `warn_cone`, `warn_circle` (duración = tiempo hasta el golpe).
- `WaveSpawner` con jefe: `current_boss`, señales `boss_spawned(boss)` y `boss_defeated(boss_data, position)`. El jefe cuenta como 1 en `alive_count`; sus esbirros (`minions_requested`) también cuentan. Al vencerlo se quitan los enemigos vivos y los escuadrones pendientes, y se emite `wave_cleared`. `stop_wave()` libera al jefe. Reserva `BossData.projectile_reserve` balas enemigas al empezar el piso (`EnemyProjectilePool.reserve()`).
- Barra (`game/ui/hud/boss_bar.tscn`, `BossBar`): `show_boss(boss)`; se esconde sola al vencerlo o si el jefe desaparece. El `RunHud` la conecta a `boss_spawned`.

## Cartas (`game/systems/cards/`)
- `CardHand`: `start_floor()`, `end_floor()`, `play_slot(slot: int) -> bool`, `add_card_to_collection(card: CardData)`; `auto_start` en falso si otra pieza decide cuándo empieza el piso.
- Señales: `hand_changed(hand)`, `energy_changed(energy, max_energy)`, `card_played(card, slot)`, `card_rejected(slot, reason)`.
- Las cartas cambian propiedades de la nave con `StatBuffs` y las deshacen al caducar o al terminar el piso.

## Recompensa (`game/ui/menus/reward/reward_screen.tscn`)
- `show_reward(pool: CardPool, money: int, minerals: int, rng)` → `signal reward_claimed(card: CardData, money: int, minerals: int)` (`card` es `null` si se salta).
- Funciona con el juego en pausa (`process_mode = Always`).

## Objetos (`game/systems/items/`)
- Datos: `ItemData` (id, nombre, descripción, rareza, color, `stat_modifiers: Array[StatModifier]`, `projectile_modifiers: Array[ProjectileModifier]`, `attachments: Array[PackedScene]` = escenas que se añaden como hijas de la nave) → catálogo `ItemPool.pick_random(count, rng, excluded_ids, min_rarity = COMMON)`.
- `ItemInventory` (`player`): `add_item(item)` lo aplica a la nave al momento → `signal item_added(item)`; `has_item(id)`, `get_owned_ids()`.
- `ItemOffer`: `offer(items, center)` pone los objetos en fila en la arena (`bounds` los mantiene dentro), `clear()`, `is_open` → `signal item_chosen(item)` cuando la nave recoge uno; los demás desaparecen.
- `ItemPickup` (`game/entities/items/`): `signal collected(pickup)`, `collect()`.

## Partida (`game/levels/run/run.tscn`, la abre «Jugar»)
Orden de un piso: cartel «Piso N» (1,5 s) → `CardHand.start_floor()` + `WaveSpawner.start_wave()` → `wave_cleared` → `CardHand.end_floor()`, pausa y recompensa → `GameState.add_loot()` + `advance_floor()` → `ItemOffer.offer()` de 2 objetos (sin pausa) → la nave recoge uno → siguiente piso. Si no quedan objetos por ofrecer, se pasa directo al siguiente piso. Los pisos se repiten en bucle cuando se acaba la lista. Si la nave muere: pantalla de fin y Enter (o Esc) vuelve al menú principal.
Pausa: `PauseMenu` (`game/ui/menus/pause/pause_menu.tscn`, nodo `PauseMenu` en `run.tscn`). Esc la abre y la cierra: Continuar, Opciones, Menú principal. `open()`, `close()`, `is_open`, `enabled` (la partida la apaga al morir) → señales `opened()`, `closed()`. Al cerrar deja la pausa como la encontró (la recompensa también pausa).
Dinero por piso: 10 + 5 × piso; minerales: 2 + piso.
Pisos de jefe (`WaveData.boss`): el cartel dice «Piso N / Jefe: nombre»; al vencerlo, dinero y minerales ×2 (`boss_loot_multiplier`) y la oferta trae 3 objetos, uno raro si queda alguno.

## Chatarra y efectos de piso (objetos de economía)
- `ScrapField` (`game/entities/scrap/scrap_field.gd`, nodo `ScrapField` en `run.tscn`): `target`, `drop_chance`, `lifetime`, `pickup_radius`, `magnet`, `value_multiplier`. `drop_from_kill(position)`, `drop(position, count)`, `clear()`, `get_count()` → `signal collected(amount)`. Al recoger llama a `GameState.add_loot(amount, 0)`. Las piezas viven en arrays y las dibuja un solo nodo: nunca crea nodos.
- La partida llama `drop_from_kill` en cada `enemy_died` con `killed_by_player`.
- `ItemInventory`: export `scrap_field`; `money_multiplier`, `minerals_multiplier` (la partida multiplica la recompensa del piso) y `boss_bonus_items` (objetos gratis al vencer a un jefe).
- `WaveSpawner`, factores que cambian los objetos: `enemy_speed_factor` (también a los enemigos ya activos), `first_shot_delay_factor`, `extra_squad_chance` (copia extra de cada escuadrón; la reserva de enemigos la tiene en cuenta), `enemy_projectile_speed_factor` (→ `EnemyProjectilePool.speed_factor`, jefes incluidos). `get_active_enemies()`, `damage_all_enemies(amount, include_boss, lethal)`. `signal enemy_spawned(enemy)` para cada enemigo normal que entra en juego; los de un escuadrón se emiten antes que su `squad_spawned`.
- `Enemy`: `scale_health(factor)`, `set_speed_factor(factor)`, `delay_first_shot(factor)`, `is_marked` (anillo dorado; se limpia en `activate`).
- Los scripts con `class_name` buscan `GameState` por ruta (`/root/GameState`) y no por su nombre: en las pruebas `-s` se compilan antes de que existan los autoloads.

## Eventos de piso (`game/systems/events/`)
Algunos pisos traen un evento (peligro, cambio de espacio, objetivo, encuentro). Base común; cada evento es una escena propia.
- Datos: `EventData` (`.tres` en `game/data/events/`, catálogo `event_pool.tres` = `EventPool`): `id`, `display_name`, `description`, `category`, `scene` (raíz `FloorEvent`), `floor_end`, `wave_mode`, `reward: EventReward`, `color`, `min_floor`, `max_floor`, `weight`, `allow_on_boss_floors`.
  - `floor_end`: `WAVE_CLEARED` = el piso acaba al limpiar la oleada y entonces se juzga el evento (`_judge()`); `EVENT_FINISHED` = el piso acaba cuando el evento llama `finish()`, y los enemigos que queden se retiran.
  - `wave_mode`: `NORMAL` (línea de tiempo una vez), `LOOP` (se repite hasta que acaba el piso), `NONE` (sin enemigos propios: el evento los pone con el `WaveSpawner`). `NONE` necesita `EVENT_FINISHED`.
- `EventReward`: `loot_multiplier`, `money`, `minerals`, `bonus_items`, `bonus_item_min_rarity`, `bonus_cards`. Solo se paga si el evento sale bien; la recompensa normal del piso llega siempre.
- `FloorEvent` (`Node2D`, hijo del `EventDirector`, coordenadas de mundo): `data`, `context`, `reward` (copia que el evento puede cambiar), `elapsed`, `is_running`, `succeeded`, `status_text`. Se sobrescriben `_on_event_start()`, `_on_event_process(delta)`, `_judge() -> bool`, `_on_event_stop()` (deshacer lo que se cambió fuera del evento; corre siempre una vez, también si la nave muere). `finish(success)` → `signal finished(success)`; `set_status(text)` → `signal status_changed(text)` (línea en el HUD).
- `EventContext`: `player`, `spawner`, `card_hand`, `inventory`, `item_pool`, `reward_pool`, `scrap_field`, `hud` (el `RunHud`, tipado `CanvasLayer`), `arena`, `arena_bounds`, `camera`, `screen_size`, `wave`, `floor_number`, `rng`, `random_point(margin)`.
- `EventDirector` (nodo en `run.tscn`): `event_pool`, `event_chance` (0,35), `forced_event` (pruebas). `choose_event(wave, piso) -> EventData` (primero `WaveData.event`, luego al azar si `WaveData.allow_random_event`; nunca el mismo dos veces seguidas; nunca en pisos de jefe salvo `allow_on_boss_floors`), `start_floor(wave, event)` (sustituye a `WaveSpawner.start_wave`), `end_floor() -> EventReward` (en `wave_cleared`; `null` si no hubo evento o falló), `stop()`. Señales: `event_started(event)`, `event_status_changed(text)`, `event_finished(event_data, success)`.
- `WaveSpawner`: `start_wave(wave, target, mode: TimelineMode = ONCE)` (`ONCE`, `LOOP`, `NONE`), `hold_clear` (no emite `wave_cleared` aunque no queden enemigos), `finish_wave()` (retira todo sin `enemy_died` y emite `wave_cleared`), `spawn_enemy_at(data, posición)`, `spawn_squad(squad)`.
- `GravityField` (estático): pozos de gravedad. `add_well(centro, fuerza, tope, radio_mortal) -> id`, `update_well`, `remove_well`, `clear`, `pull_at(punto) -> Vector2` (px/s), `is_swallowed(punto, radio)`. La nave, los enemigos y las balas lo consultan cada frame solo si `well_count > 0`.
- Otros ganchos: `CardHand.jam_slot(slot, segundos)`, `is_slot_jammed(slot)`, `signal slot_jammed_changed(slot, jammed)` (la carta no se puede jugar: `card_rejected` con `&"jammed"`). `Player.kill()` (muerte directa, sin escudos). `Enemy.destroy()` (muere sin contar como baja del jugador). `RunHud.bind_events(director)`, `get_event_panel()`, `hide_event()`.
- Las rocas de la lluvia de meteoros (`Meteor`) están en la capa 2 (las balas del jugador las golpean) con máscara 1 (solo notan la nave).

### Eventos de objetivos y encuentros (`game/entities/events/`)
- `WaveSpawner.set_target(target)`: cambia el objetivo de los enemigos activos, del jefe y de los que vengan (el núcleo). `is_timeline_done()`: ya salieron todos los escuadrones (y el jefe); con `hold_clear`, el evento mira esto y `alive_count` para saber si el campo quedó vacío. `Enemy.set_target(target)`, `Boss.set_target(target)`.
- Grupo `neutral`: el rastreo de las balas, los drones y la cadena eléctrica nunca eligen un nodo de este grupo (el mercader). Solo se le da apuntando.
- Estructuras aliadas (`DefenseCore`, `DistressedShip`): `StaticBody2D` en la capa 1, máscara 0. Los choques y las balas enemigas les hacen `take_damage`; la nave no choca con ellas (su máscara es solo el mundo) y las balas del jugador las ignoran.
- `Merchant`: `Area2D` capa 2 (las balas del jugador sí le dan), máscara 0, grupo `neutral`. `ShopPickup` extiende `ItemPickup` con `price`: si no alcanza el dinero emite `purchase_denied` en vez de `collected`. La compra resta con `GameState.add_loot(-precio, 0)`.
- `EventGate` (`Area2D`, sin capa, máscara 1): anillo al que se entra volando (portal, salida del mercader). `open(posición)`, `close()`, `lifetime` (0 = no se cierra) → `entered()`, `closed()`.
- `CrystalField`: cristales en arrays, un solo nodo los dibuja; `start()`, `stop()`, `spawn_at(punto)`, `get_count()` → `collected(total)`.
- `OffscreenIndicator` (`game/ui/hud/`): `Control` a pantalla completa dentro del HUD con una flecha en el borde hacia `target` cuando está fuera de cámara. Un nodo por objetivo; el evento lo añade a `context.hud` y lo borra en `_on_event_stop()`.
- Cámara y exploración: `RunCamera` (`game/levels/run/run_camera.gd`, nodo `Camera` de `run.tscn`, **no** es hija de la nave; `context.camera`): `target`, `follow_speed`, `look_ahead`, `snap_to_target()`, `start_scroll(velocidad)`, `stop_scroll()`, `is_scrolling`, `get_view_rect() -> Rect2`.
- `Arena`: `set_size(tamaño)`, `set_center(punto)` (ajustado a la rejilla), `set_active(bool)` (sin paredes ni rejilla), `is_active()` → `signal bounds_changed(bounds)`. La partida la escucha y actualiza `spawn_bounds` del spawner, los límites de `ItemOffer` y `context.arena_bounds`.
- `WaveSpawner.get_projectile_pool() -> EnemyProjectilePool`. `EnemyProjectilePool.track_recent_shots` (apagado por defecto) llena `recent_shots` (16 huecos: x, y, segundo del disparo).
- Piezas (`game/entities/events/`): `AsteroidField` (`StaticBody2D` en la capa 5: bloquea balas y nave como una pared; un solo nodo con una forma por roca) `generate(bounds, cantidad, rng, centro_libre, radio_libre)`, `clear()`, `is_blocked(punto)`. `Fugitive` (`Area2D` capa 2, máscara 0) `start(objetivo, posición, bounds)`, `take_damage`, señales `caught`, `escaped`. `IonStorm` `start(nave, cámara, pool)`, `stop(inmediato)`: sube las balas enemigas a `z_index` 2001 mientras dura. `ChaseScroll` `start(nave, cámara, arena, spawner, dirección)`, `stop()`, `get_front_bounds()`.

## Visual neón (`game/systems/visual/`, ver `docs/design/visual.md`)
- Paleta: `NeonPalette.current()` (datos en `game/data/visual/neon_palette.tres`): `primary`, `secondary`, `accent`, `danger`, `heal`, `background`, `panel`, `text`, `text_dim`, `get_stage(etapa) -> NeonStageColors`, `glow(color, energía)` (color por encima de 1 = brilla). Nadie más define colores neón globales.
- `NeonGlow` (`WorldEnvironment`): HDR 2D + bloom; solo brillan las capas hasta `glow_max_layer` (0 = el mundo).
- `NeonFx` (nodo `Fx` de `run.tscn`; `player`, `spawner`, `camera`). Funciones estáticas que no hacen nada si no hay `NeonFx`: `explosion(punto, color, tamaño)`, `hit(punto, color, dirección)`, `damage_number(origen, cantidad)`, `ring(punto, color, radio)`, `shake(trauma 0-1)`, `hit_stop(segundos)`. Escucha `enemy_died`, `boss_defeated`, `wave_started`, `hp_changed`, `damage_blocked` y `shot_fired`. El temblor usa `Camera2D.offset` (nadie más lo toca); el hit-stop baja `Engine.time_scale` y lo devuelve como estaba.
- `NeonGrid.ripple(punto, fuerza)`, `NeonGrid.set_stage_all(etapa)`: rejilla y borde de la `Arena` (shader). `SpaceBackground` (nodo `Background`, `CanvasLayer` -100): estrellas y nebulosa por etapa.
- `NeonUi` (`game/ui/neon_ui.gd`): `hud_theme()`, `panel_style()`, `card_style()`, `pop_in()`, `stagger_in()`.
- `Enemy` destella en blanco al recibir daño usando `modulate` (se restablece en `activate`/`_set_active`).
