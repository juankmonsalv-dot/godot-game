# Ruta: balizas y portales

Cada etapa tiene un mapa de ruta **oculto** (nodos por piso que convergen en el jefe). El jugador no lo ve: elige su camino en la arena.

- **Balizas**: unos segundos después de empezar una oleada aparece una baliza por cada lugar al que se puede saltar desde este piso. Si la nave se queda dentro de su anillo 3 s (sin dejar de pelear), la señal se descifra y ese lugar queda revelado. Fuera del anillo el progreso baja poco a poco. Al terminar la oleada, las balizas que no capturaste se pierden.
- **Balizas especiales** (elegidas por Juan, 2026-12-21): desde el piso 3, cada baliza tiene un 45 % de ser especial. Ocupa el lugar de una normal y también revela su portal. No se repiten en el mismo piso; Blindada y Corsaria no salen juntas ni con jefe. Las cifras son una primera propuesta.
  - *Errante*: se mueve despacio por la arena (55 px/s).
  - *Blindada*: cerrada hasta derribar a sus dos guardianes, enemigos del piso marcados con un hilo. Da 8 trozos de chatarra.
  - *De pulso*: al descifrarla borra balas enemigas y empuja a los enemigos a menos de 420 px. No hace daño.
  - *De auxilio*: tarda el doble y repara el 10 % del casco (mínimo 1).
  - *Corsaria*: al 50 % llama a una banda de chatarreros. Da 18 trozos de chatarra.
- **Portales**: al terminar el piso (después de la recompensa y el objeto, o al cerrar una decisión, la tienda o el taller) se abre un portal por cada lugar siguiente en el **borde de la arena**. Siempre hay uno **al frente** (en la dirección del último salto) y los demás van en las paredes laterales; nunca en la pared por la que llegaste (Juan, 2026-12-27). Una flecha en el borde de la pantalla indica dónde está cada uno. Los revelados muestran su icono y nombre; los demás dicen "Desconocido". Se vuela dentro de uno para ir. El portal del jefe y el del mercader obligatorio siempre se conocen (en el piso anterior no salen balizas).
- **Parada en el túnel** (Juan, 2026-12-27): la decisión, el mercader y el taller ocurren a mitad del salto. Al cerrar la pantalla, el túnel se divide en una boca por destino y la nave vuela a la que quiera: un solo viaje. El tesoro sigue abriéndose en un muelle, porque hay que volar a recoger el objeto.
- **Agujero de gusano** (Juan, 2026-12-27): tras un jefe se abre en el centro de la arena una esfera enorme que deforma el espacio y deja ver el fondo real de la etapa siguiente. Atrae a la nave cuando se acerca, con menos fuerza que sus motores. También es la entrada a la etapa secreta (rosa). El primer piso de la etapa se elige solo (todos son oleadas).
- **Mapa estelar** (objeto de rareza 4, también premio de la cadena de misiones): revela todos los lugares y con **M** se ve el mapa completo de la etapa (pausa; M o Esc cierra).
- Las misiones pueden marcar un portal (anillo blanco y texto de la misión).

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
| Mercader | Pantalla de tienda (ver `docs/design/shop.md` si existe). Sin combate. | Lo que compres. Sin carta ni objeto. |
| Taller | Se pagan hasta 2 servicios distintos por visita: reparar la mitad del casco (10 $, +1 por piso), +180 de casco máximo que llegan llenos (45 $, +2 por piso) mejorar una carta (30 $), o afinar la nave para toda la partida: motores +12 % de velocidad (25 $), cadencia +12 % (40 $), calibre +10 % de daño (40 $), batería con energía 15 % más rápida (35 $) y +60 de escudo que se recarga, una vez por partida (60 $). Todos suben 2 $ por piso, salvo reparar. Los porcentajes se acumulan en otro taller. Se puede salir sin comprar. Sin combate. | Las mejoras pagadas |
| Tesoro | Un objeto gratis de rareza "mejora" o más. Sin combate. | El objeto |
| Jefe | El piso del jefe, como antes. | Botín ×2 y objeto raro |

Si un nodo no se puede cumplir (no quedan eventos de decisión sin ver, o ningún evento encaja en ese piso), se juega como oleada normal y el mapa lo muestra así.

Ya no hay eventos de piso ni de decisión al azar: salen de los nodos. Las condiciones de las decisiones ("el próximo piso es más difícil") cuentan solo pisos con oleada; el mercader y las decisiones no las gastan.

## Reglas del generador

Están en `game/data/map/map_generator.tres` (se cambian sin tocar código):

- Cuadrícula de 5 columnas; 4 recorridos de abajo arriba que avanzan una columna a la izquierda, recta o a la derecha sin cruzarse. Los nodos que tocan forman el mapa.
- Pesos por tipo (filas 2 en adelante): oleada 40 %, evento 20 %, decisión 13 %, élite 10 %, mercader 7 %, taller 6 %, tesoro 4 %.
- **Mercader obligatorio** (pedido por Juan, 2026-12-22): cada etapa tiene un piso en el que todos los caminos llevan al mercader. Es el piso del medio o el siguiente, al azar, y siempre queda al menos un piso entre él y el jefe: piso 4 o 5 en la etapa 1, 11 o 12 en la etapa 2, y 18 en la etapa 3 (es más corta). Si hay varios portales, todos llevan al mercader, pero cada uno sigue por un camino distinto. Ni las misiones ni los objetos lo cambian: un paso de misión espera al piso siguiente. Se ajusta con `mandatory_merchant` y `merchant_extra_rows`.
- Élites y mercaderes desde la fila 3. Nunca una élite justo antes del jefe.
- Élite, mercader, decisión, taller y tesoro no se repiten seguidos en un camino. Taller y tesoro, desde la fila 3.
- Los nodos a los que se llega desde el mismo nodo intentan ser de tipos distintos, para que cada bifurcación sea una elección real.
- Puede haber otros mercaderes al azar, nunca pegados al obligatorio. Cada mapa tiene al menos 1 élite y 1 taller (el taller, preferiblemente en la fila antes del jefe).

## Pantalla del mapa (solo con la Mapa estelar)

- De abajo (primer piso) a arriba (jefe). El camino recorrido se ve encendido; los nodos del próximo piso laten; los que quedaron atrás se apagan.
- Pasar el ratón por un nodo muestra qué es. Arriba a la derecha: dinero y casco. Leyenda con todos los tipos.

## Cifras sin jugar

Multiplicadores de élite, su botín, los pesos de tipos y los tiempos de las balizas (aparecen a los 4 s, 3 s para capturar) son una primera propuesta.
