# Audio

Todo el sonido del juego (efectos y música) es **sintético**: se genera con un script a partir de osciladores, ruido, filtros y envolventes. No hay grabaciones ni librerías de terceros (ver `audio-licenses.md`). Estilo: futurista neón y synthwave.

## Qué suena

| Familia | Sonidos |
| --- | --- |
| Armas de la nave | `shot_<nave>` (**un disparo propio por nave**, 5 variantes; ver abajo; `shot` es el genérico; si las balas crecen suenan más graves), `shot_charged` (disparo cargado), `laser_loop` (zumbido continuo mientras el láser dispara; la nave Láser usa el suyo, `laser_loop_laser`) + `laser_hit` (chisporroteo al quemar), `chain_zap` (cadena eléctrica), `drone_shot` (misiles de los drones), `ricochet` (rebote), `fragment` (metralla), `shockwave` (onda de choque) |
| Impactos | `hit` (bala contra enemigo), `hit_guard` (escudo o guardia frontal), `hit_wall`, `boss_hit` (metálico) |
| Muertes | Una **propia para cada uno de los 24 enemigos** (`enemy_death_<id>`), en 6 familias: pop (naves pequeñas), metal (acorazados y torretas), orgánica (sanguijuelas), bomba (bombarderos, minas, nodriza), eléctrica (naves de energía) y fase (parpadeador, fásico). Genéricas `enemy_death` (3 variantes) y `enemy_death_big` |
| Enemigos | Disparo por tipo (`enemy_shot_turret`, `_scatter_turret`, `_spiral_turret`, `_sniper`, `_bomber`; el resto usa `enemy_shot`), `enemy_beam` (barredor), `enemy_dash_windup` + `enemy_dash` (embestida), `enemy_blink` (teletransporte), `enemy_heal` (reparador), `enemy_spawn` (nodriza y minador), `enemy_warp` (llega un escuadrón) |
| Jefes («voces») | Cada jefe tiene su voz: rugido al aparecer, grito al cambiar de fase, muerte y disparo. **Sanguijuela madre**: voz orgánica gorgoteante con burbujas. **Fortaleza**: voz robótica con sirena, servos y bocina. **Fortaleza élite**: la misma, más grave y sucia. `boss_warn` suena con cada aviso de ataque |
| Nave | `player_hurt`, `player_death`, `shield_block`, `heal`, `low_hull_loop` (latido de alarma con el casco al mínimo: 1-2 puntos) |
| Cartas | Una por carta (`card_play_<id>`: soldadura para Reparar casco, recarga pesada, zumbido eléctrico para Sobrecarga, plasma, ráfaga, propulsores, cinta de munición, impulso, reparación de campo, lente, sobremarcha), `card_reject` (sin energía), `card_jam` (carta bloqueada por la tormenta solar), `card_draw` (llega una carta a la mano), `card_ready` (una carta de varios usos termina su recarga), `energy_full` (energía llena) |
| Objetos | Fanfarria según rareza: `item_pickup_r1` (relleno, discreta) … `item_pickup_r4` (legendario: coro, campanas y brillo). `scrap_pickup` (sube de tono con montones grandes), `reward_claim` |
| Eventos de piso | Aviso al empezar, uno por evento (`event_start_<id>`: SOS en morse para la nave en apuros, sirena para la caza, sonar para asteroides, succión grave para el agujero negro…) con respaldo por categoría (`event_start_hazard/space/objective/encounter`). `event_success`, `event_fail`, `meteor_crack`, `merchant_arrive`, `merchant_angry`, `portal`, `crystal` y `orb_<tipo>` (un sonido por orbe de Recolección), `beacon_<tipo>` (balizas especiales), `solar_stripe` (aparece una franja de la tormenta solar). Bucles: `black_hole_loop` mientras hay agujero negro, `ion_storm_loop` según la fuerza de la tormenta |
| Eventos de decisión | Una entrada por evento (`decision_open_<id>`: monitor cardíaco en la clínica, tragaperras en el casino, bocina pirata, coro en el altar del vacío, IA con voz rota…) + `decision_choose` |
| Partida | `floor_start`, `wave_clear`, `victory` (al vencer a un jefe), `game_over` |
| Interfaz | `ui_hover`, `ui_click`, `ui_back`, `pause`. Todos los botones y deslizadores suenan solos |

## Música
11 pistas en bucle perfecto (la cola de los ecos vuelve al principio): `music_menu` (92 BPM, soñadora), `music_stage1` (104 y otra versión a 100), `music_stage2` (116 y 112, con melodía), `music_stage3` (126 y 130, bajo sucio y toms), `music_boss` (140, genérica), `music_boss_mother_leech` (118, orgánica y lenta), `music_boss_fortress` (136, industrial) y `music_decision` (80, ambiente sin batería).
- La partida pone la de la etapa del piso (`WaveData.stage`), cambia a la del jefe cuando aparece (`music_boss_<id>`, si no existe `music_boss`), se apaga al vencerlo (suena `victory`) y vuelve a la etapa en el piso siguiente.
- **Canciones de facción** (`music_theme_<temática>`, dos versiones cada una): Consorcio Minero, Circo Errante, Relojeros, Corte del Eclipse y La Señal. Si la temática del piso tiene canción, suena esa en vez de la de la etapa, y al empezar suena su llegada (`theme_arrive_<temática>`). Todos los enemigos de la facción comparten disparo (`theme_shot_<temática>.wav`).
- Cada etapa tiene dos versiones: al empezar la etapa se elige una al azar, así dos partidas no suenan igual.
- Fundido cruzado de 1,2 s entre pistas. Con el menú de pausa abierto la música se oye apagada (filtro paso bajo).
- Al morir: explosión, `game_over` y la música se apaga.

## Cómo probarlo
- **Sala de sonido**: abre `game/tests/audio_sandbox/audio_sandbox.tscn` y pulsa F6. Un botón por sonido, agrupados; filtro por nombre; «Prueba: 200 enemigos mueren a la vez» demuestra el límite de voces.
- En partida: disparar, matar, recoger objetos, jugar cartas, abrir la pausa (Esc) y Opciones (General, Música, Efectos).
- Prueba automática: `godot --headless --path game -s res://tests/audio/audio_test.gd`.

## Rendimiento
- 32 voces en el mundo (se oyen desde su sitio: panorama y distancia) + 16 sin posición (interfaz, la nave). Nunca se crean reproductores durante la partida.
- Cada sonido tiene `max_voices` (copias a la vez; una nueva reemplaza a la más vieja) y `min_interval` (si suena otra vez antes, se descarta). Así 200 muertes en un frame son unas pocas explosiones.
- Limitador en el bus Master: muchas explosiones juntas no saturan.

## Disparos de las naves
Suenan cientos de veces por piso, así que todos son cortos (menos de 0,25 s), de ataque suave y sin agudos (corte en 2600 Hz), y las naves que disparan más seguido suenan más bajo por disparo. Cada vez que se duplica la cadencia inicial de la nave, su disparo baja 3,5 dB (máximo 9 dB). Una variante nunca suena dos veces seguidas. El nivel se ajusta a medio camino entre un parlante bueno y el de un celular (que no da graves), y se compara con la música.

| Nave | Sonido |
| --- | --- |
| Caza | toque seco y redondo |
| Tanque | dos golpes graves casi juntos, con un toque medio |
| Láser | zumbido grave y cálido que respira |
| Cristal | nota de vidrio apagada, por una escala suave |
| Enjambre | doble chirrido pequeño con aleteo |
| Taladro | golpe sordo y esquirlas que caen |
| Fantasma | soplo que pasa |
| Reactor | bocanada de llama que titila |
| Cultista | «om» grave muy corto a dos voces |

Se generan con `python3 tools/audio/ship_shots.py`.

## Añadir o cambiar un sonido
1. Escribe una función `sfx_<nombre>()` en `tools/audio/generate_audio.py` y añádela a `SOUNDS` o `EXTRA_SOUNDS` con su bus, volumen, variación de tono, voces e intervalo.
2. `python3 tools/audio/generate_audio.py --no-music` (o sin `--no-music` para rehacer la música; tarda unos minutos). Necesita numpy, scipy y ffmpeg.
3. Abre Godot (o `godot --headless --path game --import`) para importar los archivos nuevos.
- Facciones: `tools/audio/faction_sounds.py` (muerte y habilidad de cada enemigo), `tools/audio/music/theme_songs.py` (canciones) y `tools/audio/music/theme_effects.py` (disparo, llegada y entradas del banco). Añaden al final del banco sin renumerarlo; un `.wav` nuevo necesita `compress/mode=2` en su `.import`.
- Un sonido propio para un enemigo, jefe, carta o evento nuevo solo necesita el nombre correcto (`enemy_death_<id>`, `boss_roar_<id>`, `card_play_<id>`, `event_start_<id>`, `decision_open_<id>`): si no existe, suena el genérico. La prueba de audio falla si un enemigo, jefe, carta, evento o decisión no tiene el suyo.
- Se puede cambiar un `.wav` por otro a mano: el banco (`game/data/audio/sound_bank.tres`) apunta al archivo por su ruta. Si lo haces, apúntalo en `audio-licenses.md`.
