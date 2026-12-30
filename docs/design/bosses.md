# Jefes

## Qué jefe sale en cada etapa
Cada etapa tiene una sola temática y su jefe es de esa temática (issue 306). Si la temática tiene varios, o puede venir un raro, se sortea al llegar (`WaveData.boss` + `boss_options`, peso `BossData.roll_weight`). Una temática sin jefe no sale en las etapas 1-3: al crear su jefe entra sola en el sorteo.
| Piso | Jefes | Raro (peso 0,35) |
| --- | --- | --- |
| 7 | Sanguijuela madre (Criaturas), Corsario Ancla (Piratas), Draga Carroñera (Derrelictos), La Tuneladora (Consorcio Minero), El Maestro de Pista (Circo Errante) | |
| 14 | Fortaleza torreta (Orden), Oráculo del Vacío (Culto), Medusa de Nebulosa (Nebulosa), Medianoche (Relojeros) | Doble Espejo, El Eco |
| 20 | Forja Titán (Titanes), Sierpe Orbital (Máquinas), El Rey Apagado (Eclipse), Fuente Desconocida (La Señal) | Doble Espejo (vida ×2,4) |
| 24 (etapa secreta) | Núcleo Singular (Culto del vacío) | |

La Fortaleza reforzada era el jefe final provisional: ya no sale en la partida, pero sigue en el panel Test.

Un jefe es el enemigo principal de un piso. Todo su balance vive en `game/data/bosses/` (`.tres`): cambiar vida, velocidad o ataques no requiere tocar código.

## Reglas comunes (todos los jefes)
- **Vida grande y una sola barra.** La barra aparece arriba, en el centro, con el nombre del jefe y la fase. Tras cada golpe queda un rastro blanco que se vacía poco a poco, y hay una muesca en cada cambio de fase.
- **Fases al 66 % y al 33 % de vida** (`phase_thresholds`). Cada fase acelera todos los ataques un 25 % (`phase_tempo_step`).
- **Ataques avisados.** Antes de golpear, el jefe brilla y marca en el suelo dónde va a caer el ataque: una franja (embestida), un cono (abanico de balas) o un anillo (espiral o crías). El aviso parpadea más rápido justo antes del golpe.
- **Entrada avisada.** Durante 1,2 s (`intro_time`) un anillo marca dónde aparece; mientras tanto no recibe ni hace daño.
- **Al vencerlo termina el piso**: desaparecen sus esbirros, sus balas y los escuadrones que faltaban por salir.
- **Recompensa especial:** el doble de dinero y minerales, y 3 objetos para elegir en vez de 2, uno de ellos raro (si quedan raros sin tener).
- Choca: tocar al jefe quita 120 de casco (`contact_damage`), con la invulnerabilidad normal de la nave.

## Sanguijuela madre (`mother_leech.tres`, piso 7, fin de la etapa 1)
Una sanguijuela enorme que se divide al perder vida.
| Fase | Vida | Cuerpos |
| --- | --- | --- |
| 1 | 100–66 % | 1 cuerpo grande |
| 2 | 66–33 % | Cada cuerpo se parte en 2 (más pequeños y un 30 % más rápidos) |
| 3 | 33–0 % | Cada cuerpo se parte otra vez: hasta 4 |

- La vida es compartida: cada cuerpo guarda su parte y al dividirse la reparte a la mitad. La barra es la suma.
- **Embestida:** cada cuerpo, cada ~4,5 s, fija una dirección, marca una franja de neón durante 1,4 s (1,25 s en la fase 2 y 1,14 s en la 3) y carga por ella a 720 px/s.
- **Crías:** cada 8 s uno de los cuerpos brilla 1 s (anillo del color de las crías) y suelta 3 crías de sanguijuela (`leechling`), que cuentan para el piso.
- Vida total 400. Además, desde el segundo 20 llega una pareja de sanguijuelas cada 20 s.

## Fortaleza torreta (`fortress.tres`, piso 14, fin de la etapa 2; `fortress_elite.tres` solo en el panel Test)
Una estación fija: un núcleo con escudo y 4 torretas que giran a su alrededor.
- Vida = núcleo (300) + 4 torretas (175 cada una) = 1000.
- **Escudo:** mientras quede una torreta, el núcleo para las balas pero no recibe daño.
- **Abanico:** la estación se detiene, cada torreta marca un cono hacia la nave (0,9 s) y dispara 5 balas en 50°. Lo hace 2 veces seguidas.
- **Espiral:** un anillo avisa 1 s; luego la estación gira rápido 3 s y cada torreta dispara hacia fuera, dibujando brazos en espiral.
- **Núcleo expuesto:** sin torretas cae el escudo y el núcleo dispara solo: abanicos de 9 balas más anchos y una espiral de 5 brazos.
- Las fases de la fortaleza están en 67 % y 34 % para que coincidan con «la mitad de las torretas destruidas» y «núcleo expuesto».
- En el piso salen escuadrones al azar (perseguidores, bombarderos o parpadeadores) cada 10 s desde el segundo 8, para obligar a moverse.
- La vida total es la suma de núcleo y torretas: lo que la aumente (Marca de cazador) debe aumentar cada pieza (`Boss.scale_max_health`), o el jefe queda con vida que nadie puede quitar.
- **Fortaleza reforzada** (solo en el panel Test): núcleo 4500 + 6 torretas de 2250 = 18000 de vida, fases al 63 % y 26 % (alineadas con las torretas) y cada fase un 35 % más rápida.

## Corsario Ancla (`corsair.tres`, piso 7)
Un galeón que pelea de costado. Delante y detrás no llega la andanada.
- Vida 4000. Tiene 8 cañones; cada uno es una pieza con 160 de vida (que también cuenta para el jefe). Los rotos vuelven en la siguiente fase.
- **Andanada:** marca una franja por cañón 0,9 s y dispara 4 balas por cada uno. Fase 1: solo el lado que mira a la nave; después, los dos.
- **Minas de abordaje:** 3 anillos dorados alrededor de la nave que explotan y sueltan 6 balas.
- **Ancla (fase 2):** una línea roja sigue a la nave 0,8 s, se congela 0,4 s y sale el ancla. Si toca, quita 1 y arrastra la nave hacia él. Con la nave intangible no engancha.
- **Abordaje (fase 3):** cada 11 s llama 3 chatarreros (máximo 7 enemigos).

## Oráculo del Vacío (`oracle.tres`, piso 14)
Las balas que dan en sus espejos vuelven a la nave en rosa.
- Vida 15000. **Espejos** (750 de vida, no cuentan para el jefe): 2 que se interponen y, en fase 3, 4 en órbita. Los rotos vuelven en la siguiente fase.
- **Letanía:** marca un cono y barre 15 orbes que dibujan una curva; desde la fase 2, dos curvas cruzadas.
- **Salto:** cada 6 s se teletransporta entre 3 puntos de un círculo alrededor de la nave (nunca a menos de 210 px).
- **Clones (fase 2):** tras cada salto aparecen 2 copias. Solo el verdadero tiene sombra.

## Forja Titán (`forge.tres`, piso 20, jefe final)
Un herrero que camina despacio hacia la nave y fabrica torretas.
- Vida 39900. **Martillo:** círculo rojo 1,15 s donde está la nave, golpe de 120 y dos ondas de 14 balas. Durante 2,2 s el horno queda abierto y recibe el doble.
- **Cintas** (2600 de vida cada una, cuentan para el jefe): sacan una torreta cada 8 s (máximo 5 enemigos). La segunda arranca en la fase 2. Una cinta rota no vuelve.
- **Colada (fase 2):** 3 charcos entre el jefe y la nave que queman 4,5 s.
- **Horno abierto (fase 3):** siempre recibe ×1,4 y dispara abanicos de 9 balas.

## Doble Espejo (`mirror.tres`, pisos 14 y 20, raro)
Una copia de cristal de la nave que llevas, sea cual sea (`MirrorSkin`).
- Vida 15000 (36000 en el piso 20). Vuela por donde estaba la nave hace 1 s, sin acercarse a menos de 190 px.
- **Tu arma:** ráfagas con tus cañones, abanico y disparo trasero (hasta 7 balas), al 55 % de tu cadencia.
- **Esquirlas:** cada 9 % de vida perdida suelta 9 balas.
- **Tu carta (fase 2):** enseña una carta de tu mano 1 s y la usa a su manera: defensa = se cura un 4 % (máximo 2 veces por pelea, `max_card_heals`; después, anillo de balas), movimiento = salta al otro lado, el resto = anillo de 18 balas.
- **Dos copias (fase 3):** comparten la vida.

## Núcleo Singular (`singular.tres`, piso 24, jefe verdadero)
Un núcleo quieto en el centro que arrastra la nave (hasta 45 px/s; 140 en el colapso, la nave más lenta escapa). No arrastra sus balas.
- Vida 34000. **Anillo exterior:** para tus balas; se dispara por sus 3 huecos. **Anillo interior (fase 2):** 4 huecos y gira al revés. **Fase 3:** se rompen los dos.
- **Alineación:** los huecos se giran hacia la nave 0,9 s y salen espirales de 4 brazos durante 4,5 s. Es el momento de disparar.
- **Colapso:** 2 s de arrastre fuerte con un círculo que se cierra; quien siga a menos de 210 px recibe 2. Después salen de 2 a 4 anillos de 26 balas, uno más por fase.

## Jefes de temática (issue 308)
Los ocho comparten base, `StagedBoss` (`entities/bosses/staged/`): un cuerpo que se acerca despacio y ataques escritos como pasos en el tiempo con `after()`. Un jefe nuevo solo define `_next_attack()` y lo que dibuja.

**Piso 7 (vida 4000)**
- **Draga Carroñera** (`dredger`): un cono de succión te arrastra a 120 px/s y trae 4 chatarras. Cada una que llega le da 100 de escudo (máximo 400). Con la compuerta abierta recibe el doble. Fase 2: escopeta de 7 balas. Fase 3: dos conos a la vez.
- **La Tuneladora** (`borer`): marca un túnel y embiste por él rompiendo rocas; alterna con derrumbes avisados con círculo. Fase 2: dinamita de 4 s de mecha; si estalla a su lado le quita un 5 %. Fase 3: dos túneles que se cruzan.
- **El Maestro de Pista** (`ringmaster`): pelotas que rebotan dos veces, con todo el camino dibujado antes. Fase 2: globos, los dorados dan 1 de energía y los rayados que tiemblan son bombas. Fase 3: dos focos más lentos que la nave; si te pillan, cañonazo.

**Piso 14 (vida 15000)**
- **Medusa de Nebulosa** (`medusa`): escondida en la niebla recibe el 35 % del daño. Su pulso (3 anillos con hueco) la deja a la vista 3,2 s. Tres nubes roban 1 de energía por segundo. Fase 2: 4 anillos y rayos. Fase 3: el anillo que te da bloquea una carta 4 s.
- **Medianoche** (`midnight`): **hay que pelear cerca.** Fuera de la esfera del reloj es noche cerrada con estrellas, que tapa el fondo, y la nave recibe 60 de daño a los 0,8 s y luego cada 1,2 s. La esfera empieza en 1000 px, se cierra más despacio de lo que vuela la nave y queda en 460, 410 y 360 px según la fase. Todo ocurre al dar la hora. La línea dorada se cierra en ese momento y suenan tres tics antes. Horas 1-4: agujas congeladas que salen a la vez. Horas 5-8: la manecilla barre la parte roja. Horas 9-12: las dos cosas. Tras las doce descansa 5 s y recibe el doble.

**Piso 20 (vida 39900)**
- **Sierpe Orbital** (`orbital`): cabeza y 9 engranajes de 1900 de vida que cuentan para la barra. Romper uno la parte en dos y la cola sigue sola, un 25 % más rápida. La cabeza está blindada hasta romper 3 (o la fase 3). Andanada de cabeza a cola, embestida con franja y, desde la fase 2, cerco.
- **El Rey Apagado** (`king`): apaga la arena; sus balas, los faroles y la sombra siempre se ven. Con escudo recibe el 30 %. Tres de cuatro faroles encendidos (se encienden a tiros) se lo quitan 9 s. Fase 2: destello de 120 de daño, a salvo dentro del círculo violeta. Fase 3: dos destellos seguidos con la sombra en movimiento.
- **Fuente Desconocida** (`source`): repite el martillo de la Forja, el ancla del Corsario, la letanía del Oráculo y el corte del Doble Espejo; una silueta magenta enseña cuál. Dos antenas la curan 7 por segundo cada una, sin deshacer una fase. Fase 2: cada ataque se repite 1,1 s después en el mismo sitio, más flojo. Fase 3: dos ataques a la vez.

## Sprites y sonidos
- PNG en `game/assets/textures/bosses/`, hechos con `tools/boss_sprites/` (`designs.py` y `designs_themes.py` tienen 3 versiones por jefe; `LOOK` en `export_boss_sprites.py` elige). El juego les pone el anillo (`BossSprites`).
- Cada jefe tiene `boss_roar_`, `boss_phase_`, `boss_death_` y `boss_shot_` + id, y su efecto propio: `corsair_anchor`, `oracle_reflect`, `forge_hammer`, `mirror_shatter`, `singular_collapse`, `singular_eject`. Los de los ocho jefes de temática salen de `python3 tools/audio/boss_theme_sounds.py --game`.

## Crear o ajustar un jefe
- **Ajustar:** abre el `.tres` de `game/data/bosses/` en el inspector y cambia valores.
- **Piso de jefe:** en un `WaveData` (`game/data/waves/`), rellena `boss` y `boss_start_time`. Los escuadrones de `spawns` siguen funcionando como en cualquier piso.
- **Jefe nuevo:** necesita código (Gameplay): un script que extienda `Boss`, sus piezas (`BossPart`) y sus datos (extienden `BossData`). Ver `docs/architecture/contracts/waves.md`.

## Cómo probarlos
- `game/tests/boss_sandbox/boss_sandbox.tscn` (F6): 1 = Sanguijuela madre, 2 = Fortaleza torreta, 3 = Forja Titán, 4 = Corsario Ancla, 5 = Oráculo del Vacío, 6 = Doble Espejo, 7 = El Eco, 8 = Núcleo Singular; con Mayús: 1 = Draga Carroñera, 2 = La Tuneladora, 3 = El Maestro de Pista, 4 = Medusa de Nebulosa, 5 = Medianoche, 6 = Sierpe Orbital, 7 = El Rey Apagado, 8 = Fuente Desconocida; K = quitar 10 % al jefe, H = reparar la nave.
- En la partida (F5) son los pisos 7, 14 y 20.

## Ataque extra en Amenaza 5
Solo en la última fase, encima de sus ataques normales, siempre con aviso y 60 de daño por impacto.

| Jefe | Ataque | Cómo se esquiva |
|---|---|---|
| Sanguijuela madre | Marea ácida: seis salpicaduras que dejan charcos 3,5 s | Salir entre los círculos |
| Corsario Ancla | Campo minado: un muro de minas estalla en orden | Pasar por el hueco |
| Fortaleza torreta | Cruz de láseres: cuatro rayos y luego cuatro más entre ellos | Cambiar de hueco entre las dos tandas |
| Oráculo del Vacío | Eclipse: un círculo de orbes se cierra sobre ti | Salir por la abertura |
| Doble Espejo | Corte de cristal: tres rayos por copia | Quedarse entre dos rayos |
| Núcleo Singular | Fracturas: cuatro rayos en cruz desde el núcleo, uno hacia ti | Quedarse entre dos rayos |
| Forja Titán | Martilleo: cuatro golpes seguidos te persiguen | No dejar de moverse |
| Los ocho jefes de temática | Rayo recto hacia ti (el ataque extra común) | Salir de la franja |
