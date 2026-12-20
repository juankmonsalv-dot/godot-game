# Estilos de arte para las naves (propuesta)

> **Estado (2026-12-20):** histórico. Las naves y los enemigos ya son pixel art (ver `pixel-art.md`; sprites de enemigos en `game/assets/textures/enemies/`). Lo que sigue vale solo para el brillo (NeonGlow) y los efectos que aún usan el look neón.

Estado: **elegido A · Vector neón** (Juan, 2026-12-14). Ya aplicado en el juego: jugador, los 24 enemigos,
variantes y los jefes. Código: `game/entities/ship_art/` (`ShipDesigns` = formas, `ShipArt` = dibujo neón
cacheado, `ShipBody` = nodo para el jugador). Con HDR (NeonGlow) las líneas brillan; sin HDR se ven con su color.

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

## Cómo añadir una nave nueva
Añade su diseño en `ShipDesigns._build()` con el mismo `id` que su `EnemyData`. Si no tiene diseño propio,
usa el de su `look` (`ShipDesigns.LOOK_FALLBACK`). Las clases futuras del jugador ya tienen diseño
(`interceptor`, `gunship`, `phantom`, `lancer`): basta con `ShipBody.design`.
