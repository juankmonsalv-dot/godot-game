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
| Lluvia de meteoros | 2 | +15 dinero, +2 minerales | Las rocas cruzan la arena desde un lado (el HUD dice de dónde) y apuntan cerca de la nave. Una línea discontinua marca su camino. Cada choque quita 1 de casco; las pequeñas se rompen al chocar. Disparando, las grandes (10 de vida) se parten en 2 medianas (4) y éstas en 2 pequeñas (1). Las rocas rotas sueltan chatarra. Cada vez caen más seguidas (de 1,1 s a 0,55 s en 45 s). No dañan a los enemigos. |
| Tormenta solar | 3 | +15 dinero, +2 minerales | Franjas de 1/12 de la pantalla de alto (75 px), horizontales, verticales o diagonales, cruzan toda la arena cerca de la nave. Brillan y parpadean cada vez más rápido durante 1,6 s y luego pasa el rayo (0,35 s). El rayo no hace daño: o frena los motores al 50 % durante 4 s (no se acumula, solo reinicia el tiempo) o bloquea una carta 6 s (sale «INTERFERENCIA» y no se puede jugar). Cada 5 s al principio y cada 3,2 s al final, con hasta 3 franjas a la vez. |
| Agujero negro | 5 | +25 dinero, +4 minerales | Aparece a 650 px o más de la nave, avisa 2,5 s con un anillo que late y luego atrae a la nave, a los enemigos y a todas las balas. La atracción crece al acercarse (fuerza / distancia). Dentro del anillo rojo atrae más rápido que los motores: punto de no retorno. Si te traga, se acaba la partida (sin escudos que valgan). Los enemigos que caen mueren sin contar como bajas tuyas (no sueltan chatarra), así que se puede usar para limpiar. Se mueve despacio por la arena. Si está fuera de pantalla, una flecha en el borde dice dónde está. |

Decisiones mías, por confirmar con Juan: las cifras de arriba, que los meteoros no dañen a enemigos, que el efecto del rayo sea al azar (mitad y mitad) y que el agujero negro mate al instante aunque tengas escudo.

## Probar
- Escena `game/tests/events_sandbox/events_sandbox.tscn` (F6): la partida real con un evento en cada piso. F1 meteoros, F2 tormenta solar, F3 agujero negro, F4 sin evento, F5 limpia la oleada (para ver la recompensa), H repara.
- Prueba automática: `godot --headless --path game -s res://tests/events/events_test.gd`.
