# Contratos: Partida

Índice y reglas: [README.md](README.md).

## Partida (`game/levels/run/run.tscn`, la abre «Jugar»)
Orden de un piso: cartel «Piso N» (1,5 s) → `CardHand.start_floor()` + `WaveSpawner.start_wave()` → `wave_cleared` → `CardHand.end_floor()`, pausa y recompensa → `GameState.add_loot()` + `advance_floor()` → `ItemOffer.offer()` de 2 objetos como cartas a pantalla grande (en pausa) → el jugador hace clic en una → siguiente piso. Si no quedan objetos por ofrecer, se pasa directo al siguiente piso. Los pisos se repiten en bucle cuando se acaba la lista. Si la nave muere: pantalla de fin y Enter (o Esc) vuelve al menú principal.
Pausa: `PauseMenu` (`game/ui/menus/pause/pause_menu.tscn`, nodo `PauseMenu` en `run.tscn`). Esc la abre y la cierra: Continuar, Opciones, Menú principal. `open()`, `close()`, `is_open`, `enabled` (la partida la apaga al morir) → señales `opened()`, `closed()`. Al cerrar deja la pausa como la encontró (la recompensa también pausa).
Dinero por piso: 10 + 5 × piso; minerales: 2 + piso.
Pisos de jefe (`WaveData.boss`): el cartel dice «Piso N / Jefe: nombre»; al vencerlo, dinero y minerales ×2 (`boss_loot_multiplier`) y la oferta trae 3 objetos, uno raro si queda alguno.

## Ruta al acabar un piso (`game/systems/map/route_director.gd`)
- `choose_portal(nodos, titulo) -> MapNode`: portales al frente (`heading`, dirección del último salto) y a los lados. `choose_wormhole(nodo, etapa) -> MapNode`: `WormholePortal` tras un jefe; `RunMap.choose_next` decide cuál toca (`RunMap.skip_wormhole` lo salta una vez).
- `stops_in_tunnel(nodo)`: decisión, mercader y taller. La nave se queda en `tunnel` (`TunnelRoom`; la arena se oculta y solo pone paredes) hasta el siguiente `choose_portal`. `leave_tunnel()` abre la arena completa ahí mismo si al final toca una oleada.
- `PixelBackdrop.make_next_preview(etapa) -> BackdropPreview`: decide y pinta el fondo del siguiente `travel()`.
- Prueba: `tests/map/portal_travel_test.gd`.

## Pisos sin fin (`game/systems/endless/`, datos `game/data/endless/`)
- Al vencer al jefe final con portales, `_try_finish_with_victory` llama `RunTracker.record_win()` y abre dos portales (`RouteDirector.choose_portal(nodos, titulo)`) con `MapNode.Type.HOME` y `ENDLESS`. HOME → resumen de victoria. ENDLESS → botín del jefe y la run sigue. Sin portales (`RunMap.auto_pick` o escena sin `RouteDirector`) va directo al resumen.
- `EndlessRun` (`run_state._endless`, null hasta seguir): `extend(floors, n)` añade tramos enteros a la lista de pisos, `get_depth(n)` (1 = primer piso tras ganar), `get_theme(n)` (flota de dos facciones, va a `WaveSpawner.forced_theme`), `is_leg_start(n)`, `make_curse_event(n, casco)`. `guest_boss: Callable` da un jefe creado en la partida o null (la run pone `EchoVault.roll_boss`): sale con `guest_boss_chance`.
- `EndlessConfig` (`endless_config.tres`): pisos por tramo (5, el último con jefe), desde qué piso van en pareja (30), crecimiento de vida, daño, velocidad y afijos. La cantidad de naves no crece (`squad_size`).
- Maldiciones: `RunCondition` permanentes en `data/endless/curses/`; se eligen con `DecisionDirector.run_event(evento)` al empezar cada tramo. Una nueva = un `.tres` más en `EndlessConfig.curses`.
- Prueba: `tests/endless/endless_test.gd`. Capturas: `tests/endless/endless_capture.gd`.
