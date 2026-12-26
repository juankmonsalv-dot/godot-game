# Contratos: Etapa secreta

Diseño y cifras: `docs/design/secret-stage.md`.

## `SecretSignal` (`game/systems/secret_stage/secret_signal.gd`, nodo en `run.tscn`)
- `fragments` (0 a 3), `is_complete()`, `is_rift_open`, `get_hint()`, `add_fragment()`; señales `fragment_found(count)` y `rift_opened()`.
- `add_to_boss_offer(choices, stage)` añade el fragmento 1 a la oferta del jefe; `take_choice(item)` devuelve `true` si lo elegido era un fragmento (no va al inventario). `SecretSignal.is_fragment(item)`: ni inventario ni codex.
- `open_rift(floors)` devuelve una lista **nueva** con los pisos secretos al final; la original no se toca.
- Datos: `SecretStageData` (`game/data/secret_stage/secret_stage.tres`).

## En la partida (`run_floor_end.gd`)
- `_try_finish_with_victory(stage)` empieza con `_try_open_rift` (`RunTracker.record_win()`, alarga `floors` y devuelve `false`: la run sigue) y `_try_show_origin_ending` (muestra `OriginEnding`; al cerrarlo vuelve a llamar a `_try_finish_with_victory`).
- `RunTracker.record_true_win()`: estadística `true_wins` y `RunSummary.true_ending`; devuelve `true` la primera vez en el perfil.

## Mapa
- `RunMap.stage_generators` (etapa → `MapGenerator`): reglas propias de una etapa; `get_generator(stage)`.
- `RunMap.entry_text`: si no está vacío, la siguiente etapa empieza por un portal con ese aviso (una vez).
- `MapGenerator.allow_services = false`: ni los objetos añaden tienda o taller.

## Fondo
- `PixelBackdrop.STAGE_SCENES`: etapas con un fondo fijo, sea cual sea la temática. `set_next_stage(stage)`: el siguiente salto por portal llega a esa etapa.
