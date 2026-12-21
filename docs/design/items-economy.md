# Objetos de economía, efectos de piso y riesgo

13 objetos nuevos que usan los efectos con lógica propia (`ItemEffect`, ver `items.md` y el PR de objetos de defensa). Todos entran en el catálogo normal (`item_pool.tres`).

## Chatarra (dinero que sueltan los enemigos)
- Cada enemigo que **destruye la nave** suelta una pieza de chatarra dorada con un 35 % de probabilidad. Vale 1 de dinero.
- Se recoge volando por encima. Dura 9 s en el suelo y parpadea los 2 últimos.
- Con el **Imán de chatarra** todas las piezas vuelan solas hacia la nave, estén donde estén, y no caducan mientras vuelan.
- Es aparte del dinero de la recompensa del piso (10 + 5 × piso), que no cambia.

## Economía
| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Imán de chatarra | `scrap_magnet` | Común | La chatarra vuela sola hacia ti |
| Contrato minero | `mining_contract` | Común | Minerales de la recompensa ×1,5; −1 de vida máxima (con 5 de vida, −10 % redondeado da −1) |
| Interés compuesto | `compound_interest` | Poco común | Al empezar cada piso ganas el 10 % del dinero que tienes (redondeado hacia abajo) |
| Botín de jefe | `boss_loot` | Poco común | Al vencer a un jefe recibes un objeto al azar gratis, además de la oferta normal |

La Tarjeta VIP queda fuera hasta que exista la tienda.

## Efectos al entrar a un piso
| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Pulso EMP | `emp_pulse` | Común | Al empezar el piso, los enemigos van un 30 % más lentos durante 5 s (también los que aparecen en esos 5 s). Un anillo azul sale de la nave |
| Radiación | `radiation` | Poco común | Durante el piso, cada 2 s todos los enemigos pierden 1 de vida, pero nunca bajan de 1 (no remata). El jefe también pierde 1 |
| Miedo | `fear` | Común | El primer escuadrón de cada piso aparece con la mitad de vida (redondeando hacia arriba) |
| Gravedad invertida | `inverted_gravity` | Común | Todas las balas enemigas, también las de los jefes, van un 20 % más lentas |
| Sabotaje | `sabotage` | Común | Los enemigos que disparan tardan el doble en hacer su primer disparo |

## Riesgo y recompensa
| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Cañón de cristal | `glass_cannon` | Raro | Balas ×2 de daño; −50 % de vida máxima (5 → 2) |
| Modo frenesí | `frenzy` | Poco común | Cadencia + (vida que falta / vida máxima) × 100 %: con 1 de 5, +80 % |
| Apuesta | `gamble` | Poco común | +50 % de probabilidad de escuadrón en cada piso; lo que pase del 100 % trae un segundo escuadrón (del piso 7 en adelante ≈ +50 % de enemigos); dinero de la recompensa y de la chatarra ×2 |
| Cazarrecompensas | `bounty_hunter` | Común | En cada piso, un enemigo al azar de la primera mitad lleva un anillo dorado; si lo destruyes suelta 10 piezas de chatarra. Las minas no se marcan |

## Cómo se combinan
- Los multiplicadores se multiplican entre sí (dos ×2 dan ×4) y las probabilidades de escuadrón extra se suman (máximo 100 %).
- Frenesí recuerda exactamente cuánto añadió, así que convive con las cartas y con Gatillo fino.
- Interés compuesto cuenta el dinero al empezar la oleada, ya con la recompensa del piso anterior.

## Probar
- Pruebas: `godot --headless --path game -s res://tests/items/economy_items_test.gd`.
- A mano: `game/tests/economy_sandbox/economy_sandbox.tscn` (F6) es la partida real empezando con 100 de dinero y 8 de estos objetos ya recogidos. Cambia la lista en el inspector para probar otros.
