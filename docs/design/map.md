# Mapa de ruta

En vez de jugar los pisos uno tras otro, cada etapa tiene un mapa de ruta. Antes de cada piso el jugador elige a qué nodo vuela, entre los que están conectados con el último que visitó. Todos los caminos terminan en el jefe de la etapa.

## Etapas y filas

- Una etapa va desde el piso siguiente a un jefe hasta el próximo jefe: pisos 1-7, 8-14 y 15-20. Cada piso es una fila del mapa.
- Fila 1 (primer piso de la etapa): siempre oleadas normales; se puede elegir cualquiera.
- Última fila: el jefe, solo. Todos los nodos de la fila anterior conectan con él.
- Si la lista de pisos se acaba (piso 21 en adelante), se vuelve a empezar la lista y se arma otro mapa.

## Tipos de nodo

| Nodo | Qué pasa | Recompensa |
|---|---|---|
| Oleada | La oleada del piso. Los objetos que suben la probabilidad de eventos pueden añadir uno al azar. | Carta + dinero + objeto (como antes) |
| Oleada élite | La oleada del piso con ×1,5 vida, ×1,25 daño y +40 % de variantes (Sobrecargado, Titán, Kamikaze). | Botín ×1,5 y un objeto extra de rareza "mejora" o más en la oferta |
| Evento | La oleada con un evento de piso al azar (peligro, objetivo o exploración). Nunca el mercader. | La del evento si sale bien, más la normal |
| Decisión | Un evento de decisión (texto con opciones), sin combate. | Lo que diga la opción elegida. Sin carta ni objeto. |
| Mercader | El evento del mercader: compras objetos con dinero y sales por la puerta. Sin combate. | Lo que compres. Sin carta ni objeto. |
| Jefe | El piso del jefe, como antes. | Botín ×2 y objeto raro |

Si un nodo no se puede cumplir (no quedan eventos de decisión sin ver, o ningún evento encaja en ese piso), se juega como oleada normal y el mapa lo muestra así.

Ya no hay eventos de piso ni de decisión al azar: salen de los nodos. Las condiciones de las decisiones ("el próximo piso es más difícil") cuentan solo pisos con oleada; el mercader y las decisiones no las gastan.

## Reglas del generador

Están en `game/data/map/map_generator.tres` (se cambian sin tocar código):

- Cuadrícula de 5 columnas; 4 recorridos de abajo arriba que avanzan una columna a la izquierda, recta o a la derecha sin cruzarse. Los nodos que tocan forman el mapa.
- Pesos por tipo (filas 2 en adelante): oleada 45 %, evento 22 %, decisión 15 %, élite 10 %, mercader 8 %.
- Élites y mercaderes desde la fila 3. Nunca una élite justo antes del jefe.
- Élite, mercader y decisión no se repiten seguidos en un camino.
- Los nodos a los que se llega desde el mismo nodo intentan ser de tipos distintos, para que cada bifurcación sea una elección real.
- Cada mapa tiene al menos 1 mercader y 1 élite.

## Pantalla

- Se abre al empezar la partida y después de recoger el objeto de cada piso (o al salir del mercader o cerrar una decisión). El juego queda en pausa.
- De abajo (primer piso) a arriba (jefe). El camino recorrido se ve encendido; los nodos que puedes elegir laten; los que quedaron atrás se apagan.
- Ratón: pasar por encima muestra qué es el nodo a la derecha; clic para ir. Teclado: ←/→ (o A/D) para cambiar y Enter para ir.
- Arriba a la derecha: dinero y casco. Leyenda con los 6 tipos.

## Cifras sin jugar

Multiplicadores de élite, su botín y los pesos de tipos son una primera propuesta.
