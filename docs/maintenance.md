# Mantenimiento del repo

Barrido cada 10 PR fusionados. Este documento lista el estado y las tareas pendientes.

## Barrido 1 (2026-12-16)
Pruebas: 41 pruebas `*_test.gd`; Godot 4.3 headless, importación sin errores ni avisos.

| Prueba | Estado | Causa / nota |
|---|---|---|
| `cards_test`, `wave_test` | No son pruebas `-s`: son escenas manuales (F6). | Se ejecutan con `.tscn`; no deben contarse como fallos. |
| `map/workshop_test` | Rota | `screen.get_view().available[0]` falla: desde #86 la ruta usa portales en la pared (`choose_portal`) y el mapa ya no abre `MapScreen` con nodos. Hay que reescribir `_test_run_flow` para elegir por portal. |
| Resto (38) | OK | |

## Barrido 2 (2026-12-19): pruebas inestables
- `cards_test` y `wave_test` renombrados a `game/tests/cards_sandbox/` y `game/tests/wave_sandbox/` (convención `*_sandbox`, F6); nada que arreglar, solo el nombre.
- `events_test`: el chequeo de rendimiento del agujero negro (200 enemigos) comparaba contra un presupuesto fijo (16 ms), inestable en una CPU compartida. Se probó comparar contra una línea base medida en la misma corrida (sin el pozo), pero bajo carga real la CPU compartida varía más que el costo real del pozo y sigue fallando (hasta 15x). Quedó en un techo absoluto generoso (150 ms, mejor de 3 tramos) que una máquina tranquila nunca roza (~8-11 ms) pero que sí atraparía una regresión real (ej. O(n²)).
- `enemy_variants_test`: la carga de 200 enemigos nuevos ya comparaba contra una línea base del mismo lote, pero un solo frame con una pausa transitoria podía sesgar la razón. Ahora toma el mejor de 3 tramos por medición y el margen pasó de 2x a 4x+8ms.
- `run_smoke_test`: estable en 5/5 corridas; no se tocó.
- `map/workshop_test`: reescrito para el flujo de portales (#86): `RouteDirector.portals[0].node` en vez de `MapScreen.get_view().available[0]`, y `director.choose(node)` en vez de `screen.choose(node)`. El piso 1 ya no se elige (stage start): se fuerza `RunMap.auto_pick` + `Engine.time_scale = 10.0` para jugarlo rápido, igual que `run_smoke_test`, y se corrigieron los pisos esperados (+1, porque el piso 1 ya no es la primera elección).
- `main_menu_test`: "Jugar" ahora abre la selección de nave (no el piso directo); el paso final espera `ShipSelect` y pulsa la primera nave desbloqueada. Además, el paso de depuración (botones +100 oro / oleada) podía dejar morir a la nave por defecto a 10x velocidad antes de pulsar "oleada": ahora sube su vida a 9999 solo para ese paso.

## Tareas pendientes
- [ ] Partir `.gd` grandes sin cambiar comportamiento (tras la migración a pixel art): `entities/enemies/enemy.gd` (38 KB), `entities/items/item_art/item_icon_designs.gd` (29 KB), `tests/pixel_hd/pixel_hd.gd` (28 KB), `entities/ship_art/ship_designs.gd` (21 KB).
- [ ] Limpiar el índice de memoria (solo punteros; ya está bien).
- [ ] `decisions/decision_events_test` y `items/economy_items_test`: encontradas inestables en una corrida completa de las 46 pruebas `-s` (fuera del alcance de este barrido). `decision_events_test` falló 1/10 veces en "altar: costs 1 max hull"; `economy_items_test` falló 3/4 veces en "Radiación: enemies lose health over time" (ventana de `_seconds(0.15)` demasiado ajustada para el intervalo de 0.1 s del tick bajo carga). Revisar en el próximo barrido.

## Sin uso
No se encontraron archivos de `game/` (fuera de `tests/` y `ui/debug/`) sin ninguna referencia.
