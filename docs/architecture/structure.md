# Estructura

| Pieza | Dónde vive | Dueño |
| --- | --- | --- |
| Flujo del juego (pantallas, pausa) | `game/autoload/game.gd` | Arquitectura |
| Estado y guardado | `game/autoload/game_state.gd`, `game/systems/` | Arquitectura |
| Entidades | `game/entities/` | Gameplay |
| Niveles | `game/levels/` | Gameplay |
| Interfaz | `game/ui/` | Interfaz (por ahora Gameplay) |
| Datos de balance | `game/data/` | Diseño |
| Arte y sonido | `game/assets/` | Arte (por ahora Gameplay, con formas simples) |
