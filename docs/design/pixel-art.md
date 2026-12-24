# Pixel art hi-bit: plan de migración del juego

Juan decidió (15-12-2026) pasar todo el juego del neón vectorial a pixel art hi-bit, partiendo de la sala de pruebas `game/tests/pixel_hd/` (issue #67).

## Decisiones de Juan
- **Modo 4 de la sala**: las naves giran libremente a resolución completa (no se hornean direcciones).
- **Encuadre «64 px con píxel fino»**: la nave del jugador mide 64 píxeles de sprite y cada píxel de sprite es 1 punto de pantalla en 1080p (2 en 4K). La cámara de la partida está 1,67 veces más cerca que en el neón: se ven 960×540 unidades de mundo en vez de 1600×900.
- **Nave clara**: azul claro y azul algo más oscuro, sin casi negro.
- **Glow solo para efectos**: el pixel art queda nítido; solo brilla lo que tiene color HDR (balas, chispas, motores, explosiones).
- **Fondos sin cuadrícula**: un escenario por etapa, con planetas, nebulosas y estaciones.

## Escala (un solo sitio: `PixelArt`, `game/systems/visual/pixel_art.gd`)
- `TEXEL = 0,5`: unidades de mundo por píxel de sprite.
- `CAMERA_ZOOM = 1600/960`: lo aplica `RunCamera`.
- `BACKDROP_PIXEL = 2`: el fondo va a media resolución (960×540 en 1080p), como en la sala.
- Los sprites salen del radio de colisión de cada nave: no se cambia ninguna caja de golpe. Por eso los enemigos miden entre 46 y 167 px de lienzo (la guía de 32-48 px no casaba con sus radios actuales).

## Cómo se dibujan las naves
- `PixelBaker` (`entities/ship_art/pixel/`): hornea un sprite desde formas (receta de la sala: alturas, luz arriba-izquierda, rampa de color con trama Bayer, líneas de panel, borde neón, contorno oscuro).
- `PixelDesigns`: el jugador es el diseño aprobado en la sala; los demás se convierten solos desde `ShipDesigns` (casco con rampa del color del enemigo, piezas en metal del mismo tono, núcleos como cúpulas de cristal, motores). Un enemigo nuevo con diseño en `ShipDesigns` sale en pixel sin trabajo extra.
- `PixelShipArt`: caché de texturas por diseño, tamaño y color de contorno. Las variantes (Sobrecargado, Kamikaze, Titán) llevan el contorno de su color. Motores y núcleos con estado (cargando, enlazado) se dibujan encima con brillo HDR.
- Al empezar la partida se hornean todas las naves, una por fotograma (≈1 s en total en la nube, menos en un PC).
- Galería: `game/tests/pixel_gallery/pixel_gallery.tscn` (todas las naves a escala de juego; espacio = girar, rueda = zoom).
- Capturas por código: `run_capture.gd` (etapas y piezas de ruta), `boss_capture.gd` (jefes), `event_capture.gd` (eventos).

## Fondos por etapa (`PixelBackdrop`, `systems/visual/pixel_backdrop/`)
Capas con paralaje, de lejos a cerca: nebulosa (shader), estrellas lejanas, cuerpo grande, estación, estrellas cercanas, rocas, polvo.
- Etapa 1 «Cinturón de hielo»: nebulosa azul, planeta de hielo con anillo, asteroides.
- Etapa 2 «Nebulosa magenta»: nubes magenta densas, planeta violeta pequeño, estación vieja, restos a la deriva.
- Etapa 3 «Junto a la estrella»: estrella naranja con corona que ondula, rocas ardientes.
Las rocas y la estación van atenuadas para que nunca parezcan enemigos. La arena ya no dibuja la rejilla, solo su borde.

### Fondos por temática (issues #190, #240 y #244)
En la partida cada arena muestra un fondo de la temática de los enemigos del piso. El cambio ocurre durante el salto por el portal (`WaveSpawner.peek_theme` adelanta la temática) y no vuelven los dos últimos (con menos de 3 fondos, el último). Cada fondo es de **una sola** temática y favorece los escuadrones que le pegan (salen con el triple de peso):

| Temática | Fondo → escuadrones que favorece |
|---|---|
| Criaturas | `hive_planet` → enjambres y larvas · `ocean_world` → sanguijuelas y erizos |
| Piratas | `split_moon` → minas y barriles · `far_belt` → chatarreros y minas · `raided_planet` → abordaje, cañonero, bombarderos · `ice_belt` → corsarios y chatarreros |
| Derrelictos | `ship_graveyard` → rescatadores y ensambladores · `broken_station` → boyas y misiles · `dead_city` → torretas · `dyson_sphere` → torreta espiral y ensambladores |
| Orden | `star_gate` → custodio y centurión · `order_fleet` → centurión y patrulla · `shielded_world` → escudero y baluarte · `imperial_route` → patrulla y francotiradores · `imperial_route_violet` → inquisidor y patrulla |
| Nebulosa | `pulsar` → astro anillado, interferidor, cometas · `spiral_galaxy` → agujero vivo, succionador, veleros · `magenta_nebula` → anémonas, fantasmas, geodas |
| Culto | `eclipse` → acólitos y velados · `menhirs` → monolito y acólitos · `void_rift` → parpadeadores y velados · `crumbling_world` → kamikazes y monolito |
| Máquinas | `circuit_world` → trazadores, vallas, nodo · `assembly_cube` → drones, nodo, barredor · `solar_swarm` → satélites, antena, viga láser |
| Titanes | `volcanic_world` → acorazado y arca · `ring_world` → mantas y dreadnought · `star_side` → torreta de dispersión, imán, guardianes |
| Consorcio Minero | `quarry_moon` → frente de cantera y vagonetas · `cut_asteroid` → acarreadoras y dinamiteros |
| Circo Errante | `ferris_wheel` → globos y acróbatas · `tent_moon` → malabaristas y carpa |
| Relojeros | `armillary` → péndulos y relojes de arena · `dial_world` → segunderos y Gran Esfera |
| Corte del Eclipse | `black_crown` → heraldo y umbra · `obsidian_palace` → pajes y duelistas |
| La Señal | `antenna_moon` → repetidoras · `broken_image` → ecos, desfases y espejos |

- `ice_belt`, `magenta_nebula` y `star_side` son los escenarios por código de las etapas 1, 2 y 3 (arriba).
- Los pisos de jefe usan la temática del jefe (`BossData.theme`); el Doble Espejo, la que toque.
- Reparto: `PLACES` en `backdrop_picker.gd`. Capas y paralaje: `backdrop_scenes.gd`, generado con `tools/backdrops/export_backdrops.py` a partir de `scenes.py` y `faction_scenes.py` (facciones nuevas).

## Fases
1. **Base, naves y fondos** (issue #80, primer PR): escala, horneado, jugador, 24 enemigos y variantes, fondos de las 3 etapas, glow solo en HDR.
2. **Jefes y piezas del mundo** (hecho, segundo PR):
   - Sanguijuela madre (cuerpo y cola) y Fortaleza (base hexagonal y cañón de cada torreta y del núcleo) como sprites horneados con `PixelShipArt.get_custom`. Al golpearlos destellan en blanco y al cargar brillan (tinte por encima de 1).
   - Balas: el rayo del jugador y el orbe enemigo son sprites teñidos por encima de 1, así siguen brillando.
   - Chatarra (trozo de placa dorada), baliza (plataforma octogonal con lámpara) y portal (aro de metal con remolino).
   - Rocas del campo de asteroides y meteoritos: shader `PixelRock` (sombreado con trama, cráteres, borde iluminado y contorno), sin texturas, para cualquier tamaño.
   - Naves de eventos: fugitivo, mercader y nave en apuros (`PixelDesigns.simple_ship`).
   - Siguen como efectos con brillo: avisos, rayos, tormentas, agujero negro, zonas de baliza.
   - Los objetos del suelo (hologramas con icono) pasan a la fase 3 junto con los iconos.
3. **Iconos e interfaz**: iconos de objetos a 32 px (también en los hologramas del suelo) y fuente pixel para el HUD. Va después del lote de cartas y objetos (issues 71-75) para no pisarlo.
   - Hecho: `ItemIcon` hornea cada diseño vectorial de `ItemIconDesigns` en una cuadrícula de hasta 32×32 texeles (sin suavizado): cuerpos con la rampa del color del objeto (borde iluminado arriba a la izquierda, sombra abajo a la derecha, centro con tramado), partes brillantes casi blancas y un contorno oscuro. Se cachea por diseño, tamaño y color. En la arena el icono sale un poco por encima de 1 para que brille como holograma.
   - Marcos de rareza y hologramas del suelo: mismas formas, sin bordes suavizados.
   - HUD: fuente pixel Jersey 10 (OFL) en `NeonUi.hud_theme()` y en los textos dibujados del HUD y las cartas. Es una copia con la escala retocada para que los tamaños actuales se lean igual (`assets/fonts/jersey_10/README.md`). Barras y paneles del HUD con esquinas rectas.
Las fases 2 y 3 pueden ir en hilos paralelos; cada una se junta en una rama de integración con un solo PR para Juan.

## Pendiente de probar jugando
- Con la cámara más cerca se ve menos espacio: los francotiradores (alcance 1100) disparan desde fuera de pantalla, y los avisos de borde cobran más importancia. Si se nota, se ajustan alcances o el adelanto de la cámara.
- Los números de daño y otros textos del mundo salen 1,67 veces más grandes.
