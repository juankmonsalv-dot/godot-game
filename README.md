# godot-game

Juego en Godot 4 hecho con agentes que trabajan en paralelo. Objetivo actual: un MVP.

## Cómo abrirlo

1. Instala Godot 4.x (versión estándar, GDScript).
2. En el gestor de proyectos de Godot, pulsa **Importar** y elige `game/project.godot`.
3. Pulsa F5: se abre el menú principal. «Jugar» empieza la partida (WASD mover, ratón apuntar, clic izquierdo disparar, mantener = ráfaga, Q/E/R jugar cartas, Esc pausa y menú). Al morir, Enter vuelve al menú. «Test» abre la escena de `game/tests/test_launch/test_launch.tres` con un panel de depuración (F1 ocultar, F2 +100 oro, F3 pasar oleada, F10 menú).

## Organización

- `docs/` guarda el conocimiento, en español: visión, diseño, arquitectura, decisiones y bitácora.
- `game/` es el proyecto Godot, con código y nombres en inglés.
- El board de tareas son los **Issues** de este repositorio.

Lee `CLAUDE.md` antes de trabajar: son las reglas para todos los agentes.
