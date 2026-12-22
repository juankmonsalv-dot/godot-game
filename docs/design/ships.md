# Naves jugables (clases)

Cada nave tiene ventaja, desventaja, arma inicial, habilidad propia (Espacio o clic derecho, solo recarga, sin energía) y mazo inicial propio. Todo está en datos (`game/data/ships/`); contrato en `docs/architecture/contracts/ships.md`.

| Nave | Casco | Vel. | Daño × disparos/s | Arma | Habilidad (recarga) | Mazo inicial |
|---|---|---|---|---|---|---|
| Caza | 4 | 340 | 2 × 5,5 (balas delgadas) | Ametralladora ligera | Impulso: dash + intangible 0,25 s (2,5 s) | 2 Fuego rápido, Cinta de munición, Propulsores, Maniobra, Impulso de emergencia, Repulsor, Pulso EMP |
| Tanque | 8 | 200 | 4,5 × 1,5 × 2 cañones (balas grandes) | Cañón doble pesado | Onda de choque: 12 de daño en 230 px y borra balas (8 s) | 2 Munición pesada, Bala gruesa, Lastre, Parche de casco, 2 Repulsor, Pulso EMP |
| Láser | 5 | 250 | 3 × 3,2 ticks (atraviesa) | Láser continuo (objeto inicial) | Sobrecarga: doble daño 3 s (10 s) | 2 Munición pesada, Lente de enfoque, Cinta de munición, 2 Propulsores, Repulsor, Pulso EMP |
| Cristal | 2 | 260 | 7,5 × 3,5 | Cañón de cristal | Refracción: intangible 1,5 s (8 s) | Munición pesada, Bala gruesa, 2 Propulsores, Maniobra, Fase, Repulsor, Pulso EMP |

El Láser recarga la energía de cartas un 25 % más lento (`energy_regen_multiplier = 0.75`).

## Árbol de talentos (meta progresión)
Inspirado en WoW Lich King (issues 172 y 195). Cada nave tiene 3 ramas (Casco, Arsenal, Logística) de 5 filas; los talentos tienen rangos y cada rango cuesta Núcleos. Una fila se abre con los Núcleos invertidos **en esa rama**: 0 / 10 / 20 / 30 / 40. Una rama completa cuesta 112 y el árbol 336 (los dos remates incluidos), pero **cada nave admite como máximo 80 Núcleos** (`ShipTalents.CAP`, elegido por Juan). Reiniciar es gratis y el clic derecho devuelve un solo rango, si ninguna fila comprada se queda sin su requisito.

- **Filas 1-4 (comunes):** porcentajes pequeños en los lados y, desde la v3, talentos con efecto propio: Contragolpe, Adrenalina, Soldadura, Inercia (Casco); Cazador, Carga volátil, Impacto, Emboscada (Arsenal); Chatarrero, Reciclaje, Regateo, Encendido rápido (Logística). Usan los mismos efectos que los objetos, más flojos.
- **Fila 5 (propia de la nave):** dos remates por rama y se elige uno; cambiar de uno a otro no cuesta. El de Arsenal es una variante del arma.

| Nave | Casco | Arsenal | Logística |
|---|---|---|---|
| Caza | Estela fantasma / Cola de cometa | Agujas / Doble cañón | Postquemador / Ritmo de combate |
| Tanque | Coraza pesada / Escudo de proa | Metralla / Obús | Amplificador / Onda demoledora |
| Láser | Disipadores / Llamarada | Haz en cadena / Haz concentrado | Celdas estables / Sobrecarga larga |
| Cristal | Facetas / Cristal templado | Prisma / Punta de diamante | Refracción larga / Eco de cristal |

La pantalla es un **circuito** (elegido por Juan entre tres estilos): la energía sale de la nave y recorre un carril por rama, con las filas de izquierda a derecha. Placa, cables, marcos y fichas usan tonos del color de la nave (`TalentTreeLayout.lane_color`); solo los iconos y los Núcleos tienen color propio.

Iconos (64×64): `tools/talents/generate_icons.py`, uno por talento. Poder bajo a propósito: una build de 80 no debe subir más de ~1 piso la media alcanzada (`tests/meta/talent_balance_sim.gd`).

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
