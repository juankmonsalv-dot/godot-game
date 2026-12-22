# Crítico, escudos y balas nuevas (issue #196)

Pedido de Juan (2026-12-22). Los 17 objetos son **candidatos**: Juan decide cuáles se quedan. Para quitar uno, borra su línea en `item_pool.tres` y en `milestone_catalog.tres`.

## Golpe crítico

- Estadísticas de la nave: `crit_chance` (5 % en todas las naves, `ShipData`) y `crit_multiplier` (×2).
- Se tira una vez por golpe de bala, tic del láser o explosión de mina (`ProjectileStats.deal_hit`). La metralla y los arcos eléctricos no hacen crítico.
- Se ve como un número dorado más grande con «!» y un destello; suena `crit_hit`.

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Retícula calibrada | `precision_sight` | Relleno | +5 % de crítico |
| Percutor pesado | `heavy_striker` | Mejora | +5 % de crítico y +75 % de daño crítico |
| Racha fría | `cold_streak` | Clave | Cada golpe normal suma +4 % de crítico; al lograr uno vuelve a empezar |
| Sifón crítico | `crit_siphon` | Clave | +5 % de crítico; cada crítico da 0,2 de energía (máx. cada 0,4 s) |
| Detonador crítico | `crit_detonator` | Legendario | +10 % de crítico; los críticos explotan (radio 85 px, 60 % del daño del golpe, máx. cada 0,15 s) |

## Escudo

- Puntos delante del casco (`Player.max_shield`). Sin objetos no hay escudo.
- Tras 6 s sin golpes (`shield_recharge_delay`) vuelve, un punto cada 1,5 s. Cualquier golpe reinicia la espera.
- Se gasta antes que el Escudo de energía (el que bloquea un golpe por piso), que queda para el siguiente golpe.
- Se dibuja como un arco por punto alrededor de la nave y un panal que se enciende al recibir un golpe. La barra de arriba muestra «Escudo 1/2».

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Celda de escudo | `shield_cell` | Relleno | +1 de escudo |
| Condensador de escudo | `shield_condenser` | Mejora | +1 de escudo y 2,5 s menos de espera |
| Escudo reactivo | `reactive_shield` | Clave | +1 de escudo; al romperse, onda de 190 px con ×4 de daño que borra balas |
| Escudo espejo | `mirror_shield` | Clave | +1 de escudo; cada golpe absorbido devuelve 8 balas teledirigidas |
| Bastión | `bastion` | Legendario | +2 de escudo; lleno da +30 % de daño, y cada crítico adelanta la recarga 0,5 s |

## Balas

Números en `BulletSynergies` (recurso `data/bullets/bullet_synergies.tres`). No afectan al láser continuo.

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Bola de nieve | `snowball` | Mejora | Crece al volar: ×5 de tamaño y ×2,2 de daño en 0,7 s |
| Cañón helicoidal | `helix_barrel` | Mejora | +1 bala, trenzadas en doble hélice; −30 % de daño por bala |
| Estela de fuego | `fire_trail` | Mejora | Deja brasas 1,3 s que queman el 30 % del daño cada 0,25 s |
| Portal de pared | `wall_portal` | Mejora | Sale por la pared opuesta, hasta 2 veces |
| Mitosis | `mitosis` | Clave | Al 25 % del vuelo se divide en 3, con el 60 % del daño cada una |
| Núcleo de singularidad | `singularity_core` | Clave | Donde impacta abre un pozo de 150 px que junta enemigos (máx. 3 pozos, uno cada 0,7 s) |
| Red láser | `laser_web` | Legendario | Rayos entre balas seguidas (hasta 260 px) que queman el 35 % del daño cada 0,15 s por enemigo |

Sinergias nuevas de la tabla: `snowball_mine`, `singularity_mine`, `mine_fire`, `helix_orbit`, `web_orbit`.

Pruebas: `tests/items/crit_shield_test.gd` y `tests/items/new_bullets_test.gd`.
