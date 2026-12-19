# Objetos de ataque (cambian la forma de disparar)

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Doble cañón | `twin_barrel` | Poco común | Dos balas en paralelo, separadas 14 px (con el Prisma: dos abanicos) |
| Disparo trasero | `rear_guard` | Común | Cada bala sale también hacia atrás, desde la cola de la nave |
| Rebote | `ricochet` | Común | Las balas rebotan 2 veces en las paredes y duran ×1,3; tras rebotar pueden volver a golpear al mismo enemigo |
| Carga | `capacitor` | Poco común | Tras 1,5 s sin disparar, la siguiente ráfaga hace ×5 de daño y sale ×1,8 de grande. Un brillo en la punta de la nave avisa |
| Cadena eléctrica | `arc_coil` | Poco común | Cada impacto salta a 2 enemigos más (radio 170 px, de uno a otro) con la mitad del daño (mínimo 1) |
| Láser continuo | `beam_emitter` | Raro | Cambia las balas por un rayo mientras mantienes el clic. Quema a todos los enemigos que toca, tantas veces por segundo como tu velocidad de ataque, con el daño de una bala. Llega hasta el alcance de las balas o la primera pared |
| Misiles en órbita | `orbit_missiles` | Raro | 2 drones giran alrededor de la nave y, sin que dispares, lanzan 1 misil teledirigido por segundo cada uno al enemigo más cercano (radio 520 px), con la mitad de tu daño |

Sinergias:
- El láser usa la misma ráfaga que las balas: Prisma, Doble cañón y Disparo trasero le añaden rayos. Calibre pesado lo ensancha, Bobina de riel lo alarga y Cadena eléctrica salta desde el enemigo más cercano del rayo. Rastreo, metralla, rebote y carga no le afectan.
- Los misiles de los drones heredan perforar, metralla, rebote y cadena de tus balas.
- Carga se aplica a toda la ráfaga (cada bala del Prisma, del Doble cañón y la trasera).
- Láser continuo + Doble cañón / Prisma divisor / Disparo trasero: un rayo por cada bala de la ráfaga.
- Láser + Rebote (issue #34): el rayo se refleja en las paredes tantas veces como rebotarían las balas.
- Láser + Cadena eléctrica con 2 o más rayos (issue #34): arcos eléctricos unen las puntas de los rayos (y cierran la figura con 3 o más) y queman lo que los cruza con el daño de la cadena. Además, cada rayo sigue soltando su arco desde el enemigo más cercano.

Prueba: `tests/items/attack_items_test.gd`.
