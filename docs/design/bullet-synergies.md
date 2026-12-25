# Sinergias grandes de balas

Pedido de Juan (2026-12-24): sinergias entre objetos que se vean distintas y hagan mucho daño. Cada una se activa sola al tener sus dos objetos.

| Sinergia | id | Objetos | Qué hace | Daño (× el de la bala) |
| --- | --- | --- | --- | --- |
| Supernova | `supernova` | Bola de nieve + Núcleo de singularidad | El pozo junta enemigos y, al cerrarse, revienta en 200 px | ×6 |
| Púlsar | `pulsar` | Red láser + Núcleo de singularidad | En el pozo nace una estrella con 4 rayos de 280 px que giran 1,8 s | ×1,2 cada 0,15 s |
| Tornado de fuego | `fire_tornado` | Cañón helicoidal + Estela de fuego | El impacto levanta un tornado que persigue enemigos 2,4 s | ×1,2 cada 0,2 s |
| Tormenta | `storm` | Mitosis + Cadena eléctrica | Al dividirse la bala, o si impacta antes, caen hasta 3 rayos | ×3 en 55 px |
| Sierra | `saw` | Bumerán + Núcleo de metralla | El bumerán es una sierra de 30 px que atraviesa todo y suelta metralla al volver | ×2,5 cada 0,1 s |
| Lluvia de planetas | `planet_meteor` | Bola de nieve + Anillo orbital | Las bolas orbitan como planetas y luego caen como meteoros | ×4 en 110 px |

- Números en `BulletSynergies` (un grupo por sinergia). Para apagar una: su id en `disabled_synergies`.
- Cada efecto tiene un tope de cuántos hay a la vez (`*_max`), para que una nave rápida no llene la arena.
- Los golpes pasan por `ProjectileStats.deal_hit`: pueden ser críticos y activan los objetos de crítico. La metralla no.
- La sierra no crece con Bola de nieve ni suelta metralla en cada corte. Con Minador, los planetas se quedan como minas (`orbit_mine`) en vez de caer.
- Con Minador, la supernova y el púlsar salen del pozo que abre la mina.
- **Láser continuo** (issue 263): el rayo también las activa cuando quema a un enemigo. Pozo, tornado y tormenta salen sobre el enemigo; la sierra y los planetas salen de la nave, uno cada 0,5 s (`beam_saw_pause`, `beam_planet_pause`). Rigen los mismos topes. Código: `synergies/beam_synergies.gd`. Los objetos sueltos, sin su pareja, siguen sin cambiar el rayo.
- Código: `entities/player/bullet_behaviors/synergies/` (base `SynergyArea`); la sierra vive en `boomerang_behavior.gd`.
- Usan sonidos que ya existían.

Prueba: `tests/items/big_synergies_test.gd`. A mano: `tests/bullet_synergy_sandbox` (F6).
