# Naves jugables (clases)

Cada nave tiene ventaja, desventaja, arma inicial, habilidad propia (Espacio o clic derecho, solo recarga, sin energía) y mazo inicial propio. Todo está en datos (`game/data/ships/`); contrato en `docs/architecture/contracts/ships.md`.

| Nave | Casco | Vel. | Daño × disparos/s | Arma | Habilidad (recarga) | Mazo inicial |
|---|---|---|---|---|---|---|
| Caza | 3 | 340 | 2 × 7 (balas delgadas) | Ametralladora ligera | Impulso: dash + intangible 0,25 s (2,5 s) | 2 Fuego rápido, Cinta de munición, Propulsores, Maniobra, Impulso de emergencia, Repulsor, Pulso EMP |
| Tanque | 8 | 200 | 4,5 × 1,5 × 2 cañones (balas grandes) | Cañón doble pesado | Onda de choque: 12 de daño en 230 px y borra balas (8 s) | 2 Munición pesada, Bala gruesa, Lastre, Parche de casco, 2 Repulsor, Pulso EMP |
| Láser | 5 | 250 | 3 × 3,2 ticks (atraviesa) | Láser continuo (objeto inicial) | Sobrecarga: doble daño 3 s (10 s) | 2 Munición pesada, Lente de enfoque, Cinta de munición, 2 Propulsores, Repulsor, Pulso EMP |
| Cristal | 2 | 260 | 7,5 × 3,5 | Cañón de cristal | Refracción: intangible 1,5 s (8 s) | Munición pesada, Bala gruesa, 2 Propulsores, Maniobra, Fase, Repulsor, Pulso EMP |

El Láser recarga la energía de cartas un 25 % más lento (`energy_regen_multiplier = 0.75`).

## Pendiente
- Naves futuras: Enjambre, Mercader, Fantasma, Minero, Reactor, Cultista.
- Desbloqueo por vencer jefes o retos: el campo `unlocked_by_default`/`unlock_hint` ya existe; falta la meta progresión que lo guarde.
- Botón táctil para la habilidad en la versión web.

## Desbloqueo (decidido por Juan: "cadena por nave")
| Nave | Cómo se abre | Carta rara propia (entra al pozo solo con esa nave) |
|---|---|---|
| Caza | Libre | Ráfaga de as: 6 s, +40 % velocidad y +50 % cadencia (2 usos, recarga 15 s). Se abre al vencer un jefe con el Caza. |
| Tanque | Vence a un jefe con el Caza | Blindaje reactivo: repara 1 y bloquea 2 golpes (1 uso). Se abre al vencer un jefe con el Tanque. |
| Láser | Vence a un jefe con el Tanque | Foco total: 6 s, +80 % daño y +40 % alcance (2 usos, recarga 18 s). Se abre al vencer un jefe con el Láser. |
| Cristal | Vence al jefe de la etapa 2 | Refracción prismática: 1,5 s intangible + 5 s de abanico de 3 balas (1 uso). Se abre al vencer un jefe con el Cristal. |

Cifras de las cartas sin confirmar. Eventos que se abren con milestones: Contrabandista de cartas y Bahía de clonación (Explorador: 3 partidas), Baliza de contrabandistas → misión "Ruta del contrabando" (escolta, contacto en tienda, aduana élite; premio Prisma divisor) con Ruta larga (25 pisos).
