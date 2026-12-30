# Naves jugables (clases)

Cada nave tiene ventaja, desventaja, arma inicial, habilidad propia (Espacio o clic derecho, solo recarga, sin energía) y mazo inicial propio. Todo está en datos (`game/data/ships/`); contrato en `docs/architecture/contracts/ships.md`.

| Nave | Casco | Vel. | Daño × disparos/s | Arma | Habilidad (recarga) | Mazo inicial |
|---|---|---|---|---|---|---|
| Caza | 240 | 340 | 30 × 5,5 (balas delgadas) | Ametralladora ligera | Impulso: dash + intangible 0,25 s (2,5 s) | 2 Fuego rápido, Cinta de munición, Propulsores, Maniobra, Impulso de emergencia, Repulsor, Pulso EMP |
| Tanque | 480 | 200 | 45 × 1,5 × 2 cañones (balas grandes) | Cañón doble pesado | Onda de choque: 120 de daño en 230 px y borra balas (8 s) | 2 Munición pesada, Bala gruesa, Lastre, Parche de casco, 2 Repulsor, Pulso EMP |
| Láser | 300 | 250 | 40 × 3,2 ticks (atraviesa) | Láser continuo (objeto inicial) | Sobrecarga: doble daño 3 s (10 s) | 2 Munición pesada, Lente de enfoque, Cinta de munición, 2 Propulsores, Repulsor, Pulso EMP |
| Cristal | 120 | 260 | 60 × 3,5 | Cañón de cristal | Refracción: intangible 1,5 s (8 s) | Munición pesada, Bala gruesa, 2 Propulsores, Maniobra, Fase, Repulsor, Pulso EMP |
| Enjambre | 240 | 240 | 30 × 2,5 + 3 drones (30 × 1,5 cada uno) | Cañón ligero y 3 drones que disparan solos (su cadencia sigue a la de la nave) | Al ataque: los drones embisten 3 s lo que apuntas, el daño de la nave cada 0,25 s (8 s) | 2 Fuego rápido, Cinta de munición, Enjambre, Propulsores, Maniobra, Repulsor, Pulso EMP |
| Taladro | 360 | 230 | 20 × 5 esquirlas × 1,8 (alcance 260 px) | Perdigonada de esquirlas | Embestida: 0,45 s en línea recta, 150 de daño, rompe asteroides, nada la hiere; cada baja recorta 1,5 s (6 s) | Munición pesada, 2 Propulsores, Lastre, Parche de casco, 2 Repulsor, Pulso EMP |
| Fantasma | 180 | 280 | 40 × 3 | Hojas espectrales | Salto y señuelo: teletransporte de 320 px; la copia atrae a los enemigos 2 s y explota: 90 de daño en 130 px (5 s) | Munición pesada, Fuego rápido, 2 Propulsores, Maniobra, Fase, Repulsor, Pulso EMP |
| Reactor | 240 | 250 | 35 × 3 en frío, × 8 al máximo de calor | Cañón térmico: disparar calienta (5 s hasta el tope), más calor = más cadencia; al tope se bloquea 1,5 s | Purga: explosión de 30 a 240 de daño y 110 a 230 px según el calor; también desbloquea el arma (3 s) | 2 Fuego rápido, Cinta de munición, Munición pesada, Propulsores, Maniobra, Repulsor, Pulso EMP |
| Cultista | 360 | 250 | 40 × 3,2; +15 % por cada 60 de casco que falta (máx. 360) | Lanza ritual | Pacto de sangre: paga 60 de casco (nunca los últimos 60), 5 s de doble daño y cada 8 bajas cura 60 (12 s) | 2 Munición pesada, Bala gruesa, Parche de casco, Propulsores, Maniobra, Repulsor, Pulso EMP |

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
| Enjambre | Enjambre protector / Miel reparadora | Aguijón perforante / Cuarto dron | Picada larga / Picada feroz |
| Taladro | Blindaje de mina / Tuneladora | Carga hueca minera / Esquirlas largas | Broca reforzada / Motor de percusión |
| Fantasma | Señuelo tenaz / Cuerpo etéreo | Hojas gemelas / Hojas errantes | Paso ligero / Señuelo cargado |
| Reactor | Escudo térmico / Válvula de seguridad | Balas al rojo / Núcleo al límite | Purga total / Aletas de enfriado |
| Cultista | Reliquia de hueso / Cáliz | Lanza doble / Estigmas | Pacto largo / Letanía |

Un talento cambia la habilidad con `ability_property` y las piezas acopladas (drones, calor, rito) con `attachment_property`.

La pantalla es un **circuito** (elegido por Juan entre tres estilos): la energía sale de la nave y recorre un carril por rama, con las filas de izquierda a derecha. Placa, cables, marcos y fichas usan tonos del color de la nave (`TalentTreeLayout.lane_color`); solo los iconos y los Núcleos tienen color propio.

Iconos (64×64): `tools/talents/generate_icons.py`, uno por talento. Poder bajo a propósito: una build de 80 no debe subir más de ~1 piso la media alcanzada (`tests/meta/talent_balance_sim.gd`).

## Pendiente
- Nave futura: Mercader.
- Desbloqueo por vencer jefes o retos: el campo `unlocked_by_default`/`unlock_hint` ya existe; falta la meta progresión que lo guarde.
- Botón táctil para la habilidad en la versión web.

## Desbloqueo (decidido por Juan: "cadena por nave")
| Nave | Cómo se abre | Carta rara propia (entra al pozo solo con esa nave) |
|---|---|---|
| Caza | Libre | Ráfaga de as: 6 s, +40 % velocidad y +50 % cadencia (2 usos, recarga 15 s). Se abre al vencer un jefe con el Caza. |
| Tanque | Vence a un jefe con el Caza | Blindaje reactivo: repara 60 y bloquea 2 golpes (1 uso). Se abre al vencer un jefe con el Tanque. |
| Láser | Vence a un jefe con el Tanque | Foco total: 6 s, +80 % daño y +40 % alcance (2 usos, recarga 18 s). Se abre al vencer un jefe con el Láser. |
| Cristal | Vence al jefe de la etapa 2 | Refracción prismática: 1,5 s intangible + 5 s de abanico de 3 balas (1 uso). Se abre al vencer un jefe con el Cristal. |
| Enjambre | Vence a un jefe con el Láser | Colmena furiosa: 6 s, +80 % de cadencia (nave y drones; 2 usos, recarga 16 s). Se abre al vencer un jefe con el Enjambre. |
| Taladro | Vence a un jefe con el Enjambre | Núcleo profundo: bloquea 1 golpe y 6 s de +60 % de daño (2 usos, recarga 18 s). Se abre al vencer un jefe con el Taladro. |
| Fantasma | Vence a un jefe con el Taladro | Emboscada: 1 s intangible y 4 s de doble daño (2 usos, recarga 18 s). Se abre al vencer un jefe con el Fantasma. |
| Reactor | Vence a un jefe con el Fantasma | Núcleo abierto: 6 s, +50 % de daño y balas un 40 % más grandes (2 usos, recarga 16 s). Se abre al vencer un jefe con el Reactor. |
| Cultista | Vence a un jefe con el Reactor | Ofrenda oscura: repara 120 y 5 s de +40 % de cadencia (1 uso). Se abre al vencer un jefe con el Cultista. |

El orden de desbloqueo de las cinco naves nuevas y sus cartas están sin confirmar por Juan (issue 202).
Cifras de las cartas sin confirmar. Eventos que se abren con milestones: Contrabandista de cartas y Bahía de clonación (Explorador: 3 partidas), Baliza de contrabandistas → misión "Ruta del contrabando" (escolta, contacto en tienda, aduana élite; premio Prisma divisor) con Ruta larga (25 pisos).
