# Estilos de arte para las naves (propuesta)

Estado: **por elegir** (Juan). Hasta que elija, el juego sigue con las formas planas actuales.

Escena para verlo: `game/tests/ship_styles/ship_styles.tscn` (F6).
Teclas: `0` todos lado a lado · `1-5` un estilo con 200 enemigos a escala real · `C` catálogo del estilo
(5 naves del jugador, 24 enemigos, 3 jefes) · `P` naves del jugador en todos los estilos · `Espacio` pausa el giro.

Todos los estilos usan los mismos diseños nuevos (más detallados que hoy) y los colores reales de `EnemyData`,
con el glow HDR del hilo de visual neón (umbral 0,75; contorno = color × 1,8).

| Estilo | Cómo se ve | Coste (200 naves) | Notas |
|---|---|---|---|
| Actual | Un polígono plano por nave | Casi nulo | Placeholder. |
| A · Vector neón | Relleno oscuro + contornos que brillan + núcleo | Casi nulo: no se redibuja al girar | El más "neón futurista"; muy legible en enjambre. |
| B · Pixel art con glow | Sprites de píxeles con halo; giran en 16 pasos | Muy bajo (un sprite por nave) | Estilo retro; los detalles finos se pierden en naves pequeñas. |
| C · Low-poly 3D | Facetas con una luz fija del mundo | Alto si se dibuja en vivo (~15 ms/frame en la nube) | En producción: hornear 32 ángulos a sprites → coste como B. |
| D · Silueta con luz de borde | Masa oscura, borde cian/magenta según la luz, "ojos" brillantes | Alto en vivo (~12 ms/frame en la nube) | En producción: shader de borde → coste casi nulo. Destaca sobre fondos claros/nebulosas. |

Costes medidos con `--bench` en un CPU de software (llvmpipe), solo como comparación entre estilos.

## Naves del jugador propuestas (para las clases futuras)
- **Vanguardia** (la actual, rediseñada): equilibrada.
- **Interceptor**: fina y alargada, pensada para dash.
- **Cañonera**: ancha con dos cañones laterales, más disparos.
- **Fantasma**: morro bifurcado, pensada para teletransporte.
- **Lancero**: aguja larga con anillo, pensada para láser.

## Siguiente paso
Cuando Juan elija estilo (o mezcla), un hilo de Gameplay pasa el dibujo elegido a `enemy.gd`, el jugador y los
jefes, reutilizando los diseños de `ship_shapes.gd`.
