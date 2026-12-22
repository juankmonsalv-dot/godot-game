# Naves jugables (clases)

Cada nave tiene ventaja, desventaja, arma inicial, habilidad propia (Espacio o clic derecho, solo recarga, sin energía) y mazo inicial propio. Todo está en datos (`game/data/ships/`); contrato en `docs/architecture/contracts/ships.md`.

| Nave | Casco | Vel. | Daño × disparos/s | Arma | Habilidad (recarga) | Mazo inicial |
|---|---|---|---|---|---|---|
| Caza | 4 | 340 | 2 × 5,5 (balas delgadas) | Ametralladora ligera | Impulso: dash + intangible 0,25 s (2,5 s) | 2 Fuego rápido, Cinta de munición, Propulsores, Maniobra, Impulso de emergencia, Repulsor, Pulso EMP |
| Tanque | 8 | 200 | 4,5 × 1,5 × 2 cañones (balas grandes) | Cañón doble pesado | Onda de choque: 12 de daño en 230 px y borra balas (8 s) | 2 Munición pesada, Bala gruesa, Lastre, Parche de casco, 2 Repulsor, Pulso EMP |
| Láser | 5 | 250 | 3 × 3,2 ticks (atraviesa) | Láser continuo (objeto inicial) | Sobrecarga: doble daño 3 s (10 s) | 2 Munición pesada, Lente de enfoque, Cinta de munición, 2 Propulsores, Repulsor, Pulso EMP |
| Cristal | 2 | 260 | 7,5 × 3,5 | Cañón de cristal | Refracción: intangible 1,5 s (8 s) | Munición pesada, Bala gruesa, 2 Propulsores, Maniobra, Fase, Repulsor, Pulso EMP |
| Enjambre | 4 | 240 | 2 × 2,5 + 3 drones (1,5 × 1,5 cada uno) | Cañón ligero y 3 drones que disparan solos (su cadencia sigue a la de la nave) | Al ataque: los drones embisten 3 s lo que apuntas, el daño de la nave cada 0,25 s (8 s) | 2 Fuego rápido, Cinta de munición, Enjambre, Propulsores, Maniobra, Repulsor, Pulso EMP |
| Taladro | 6 | 230 | 1,5 × 5 esquirlas × 1,8 (alcance 260 px) | Perdigonada de esquirlas | Embestida: 0,45 s en línea recta, 15 de daño, rompe asteroides, nada la hiere; cada baja recorta 1,5 s (6 s) | Munición pesada, 2 Propulsores, Lastre, Parche de casco, 2 Repulsor, Pulso EMP |
| Fantasma | 3 | 280 | 4 × 3 | Hojas espectrales | Salto y señuelo: teletransporte de 320 px; la copia atrae a los enemigos 2 s y explota: 9 de daño en 130 px (5 s) | Munición pesada, Fuego rápido, 2 Propulsores, Maniobra, Fase, Repulsor, Pulso EMP |
| Reactor | 4 | 250 | 2,5 × 3 en frío, × 8 al máximo de calor | Cañón térmico: disparar calienta (5 s hasta el tope), más calor = más cadencia; al tope se bloquea 1,5 s | Purga: explosión de 3 a 24 de daño y 110 a 230 px según el calor; también desbloquea el arma (3 s) | 2 Fuego rápido, Cinta de munición, Munición pesada, Propulsores, Maniobra, Repulsor, Pulso EMP |
| Cultista | 6 | 250 | 3 × 3,2; +15 % por cada punto de casco que falta (máx. 6) | Lanza ritual | Pacto de sangre: paga 1 de casco (nunca el último), 5 s de doble daño y cada 8 bajas cura 1 (12 s) | 2 Munición pesada, Bala gruesa, Parche de casco, Propulsores, Maniobra, Repulsor, Pulso EMP |

El Láser recarga la energía de cartas un 25 % más lento (`energy_regen_multiplier = 0.75`).

## Árbol de talentos (meta progresión)
Inspirado en WoW Lich King (issue 172). Cada nave tiene 3 ramas (Casco, Arsenal, Logística) de 5 filas; los nodos tienen rangos (p. ej. 2/3) y cada rango cuesta Núcleos (fila 1: 2, fila 2: 3, fila 3: 4, fila 4: 5, fila 5: 10). Una fila se abre con los Núcleos invertidos **en esa rama**: 0 / 10 / 20 / 30 / 40. La fila 5 es el nodo propio de la nave (el de Arsenal es una variante del arma). Una rama completa cuesta 72 y el árbol 216, pero **cada nave admite como máximo 80 Núcleos** (`ShipTalents.CAP`, elegido por Juan): se va a fondo en una rama y se pone un poco en las otras. Reiniciar el árbol es gratis y devuelve todo; lo comprado con el árbol viejo (3×3) se devolvió en Núcleos. La pantalla es opaca y centrada (no deja ver la selección de nave). Poder bajo a propósito: una build de 80 no debe subir más de ~1 piso la media alcanzada (`tests/meta/talent_balance_sim.gd`).

Resultado del bot (2026-12-19, media de pisos sin árbol → con árbol completo, 8-15 runs por nave): Caza 3,0 → 2,9; Tanque 5,0 → 5,5; Láser 4,7 → 5,1; Cristal 3,6 → 4,5. El casco extra era lo que más subía la media, por eso el nodo 1 de Casco da invulnerabilidad y no casco.

| Rama | Nodo 1 | Nodo 2 |
|---|---|---|
| Casco | +0,3 s de invulnerabilidad tras un golpe | +6 % de velocidad |
| Arsenal | +6 % de daño | +8 % de cadencia |
| Logística | +10 % de recarga de energía | +40 $ al empezar |

| Nave | Casco 3 | Arsenal 3 (variante del arma) | Logística 3 |
|---|---|---|---|
| Caza | Impulso +0,15 s intangible | Agujas: atraviesan 1 enemigo, −15 % de daño | Impulso recarga −25 % |
| Tanque | +2 de casco, −5 % de velocidad | Metralla: 2 fragmentos por impacto, −20 % de cadencia | Onda de choque +25 % de radio |
| Láser | Sobrecarga recarga −20 % | Haz en cadena: salta a 1 enemigo, −15 % de daño | Energía +15 % (media penalización) |
| Cristal | Refracción recarga −20 % | Prisma: 3 balas en abanico, −45 % de daño cada una | Refracción +0,3 s |

## Pendiente
- Nave futura: Mercader.
- Desbloqueo por vencer jefes o retos: el campo `unlocked_by_default`/`unlock_hint` ya existe; falta la meta progresión que lo guarde.
- Botón táctil para la habilidad en la versión web.

## Desbloqueo (decidido por Juan: "cadena por nave")
| Nave | Cómo se abre | Carta rara propia (entra al pozo solo con esa nave) |
|---|---|---|
| Caza | Libre | Ráfaga de as: 6 s, +40 % velocidad y +50 % cadencia (2 usos, recarga 15 s). Se abre al vencer un jefe con el Caza. |
| Tanque | Vence a un jefe con el Caza | Blindaje reactivo: repara 1 y bloquea 2 golpes (1 uso). Se abre al vencer un jefe con el Tanque. |
| Láser | Vence a un jefe con el Tanque | Foco total: 6 s, +80 % daño y +40 % alcance (2 usos, recarga 18 s). Se abre al vencer un jefe con el Láser. |
| Cristal | Vence al jefe de la etapa 2 | Refracción prismática: 1,5 s intangible + 5 s de abanico de 3 balas (1 uso). Se abre al vencer un jefe con el Cristal. |
| Enjambre | Vence a un jefe con el Láser | Colmena furiosa: 6 s, +80 % de cadencia (nave y drones; 2 usos, recarga 16 s). Se abre al vencer un jefe con el Enjambre. |
| Taladro | Vence a un jefe con el Enjambre | Núcleo profundo: bloquea 1 golpe y 6 s de +60 % de daño (2 usos, recarga 18 s). Se abre al vencer un jefe con el Taladro. |
| Fantasma | Vence a un jefe con el Taladro | Emboscada: 1 s intangible y 4 s de doble daño (2 usos, recarga 18 s). Se abre al vencer un jefe con el Fantasma. |
| Reactor | Vence a un jefe con el Fantasma | Núcleo abierto: 6 s, +50 % de daño y balas un 40 % más grandes (2 usos, recarga 16 s). Se abre al vencer un jefe con el Reactor. |
| Cultista | Vence a un jefe con el Reactor | Ofrenda oscura: repara 2 y 5 s de +40 % de cadencia (1 uso). Se abre al vencer un jefe con el Cultista. |

El orden de desbloqueo de las cinco naves nuevas y sus cartas están sin confirmar por Juan (issue 202).
Cifras de las cartas sin confirmar. Eventos que se abren con milestones: Contrabandista de cartas y Bahía de clonación (Explorador: 3 partidas), Baliza de contrabandistas → misión "Ruta del contrabando" (escolta, contacto en tienda, aduana élite; premio Prisma divisor) con Ruta larga (25 pisos).
