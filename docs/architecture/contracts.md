# Contratos

Acuerdos entre piezas. Solo Arquitectura edita este archivo.

## Autoload `Game` (`game/autoload/game.gd`)
- `func change_screen(screen_name: String) -> void`: cambia a otra pantalla.
- `signal screen_changed(screen_name: String)`: se emite después de cambiar.

## Autoload `GameState` (`game/autoload/game_state.gd`)
- `signal state_reset()`: se emite al empezar una partida nueva.
- `func reset() -> void`: deja el estado como al inicio de una partida.

## Acciones de control (mapa de entrada)
- Pendiente: se definen en el issue de cimientos según el MVP.
