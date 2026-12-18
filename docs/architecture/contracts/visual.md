# Contratos: Visual

Índice y reglas: [README.md](README.md).

## Visual neón (`game/systems/visual/`, ver `docs/design/visual.md`)
- Paleta: `NeonPalette.current()` (datos en `game/data/visual/neon_palette.tres`): `primary`, `secondary`, `accent`, `danger`, `heal`, `background`, `panel`, `text`, `text_dim`, `get_stage(etapa) -> NeonStageColors`, `glow(color, energía)` (color por encima de 1 = brilla). Nadie más define colores neón globales.
- `NeonGlow` (`WorldEnvironment`): HDR 2D + bloom; solo brillan las capas hasta `glow_max_layer` (0 = el mundo).
- `NeonFx` (nodo `Fx` de `run.tscn`; `player`, `spawner`, `camera`). Funciones estáticas que no hacen nada si no hay `NeonFx`: `explosion(punto, color, tamaño)`, `hit(punto, color, dirección)`, `damage_number(origen, cantidad)`, `ring(punto, color, radio)`, `shake(trauma 0-1)`, `hit_stop(segundos)`. Escucha `enemy_died`, `boss_defeated`, `wave_started`, `hp_changed`, `damage_blocked` y `shot_fired`. El temblor usa `Camera2D.offset` (nadie más lo toca); el hit-stop baja `Engine.time_scale` y lo devuelve como estaba.
- `NeonGrid.ripple(punto, fuerza)`, `NeonGrid.set_stage_all(etapa)`: rejilla y borde de la `Arena` (shader). `SpaceBackground` (nodo `Background`, `CanvasLayer` -100): estrellas y nebulosa por etapa.
- `PerformanceProfile` (`game/systems/visual/performance_profile.gd`, estático): modo ligero solo en celular/tablet. `is_light()`, `particle_scale()`, `particles(cantidad, mínimo)`, `render_scale()`, `wants_fps_counter()`, `force_light(bool)` (pruebas). Lo decide el script de cabecera de la página web (`window.__lightMode`); en PC siempre es falso. Quien cree partículas o efectos caros los reduce con `PerformanceProfile.particles()`.
- `WebPerformance` (`game/systems/visual/web_performance.gd`, nodo hijo de `Game` solo en web): precarga la partida y hornea las naves en el menú, cortinilla al empezar la partida y resolución adaptativa en modo ligero (`window.__renderHeight`). `Game` le avisa en cada cambio de pantalla con `on_screen_changed(nombre)`.
- `NeonUi` (`game/ui/neon_ui.gd`): `hud_theme()`, `panel_style()`, `card_style()`, `pop_in()`, `stagger_in()`.
- `Enemy` destella en blanco al recibir daño usando `modulate` (se restablece en `activate`/`_set_active`).
