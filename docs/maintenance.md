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
- [ ] Partir `.gd` grandes sin cambiar comportamiento (tras la migración a pixel art): `entities/enemies/enemy.gd` (38 KB), `entities/items/item_art/item_icon_designs.gd` (29 KB), `tests/pixel_hd/pixel_hd.gd` (28 KB), `entities/ship_art/ship_designs.gd` (21 KB).
- [ ] Revisar `enemy_variants_test`, `events_test` y `run_smoke_test` (inestables por tiempos).
- [ ] Limpiar el índice de memoria (solo punteros; ya está bien).

## Sin uso
No se encontraron archivos de `game/` (fuera de `tests/` y `ui/debug/`) sin ninguna referencia.
