# Contratos: Partida

Índice y reglas: [README.md](README.md).

## Partida (`game/levels/run/run.tscn`, la abre «Jugar»)
Orden de un piso: cartel «Piso N» (1,5 s) → `CardHand.start_floor()` + `WaveSpawner.start_wave()` → `wave_cleared` → `CardHand.end_floor()`, pausa y recompensa → `GameState.add_loot()` + `advance_floor()` → `ItemOffer.offer()` de 2 objetos como cartas a pantalla grande (en pausa) → el jugador hace clic en una → siguiente piso. Si no quedan objetos por ofrecer, se pasa directo al siguiente piso. Los pisos se repiten en bucle cuando se acaba la lista. Si la nave muere: pantalla de fin y Enter (o Esc) vuelve al menú principal.
Pausa: `PauseMenu` (`game/ui/menus/pause/pause_menu.tscn`, nodo `PauseMenu` en `run.tscn`). Esc la abre y la cierra: Continuar, Opciones, Menú principal. `open()`, `close()`, `is_open`, `enabled` (la partida la apaga al morir) → señales `opened()`, `closed()`. Al cerrar deja la pausa como la encontró (la recompensa también pausa).
Dinero por piso: 10 + 5 × piso; minerales: 2 + piso.
Pisos de jefe (`WaveData.boss`): el cartel dice «Piso N / Jefe: nombre»; al vencerlo, dinero y minerales ×2 (`boss_loot_multiplier`) y la oferta trae 3 objetos, uno raro si queda alguno.
