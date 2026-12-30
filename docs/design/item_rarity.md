# Rarezas de objetos

Los objetos pasan de 3 rarezas (común, poco común, raro) a **4 niveles**, al estilo Binding of Isaac. Cada objeto sigue siendo único por run; lo que se combina son sus efectos.

| Rareza | Nombre | Qué es | Color sugerido |
| --- | --- | --- | --- |
| 1 | Relleno | Un empujón pequeño de stats o economía. Casi nunca cambia cómo juegas. | Gris |
| 2 | Mejora | Un efecto claro o una mecánica pequeña. Abre sinergias. | Verde |
| 3 | Clave | Cambia una parte del juego (cartas, defensa, disparo). | Azul |
| 4 | Legendario | Define el build y acelera mucho las oleadas. "OP". | Dorado |

Tamaño objetivo de cada pool: **R1 36 · R2 24 · R3 14 · R4 8** (82 objetos).

> **Actualización (issue #72, 2026-12-15):** los objetos dejan de dar solo stats (eso es trabajo de las cartas). Se quitaron 21 objetos de stats (18 de relleno y Postquemador, Gatillo fino y Balas de alta velocidad de mejora) y entraron 5 de oleadas y dinero (Cebo de enjambre, Señal pirata y Caja fuerte de relleno; Imán de élites de mejora; Oleada doble clave). Pools hoy: **R1 21 · R2 22 · R3 15 · R4 9** (67 objetos, con el Mapa estelar). El relleno ya no es el pool más grande; los porcentajes de sorteo por etapa no cambian. Las tablas de abajo con los objetos borrados quedan como historia; ver `items.md`.

## Escala de los números

Los stats base los define **el tipo de nave** de la run (Juan: habrá varias naves). Los números de daño fijo de abajo son del diseño original, anteriores a las decisiones [0003](../decisions/0003-damage-unit-3.md) y [0004](../decisions/0004-hull-300-damage-30.md) (1 de entonces son 30 de hoy); valen los datos de `game/data/items/`. Están calibrados contra la nave básica actual (5 de vida, 1 de daño, 4 disparos/s, 320 px/s). Con ella, "+0,5 de daño" ya es +50 %, así que el relleno usa pasos pequeños. Cuando haya naves con stats muy distintos, revisar si conviene pasar algunos rellenos de valor fijo a porcentaje para que valgan parecido en todas.

- Daño: R1 da +0,15 a +0,25; R2 +0,5. **Requiere que el daño sea decimal** (hoy `damage` es `int`). Ver "Notas para implementar".
- Velocidad de ataque: R1 +0,2 a +0,3 disparos/s (≈ +5-8 %).
- Movimiento: R1 +20 px/s (≈ +6 %).
- Vida máxima: +1 es mucho (20 %), por eso empieza en R2.

## 1. Clasificación de los 46 objetos existentes

**Rareza 4 (6):** Láser continuo `beam_emitter`, Prisma divisor `split_prism`, Núcleo de metralla `shrapnel_core`, Misiles en órbita `orbit_missiles`, Cañón de cristal `glass_cannon`, Eco `echo`.

**Rareza 3 (12):** Doble cañón `twin_barrel`, Cadena eléctrica `arc_coil`, Carga `capacitor`, Chip buscador `seeker_chip`, Última chispa `last_spark`, Pacto de sangre `blood_pact`, Modo frenesí `frenzy`, Radiación `radiation`, Escudo de energía `energy_shield`, Batería extra `extra_battery`, Descarga `discharge`, Botín de jefe `boss_loot`.

**Rareza 2 (17):** Calibre pesado `heavy_caliber`, Punta de tungsteno `tungsten_tip`, Rebote `ricochet`, Disparo trasero `rear_guard`, Gatillo fino `hair_trigger`, Apuesta `gamble`, Interés compuesto `compound_interest`, Matagigantes `giant_slayer`, Trofeo `trophy`, Onda de rechazo `repulse_wave`, Fundición `foundry`, Arranque en caliente `hot_start`, Nanobots `nanobots`, Célula rápida `quick_cell`, Postquemador `afterburner`, Gravedad invertida `inverted_gravity`, Reciclaje `recycler`.

**Rareza 1 (11):** Bobina de riel `rail_coil`, Fase `phase_drive`, Pulso EMP `emp_pulse`, Miedo `fear`, Sabotaje `sabotage`, Imán de chatarra `scrap_magnet`, Blindaje de chatarra `scrap_plating`, Cazarrecompensas `bounty_hunter`, Seguro `insurance`, Radar de largo alcance `long_range_radar`, Contrato minero `mining_contract`.

## 2. Objetos nuevos

### Rareza 1: relleno (25 nuevos, 36 en total)

Casi todos son solo datos (`StatModifier` o `ProjectileModifier`), sin lógica nueva.

| Objeto | id | Efecto |
| --- | --- | --- |
| Munición afilada | `sharp_rounds` | +0,25 de daño |
| Cargador ligero | `light_mag` | +0,3 disparos/s |
| Pólvora fina | `fine_powder` | Balas un 10 % más rápidas |
| Cañón largo | `long_barrel` | +15 % de alcance |
| Bala gruesa | `thick_slug` | Balas un 20 % más grandes |
| Mira calibrada | `calibrated_sight` | +0,15 de daño y +0,15 disparos/s |
| Muelle de gatillo | `trigger_spring` | +0,2 disparos/s y balas un 5 % más rápidas |
| Refrigerante | `coolant` | +10 % de velocidad de ataque |
| Gatillo nervioso | `twitchy_trigger` | +0,6 disparos/s, pero −10 % de alcance |
| Lastre | `ballast` | +0,5 de daño, pero te mueves un 8 % más lento |
| Propulsor auxiliar | `aux_thruster` | +20 px/s de movimiento |
| Aletas de maniobra | `maneuver_fins` | +25 % de aceleración |
| Motor ajustado | `tuned_engine` | +10 px/s de movimiento y +10 % de aceleración |
| Aleación ligera | `light_alloy` | +5 % de movimiento y +5 % de velocidad de ataque |
| Núcleo de repuesto | `spare_core` | +0,1 de daño, +0,1 disparos/s y +5 px/s |
| Parche de casco | `hull_patch` | Al recogerlo reparas 120 de vida |
| Kit de reparación | `repair_kit` | Al recogerlo reparas todo el casco |
| Amortiguador | `shock_absorber` | +0,15 s de intangibilidad tras recibir daño |
| Condensador pequeño | `small_condenser` | La energía se recarga un 8 % más rápido |
| Chispa inicial | `starter_spark` | Empiezas cada piso con +1 de energía |
| Monedero | `coin_pouch` | Al recogerlo ganas 25 de dinero |
| Saco de mineral | `ore_sack` | Al recogerlo ganas 10 minerales |
| Cupón | `coupon` | +10 % de dinero en las recompensas |
| Detector de vetas | `ore_detector` | +15 % de minerales en las recompensas |
| Imán pequeño | `small_magnet` | +30 % de radio para recoger chatarra |

### Rareza 2: mejora (7 nuevos, 24 en total)

| Objeto | id | Efecto | Sinergia |
| --- | --- | --- | --- |
| Casco reforzado | `reinforced_hull` | +60 de vida máxima y reparas 60 | Trofeo, Nanobots |
| Balas de alta velocidad | `hv_rounds` | +0,5 de daño | Todo lo que dispara varias balas |
| Módulo crítico | `crit_module` | 10 % de probabilidad de golpe crítico (×2 de daño) | Abre la familia "crítico" |
| Balas cinéticas | `kinetic_rounds` | +10 % de daño por cada 10 % de velocidad de bala extra | Bobina de riel, Pólvora fina |
| Inercia | `momentum` | Mientras te mueves, +15 % de velocidad de ataque | Postquemador, rellenos de movimiento |
| Mira de cazador | `hunter_scope` | +25 % de daño contra enemigos con variante (Sobrecargado, Kamikaze, Titán) | Matagigantes |
| Célula sobrecargada | `overclocked_cell` | +1 de energía al limpiar cada piso | Batería extra, Eco |

### Rareza 3: clave (2 nuevos, 14 en total)

| Objeto | id | Efecto | Sinergia |
| --- | --- | --- | --- |
| Núcleo sobrecargado | `overcharge_core` | Cada carta jugada da +30 % de velocidad de ataque durante 3 s (se acumula) | Eco, Pacto de sangre, Célula rápida |
| Balas volátiles | `volatile_rounds` | Los enemigos que destruyes explotan y hacen 30 de daño alrededor | Metralla, Cadena eléctrica, Radiación |

### Rareza 4: legendario (2 nuevos, 8 en total)

| Objeto | id | Efecto | Sinergia |
| --- | --- | --- | --- |
| Duplicador | `duplicator` | Al recogerlo eliges uno de tus objetos y su efecto cuenta doble. Es la única excepción a "objetos únicos". | Cualquiera |
| Tormenta de plomo | `lead_storm` | +100 % de velocidad de ataque, pero las balas se dispersan ±10° | Todo lo que actúa "al impactar": metralla, cadena, crítico |

## 3. Probabilidades de aparición

Primero se sortea la **rareza** y luego un objeto al azar dentro de ese pool. Así un pool grande no se come a los pequeños por tener más objetos.

| Etapa (pisos) | R1 | R2 | R3 | R4 |
| --- | --- | --- | --- | --- |
| 1 (1-7) | 60 % | 28 % | 10 % | 2 % |
| 2 (8-14) | 45 % | 32 % | 18 % | 5 % |
| 3 (15-20) | 35 % | 32 % | 23 % | 10 % |

- **Jefe / Botín de jefe:** solo R3 o R4 (75 % / 25 %).
- **Mercader:** precio por rareza (sugerido 30 / 60 / 120 / 220 de dinero).
- Si el pool sorteado está vacío (ya tienes todos), se baja una rareza; si no queda nada abajo, se sube.
- En una oferta de 2 objetos, no se repite la misma rareza R4 dos veces.

## Notas para implementar

- `ItemData.Rarity` pasa a 4 valores (`FILLER`, `UPGRADE`, `KEY`, `LEGENDARY`) y `ItemPool` sortea por rareza con la tabla de la etapa, no por peso de cada objeto.
- **Decidido (Juan, 2026-12-14): el daño pasa a decimal.** El daño de la nave y de las balas es `float` para que funcionen +0,15 y +0,25, y la vida de los enemigos también acepta decimales.
- Los objetos "al recogerlo" (reparar, dinero, minerales) son instantáneos pero cuentan como objetos de la run (aparecen en el HUD).
- `Botín de jefe` y la recompensa de jefe usan `min_rarity = KEY`.
