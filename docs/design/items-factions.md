# Objetos de las facciones nuevas

23 objetos elegidos por Juan (2026-12-24, issue 243). Salen como cualquier objeto, en cualquier piso.

| Facción | Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- | --- |
| Consorcio Minero | Casco de obra | `hard_hat` | Relleno | Al chocar con una roca la rompes y suelta 1 de chatarra. Las rocas que estallan no te hacen daño. |
| Consorcio Minero | Vagoneta | `ore_cart` | Mejora | Una vagoneta da vueltas por el borde de la arena. Recoge la chatarra que toca y hace 150 de daño a quien atropella. |
| Consorcio Minero | Carga adhesiva | `sticky_charge` | Clave | Cada octavo disparo pega una carga al enemigo. Estalla a los 1,5 s y hace 180 de daño alrededor. |
| Consorcio Minero | Veta madre | `mother_lode` | Legendario | Cada piso aparece con 3 rocas de oro. Al romperlas dan 5 minerales y estallan en esquirlas que hacen 120 de daño. |
| Circo Errante | Boleto premiado | `prize_ticket` | Relleno | Al limpiar cada piso hay sorteo: 1 de cada 4 veces ganas 20 de dinero. |
| Circo Errante | Algodón de azúcar | `cotton_candy` | Mejora | Los enemigos que destruyes dejan una nube pegajosa 2 s. Quien la cruza va un 40 % más lento. |
| Circo Errante | Pelota de goma | `rubber_ball` | Clave | Cada sexto disparo lanza una pelota gigante que rebota 6 veces en paredes y enemigos, con +20 % de daño por rebote. |
| Circo Errante | Chistera del maestro | `ringmaster_hat` | Legendario | Cada piso toca un número al azar. Cuchillos: atraviesas 2 enemigos más. Fuego: tus balas dejan brasas. Trapecio: +30 % de velocidad y disparo. |
| Relojeros | Cuerda extra | `spare_mainspring` | Relleno | Cada 12 s disparas un 30 % más rápido durante 2 s. Un tictac te avisa antes. |
| Relojeros | Reloj de bolsillo | `pocket_watch` | Mejora | Las balas enemigas que pasan a menos de 150 px de ti van un 25 % más lentas. |
| Relojeros | Minuto prestado | `borrowed_minute` | Clave | Cuando te golpean, el daño llega 5 s después. Si destruyes 6 enemigos o limpias el piso antes, no llega. Un reloj sobre tu nave muestra la cuenta. |
| Relojeros | Las doce en punto | `midnight_bell` | Legendario | Tus balas se quedan quietas en el aire. Cada 3 s suena la campana y salen todas hacia tu cursor con +60 % de daño. |
| Micelio | Sombrero escudo | `cap_shield` | Mejora | Una seta crece delante de tu nave y para 3 balas. Vuelve a crecer a los 8 s. |
| Micelio | Red de raíces | `root_network` | Clave | Al darle a un enemigo, unas raíces lo unen 4 s a los 3 más cercanos: el 30 % del daño que recibe uno pasa a los demás. |
| Micelio | Cuerpo fructífero | `fruiting_body` | Legendario | Los enemigos que destruyes dejan setas tuyas, hasta 8. Dos setas cercanas se unen con un hilo que quema 9 por segundo. |
| Corte del Eclipse | Farol | `lantern` | Relleno | Los enemigos a menos de 200 px de tu nave reciben un 10 % más de daño. |
| Corte del Eclipse | Corona rota | `broken_crown` | Mejora (maldito) | +40 % de daño. Maldición: los bordes de la arena quedan a oscuras en todos los pisos. |
| Corte del Eclipse | Sombra propia | `own_shadow` | Clave | Una sombra repite tu recorrido 1 s después y dispara contigo con el 25 % de tu daño. |
| Corte del Eclipse | Eclipse total | `total_eclipse` | Legendario | Cada 20 s hay un eclipse de 3 s: se borran las balas enemigas y ningún enemigo dispara. |
| La Señal | Ruido blanco | `white_noise` | Relleno | 1 de cada 10 balas enemigas se deshace en estática a medio camino. |
| La Señal | Antena casera | `homemade_antenna` | Mejora | Cada piso se planta una antena en la arena. Dentro de su círculo, la energía de las cartas se recarga el doble de rápido. |
| La Señal | Copia de seguridad | `backup_copy` | Clave | Cada décimo enemigo que destruyes vuelve 8 s como copia rota que pelea de tu lado. |
| La Señal | Fuente desconocida | `unknown_source` | Legendario | Al empezar cada piso, uno de tus objetos al azar cuenta doble hasta que lo limpies. |

## Cómo funcionan
- Cada efecto vive en un archivo de `game/systems/items/effects/`, con sus números exportados y una clase interna `Runtime`. Dibujan con `add_sketch()` (coordenadas globales).
- Micelio no entra como facción, pero Juan aprobó tres de sus objetos.
- Casco de obra: pone `RockBreakerEffect.BLAST_PROOF` en la nave. Toda explosión de roca que dañe a la nave debe mirar ese meta antes.
- Veta madre: sus rocas las rompen las balas y el láser (`take_bullet` en el cuerpo que hace de pared). Las rocas normales siguen siendo irrompibles.
- Minuto prestado: los golpes se apuntan en orden y las bajas pagan el más viejo. Al limpiar el piso se perdonan todos.
- Las doce en punto: `MidnightBehavior` es dueño del movimiento hasta la campana; luego siguen bumerán, órbita o hélice. Números en `BulletSynergies` (grupo Midnight). Con el láser no hace nada, porque no hay balas.
- Eclipse total: `EnemyProjectilePool.fire_locks`. Calla las balas de los jefes, no sus rayos ni sus embestidas.
- Fuente desconocida: solo dobla objetos que se pueden devolver enteros (`BORROWABLE`): stats menos vida máxima, cambios de bala y efectos que no dejan rastro.
- Farol ilumina además los bordes oscuros de Corona rota.

## Desbloqueo
Los de relleno, los de mejora (menos Corona rota) y Carga adhesiva están abiertos desde el principio. Los demás de clave, los legendarios y Corona rota se reparten en hitos que ya existían.

Prueba: `godot --headless --path game -s res://tests/items/faction_items_test.gd`.
