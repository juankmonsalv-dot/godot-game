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

## Controles táctiles
`game/ui/touch_controls/` aparece solo en pantallas táctiles, dentro de la partida:
- Mitad izquierda: stick flotante para moverse.
- Mitad derecha: stick flotante para apuntar; dispara mientras lo mantienes.
- Botones a la derecha: `Q`, `E`, `R` (cartas) y `II` (pausa).
- En los menús (juego en pausa) se toca normal, como con el ratón.
- Al primer toque pide pantalla completa y bloquea en horizontal (Android; en iPhone Safari no existe pantalla completa).

## Limitaciones conocidas
- **Renderizador**: en web Godot usa *Compatibility* (WebGL 2), no Forward+. El brillo (glow) HDR se ve más suave o no aparece; el resto se ve igual.
- **Descarga**: ~57 MB (35 MB del motor + 22 MB del juego). La primera carga en datos móviles tarda; luego queda en caché.
- **Audio**: los sonidos son WAV pregenerados, funcionan. El navegador solo deja sonar después del primer toque o clic.
- **Texto pequeño en celular**: la interfaz está pensada para 1600×900; en un teléfono horizontal se lee pero es chica.
- **Rendimiento**: en celulares de gama baja puede bajar de 60 FPS en pisos con muchas balas. Si pasa, la primera palanca es reducir partículas/glow cuando `OS.has_feature("web")`.
- Godot imprime un error inofensivo (`!is_inside_tree()` en `can_process`) al tocar *Jugar* en pantallas táctiles; no afecta la partida.

## Rendimiento en celular (PR de seguimiento)
- `display/window/dpi/allow_hidpi.web=false`: en web se dibuja a la resolución CSS, no a la física (un celular con densidad 3 pinta 9 veces menos píxeles). El texto se ve algo más borroso.
- `NeonGlow` no activa el glow en web (`OS.has_feature("web")`).
- Medido en Chromium por software (celular horizontal, densidad 3): de 2,6 a 25,8 FPS.

## Modo ligero solo en celular
En celulares y tablets (Android, iPhone, iPad) la página activa un **modo ligero**; en PC no cambia nada.
- **Resolución de render al 75 %**: el script de cabecera (`html/head_include` del preset) dibuja el canvas al 75 % y lo estira a la pantalla. La entrada táctil sigue cayendo en su sitio (Godot escala las coordenadas).
- **Mitad de partículas**: `NeonFx` usa la mitad de emisores, partículas, anillos y destellos; las ilustraciones de decisión, la mitad de partículas.
- **Glow**: ya estaba apagado en toda la web (WebGL 2 no tiene HDR 2D).
- Todo pasa por `PerformanceProfile` (`game/systems/visual/performance_profile.gd`).

### Medir antes y después
Añadir parámetros a la URL del juego:
- `?fps=1` muestra un contador (FPS medio, peor cuadro y modo) también en la partida normal.
- `?light=0` apaga el modo ligero en el celular (para comparar); `?light=1` lo fuerza en el PC.
- `?scale=0.5` cambia la resolución del modo ligero (entre 0.4 y 1).
Ejemplo: `.../index.html?fps=1&light=0` y luego `...?fps=1`. En modo Test, la pestaña de estadísticas (F11) también dice si el modo ligero está activo.
