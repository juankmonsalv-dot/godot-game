# Contratos: Cartas y recompensa

Índice y reglas: [README.md](README.md).

## Cartas (`game/systems/cards/`)
- `CardHand`: `start_floor()`, `end_floor()`, `play_slot(slot: int) -> bool`, `add_card_to_collection(card: CardData)`; `auto_start` en falso si otra pieza decide cuándo empieza el piso.
- Señales: `hand_changed(hand)`, `energy_changed(energy, max_energy)`, `card_played(card, slot)`, `card_rejected(slot, reason)`.
- Las cartas cambian propiedades de la nave con `StatBuffs` y las deshacen al caducar o al terminar el piso.

## Recompensa (`game/ui/menus/reward/reward_screen.tscn`)
- `show_reward(pool: CardPool, money: int, minerals: int, rng)` → `signal reward_claimed(card: CardData, money: int, minerals: int)` (`card` es `null` si se salta).
- Funciona con el juego en pausa (`process_mode = Always`).
