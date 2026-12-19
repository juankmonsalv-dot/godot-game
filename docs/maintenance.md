# Mantenimiento del repo

Barrido cada 10 PR fusionados. Este documento lista el estado y las tareas pendientes.

## Barrido 1 (2026-12-16)
Pruebas: 41 pruebas `*_test.gd`; Godot 4.3 headless, importación sin errores ni avisos.

| Prueba | Estado | Causa / nota |
|---|---|---|
| `cards_test`, `wave_test` | No son pruebas `-s`: son escenas manuales (F6). | Se ejecutan con `.tscn`; no deben contarse como fallos. |
| `map/workshop_test` | Rota | `screen.get_view().available[0]` falla: desde #86 la ruta usa portales en la pared (`choose_portal`) y el mapa ya no abre `MapScreen` con nodos. Hay que reescribir `_test_run_flow` para elegir por portal. |
| Resto (38) | OK | |

## Tareas pendientes
- [ ] Reescribir `workshop_test` para el flujo de portales.
- [ ] Partir `docs/design/items.md` por catálogo y `*_designs.gd` por grupo (baja prioridad). `enemy.gd`, `wave_spawner.gd` y `run.gd` ya se partieron en el PR 126.
- [ ] Revisar `enemy_variants_test`, `events_test` y `run_smoke_test` (inestables por tiempos).

## Barrido 2 (2026-12-19)
Pruebas de muestra tras los cambios (wave_items_test, attack_items_test, items_test, audio_test, gameplay_basics_test): OK. Godot 4.3 headless, importación sin errores (segunda pasada, la primera regenera caché de fuentes).

- Eliminados 10 archivos `.uid` sueltos bajo `game/systems/items/effects/` y `game/tests/items/` (quedaron de una edición con Godot 4.5 en vez de 4.3) y `tools/audio/__pycache__/` (caché de Python versionada por error).
- `.gitignore`: se agregó `*.uid` y `__pycache__/`/`*.pyc` para que no vuelvan a colarse.
- Índice de memoria del proyecto (`MEMORY.md`): revisado, solo tiene punteros de una línea por tema; no hace falta tocarlo.

## Sin uso
No se encontraron archivos de `game/` (fuera de `tests/` y `ui/debug/`) sin ninguna referencia. `game/tests/` usa un mecanismo dinámico (`test_launch.tres` apunta a la escena/test activo), así que varios scripts sin `.tscn` propio son sandboxes manuales vigentes, no código muerto; no se tocaron.
