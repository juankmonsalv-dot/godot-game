# Misiones en cadena

Una misión es una cadena de pasos que se juegan en los pisos siguientes, siguiendo los portales que marca. Si completas todos los pasos seguidos, ganas un premio. Solo puede haber una misión activa.

## Nave abandonada (la primera)

Empieza con el evento de decisión **Nave abandonada** (pisos 2 a 16): una nave exploradora sin tripulación con una lista de instrucciones y tres coordenadas.

| Opción | Qué pasa |
|---|---|
| Seguir las instrucciones | Empieza la misión "Nave abandonada" |
| Desmantelar la nave | +40 de dinero, sin misión |
| Irse | Nada |

Pasos (cada uno marca un portal del piso siguiente con un anillo blanco y su texto):

1. **La emboscada** ("Bitácora 1/3: emboscada"): una oleada en la que te rodean. Los escuadrones aparecen a 230-300 px de la nave (en vez de 450-600) y llegan 3 escuadrones extra del mismo piso todos a la vez al empezar.
2. **El guardián** ("Bitácora 2/3: el guardián"): el portal se vuelve una **oleada élite**.
3. **La señal** ("Bitácora 3/3: la señal"): el portal se vuelve un **evento** de piso al azar. Cuenta aunque el evento salga mal: basta con sobrevivir al piso.

Premio: el objeto **Mapa estelar** (legendario, rareza 4). Si ya lo tienes, otro legendario que no tengas, o 120 de dinero si no queda ninguno.

## Reglas

- **Mercader obligatorio delante:** el paso espera y marca un portal al salir del mercader; no se pierde el rastro.
- **Otro portal = pierdes el rastro.** Si entras por un portal que no es el marcado, la misión falla (aviso en pantalla) y la marca se borra. Seguir la señal es el precio del premio: a veces te obliga a dejar pasar una tienda o un tesoro. Se puede volver a empezar si aparece otra nave abandonada (hoy el evento no se repite en la misma partida).
- **Morir** termina la partida y la misión.
- El paso elige entre los portales siguientes: primero uno que ya sea del tipo del paso, si no cualquier combate, si no cualquier lugar menos el jefe. Ese lugar pasa a ser del tipo del paso (oleada, élite, evento).
- **Antes del jefe**: si el único camino es el jefe, el paso marca al jefe tal cual (no cambia su oleada) y vencerlo cuenta como el paso.
- **Después del jefe**: el paso espera al primer piso de la etapa siguiente (que se elige solo) y marca uno de los portales que salen de él.
- El evento sale hasta el piso 16 para que quepan los 3 pasos antes del último jefe (piso 20).

## Mapa estelar

Objeto legendario (rareza 4), en el pool normal de objetos y premio de esta misión. Revela todos los lugares de la ruta y con **M** se ve el mapa completo de la etapa (`RunMap.star_map_unlocked`; lo que se ve lo hace el mapa).

Se llama "Mapa" y no "Carta" para no confundirlo con las cartas (tarjetas perforadas).

## Para crear otra misión

- Un `.tres` de `QuestData` en `game/data/quests/` con sus `QuestStep` (texto del portal, aviso, tipo de lugar y cambios de oleada: distancia de aparición, escuadrones de emboscada, multiplicadores de vida y daño) y el objeto de premio.
- Un `DecisionOutcome` con `start_quest` apuntando a ella (en cualquier evento de decisión).
- `QuestDirector` (nodo de `run.tscn`) hace el resto.

Cifras sin probar jugando.
