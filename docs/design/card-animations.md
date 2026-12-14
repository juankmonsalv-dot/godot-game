# Cartas: tarjetas perforadas animadas

Issue #54. Juan (2026-12-14): las cartas deben verse como **tarjetas perforadas** (punch cards) que la nave mete en su lector, muy distintas de los objetos. Las animaciones deben dejar claro si una carta funcionó, si está activa, si está recargando y cuántos usos le quedan.

## Aspecto
- Tarjeta apaisada (250 × 160) con la esquina superior izquierda cortada, borde neón del color del tipo y números de columna impresos arriba.
- Abajo, una tira de agujeros perforados: el patrón sale del id de la carta, así cada carta siempre tiene la misma "firma".
- Usos (si la carta tiene más de 1): agujeros redondos abajo a la derecha. Cada uso **perfora** uno (queda oscuro con un anillo).
- Hueco vacío (mientras se roba la siguiente): contorno discontinuo del lector.

## Animaciones (todas con Tweens, sin trabajo por fotograma en reposo)
| Momento | Qué se ve |
|---|---|
| Robar | La tarjeta sube desde abajo hasta su lector y destella. Un piso nuevo entra carta por carta. |
| Usar | Una línea de lectura barre la tarjeta, destello del color del tipo y un pequeño golpe hacia arriba. |
| Usar y sigue en la mano | Igual, y se perfora un agujero de uso con un anillo. |
| Vuelve a la baraja | Una copia se lee, sube y vuela encogiéndose hasta la bandeja DESCARTE. |
| Rebarajar | Una silueta pasa de DESCARTE a MAZO y los números laten. |
| Recarga (cooldown) | Velo oscuro con "RECARGANDO x.x s" y una barra que se llena abajo. |
| Lista otra vez | Anillo que sale de la tarjeta y destello. |
| Sin energía | La tarjeta tiembla con destello rojo, el costo se pone rojo y late, la barra de energía parpadea en rojo. |
| Alcanza la energía | La tarjeta deja de estar atenuada y suelta un anillo suave. |
| Interferencia (tormenta solar) | Tinte rojo y franjas de estática que se mueven. |
| Efecto activo | Etiqueta encima de la mano con el nombre y una barra que se vacía; parpadea el último segundo; "piso" si dura todo el piso. |

## Piezas (`game/ui/cards/`)
- `CardView`: una carta. Anima el nodo interno `Body`, no el botón, para que funcione dentro de contenedores.
- `PunchCardFace` dibuja la tarjeta; `CardFx` dibuja destello, línea de lectura, anillo y velo de recarga.
- `CardHandView`: la mano entera; `bind(card_hand)` y escucha sus señales. Lo usan el HUD y el sandbox.
- `CardDeckPile`: bandejas MAZO y DESCARTE. `ActiveCardEffects`: etiquetas de efectos activos.

## Señales que usa (acordadas con el hilo de profundidad de cartas)
Básicas de `CardHand` (ya en `main`): `hand_changed`, `energy_changed`, `card_played`, `card_rejected`, `slot_jammed_changed`.
Más ricas, si existen: `card_drawn`, `card_used`, `card_discarded`, `slot_cooldown_started`, `slot_ready`, `get_slot_cooldown`, `get_uses_left`, `card_effect_started/ended`, `deck_counts_changed`, `CardData.uses`. Se comprueban con `has_signal`/`has_method`, así que la mano funciona con o sin esa rama.

## Cómo probar
- Escena `game/tests/card_anim_sandbox/card_anim_sandbox.tscn` (F6). Q/E/R juegan, 1/2/3 interferencia, F llena energía, Z la vacía, N piso nuevo, B termina el piso.
- Prueba automática: `godot --headless --path game -s res://tests/card_anim/card_anim_test.gd`.

## Otros sitios donde animar (propuesta)
1. **Pantalla de recompensa**: las tarjetas salen de una impresora/perforadora y se perforan al elegir una.
2. **Objetos al recogerlos**: el objeto vuela a su ranura del HUD con su silueta (no como carta).
3. **Casco y energía**: la barra de casco tiembla y deja un rastro al recibir daño; la de energía muestra muescas por punto.
4. **Cambio de piso**: cartel "PISO 7" con barrido y la rejilla latiendo.
5. **Jefe**: entrada de la barra de jefe y aviso de fase.
6. **Dinero y chatarra**: números que vuelan al contador y lo hacen latir.
7. **Eventos**: el panel del evento entra deslizando y el resultado (éxito/fallo) se sella.
8. **Menús**: transición entre pantallas (fundido con barrido de escaneo).
