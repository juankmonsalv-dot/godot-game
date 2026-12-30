# Eventos de piso

Algunos pisos traen un evento que cambia cómo se juega. Juan aprobó (13-12-2026): lluvia de meteoros, tormenta solar, agujero negro, persecución, campo de asteroides, oscuridad (tormenta de iones), defender el núcleo, recolección con ataque, sobrevivir, cazar al fugitivo, mercader errante, nave en apuros y portal inestable. Descartados: minas a la deriva, arena que se cierra y escolta.

## Cuándo aparecen
- Un piso puede tener su evento fijo (`WaveData.event`). Si no, hay un 35 % de probabilidad (`EventDirector.event_chance`) de que toque uno al azar del catálogo (`data/events/event_pool.tres`), según el piso mínimo (`min_floor`) y el peso (`weight`) de cada uno.
- Nunca el mismo evento dos pisos seguidos. Nunca en pisos de jefe (salvo `allow_on_boss_floors`).
- El cartel del piso dice «Evento: nombre». Arriba a la derecha del HUD sale el nombre, qué hacer y una línea de estado; al acabar, «Evento superado» o «Evento fallido».

## Recompensa
Si el evento sale bien, suma su `EventReward` a la del piso: multiplicador de dinero y minerales, dinero y minerales extra, objetos extra en la oferta (con rareza mínima) y cartas extra al mazo. Si sale mal no se pierde la recompensa normal del piso, solo la extra.

## Peligros del entorno
Los tres duran todo el piso y se superan sobreviviendo: el piso acaba como siempre, al limpiar la oleada.

| Evento | Desde el piso | Extra | Cómo se juega |
| --- | --- | --- | --- |
| Lluvia de meteoros | 2 | +15 dinero, +2 minerales | Las rocas cruzan la arena desde un lado (el HUD dice de dónde) y apuntan cerca de la nave. Una línea discontinua marca su camino. Cada choque quita 60 de casco; las pequeñas se rompen al chocar. Disparando, las grandes (300 de vida) se parten en 2 medianas (4) y éstas en 2 pequeñas (1). Las rocas rotas sueltan chatarra. Cada vez caen más seguidas (de 1,1 s a 0,55 s en 45 s). No dañan a los enemigos. |
| Tormenta solar | 3 | +15 dinero, +2 minerales | Franjas de 1/12 de la pantalla de alto (75 px), horizontales, verticales o diagonales, cruzan toda la arena cerca de la nave. Brillan y parpadean cada vez más rápido durante 1,6 s y luego pasa el rayo (0,35 s). El rayo no hace daño: o frena los motores al 50 % durante 4 s (no se acumula, solo reinicia el tiempo) o bloquea una carta 6 s (sale «INTERFERENCIA» y no se puede jugar). Cada 5 s al principio y cada 3,2 s al final, con hasta 3 franjas a la vez. |
| Agujero negro | 5 | +25 dinero, +4 minerales | Aparece a 650 px o más de la nave, avisa 2,5 s con un anillo que late y luego atrae a la nave, a los enemigos y a todas las balas. La atracción crece al acercarse (fuerza / distancia). Dentro del anillo rojo atrae más rápido que los motores: punto de no retorno. Si te traga, se acaba la partida (sin escudos que valgan). Los enemigos que caen mueren sin contar como bajas tuyas (no sueltan chatarra), así que se puede usar para limpiar. Se mueve despacio por la arena. Si está fuera de pantalla, una flecha en el borde dice dónde está. |

Decisiones mías, por confirmar con Juan: las cifras de arriba, que los meteoros no dañen a enemigos, que el efecto del rayo sea al azar (mitad y mitad) y que el agujero negro mate al instante aunque tengas escudo.

## Objetivos y encuentros

| Evento | Desde el piso | Cómo acaba el piso | Extra si sale bien | Cómo se juega |
| --- | --- | --- | --- | --- |
| Robo del núcleo | 3 | Al limpiar la oleada | +15 dinero, +1 objeto en la oferta | Un núcleo en el centro de la arena. La oleada pelea contigo como siempre. A los 6 s, y luego 12 s después de acabar con cada grupo, entran por el borde 2 ladrones marcados en rosa (3 desde el piso 10; 100 + 20 × piso de vida; no atacan). Tardan 1,5 s en engancharlo y lo arrastran a la pared más cercana a 45 px/s (+25 por cada ladrón extra). Al destruirlos se queda donde esté. Si lo sacan, el evento falla y el piso sigue normal. Flechas en el borde hacia el núcleo y los ladrones. |
| Recolección | 2 | Al llegar a la cuota o a los 60 s | +8 minerales, +1 objeto | Cristales que flotan a 260-750 px de la nave (hasta 6 a la vez, uno cada 1,6 s, duran 9 s y parpadean antes de apagarse). Hay que atrapar 8 (+1 cada 4 pisos) en 60 s mientras los escuadrones del piso no paran de llegar. Si se acaba el tiempo, falla. |
| Sobrevivir | 3 | A los 60 s | Dinero y minerales ×1,5, +1 objeto | Los escuadrones del piso vuelven a empezar sin fin. No hace falta limpiar: aguanta 60 s. A los 30 s, cada escuadrón tiene un 30 % de venir doble. Al acabar desaparecen los enemigos que queden. |
| Mercader errante | 3 | Al cruzar la puerta «Seguir viaje» | Nada (la tienda es el premio) | Sin enemigos. El mercader entra desde el borde y pone 3 objetos a la venta: comunes 25, poco comunes 40, raros 65 (+2 por piso). Vuela hacia uno para comprarlo; si no te alcanza, te lo dice. Se va a los 45 s. Si le disparas: dos avisos y al tercero se ofende, cierra la tienda, se va y sus escoltas (2 perseguidores y 1 orbitador) te atacan. Las balas teledirigidas, los drones y la cadena nunca lo eligen como objetivo. |
| Nave en apuros | 2 | Al limpiar la oleada | 1 carta o 1 objeto (al azar, el HUD dice cuál) | Una nave aliada dañada aparece a 600 px o más. Quédate a menos de 230 px para cargar el remolque (12 s; si te alejas baja despacio) mientras la oleada ataca. Los enemigos y sus balas también la dañan. Falla si la destruyen o si limpias la oleada antes de rescatarla. |
| Portal inestable | 4 | Al limpiar la grieta o la oleada normal | Dinero y minerales ×2, +1 objeto raro | El piso empieza tranquilo con un portal cerca que colapsa a los 12 s. Si entras: la pantalla se tiñe de morado y llega la oleada del piso con enemigos con ×1,6 de vida, ×1,15 de velocidad y 50 % de escuadrones dobles. Si lo ignoras, oleada normal sin extra. |

Orbes de **Recolección** (elegidos por Juan, 2026-12-21; cifras por confirmar). Lo que suma cada uno a la cuota y su peso al aparecer:

| Orbe | Suma | Peso | Extra |
|---|---|---|---|
| Cristal | 1 | 50 | El de siempre, con sprite nuevo |
| Dorado | 1 | 12 | +5 de dinero; dura 6 s en vez de 9 |
| Racimo | 3 | 8 | Aparece a 560 px o más de la nave |
| Fugaz | 2 | 10 | Huye a 215 px/s si la nave está a menos de 340 px |
| Volátil | 1 | 10 | Explota: 8 veces el daño de la nave en 220 px; a ti no te daña |
| Corrupto | -1 | 10 | Máximo 2 a la vez; el total no baja de cero |

Decisiones mías, por confirmar con Juan: todas las cifras; que el mercader no quite la recompensa normal del piso; que la recompensa de la nave en apuros se decida al azar al aparecer; y que limpiar la oleada antes del rescate cuente como fallo.

«Robo del núcleo» sustituye a «Defender el núcleo» (Juan, 29-12-2026): antes todos los enemigos corrían directos al núcleo. Eligió el robo entre cuatro propuestas; las cifras son mías, por confirmar.

## Probar
- Escena `game/tests/events_sandbox/events_sandbox.tscn` (F6): la partida real con un evento en cada piso. F1 meteoros, F2 tormenta solar, F3 agujero negro, F4 sin evento, F5 limpia la oleada (para ver la recompensa), H repara.
- Prueba automática: `godot --headless --path game -s res://tests/events/events_test.gd`.
- Objetivos y encuentros: escena `game/tests/objective_events_sandbox/objective_events_sandbox.tscn` (F6). 1 núcleo, 2 recolección, 3 sobrevivir, 4 mercader, 5 nave en apuros, 6 portal, 0 sin evento, F5 limpia la oleada, H repara, M +100 de dinero. Prueba automática: `godot --headless --path game -s res://tests/events/objective_events_test.gd`.

## Cambios de cámara y espacio
Duran todo el piso y acaban con la oleada, como los peligros. Aparecen al azar con el mismo peso que los demás.

| Evento | Desde el piso | Extra | Cómo se juega |
| --- | --- | --- | --- |
| Persecución | 3 | +20 dinero, +2 minerales | La arena desaparece y la cámara se queda quieta: es el espacio el que pasa por detrás a 150 px/s (rejilla, estelas y fondo) en una dirección al azar (derecha, izquierda, arriba o abajo). Nada se mueve de verdad: la nave tiene su velocidad normal y no sale de la pantalla. Los escuadrones entran por delante y se quedan dentro de la pantalla; un enemigo que se escapa vuelve al borde, así la oleada siempre se puede terminar. Las señales de ruta salen dentro de la pantalla. Al acabar, la arena vuelve a su tamaño centrada donde esté la nave y los portales se abren ahí (Juan, 20-12-2026). |
| Campo de asteroides | 2 | +10 dinero, +2 minerales | Unas 23 rocas fijas (4 por millón de px², de 40 a 110 px de radio) repartidas por la arena, con un hueco de 320 px alrededor de la nave al empezar. Paran todas las balas: las tuyas, las enemigas, el láser y los rebotes. La nave choca con ellas. Los enemigos pasan por encima (igual que con las paredes de la arena). |
| Tormenta de iones | 4 | +25 dinero, +3 minerales | Todo se oscurece menos un círculo de 260 px alrededor de la nave, que a veces parpadea y se encoge. Las balas enemigas brillan por encima de la oscuridad, y donde un enemigo dispara se ilumina un momento. El HUD dice «Radar sin señal». |

## Objetivos
| Evento | Desde el piso | Extra | Cómo se juega |
| --- | --- | --- | --- |
| Cazar al fugitivo | 3 | +40 dinero, +6 minerales, +1 objeto | La arena crece a 4000 × 4000 para ese piso. Una nave dorada aparece a 1100 px y huye (255 px/s; la tuya va a 320). Si te acercas a menos de 330 px, acelera a 560 px/s durante 0,7 s (cada 2,6 s). Si la pierdes de vista (más de 1100 px), se relaja y deriva. Tiene 750 de vida y 35 s para saltar; un anillo alrededor y el HUD marcan el tiempo. Una flecha en el borde de la pantalla dice dónde está. Si la destruyes suelta 10 de chatarra y ganas el extra; si salta, no. La oleada sigue normal y el piso acaba al limpiarla. |

Decisiones mías, por confirmar con Juan: las cifras de arriba, que la persecución no tenga paredes (la pantalla es la pared), que los enemigos atraviesen las rocas y que el fugitivo no dispare.

## Cámara
La cámara ya no es hija de la nave (`RunCamera`): la sigue con suavizado y se adelanta un poco hacia donde apunta el ratón (20 % de la distancia, máximo 220 px), así se ve más de lo que tienes delante.

## Probar cámara y exploración
- Escena `game/tests/exploration_sandbox/exploration_sandbox.tscn` (F6): la partida real con 3000 de casco y un evento en cada piso. 1 persecución, 2 asteroides, 3 tormenta de iones, 4 fugitivo (reinicia la partida).
- Prueba automática: `godot --headless --path game -s res://tests/events/exploration_events_test.gd`.

## Eventos de la tanda del 22-12-2026 (issue #209)
Juan los eligió entre ocho propuestas con dos dibujos y dos sonidos cada una (descartó los géiseres de plasma). Los marcados con «espera» no dejan acabar el piso hasta que el evento se decide, aunque ya no queden enemigos.

| Evento | Desde el piso | Extra si sale bien | Cómo se juega |
| --- | --- | --- | --- |
| Tren de carga (espera) | 3 | +1 objeto si caen los 3 vagones | La vía parpadea 1,6 s y el tren cruza la arena a 300 px/s, 3 veces, cerca de la nave. La locomotora es blindada. El contenedor (240 + 20 × piso de vida) da 12 de dinero; la cisterna (igual) da 3 minerales y explota (450 de daño a enemigos a 130 px, 1 a la nave a menos de 78 px); el blindado (42 + 2 × piso) da una carta. Ese botín se cobra al momento. Atropella: 40 de daño a los enemigos, 1 a la nave. |
| Bóveda sellada | 2 | 1 objeto clave o mejor | Un círculo de 230 px (Juan pidió el área más grande que en la imagen). Cada cerrojo se abre con 5 enemigos destruidos dentro. En oleadas pequeñas pide menos (mínimo 2): entre los tres nunca hace falta más del 55 % de la oleada. |
| Torretas abandonadas | 2 | +15 dinero con las 3 vivas | 3 torretas apagadas. A menos de 90 px durante 3 s se encienden y disparan al enemigo más cercano (430 px, el 60 % del daño de la nave cada 0,35 s). Encendidas, los enemigos pueden romperlas (14 + piso de vida). |
| Bombardeo orbital | 3 | +4 minerales por bombardeo (máx. 3) | 3 relés a 300 px del centro del triángulo. Al tocar el primero hay 12 s para los otros dos; entonces cae el bombardeo: 30 + 4 × piso de daño a todo enemigo en pantalla y borra las balas enemigas. Recarga de 6 s. |
| Nidos (espera) | 2 | +3 minerales por nido | 3 nidos (300 + 30 × piso de vida) eclosionan a los 25 s: 5 crías del Enjambre cada uno. Laten más rápido según se acerca la hora. |
| Carrera de aros (espera) | 2 | +20 dinero con 5 de 8; además 1 carta con los 8 | Los aros se cruzan en orden. El primero espera 8 s y los demás 5 s; si se acaba, ese aro se pierde y se enciende el siguiente. Cada aro da +40 % de velocidad durante 1 s. |
| Asalto a la fragata (espera) | 6 | +1 objeto y 14 de chatarra | Cruza la arena a 75 px/s y no choca con nada. 4 cañones (260 + 30 × piso de vida) que apuntan a la nave y disparan pares de balas cada 2,6 s. |

Decisiones mías, por confirmar con Juan: todas las cifras.

Probar: escena `game/tests/field_events_sandbox/field_events_sandbox.tscn` (F6), teclas 1-7 para cambiar de evento, F5 limpia la oleada, H repara. Prueba automática: `godot --headless --path game -s res://tests/events/field_events_test.gd` (`-- --only=nests` para uno solo). Dibujos: `tools/event_sprites/export_event_sprites.py`.
