# Mantenimiento del repo

Barrido cada 10 PR fusionados. Este documento lista el estado y las tareas pendientes.

## Barrido 1 (2026-12-16)
Pruebas: 41 pruebas `*_test.gd`; Godot 4.3 headless, importación sin errores ni avisos.

| Prueba | Estado | Causa / nota |
|---|---|---|
| `cards_test`, `wave_test` | No son pruebas `-s`: son escenas manuales (F6). | Se ejecutan con `.tscn`; no deben contarse como fallos. |
| `map/workshop_test` | Rota | `screen.get_view().available[0]` falla: desde #86 la ruta usa portales en la pared (`choose_portal`) y el mapa ya no abre `MapScreen` con nodos. Hay que reescribir `_test_run_flow` para elegir por portal. |
| Resto (38) | OK | |

## Barrido 2 (2026-12-19)
Pruebas de muestra tras los cambios (wave_items_test, attack_items_test, items_test, audio_test, gameplay_basics_test): OK. Godot 4.3 headless, importación sin errores (segunda pasada, la primera regenera caché de fuentes).

- Eliminados 10 archivos `.uid` sueltos bajo `game/systems/items/effects/` y `game/tests/items/` (quedaron de una edición con Godot 4.5 en vez de 4.3) y `tools/audio/__pycache__/` (caché de Python versionada por error).
- `.gitignore`: se agregó `*.uid` y `__pycache__/`/`*.pyc` para que no vuelvan a colarse.
- Índice de memoria del proyecto (`MEMORY.md`): revisado, solo tiene punteros de una línea por tema; no hace falta tocarlo.

## Barrido 3 (2026-12-19): pruebas inestables
- `cards_test` y `wave_test` renombrados a `game/tests/cards_sandbox/` y `game/tests/wave_sandbox/` (convención `*_sandbox`, F6); nada que arreglar, solo el nombre.
- `events_test`: el chequeo de rendimiento del agujero negro (200 enemigos) comparaba contra un presupuesto fijo (16 ms), inestable en una CPU compartida. Se probó comparar contra una línea base medida en la misma corrida (sin el pozo), pero bajo carga real la CPU compartida varía más que el costo real del pozo y sigue fallando (hasta 15x). Quedó en un techo absoluto generoso (150 ms, mejor de 3 tramos) que una máquina tranquila nunca roza (~8-11 ms) pero que sí atraparía una regresión real (ej. O(n²)).
- `enemy_variants_test`: la carga de 200 enemigos nuevos ya comparaba contra una línea base del mismo lote, pero un solo frame con una pausa transitoria podía sesgar la razón. Ahora toma el mejor de 3 tramos por medición y el margen pasó de 2x a 4x+8ms.
- `run_smoke_test`: estable en 5/5 corridas; no se tocó.
- `map/workshop_test`: reescrito para el flujo de portales (#86): `RouteDirector.portals[0].node` en vez de `MapScreen.get_view().available[0]`, y `director.choose(node)` en vez de `screen.choose(node)`. El piso 1 ya no se elige (stage start): se fuerza `RunMap.auto_pick` + `Engine.time_scale = 10.0` para jugarlo rápido, igual que `run_smoke_test`, y se corrigieron los pisos esperados (+1, porque el piso 1 ya no es la primera elección).
- `main_menu_test`: "Jugar" ahora abre la selección de nave (no el piso directo); el paso final espera `ShipSelect` y pulsa la primera nave desbloqueada. Además, el paso de depuración (botones +100 oro / oleada) podía dejar morir a la nave por defecto a 10x velocidad antes de pulsar "oleada": ahora sube su vida a 9999 solo para ese paso.

## Barrido 4 (2026-12-20): archivos sin uso
- `game/`: revisados los 1.125 archivos versionados (escenas, scripts, `.tres`, 263 PNG/audio). Todos tienen referencia directa o se cargan por carpeta/id (`ThemeCatalog`, `EnemySprites`, `Sfx.play_variant_at`). Los PNG de enemigos del PR 181 coinciden uno a uno con `data/enemies/` (más `sniper_pirates`). No hay `.uid` versionados.
- Eliminado `docs/design/.gitkeep` (la carpeta ya tiene documentos).
- `docs/design/visual.md` y `ship-styles.md`: marcados como históricos (neón → pixel art).
- Fuera del repo: se borraron las capturas de revisión de project-files y 17 artefactos obsoletos. Las 99 ramas remotas ya fusionadas quedan pendientes de borrar a mano (el proxy de los agentes no permite borrar ramas).
- Hallazgo (issue aparte): la pantalla de carga y `web_performance` aún hornean los diseños vectoriales viejos de los enemigos, y el Codex los muestra en vez del sprite PNG.

## Tareas pendientes
- [ ] Partir `docs/design/items.md` por catálogo y `*_designs.gd` por grupo (baja prioridad). `enemy.gd`, `wave_spawner.gd` y `run.gd` ya se partieron en el PR 126.
- [ ] `decisions/decision_events_test` y `items/economy_items_test`: encontradas inestables en una corrida completa de las 46 pruebas `-s` (fuera del alcance de este barrido). `decision_events_test` falló 1/10 veces en "altar: costs 1 max hull"; `economy_items_test` falló 3/4 veces en "Radiación: enemies lose health over time" (ventana de `_seconds(0.15)` demasiado ajustada para el intervalo de 0.1 s del tick bajo carga). Revisar en el próximo barrido.

## Sin uso
No se encontraron archivos de `game/` (fuera de `tests/` y `ui/debug/`) sin ninguna referencia. `game/tests/` usa un mecanismo dinámico (`test_launch.tres` apunta a la escena/test activo), así que varios scripts sin `.tscn` propio son sandboxes manuales vigentes, no código muerto; no se tocaron.
