# Contratos

Acuerdos entre piezas: señales, autoloads, grupos y métodos públicos que otras piezas pueden usar. Solo Arquitectura edita estos archivos. Si una pieza necesita algo de otra, lo pide en su issue.

**Lee solo los archivos de los sistemas que toca tu issue.** Cada archivo es independiente.

| Archivo | Qué cubre |
|---|---|
| [core.md](core.md) | Autoloads `Game`, `Settings`, `GameState`; menú principal; acciones de control; capas físicas |
| [player.md](player.md) | Nave `Player`, balas del jugador, cualquier cosa que reciba daño |
| [waves.md](waves.md) | Oleadas (`game/systems/waves/`) y jefes (`game/entities/bosses/`) |
| [ships.md](ships.md) | Naves jugables (`game/systems/ships/`): datos, habilidad, selección |
| [cards.md](cards.md) | Cartas y pantalla de recompensa |
| [items.md](items.md) | Objetos, chatarra y efectos de piso |
| [run.md](run.md) | Partida (`game/levels/run/run.tscn`) |
| [events.md](events.md) | Eventos de piso, de objetivos y encuentros |
| [visual.md](visual.md) | Visual neón (`game/systems/visual/`) |
| [audio.md](audio.md) | Autoload `Audio` |
| [meta.md](meta.md) | Autoload `Profile` (progreso permanente), milestones y `RunTracker` |
| [secret_stage.md](secret_stage.md) | Etapa 4 secreta: fragmentos, grieta, mapa y fondo propios |
| [debug.md](debug.md) | Panel de depuración (`game/ui/debug/`) |

Sin contrato escrito todavía: mapa de ruta, tienda, misiones, decisiones narrativas, pixel art. Quien los toque, que los describa en un archivo nuevo aquí (lo revisa Arquitectura) y añada una fila a esta tabla.

Regla: cualquier cambio de contrato se anota en el archivo de su sistema en el mismo PR.
