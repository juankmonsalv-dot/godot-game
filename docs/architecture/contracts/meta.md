# Contratos: Meta progresión (perfil y milestones)

Índice y reglas: [README.md](README.md).

## Autoload `Profile` (`game/autoload/profile.gd`)
Progreso permanente entre runs. Se guarda en `user://profile.json` (JSON con `version`, `stats`, `milestones`, `unlocks`, `cores`). Antes de escribir, el archivo anterior se copia a `profile.json.bak`; si el principal no se puede leer se usa la copia. En web `user://` vive en IndexedDB del navegador (si `OS.is_userfs_persistent()` es falso, avisa: el progreso se pierde al recargar). Cambiar el formato = subir `VERSION` y añadir un paso en `_migrate()`.
- **Estadísticas:** `get_stat(id) -> int`, `add_stat(id, amount = 1)`, `set_stat_max(id, value)` (récords `best_`), `get_stats() -> Dictionary` → `signal stat_changed(stat, value)`. Ids en `ProfileStats` (`game/systems/meta/profile_stats.gd`).
- **Milestones:** `has_milestone(id)`, `get_reached_milestones() -> Array[String]`, `check_milestones()` (se llama sola en cada cambio de estadística), `grant_milestone(data)` → `signal milestone_reached(milestone: MilestoneData)`. Al lograr uno se guarda el perfil y sale un aviso arriba (`MilestoneNotice`, `game/ui/meta/`; `show_notices = false` lo apaga).
- **Desbloqueos:** `is_unlocked(id)`, `unlock(id)`, `get_unlocks(prefijo)` → `signal unlocked(id)`. Prefijos: `key:` (claves de jefe, se muestran en el menú), `stage:`, `item:`, `ship:`, `card:`, `event:` (eventos de decisión), `codex:`, `talent:` (`talent:<nave>:<nodo>:<rango>`). `relock(id)` quita un desbloqueo (solo el reinicio del árbol de talentos).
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
- `RunSummaryScreen` (`game/ui/meta/`, CanvasLayer en código, sobre la arena congelada): `show_summary(summary)`, `is_open()`, `signal closed()`. La run lo abre con `_show_summary(reason)` al morir y al vencer al último jefe; Enter/Esc vuelve al menú. Sin `RunTracker` cae a la línea de game over del HUD.
- Prueba: `tests/meta/run_summary_test.gd`.

## Claves de jefe y etapas (`game/systems/meta/`, datos `game/data/meta/stage_keys.tres`)
- `StageKeyData`: `id` (se guarda como `key:<id>`: no renombrar), `display_name`, `description`, `boss_stage` (etapa cuyo jefe la suelta), `opens_stage`, `color`. Hoy: `stage_2` "Baliza de la Madre" (jefe 1) y `stage_3` "Baliza de la Fortaleza" (jefe 2).
- `StageKeyCatalog`: `for_boss_stage(n)`, `for_stage(n)`, `is_stage_open(profile, n)` (la 1 siempre; si no, desbloqueo `stage:<n>`), `has_key`, `key_to_award(profile, n)` (null si ya la tiene o ese jefe no suelta clave), `award(profile, key)` (desbloquea `key:` y `stage:` y guarda), `highest_open_stage`, `floors_text`, `static first_floor_of_stage(floors, n)`.
- `Game.start_stage` (1-3): etapa de inicio elegida en la selección de nave (solo etapas abiertas). `GameState.reset(first_floor)`.
- Run (`run_floor_end.gd`): al vencer al jefe de una etapa, si el perfil no tiene su clave → `award` y `KeyFoundScreen` (`game/ui/meta/`) sobre la arena pausada; Enter la cierra y la run sigue con el botín del piso (`_reward_floor`). La run ya no se corta: va de corrido hasta el jefe de la etapa 3. Empezar en etapa > 1 da por etapa saltada `start_items_per_stage`, `start_cards_per_stage`, `start_money_per_stage` (exports de `run_state.gd`).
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

## Núcleos, retos y misiones diarias (`game/systems/meta/`)
- **Economía** (`CoreRewards`, `game/data/meta/core_rewards.tres`): `per_floor` (1 por piso limpio), `per_boss` (3/5/8 por el jefe de la etapa 1/2/3; `for_boss(n)`), `per_win` (10). Los paga `RunTracker` directo al perfil (`_give_cores`): ningún objeto los multiplica. `RunTracker.cores_earned` y `RunSummary.cores` = Núcleos de la run; estadística `cores_earned` (solo partidas, no misiones).
- **Victoria:** vencer al jefe de la última etapa de `floors` (`run_state.end_on_final_boss`, por defecto sí) → `RunTracker.win_run()` (`runs_won`, `ship_wins_<nave>`, +`per_win`) y resumen con `RunSummary.Reason.VICTORY`.
- **Jefe sin daño:** si el casco no baja entre `boss_spawned` y `boss_defeated` → `flawless_boss_<nave>` y `RunTracker.flawless_bosses`.
- **Retos de build** (`BuildCondition extends MilestoneCondition`): `items` + `min_items`, `ship`, `require_win`. Solo se cumplen con la foto de la run: `Profile.check_milestones(run)` pone `stats["_run"] = RunTracker.snapshot()` (`ship`, `won`, `items`, `flawless_bosses`, `bosses`); `RunTracker` lo llama tras cada jefe y en `finish_run()`. Con cambios de estadística normales nunca se cumplen.
- **Catálogo de retos** (en `milestone_catalog.tres`): 5 de build (`build_lightning`, `build_lead`, `build_smart`, `build_cursed`, `build_tycoon`) y por nave `flawless_<nave>` ("Intocable") y `master_<nave>` ("Maestría", ganar). Dan solo Núcleos (5-15).
- **Misiones diarias** (`MissionData`: `id` (se guarda), `title` con `%d`, `stat`, `amount`, `cores`; `MissionCatalog`: `missions`, `active_count` = 3; datos `game/data/meta/mission_catalog.tres`). `MissionBoard` (estático): `refresh(profile, catalog, day = hoy)` elige las del día con semilla = fecha local (cambian a medianoche, se cumplan o no), `check(profile, catalog)` paga las cumplidas una vez, `progress(...)`. Progreso = cuánto creció `stat` desde que se repartió. Estado en `Profile.get_missions()/set_missions()` (`{"day", "active": [{"id", "base", "done"}]}`, campo `missions` del guardado, sin cambio de `VERSION`). Se pagan al terminar la run y al abrir el menú.
- **UI:** `MissionPanel` (`game/ui/meta/`) arriba a la derecha del menú principal: Núcleos y las 3 misiones de hoy.
- **Depuración:** pestaña General: "+100 Núcleos" (`DebugRunTools.add_cores`) y "Desbloquear todo" (`unlock_all`: abre todo lo que dan los milestones y todas las claves/etapas, sin dar los milestones).
- Prueba: `tests/meta/cores_test.gd`.

## Árbol de talentos por nave (`TalentNode`, `ShipTalents` en `game/systems/ships/`)
- `ShipData.talents: Array[TalentNode]`: 3 ramas (`Branch.HULL`, `ARSENAL`, `LOGISTICS`) × `tier` (fila) 1-5, `column` 0-2 (solo dibujo), `max_rank` 1-5. Datos en `game/data/ships/talents/` (filas 1-4 comunes, fila 5 propia de cada nave). El `id` del nodo se guarda: no renombrar.
- `TalentNode`: `cost` en `cores` POR RANGO; efectos por rango: `max_hp_add`, `invulnerability_add` (a `ShipData.invulnerability_time`), `move_speed_multiplier`, `acceleration_multiplier`, `damage_multiplier`, `attack_speed_multiplier`, `energy_regen_multiplier`, `start_money`, `projectile_modifier`, `ability_cooldown_multiplier`, `ability_property` (+ `_add`/`_multiplier`, busca la propiedad en la habilidad o en sus `CardEffect`).
- `ShipTalents` (estático, `profile` = autoload `Profile`): `CAP` (80 Núcleos por nave), `ROW_REQUIREMENTS` (0/10/20/30/40 invertidos en la rama para abrir la fila), `get_rank`, `is_owned`, `is_maxed`, `is_reachable` (fila abierta), `fits_cap`, `can_buy`, `buy` (siguiente rango, gasta y guarda), `get_owned` (una entrada por rango comprado), `get_spent(ship, rama = -1)`, `get_full_cost`, `get_max_ranks`, `reset` (devuelve todo, gratis), `refund_legacy` (quita los desbloqueos del árbol viejo `talent:<nave>:<nodo>` y devuelve sus Núcleos; lo llaman `ship_select` y `TalentTreeScreen`), `get_row(ship, rama, fila)`, `get_tier_node`.
- Al empezar la run, `run.gd` llama `ShipTalents.apply_to_ship(ship, get_owned(...))` (devuelve una COPIA de la nave y de su habilidad; el `.tres` no cambia) antes de `ShipLoadout.apply`, y suma `get_start_money` con `GameState.add_loot`.
- Pantalla: `TalentTreeScreen` (`game/ui/meta/talent_tree/`), se abre desde el botón "Árbol de talentos" bajo cada nave en `ship_select` (`open_tree(ship)` → `signal closed()`).
- Balance: `game/tests/meta/talent_balance_sim.gd` (lento, minutos) juega runs con un bot sin árbol y con una build de 80 Núcleos; falla si la media de pisos sube más de 1.
