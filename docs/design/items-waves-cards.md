# Objetos de oleadas, dinero, cartas, chatarra, jefes y eventos

## Objetos nuevos: cartas, chatarra, jefes y eventos (issue #34)

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Célula rápida | `quick_cell` | Común | La energía se recarga un 25 % más rápido (3 s → 2,4 s por punto) |
| Descarga | `discharge` | Poco común | Cada carta jugada suelta una onda (radio 210) que hace 1 + coste de la carta de daño |
| Arranque en caliente | `hot_start` | Común | Cada piso empieza con la energía llena |
| Pacto de sangre | `blood_pact` | Raro | Si no te alcanza la energía, pagas la carta con 60 de casco (sin gastar energía) y su efecto se activa dos veces. Nunca paga los últimos 60, ni cartas que reparan, ni entre pisos |
| Fundición | `foundry` | Poco común | Cada 5 piezas de chatarra recogidas: +1 de energía |
| Blindaje de chatarra | `scrap_plating` | Común | Cada 20 piezas de chatarra recogidas: reparas 1 |
| Matagigantes | `giant_slayer` | Poco común | Los jefes reciben ×1,5 de daño (las fracciones se acumulan entre golpes) |
| Trofeo | `trophy` | Poco común | Al vencer a un jefe: +60 de vida máxima y reparación total |
| Radar de largo alcance | `long_range_radar` | Común | +25 puntos de probabilidad de evento por piso; si el evento sale bien, el dinero del piso ×1,5 |
| Seguro | `insurance` | Común | Si fallas un evento, cobras 30 de dinero igualmente |
| Onda de rechazo | `repulse_wave` | Poco común | Al recibir daño: borras las balas enemigas en radio 240 y haces 30 de daño a los enemigos cercanos |
| Postquemador | `afterburner` | Común | +20 % de velocidad de movimiento |

- Pacto de sangre (`HullPaymentEffect`): el coste en rojo con la carta encendida avisa de que se pagará con casco. Duplicado: mismo precio y un efecto más. Antes bajaba el coste 1 a cambio de −1 de vida máxima; Juan pidió otra idea.
- Ganchos: `CardHand.cost_discount`, `start_with_full_energy` y `get_card_cost()` (el HUD muestra el coste rebajado); `ScrapField.pieces_collected(count)`; `Boss.damage_taken_multiplier`; `EnemyProjectilePool.clear_in_radius()`; `ItemInventory.event_chance_bonus`, `event_money_multiplier`, `failed_event_money` (los lee `run.gd`); `Shockwave.blast()` para ondas de daño.
- Prueba automática: `tests/items/more_items_test.gd`.

## Objetos de oleadas y dinero (issue #72)

Cambian cuántos enemigos vienen y cuánto pagan, no los números de la nave. Cifras de partida, sin balance jugado.

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Cebo de enjambre | `swarm_bait` | Relleno | A los 4 s de cada piso llega un escuadrón extra de 5 perseguidores (`chaser`, 30 de vida base). Cada uno suelta 1 pieza de chatarra seguro, además del sorteo normal |
| Señal pirata | `pirate_signal` | Relleno | En 1 de cada 5 pisos, entre los 3 y 8 s, aparece un pirata (`blinker`, se teletransporta). Si lo derribas en 15 s suelta 6 piezas de chatarra; si escapa se va del campo y te roba un 15 % del dinero (mínimo 5, nunca por debajo de 0) |
| Caja fuerte | `safe_box` | Relleno | Al empezar cada piso ganas 1 de dinero por cada 10 que guardes (usa `CompoundInterestEffect` con su propio texto) |
| Imán de élites | `elite_magnet` | Mejora | +15 % de probabilidad de que un enemigo llegue como variante. En los pisos sin variantes propias (1-3) usa Sobrecargado, Titán y Kamikaze. Cada variante que destruyes suelta 3 piezas de chatarra |
| Oleada doble | `double_wave` | Clave | En los pisos sin jefe, al limpiar la oleada vuelve la misma otra vez («¡Oleada 2!»). Los pisos que la tuvieron pagan ×1,8 de dinero y minerales |

- Nada de esto pasa en pisos cuyo evento genera sus propios enemigos (`TimelineMode.NONE`). Oleada doble tampoco en pisos con jefe ni en los de «sobrevive» (`LOOP`); si un evento o el panel de Test (F3) terminan el piso, termina sin segunda oleada.
- Ganchos nuevos en `WaveSpawner` (grupo «Item effects»): `extra_affix_chance` + `extra_affixes` (se sortean después de la probabilidad propia del piso), `extra_timeline_runs` y la señal `wave_repeated(wave, wave_number)`.
- Efectos nuevos en `game/systems/items/effects/`: `SwarmBaitEffect`, `PirateSignalEffect`, `EliteMagnetEffect`, `DoubleWaveEffect`, y `KillScrapNode`, base común para «este enemigo suelta chatarra si lo matas tú». `CompoundInterestEffect` ganó `label` (texto del aviso).
- Caja fuerte hace lo mismo que Interés compuesto (Mejora, 10 %). Queda así porque lo pide el análisis; si se siente repetido, una de las dos debería cambiar.
- Prueba automática: `godot --headless --path game -s res://tests/items/wave_items_test.gd`.

## Mecánicas nuevas para los rellenos y mejoras
- `InstantEffect`: al recogerlo repara, da dinero o minerales (Parche, Kit, Monedero, Saco, parte de Casco reforzado). Cuenta como objeto de la run.
- `ScrapFieldStatEffect`: cambia una propiedad de la chatarra (Imán pequeño: radio de recogida).
- `ProjectileModifier`: `crit_chance` (Módulo crítico, ×2), `affix_damage_multiplier` (Mira de cazador), `kinetic_ratio` (Balas cinéticas: compara con la velocidad de bala con la que la nave empezó la run, así sirve para cualquier tipo de nave), `inaccuracy_degrees` (Tormenta de plomo).
- `Player.moving_attack_speed_bonus` (Inercia: cuenta como "moviéndose" por encima de 40 px/s).
- `FloorClearEnergyEffect` (Célula sobrecargada): al limpiar el piso guarda energía para el siguiente (`CardHand.bonus_energy_next_floor`).
- `CardTempoEffect` (Núcleo sobrecargado): cada carta da un buff temporal que se acumula; se borra al acabar el piso.
- `VolatileEffect` (Balas volátiles): los enemigos que matas explotan; las muertes por explosión también explotan (reacción en cadena).
- `DuplicatorEffect` (Duplicador): al recogerlo aparecen hasta 4 de tus objetos (los de mayor rareza primero) y el que recoges cuenta doble (sale "×2" en el HUD). Un objeto se duplica una sola vez y el Duplicador no se duplica a sí mismo.

Prueba: `godot --headless --path game -s res://tests/items/rarity_items_test.gd`.
