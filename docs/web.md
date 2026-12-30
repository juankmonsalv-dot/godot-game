# Versión web (HTML5) — issue #127

El juego se exporta a Web con Godot 4.3 y se puede jugar en el navegador del PC, del celular o de una tablet.

## Cómo se publica
- `.github/workflows/web.yml` exporta el juego en cada push a `main` (y a mano desde la pestaña *Actions → Web build → Run workflow*).
- Cada ejecución guarda la build como artefacto descargable `web-build` (14 días).
- Si GitHub Pages está disponible, la publica en `https://juankmonsalv-dot.github.io/godot-game/`.
  - Pages en un repo **privado** necesita plan de pago (GitHub Pro). Con repo público es gratis.
  - Para activarlo: *Settings → Pages → Source: GitHub Actions*. Si el repo sigue privado (con Pro), crear además la variable de repositorio `PAGES_ENABLED = true`.
  - Ojo: la página publicada es pública aunque el repo sea privado.

## Exportar a mano
1. Tener las plantillas de exportación de Godot 4.3 (solo hacen falta las `web_nothreads_*`).
2. `mkdir -p build/web && godot --headless --path game --export-release Web`
3. Servir la carpeta: `cd build/web && python3 -m http.server 8000` y abrir `http://localhost:8000`.
   (Abrir `index.html` como archivo no funciona: hace falta un servidor.)

El preset está en `game/export_presets.cfg` (sin hilos, así no necesita cabeceras COOP/COEP y sirve en cualquier hosting).

## Instalable y sin conexión (issue #230)
`tools/web/make_pwa.py build/web` (lo ejecuta `web.yml` tras exportar) convierte la build en una PWA: manifiesto, iconos, `pwa.js` y `sw.js`.
- La primera visita guarda todos los archivos (~52 MB); desde entonces abre sin conexión, instalada o en el navegador.
- Se sirve siempre la copia guardada. La versión nueva se descarga detrás (solo los archivos que cambiaron): si está lista en el primer minuto sale el botón «Nueva versión lista»; si no, se aplica sola en la siguiente apertura.
- Para descartar la caché al depurar: DevTools → Application → Service workers → *Update on reload*.
- Para tocar textos o reglas: `tools/web/pwa/`. No usar la opción PWA de Godot (`progressive_web_app/enabled`): chocarían los dos service workers.

## Controles táctiles
`game/ui/touch_controls/` aparece solo en pantallas táctiles, dentro de la partida:
- Mitad izquierda: stick flotante para moverse.
- Mitad derecha: stick flotante para apuntar; dispara mientras lo mantienes.
- Cartas: se tocan directamente para usarlas (al soltar el dedo). Si el dedo cae en una carta y se desliza, cuenta como stick y la carta no se gasta. En celular no se muestra la tecla (Q, E, R) en la carta.
- Botón a la derecha: `II` (pausa).
- Botón grande abajo a la derecha: habilidad de la nave (en teclado, Espacio). Cada nave tiene el suyo, como un mando de su cabina: encendido cuando está lista; apagado, con los segundos y llenándose de abajo arriba, mientras recarga; no aparece si la nave no tiene habilidad. Los dibujos salen de `tools/ability_buttons/export_ability_buttons.py` (uno por id de habilidad); sin dibujo se ve un círculo del color de la habilidad.
- En los menús (juego en pausa) se toca normal, como con el ratón.
- Al primer toque pide pantalla completa y bloquea en horizontal (Android; en iPhone Safari no existe pantalla completa).

## Botón de pantalla completa
Un botón pequeño arriba, a la derecha (entre el logo y las misiones en el menú; entre los avisos y el minimapa en la partida), está siempre visible: carga, menús, partida, pausa y resumen.
- Lo dibuja la página (`#fs-btn` en `html/head_include` de `game/export_presets.cfg`), no Godot: así recibe el toque sin pasar por los sticks ni disparar.
- Si el navegador no permite pantalla completa (Safari en iPhone), no aparece.
- En web se oculta el interruptor *Pantalla completa* de Opciones: Godot solo ve su propio canvas y no la página entera.
- Una pantalla nueva debe dejar libre esa zona (74 % del ancho, primeros 30 px).

## Limitaciones conocidas
- **Renderizador**: en web Godot usa *Compatibility* (WebGL 2), no Forward+. El brillo (glow) HDR se ve más suave o no aparece; el resto se ve igual.
- **Descarga**: ~47 MB (35 MB del motor + 12 MB del juego); cada canción (~0,7 MB) se baja aparte la primera vez que suena. La primera carga en datos móviles tarda; luego queda en caché.
- **Audio**: los sonidos son WAV pregenerados. En la web los toca el navegador (`WebSfx`), que solo entiende QOA (`compress/mode=2` en su `.import`) y WAV de 16 bits: un sonido nuevo debe llevar QOA. El navegador solo deja sonar después del primer toque o clic.
- **Buses de audio** (issue #220): se crean con `AudioServer.bus_count`, nunca con `add_bus()`. En la web de Godot 4.3, `add_bus()` sin posición coloca el bus antes de Master en la lista del navegador, el enrutado queda en ciclo y todo el juego se queda mudo, aunque los sonidos figuren como reproducidos. Para comprobar audio en la web hay que medir la señal de salida (un `AnalyserNode` antes de `destination`), no contar reproducciones. Los efectos de bus (limitador, filtro de la pausa) no actúan en la web.
- **Texto pequeño en celular**: la interfaz está pensada para 1600×900; en un teléfono horizontal se lee pero es chica.
- **Rendimiento**: en celulares de gama baja puede bajar de 60 FPS en pisos con muchas balas. Si pasa, la primera palanca es reducir partículas/glow cuando `OS.has_feature("web")`.
- Godot imprime un error inofensivo (`!is_inside_tree()` en `can_process`) al tocar *Jugar* en pantallas táctiles; no afecta la partida.

## Rendimiento en celular (PR de seguimiento)
- `display/window/dpi/allow_hidpi.web=false`: en web se dibuja a la resolución CSS, no a la física (un celular con densidad 3 pinta 9 veces menos píxeles). El texto se ve algo más borroso.
- `NeonGlow` no activa el glow en web (`OS.has_feature("web")`).
- Medido en Chromium por software (celular horizontal, densidad 3): de 2,6 a 25,8 FPS.

## Modo ligero solo en celular
En celulares y tablets (Android, iPhone, iPad) la página activa un **modo ligero**; en PC no cambia nada.
- **Resolución adaptativa**: el script de cabecera (`html/head_include` del preset) dibuja el canvas a **720 px en el lado corto** (nunca más que la densidad real de la pantalla) y lo estira a la pantalla. Antes se dibujaba al 75 % del tamaño CSS (~290 px de alto en un teléfono con densidad 3) y por eso se veía borroso.
  `WebPerformance` (`game/systems/visual/web_performance.gd`) mide los FPS cada 2 s; si dos muestras seguidas quedan por debajo de 45 baja un escalón (720 → 540 → 400 → el 75 % de antes). Si bajar no sube los FPS al menos un 10 % (p. ej. un iPhone en ahorro de batería, limitado a 30), deshace el paso y se detiene. Tras 12 s fluidos (57 FPS o más) vuelve a subir un escalón; si no aguanta, baja otra vez y espera el doble antes de reintentar. Si cambias de pantalla antes de saber si una bajada sirvió, la bajada se deshace (issue #238): antes se quedaba, y un celular limitado a 30 FPS perdía un escalón por pantalla hasta verse deformado (255 px de alto) sin recuperarse. La entrada táctil sigue cayendo en su sitio.
- **Mitad de partículas**: `NeonFx` usa la mitad de emisores, partículas, anillos y destellos; las ilustraciones de decisión, la mitad de partículas. (Hasta este PR no se activaba: `JavaScriptBridge.eval` devuelve los booleanos como enteros y la comparación fallaba en silencio.)
- **Glow**: ya estaba apagado en toda la web (WebGL 2 no tiene HDR 2D).
- Todo pasa por `PerformanceProfile` (`game/systems/visual/performance_profile.gd`).

## Arranque de la partida en web
`WebPerformance` (solo en web, PC y celular) quita el trabón al tocar *Jugar*:
- Medio segundo después de abrir el menú carga `run.tscn` y la selección de nave, y hornea el pixel art de todas las naves (una por cuadro). Medido en el navegador: ~0,45 s de carga + ~2,2 s de horneado que antes caían al empezar la partida.
- Los primeros cuadros de la partida (compilación de shaders, subida de texturas) quedan detrás de la pantalla de carga de la partida (ver abajo).

### La partida se volvía lenta piso a piso (issue #218)
Cada salto por portal dejaba vivo un portal de salida que se redibujaba en cada cuadro. Ojo en GDScript: una lambda recibe una **copia** de las variables locales; asignar una dentro no cambia la de fuera (usar un array o una propiedad). Además, los portales solo se redibujan cuando están en pantalla y cada capa se pinta con pocas llamadas.
Al medir con el piloto automático, no ocultar `RouteDirector`: tapa justo este tipo de costo.

### El fondo era lo más caro (issue #224)
La nebulosa (`nebula.gdshader`) calcula 15 octavas de ruido por píxel y se pintaba entera en cada cuadro. En web y en modo ligero, `PixelBackdrop` la pinta una vez en una textura con 128 px de margen y la desliza con la cámara; solo se repinta al salir del margen o al cambiar de colores (salto por portal). En PC nativo sigue igual.
Medido en Chromium por software (sin GPU), oleada cargada a 1600×720: de unos 175 a unos 110 ms por cuadro. En un celular real las cifras serán otras: comprobar con `?fps=1`.
Para dibujar muchos círculos pequeños usar `NeonFxTextures.draw_disc`, que los agrupa en una sola llamada; `draw_circle` hace una por círculo.

### Ciclo de optimización del 25 de diciembre (issue #269)
Medido en Chromium por software, oleada cargada con 28 objetos en modo ligero a 1600×720: de unos 100 a unos 65 ms por cuadro, y de unas 600 a unas 140 llamadas de dibujo. En un celular real las cifras serán otras.
- **Fondo en modo ligero**: se compone con el encuadre de PC (540 filas) pero se pinta con 360, sea cual sea la resolución del canvas. Antes el celular lo pintaba entero y la PC a la mitad.
- **Tira de objetos** (`ItemStrip`): cada icono son ~17 llamadas de dibujo. En web y en modo ligero la tira terminada se guarda como imagen y solo se repinta al cambiar.
- **Música** (`WebMusic`, `game/systems/audio/web_music.gd`): las canciones no van en el `.pck`; `web.yml` las publica en `music/` y el navegador las baja, las descomprime en su propio hilo y las reproduce. Con Godot, cada canción congelaba el juego 0,1-0,2 s en PC. Al exportar a mano hay que copiar `game/assets/audio/music/*.ogg` a `music/` junto al `index.html`; si faltan, no hay música y el juego sigue.
  - Jefes: una canción por fase. Al aparecer el jefe se bajan las tres, y el cambio se programa en el reloj del navegador para caer justo al final del compás.
- **Primer disparo y primera muerte**: `NeonFx.warm_up()` enseña todos los efectos una vez, casi transparentes, detrás de la pantalla de carga.
- **Pruebas fuera del paquete**: `exclude_filter` del preset Web lista las carpetas de `tests/` menos `test_launch` (la usa el botón Test). Una carpeta de pruebas nueva se añade ahí.
- **Efectos de sonido** (`WebSfx`, `game/systems/audio/web_sfx.gd`, issue #284): los toca el navegador. En web, Godot 4.3 no libera lo que crea en cada sonido (~11 KB: el nodo se queda en `AudioServer.playback_list` con su búfer QOA). Medido con dos partidas automáticas en Chromium: a los 7 minutos el juego ocupaba 173 MB sin el arreglo (7.900 sonidos) y 100 MB con él (8.400), partiendo ambas de 76 MB. Una partida de 35 pisos con el Enjambre pide unos 14.000 sonidos.
  - Godot 4.4.1 y 4.8 ya no tienen la fuga (medido): al subir de versión se pueden quitar `WebSfx` y su rama en `Audio._create_*_voice()`.
  - Los bucles (`start_loop`) siguen en Godot: pierden ~4 KB por arranque y son decenas por partida.
  - Trampa al medir: Chromium necesita `--autoplay-policy=no-user-gesture-required`; con el audio dormido todo parece tener fuga.

### Medir antes y después
Añadir parámetros a la URL del juego:
- `?fps=1` muestra un contador (FPS medio, peor cuadro y modo) también en la partida normal.
- `?light=0` apaga el modo ligero en el celular (para comparar); `?light=1` lo fuerza en el PC.
- `?scale=0.5` fija la resolución del modo ligero (desde 0.4 hasta la densidad de la pantalla, p. ej. `?scale=2`) y apaga la adaptativa.
- El contador muestra la altura real del canvas, p. ej. `ligero 720p (211 %)`.
Ejemplo: `.../index.html?fps=1&light=0` y luego `...?fps=1`. En modo Test, la pestaña de estadísticas (F11) también dice si el modo ligero está activo.

## Pantallas de carga (issue #141)
- **Apertura de la página (solo web)**: el script de cabecera (`html/head_include` del preset) cambia el logo y la barra de Godot por una pantalla en pixel art: nave, "PROYECTO OLEADA", barra por bloques con % y MB descargados, "Arrancando el motor..." al terminar la descarga y una pista que cambia cada 4 s. Las pistas de la web son una copia corta de `game/ui/loading/loading_tips.gd`.
- **Al tocar Jugar (todas las plataformas)**: `LoadingScreen` (`game/ui/loading/`) muestra la nave elegida, la barra y una pista mientras carga `run.tscn` y hornea el pixel art de las naves; cambia de escena detrás y se desvanece tras 4 cuadros. No espera nada artificial: en web, con todo precargado en el menú, es casi instantánea.
- **Viaje por portal (todas las plataformas)**: `TravelOverlay` cubre el túnel entre arenas (piso que viene, destino o "Destino desconocido", pista) y dura exactamente `RouteDirector.tunnel_time`. Se apaga con `RouteDirector.travel_screen = false`.
