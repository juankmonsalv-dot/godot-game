# Contratos: Meta progresión (perfil y milestones)

Índice y reglas: [README.md](README.md).

## Autoload `Profile` (`game/autoload/profile.gd`)
Progreso permanente entre runs. Se guarda en `user://profile.json` (JSON con `version`, `stats`, `milestones`, `unlocks`, `cores`). Antes de escribir, el archivo anterior se copia a `profile.json.bak`; si el principal no se puede leer se usa la copia. En web `user://` vive en IndexedDB del navegador (si `OS.is_userfs_persistent()` es falso, avisa: el progreso se pierde al recargar). Cambiar el formato = subir `VERSION` y añadir un paso en `_migrate()`.
- **Estadísticas:** `get_stat(id) -> int`, `add_stat(id, amount = 1)`, `set_stat_max(id, value)` (récords `best_`), `get_stats() -> Dictionary` → `signal stat_changed(stat, value)`. Ids en `ProfileStats` (`game/systems/meta/profile_stats.gd`).
- **Milestones:** `has_milestone(id)`, `get_reached_milestones() -> Array[String]`, `check_milestones()` (se llama sola en cada cambio de estadística), `grant_milestone(data)` → `signal milestone_reached(milestone: MilestoneData)`. Al lograr uno se guarda el perfil y sale un aviso arriba (`MilestoneNotice`, `game/ui/meta/`; `show_notices = false` lo apaga).
- **Desbloqueos:** `is_unlocked(id)`, `unlock(id)`, `get_unlocks(prefijo)` → `signal unlocked(id)`. Prefijos: `key:` (claves de jefe, se muestran en el menú), `stage:`, `item:`, `ship:`, `card:`, `codex:`.
- **Moneda permanente** (nombre pendiente, "Núcleos"): `get_cores()`, `add_cores(n)`, `spend_cores(n) -> bool` → `signal cores_changed(cores)`.
- **Guardar:** `save_profile()`, `save_if_dirty()` (al cerrar el juego o salir de la run), `load_profile()`, `reset()` → `signal profile_reset()`.
- Pruebas: cambiar `file_path` antes de `load_profile()` para no tocar el perfil real.

## Milestones por datos (`game/systems/meta/`, catálogo `game/data/meta/milestone_catalog.tres`)
- `MilestoneData`: `id` (se guarda: no renombrar), `title`, `description`, `condition: MilestoneCondition`, `unlocks: PackedStringArray`, `cores: int`, `hidden`, `color`.
- `MilestoneCondition.is_met(stats) / get_progress(stats) -> Vector2i`. Hay `StatCondition` (`stat >= target`) y `AllConditions` (todas). Condiciones nuevas = subclase nueva.
- `MilestoneCatalog.evaluate(stats, reached) -> Array[MilestoneData]`.

## `RunTracker` (`game/systems/meta/run_tracker.gd`, nodo en `run.tscn`)
Escucha `WaveSpawner` (`enemy_died` del jugador, `boss_defeated`, `wave_cleared`), `Player.died`, `ItemInventory.item_added` y `GameState.floor_changed`, y suma en el perfil: `runs_started`, `ship_runs_<nave>`, `enemies_killed`, `bosses_killed`, `boss_<id>`, `stage_boss_<n>` (el n-ésimo jefe de una run cierra la etapa n), `floors_cleared`, `items_taken`, `best_floor`, `runs_finished`. `finish_run()` cuenta el final una sola vez, revisa milestones y guarda (hoy al morir; más adelante al ganar).
