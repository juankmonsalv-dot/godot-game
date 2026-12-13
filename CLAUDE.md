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
- `game/project.godot`, `game/autoload/` y `docs/architecture/contracts.md` son de **Arquitectura**.
- Las piezas se comunican por señales y autoloads descritos en `docs/architecture/contracts.md`.
- Cada PR dice cómo probarlo (escena a abrir, tecla a pulsar, qué debe pasar).

## Estructura de `game/`
- Se agrupa **por pieza**: escena (`.tscn`), script (`.gd`) y recursos de una pieza viven juntos.
  Ejemplo: `game/entities/player/player.tscn` + `player.gd`.
- `autoload/` scripts globales · `systems/` reglas sin escena · `entities/` jugador, enemigos, objetos
- `levels/` niveles · `ui/` HUD y menús · `data/` recursos `.tres` de balance
- `assets/` arte y sonido compartidos: `textures/`, `audio/`, `fonts/` · `tests/` pruebas

## Departamentos activos (MVP)
Arquitectura, Gameplay y Diseño. Manuales en `docs/departments/`.
