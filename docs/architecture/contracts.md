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
- `master_volume: float` (0 a 1), `fullscreen: bool`. Se cargan y aplican al arrancar desde `user://settings.cfg`.
- `set_master_volume(value)`, `set_fullscreen(enabled)` → `signal settings_changed()`; `save_settings()`.
- `OptionsMenu` (`game/ui/menus/options/options_menu.tscn`): `open()`, `close()` (guarda) → `signal closed()`. Funciona en pausa (sirve para un futuro menú de pausa).

## Panel de depuración (`game/ui/debug/debug_panel.tscn`, `DebugPanel`)
Solo en modo Test (lo crea `Game` como hijo suyo; sobrevive a recargar la escena). F1 lo oculta. Acciones: F2 +100 oro (`GameState.add_loot`), F3 pasar oleada (termina la oleada en curso y sigue la recompensa normal), F10 menú principal.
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
- Comportamientos de `EnemyData`: `CHASE`, `ORBIT`, `RANGED` (mantiene distancia y dispara), `DASH` (avisa y embiste), `BLINK` (avisa y se teletransporta). `RANGED`, `DASH` y `BLINK` no salen de `spawn_bounds`.
- `Enemy.activate(data, target, position, projectiles, health_scale, speed_scale)`; `max_health`, `shield`, `heal(amount)`.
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
Orden de un piso: cartel «Piso N» (1,5 s) → `CardHand.start_floor()` + `WaveSpawner.start_wave()` → `wave_cleared` → `CardHand.end_floor()`, pausa y recompensa → `GameState.add_loot()` + `advance_floor()` → `ItemOffer.offer()` de 2 objetos (sin pausa) → la nave recoge uno → siguiente piso. Si no quedan objetos por ofrecer, se pasa directo al siguiente piso. Los pisos se repiten en bucle cuando se acaba la lista. Si la nave muere: pantalla de fin y Enter recarga la escena.
Dinero por piso: 10 + 5 × piso; minerales: 2 + piso.
Pisos de jefe (`WaveData.boss`): el cartel dice «Piso N / Jefe: nombre»; al vencerlo, dinero y minerales ×2 (`boss_loot_multiplier`) y la oferta trae 3 objetos, uno raro si queda alguno.

## Chatarra y efectos de piso (objetos de economía)
- `ScrapField` (`game/entities/scrap/scrap_field.gd`, nodo `ScrapField` en `run.tscn`): `target`, `drop_chance`, `lifetime`, `pickup_radius`, `magnet`, `value_multiplier`. `drop_from_kill(position)`, `drop(position, count)`, `clear()`, `get_count()` → `signal collected(amount)`. Al recoger llama a `GameState.add_loot(amount, 0)`. Las piezas viven en arrays y las dibuja un solo nodo: nunca crea nodos.
- La partida llama `drop_from_kill` en cada `enemy_died` con `killed_by_player`.
- `ItemInventory`: export `scrap_field`; `money_multiplier`, `minerals_multiplier` (la partida multiplica la recompensa del piso) y `boss_bonus_items` (objetos gratis al vencer a un jefe).
- `WaveSpawner`, factores que cambian los objetos: `enemy_speed_factor` (también a los enemigos ya activos), `first_shot_delay_factor`, `extra_squad_chance` (copia extra de cada escuadrón; la reserva de enemigos la tiene en cuenta), `enemy_projectile_speed_factor` (→ `EnemyProjectilePool.speed_factor`, jefes incluidos). `get_active_enemies()`, `damage_all_enemies(amount, include_boss, lethal)`. `signal enemy_spawned(enemy)` para cada enemigo normal que entra en juego; los de un escuadrón se emiten antes que su `squad_spawned`.
- `Enemy`: `scale_health(factor)`, `set_speed_factor(factor)`, `delay_first_shot(factor)`, `is_marked` (anillo dorado; se limpia en `activate`).
- Los scripts con `class_name` buscan `GameState` por ruta (`/root/GameState`) y no por su nombre: en las pruebas `-s` se compilan antes de que existan los autoloads.
