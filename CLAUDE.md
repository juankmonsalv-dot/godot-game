# Reglas para todos los agentes

## Idioma
- Código, nombres de archivos y carpetas, nodos, señales, funciones, variables y ramas: **inglés**.
- Documentos (`docs/`), issues, PRs y conversación: **español**.

## Tecnología
- Godot 4.x, **GDScript tipado** (`var health: int`, `func move(delta: float) -> void`).
- Nada de C# salvo decisión escrita en `docs/decisions/`.

## Cómo se trabaja
- Nada se hace sin un issue. Un issue = un hilo = una rama = un PR.
- Rama: `issue-<número>-<descripcion-corta>`, creada desde `main` actualizado.
- Toca **solo** los archivos que permite tu issue. Si necesitas otro, pídelo en el issue.
- `game/project.godot`, `game/autoload/` y `docs/architecture/contracts/` son de **Arquitectura**.
- Las piezas se comunican por señales y autoloads descritos en `docs/architecture/contracts/` (lee el `README.md` y solo los archivos de tu sistema).
- Cada PR dice cómo probarlo (escena a abrir, tecla a pulsar, qué debe pasar).

## Ahorro de contexto
Cada turno relee todo lo que ya está en el contexto, así que lo que entra pronto se paga muchas veces.
- Junta comandos independientes en una sola llamada.
- Archivos de más de ~300 líneas: `grep -n` primero y lee solo el rango que necesitas. No releas un archivo recién editado.
- Pruebas y builds con salida corta (solo fallos y resumen); re-ejecuta solo las que fallaron.
- Capturas solo las finales, a escala 1 y recortadas; no abras GIFs para verificar.
- Hilo corto: si el issue pasa de ~60-80 turnos, pártelo y deja una nota de relevo en el issue.
- Para integrar ramas usa `git merge` + pruebas y `git diff --stat`; lee diffs solo si hay conflicto o fallo.
- No abras `game/data/audio/sound_bank.tres` ni `game/tests/pixel_hd/pixel_hd.gd` (enormes): para añadir un sonido, agrega la entrada al final sin leer el resto.
- Los archivos de diseños (`*_designs.gd`: naves, iconos, pixel art) se consultan con `grep -n` por id y se lee solo ese bloque.
- `game/levels/run/run.gd` está partido por fases del piso: `run_state.gd` (exports y estado), `run_floor_start.gd` (inicio del piso, tipos de nodo), `run_floor_end.gd` (fin de oleada, botín, objetos) y `run.gd` (preparación y fin de partida). Abre solo la fase que toques.

## Estructura de `game/`
- Se agrupa **por pieza**: escena (`.tscn`), script (`.gd`) y recursos de una pieza viven juntos.
  Ejemplo: `game/entities/player/player.tscn` + `player.gd`.
- `autoload/` scripts globales · `systems/` reglas sin escena · `entities/` jugador, enemigos, objetos
- `levels/` niveles · `ui/` HUD y menús · `data/` recursos `.tres` de balance
- `assets/` arte y sonido compartidos: `textures/`, `audio/`, `fonts/` · `tests/` pruebas

## Departamentos activos (MVP)
Arquitectura, Gameplay y Diseño. Manuales en `docs/departments/`.
