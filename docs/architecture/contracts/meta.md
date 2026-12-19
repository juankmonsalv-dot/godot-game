# Contratos: Meta progresión (perfil y milestones)

Índice y reglas: [README.md](README.md).

## Autoload `Profile` (`game/autoload/profile.gd`)
Progreso permanente entre runs. Se guarda en `user://profile.json` (JSON con `version`, `stats`, `milestones`, `unlocks`, `cores`). Antes de escribir, el archivo anterior se copia a `profile.json.bak`; si el principal no se puede leer se usa la copia. En web `user://` vive en IndexedDB del navegador (si `OS.is_userfs_persistent()` es falso, avisa: el progreso se pierde al recargar). Cambiar el formato = subir `VERSION` y añadir un paso en `_migrate()`.
- **Estadísticas:** `get_stat(id) -> int`, `add_stat(id, amount = 1)`, `set_stat_max(id, value)` (récords `best_`), `get_stats() -> Dictionary` → `signal stat_changed(stat, value)`. Ids en `ProfileStats` (`game/systems/meta/profile_stats.gd`).
- **Milestones:** `has_milestone(id)`, `get_reached_milestones() -> Array[String]`, `check_milestones()` (se llama sola en cada cambio de estadística), `grant_milestone(data)` → `signal milestone_reached(milestone: MilestoneData)`. Al lograr uno se guarda el perfil y sale un aviso arriba (`MilestoneNotice`, `game/ui/meta/`; `show_notices = false` lo apaga).
- **Desbloqueos:** `is_unlocked(id)`, `unlock(id)`, `get_unlocks(prefijo)` → `signal unlocked(id)`. Prefijos: `key:` (claves de jefe, se muestran en el menú), `stage:`, `item:`, `ship:`, `card:`, `codex:`, `talent:` (`talent:<nave>:<nodo>`). `relock(id)` quita un desbloqueo (solo el reinicio del árbol de talentos).
- **Bloqueados:** `get_locked(prefijo)` (ids que un milestone aún no alcanzado da y que no están desbloqueados) y `get_locked_ids(prefijo)` (sin prefijo, `StringName -> true`). Un milestone alcanzado cuenta como desbloqueado aunque el guardado sea anterior a sus `unlocks`. Un id que ningún milestone da está siempre abierto.
- **Pozo de objetos:** `ItemPool.locked_ids` (no exportado) excluye objetos de toda oferta (oleada, jefe, tienda, eventos, misiones). `run.gd` lo llena al empezar con `Profile.get_locked_ids("item:")` y lo vacía al salir; en modo Test queda vacío (todo desbloqueado). `ItemPool.get_available_items()` = catálogo menos bloqueados (para el codex).
- **Moneda permanente** (nombre pendiente, "Núcleos"): `get_cores()`, `add_cores(n)`, `spend_cores(n) -> bool` → `signal cores_changed(cores)`.
- **Guardar:** `save_profile()`, `save_if_dirty()` (al cerrar el juego o salir de la run), `load_profile()`, `reset()` → `signal profile_reset()`.
- Pruebas: cambiar `file_path` antes de `load_profile()` para no tocar el perfil real.

## Milestones por datos (`game/systems/meta/`, catálogo `game/data/meta/milestone_catalog.tres`)
- `MilestoneData`: `id` (se guarda: no renombrar), `title`, `description`, `condition: MilestoneCondition`, `unlocks: PackedStringArray`, `cores: int`, `hidden`, `color`.
- `MilestoneCondition.is_met(stats) / get_progress(stats) -> Vector2i`. Hay `StatCondition` (`stat >= target`) y `AllConditions` (todas). Condiciones nuevas = subclase nueva.
- `MilestoneCatalog.evaluate(stats, reached) -> Array[MilestoneData]`.

## `RunTracker` (`game/systems/meta/run_tracker.gd`, nodo en `run.tscn`)
Escucha `WaveSpawner` (`enemy_died` del jugador, `boss_defeated`, `wave_cleared`), `Player.died`, `ItemInventory.item_added` y `GameState.floor_changed`, y suma en el perfil: `runs_started`, `ship_runs_<nave>`, `enemies_killed`, `bosses_killed`, `boss_<id>`, `stage_boss_<n>` (el n-ésimo jefe de una run cierra la etapa n), `floors_cleared`, `items_taken`, `best_floor`, `runs_finished`. `start_stage` = `Game.start_stage` (el jefe n de una run que empezó en la etapa e cierra la etapa e+n−1). `finish_run(reason) -> RunSummary` cuenta el final una sola vez, revisa milestones y récords y guarda (al morir o al soltar una clave de jefe).

## Resumen del run (`RunSummary`, `RunSummaryScreen`)
- `RunSummary` (`game/systems/meta/run_summary.gd`): `reason` (`DEATH`, `KEY`, `VICTORY`), `ship`, `start_stage`, `stage`, `floor_number`, `time` (segundos jugados, sin pausas), `kills`, `bosses` (nombres), `damage_dealt`, `damage_taken`, `cards_played`, `money_earned`, `minerals_earned`, `items`, `records`, `milestones` (logrados en la run). `RunTracker.summary` se va llenando y se completa en `finish_run`.
- Daño hecho: señal `Enemy.damaged(amount)` (vida perdida tras escudos) y bajadas de `Boss.health_changed`. Dinero/minerales: subidas de `GameState.loot_changed`. Cartas: `CardHand.card_played` (export `card_hand` del tracker).
- Récords por nave: `ProfileStats.ship_best(nave, RunSummary.FLOOR | KILLS | DAMAGE)` → stat `best_<stat>_<nave>`. Si la run lo supera, va en `summary.records` ("¡Nuevo récord!").
- `RunSummaryScreen` (`game/ui/meta/`, CanvasLayer en código, sobre la arena congelada): `show_summary(summary)`, `is_open()`, `signal closed()`. La run lo abre con `_show_summary(reason)` al morir y tras cerrar `KeyFoundScreen`; Enter/Esc vuelve al menú. Sin `RunTracker` cae a la línea de game over del HUD. Victoria: aún no hay final de juego que lo llame.
- Prueba: `tests/meta/run_summary_test.gd`.

## Claves de jefe y etapas (`game/systems/meta/`, datos `game/data/meta/stage_keys.tres`)
- `StageKeyData`: `id` (se guarda como `key:<id>`: no renombrar), `display_name`, `description`, `boss_stage` (etapa cuyo jefe la suelta), `opens_stage`, `color`. Hoy: `stage_2` "Baliza de la Madre" (jefe 1) y `stage_3` "Baliza de la Fortaleza" (jefe 2).
- `StageKeyCatalog`: `for_boss_stage(n)`, `for_stage(n)`, `is_stage_open(profile, n)` (la 1 siempre; si no, desbloqueo `stage:<n>`), `has_key`, `key_to_award(profile, n)` (null si ya la tiene o ese jefe no suelta clave), `award(profile, key)` (desbloquea `key:` y `stage:` y guarda), `highest_open_stage`, `floors_text`, `static first_floor_of_stage(floors, n)`.
- `Game.start_stage` (1-3): etapa de inicio elegida en la selección de nave (solo etapas abiertas). `GameState.reset(first_floor)`.
- Run (`run_floor_end.gd`): al vencer al jefe de una etapa, si el perfil no tiene su clave → `award`, `RunTracker.finish_run()`, `KeyFoundScreen` (`game/ui/meta/`) y Enter vuelve al menú. Con la clave la run sigue normal. Empezar en etapa > 1 da por etapa saltada `start_items_per_stage`, `start_cards_per_stage`, `start_money_per_stage` (exports de `run_state.gd`).
- UI: `KeyIcon` (baliza dibujada, `locked` con candado); el menú principal muestra las claves arriba a la izquierda (`KeyShelf`); la selección de nave, la fila de etapas (`get_stage_buttons()`, `pick_stage(n)`).
- Prueba: `tests/meta/stage_keys_test.gd`. Pruebas que juegan un jefe en `run.tscn` y quieren seguir: `run.stage_keys = null`.

## Árbol de talentos por nave (`TalentNode`, `ShipTalents` en `game/systems/ships/`)
- `ShipData.talents: Array[TalentNode]`: 3 ramas (`Branch.HULL`, `ARSENAL`, `LOGISTICS`) × `tier` 1-3. Datos en `game/data/ships/talents/` (nodos 1-2 comunes, nodo 3 propio de cada nave; el de Arsenal es una variante del arma). El `id` del nodo se guarda: no renombrar.
- `TalentNode`: `cost` en `cores`; efectos `max_hp_add`, `invulnerability_add` (a `ShipData.invulnerability_time`), `move_speed_multiplier`, `damage_multiplier`, `attack_speed_multiplier`, `energy_regen_multiplier`, `start_money`, `projectile_modifier`, `ability_cooldown_multiplier`, `ability_property` (+ `_add`/`_multiplier`, busca la propiedad en la habilidad o en sus `CardEffect`).
- `ShipTalents` (estático, `profile` = autoload `Profile`): `is_owned`, `is_reachable` (el nodo anterior de la rama está comprado), `can_buy`, `buy` (gasta y guarda), `get_owned`, `get_spent`, `reset` (devuelve todo, gratis), `get_tier_node(ship, rama, tier)`.
- Al empezar la run, `run.gd` llama `ShipTalents.apply_to_ship(ship, get_owned(...))` (devuelve una COPIA de la nave y de su habilidad; el `.tres` no cambia) antes de `ShipLoadout.apply`, y suma `get_start_money` con `GameState.add_loot`.
- Pantalla: `TalentTreeScreen` (`game/ui/meta/talent_tree/`), se abre desde el botón "Árbol de talentos" bajo cada nave en `ship_select` (`open_tree(ship)` → `signal closed()`).
- Balance: `game/tests/meta/talent_balance_sim.gd` (lento, minutos) juega runs con un bot sin árbol y con el árbol completo; falla si la media de pisos sube más de 1.
