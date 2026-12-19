# Contratos: Meta progresión (perfil y milestones)

Índice y reglas: [README.md](README.md).

## Autoload `Profile` (`game/autoload/profile.gd`)
Progreso permanente entre runs. Se guarda en `user://profile.json` (JSON con `version`, `stats`, `milestones`, `unlocks`, `cores`). Antes de escribir, el archivo anterior se copia a `profile.json.bak`; si el principal no se puede leer se usa la copia. En web `user://` vive en IndexedDB del navegador (si `OS.is_userfs_persistent()` es falso, avisa: el progreso se pierde al recargar). Cambiar el formato = subir `VERSION` y añadir un paso en `_migrate()`.
- **Estadísticas:** `get_stat(id) -> int`, `add_stat(id, amount = 1)`, `set_stat_max(id, value)` (récords `best_`), `get_stats() -> Dictionary` → `signal stat_changed(stat, value)`. Ids en `ProfileStats` (`game/systems/meta/profile_stats.gd`).
- **Milestones:** `has_milestone(id)`, `get_reached_milestones() -> Array[String]`, `check_milestones()` (se llama sola en cada cambio de estadística), `grant_milestone(data)` → `signal milestone_reached(milestone: MilestoneData)`. Al lograr uno se guarda el perfil y sale un aviso arriba (`MilestoneNotice`, `game/ui/meta/`; `show_notices = false` lo apaga).
- **Desbloqueos:** `is_unlocked(id)`, `unlock(id)`, `get_unlocks(prefijo)` → `signal unlocked(id)`. Prefijos: `key:` (claves de jefe, se muestran en el menú), `stage:`, `item:`, `ship:`, `card:`, `event:` (eventos de decisión), `codex:`.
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

## Codex (`CodexCatalog`, `CodexScreen`)
- `CodexCatalog` (`game/systems/meta/codex_catalog.gd`, estático): tipos `ENEMY`, `BOSS`, `ITEM`, `SHIP`. `get_entries(tipo)` → diccionarios `{kind, id, name, resource, design}`. Enemigos y jefes salen de `ShipDesigns.ENEMY_IDS / BOSS_IDS`, con el nombre del diseño; objetos, de `res://data/items`; naves, de `ship_catalog.tres`. `mark_seen(profile, tipo, id)` desbloquea `codex:<tipo>:<id>`, `is_seen` (las naves siempre se conocen) y `progress(profile, tipo) -> Vector2i`.
- Visto: `RunTracker` marca los enemigos (`WaveSpawner.enemy_spawned`), los jefes (`boss_spawned`) y los objetos ofrecidos (`ItemOffer.offered`, señal nueva) o tomados. Stats nuevas: `ProfileStats.enemy_kills(id)` → `kills_<id>` y `item_taken(id)` → `item_<id>`.
- `CodexScreen` (`game/ui/meta/`, en código): pestañas Enemigos/Jefes/Objetos/Naves, rejilla de `CodexIcon` y ficha a la derecha. Lo no visto es una silueta con "???" (decisión de Juan). La pestaña Naves muestra los récords por nave (partidas, mejor piso, bajas y daño). `open()`, `close()`, `show_kind()` y `signal closed()`. Se abre desde la baliza **Codex** del menú (`%CodexButton`, lugar 4 de `MenuMap`).
- Prueba: `tests/meta/codex_test.gd`.

## Naves, cartas y eventos desbloqueables
- **Naves:** `ShipCatalog.is_open(ship, profile, all_open)` y `get_unlocked(profile, all_open)`: abierta si `unlocked_by_default` y ningún milestone pendiente da `ship:<id>`. La selección de nave usa `Game.is_test_mode` como `all_open`. Estadística `ship_bosses_<nave>` (`ProfileStats.ship_bosses`, la suma `RunTracker`). Cadena: jefe con Caza → Tanque, jefe con Tanque → Láser, jefe de la etapa 2 → Cristal.
- **Cartas por nave:** `ShipData.signature_cards` (una rara por nave). `run.gd._build_card_pool()` arma el pozo de la run (pozo común + cartas de la nave − bloqueadas `card:`) y lo pasa a `DecisionDirector` y `Shop`; el recurso compartido no se toca. Modo Test = todo abierto.
- **Eventos:** `DecisionPool.locked_ids` (no exportado) los saca de `pick()`; `run.gd` lo llena con `Profile.get_locked_ids("event:")` y lo vacía al salir. Una misión se bloquea bloqueando el evento que la empieza.
- Prueba: `tests/meta/content_unlocks_test.gd`.
