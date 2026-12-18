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
