# Estilo visual neón

> **Estado (2026-12-20):** histórico. Las naves y los enemigos ya son pixel art (ver `pixel-art.md`; sprites de enemigos en `game/assets/textures/enemies/`). Lo que sigue vale solo para el brillo (NeonGlow) y los efectos que aún usan el look neón.

Todo el look neón sale de código y shaders: no hay imágenes. Este documento dice dónde vive cada pieza y cómo cambiarla.

## Paleta (un solo sitio)
- Datos: `game/data/visual/neon_palette.tres` (se edita en el inspector, sin código).
- Script: `NeonPalette` (`game/systems/visual/neon_palette.gd`). Se lee con `NeonPalette.current()`.
- Colores base: `primary` (cian, lo del jugador), `secondary` (magenta), `accent` (dorado: dinero, chatarra), `danger` (rojo: daño), `heal` (verde), `background`, `panel`, `text`, `text_dim`.
- Etapas: `stages` (1-3), cada una un `NeonStageColors` con color de la rejilla, del borde, dos colores de nebulosa, su intensidad y el tinte de las estrellas.
  - Etapa 1 «Cinturón exterior»: azul y cian.
  - Etapa 2 «Zona de guerra»: magenta y violeta.
  - Etapa 3 «Núcleo»: naranja y rojo.
- Al empezar cada piso, la rejilla y la nebulosa pasan suavemente a los colores de su etapa (`WaveData.stage`).

## Brillo (glow)
- `NeonGlow` (`WorldEnvironment`) activa HDR 2D y el bloom. Está en la partida y en el menú principal.
- Regla para dibujar: **relleno oscuro + línea brillante**. Un color normal (0-1) apenas brilla; un color por encima de 1 brilla mucho. `palette.glow(color)` multiplica el color por `glow_energy` (2,2).
- Solo brilla el mundo (capa 0). El HUD va en capas superiores y no brilla, así el texto se lee bien.
- Intensidad y umbral en la paleta (`glow_intensity`, `glow_threshold`).

## Efectos y sensación de impacto (`NeonFx`, nodo `Fx` de `run.tscn`)
- Explosión al morir cada enemigo, del color de su tipo y del tamaño de su radio: chispas, onda expansiva, destello y una onda en la rejilla.
- Chispas al impactar una bala (en enemigos y en paredes) y destello en el cañón al disparar.
- Estela del motor de la nave cuando se mueve.
- Números de daño sobre el enemigo; los golpes seguidos al mismo enemigo se suman en un solo número.
- Destello blanco del enemigo al recibir daño.
- Temblor de cámara: suave al matar, más fuerte con enemigos grandes, al recibir daño y al vencer a un jefe.
- Hit-stop (pausa mínima): 35 ms al matar enemigos grandes, 70 ms al recibir daño, 250 ms al vencer a un jefe.
- Pantalla con borde rojo al recibir daño, y borde rojo que late con poca vida (25 % o menos).
- Se pueden apagar por separado en el inspector del nodo `Fx`: temblor, hit-stop, números, estela.
- Rendimiento: las partículas son un grupo fijo de `GPUParticles2D` que se reutilizan; ondas, destellos y números viven en arrays y los dibuja un solo nodo. Nada crea nodos durante la partida.

## Fondo
- La partida usa `PixelBackdrop` (pixel art, un escenario por etapa): ver `docs/design/pixel-art.md`.
- `SpaceBackground` (estrellas y nebulosa neón) queda para escenas que siguen en neón.
- `NeonGrid`: borde de la arena (shader). En la partida la rejilla está apagada (`show_lines = false`); las explosiones ya no la deforman a la vista.

## Interfaz
- `NeonUi` (`game/ui/neon_ui.gd`): tema del HUD desde la paleta (texto con contorno, barra de energía neón), marco de cada carta del color de su tipo y animaciones de entrada (`pop_in`, `stagger_in`).
- Los menús siguen usando `game/ui/menus/neon_theme.tres`; el menú principal, la pausa y la recompensa animan sus botones al aparecer.

## Probar
`game/tests/neon_sandbox/neon_sandbox.tscn` (F6): 1/2/3 cambian de etapa, Espacio destruye todos los enemigos, X explosión en el ratón, H daña la nave, G enciende y apaga el glow.
