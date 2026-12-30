# Cartas del MVP

Issues #3, #55 y #71. Las cartas se juegan en tiempo real durante el piso con **Q, E y R** (una por hueco de la mano).

## Reglas
- Mano de 3 cartas. Al gastar su último uso, la carta va al descarte y el hueco roba otra tras una pausa corta (0,35 s, para que se vea el robo).
- **Costo:** energía que paga cada uso (0 a 3). Con Pacto de sangre, si falta energía se paga con casco.
- **Usos:** cuántas veces se juega antes de volver al descarte. 1 = como siempre; una carta de 3 usos se queda en la mano hasta el tercero.
- **Recarga (cooldown):** segundos que espera su hueco entre un uso y el siguiente. Solo aplica mientras le quedan usos.
- Al empezar un piso, la mano es nueva y cada carta trae todos sus usos. Las recargas y los efectos se cortan al terminar el piso.
- Energía de 0 a 3; empiezas cada piso con 1 y recargas 1 punto cada 3 s.
- Cuando el mazo se vacía, el descarte se baraja y vuelve a ser el mazo.
- **Una vez por piso** (`once_per_floor`): tras su último uso, esa copia no va al descarte y no vuelve hasta el piso siguiente. Hoy solo la tiene Lastre.
- Las mejoras con duración caducan solas; las de «resto del piso» se quitan al terminar el piso.
- Los porcentajes se suman, no se multiplican: dos «+75 %» dan +150 % sobre el valor sin cartas.

## Estados de un hueco
Lo que ve el jugador en cada hueco (`CardHand.SlotState`). Si se cumplen varios, gana el primero:

| Estado | Cuándo | Qué debe mostrar la UI |
| --- | --- | --- |
| Interferencia (`JAMMED`) | La tormenta solar bloquea el hueco | Carta tapada, no se puede jugar |
| Robando (`DRAWING`) | La carta se gastó y llega otra | Animación de descarte y robo |
| Vacío (`EMPTY`) | No quedan cartas en mazo ni descarte | Hueco vacío |
| Recargando (`COOLDOWN`) | Le quedan usos pero espera su recarga | Relleno o reloj que baja |
| Sin energía (`NO_ENERGY`) | Lista, pero no alcanza la energía | Carta atenuada |
| Lista (`READY`) | Se puede jugar ya | Carta encendida |

## Qué es una carta (regla con los objetos)
Desde el issue #71: **las cartas son los números de combate de la nave, por un rato** (velocidad, aceleración, daño, cadencia, velocidad y alcance de bala, tamaño de bala, curar, intangibilidad). **Los objetos son reglas permanentes** (sinergias, balas raras, oleadas, dinero, ruta).
Solapamiento permitido: una carta **rara, de 1 uso y costo 3** puede prestar el efecto de un objeto durante unos segundos («Rayo prestado» = Láser continuo 4 s). Usa la misma lógica del objeto (el mismo `ProjectileModifier` o la misma escena de arma), no una copia.

Además, una carta está **activa** mientras dura su efecto (p. ej. los 5 s de Fuego rápido, o el resto del piso de Sobrecarga). Las cartas instantáneas (reparar) no quedan activas.

## Cartas

| Carta | id | Costo | Usos | Recarga | Tipo | Rareza | Efecto |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Propulsores | `thrusters` | 0 | 3 | 4 s | Movimiento | Común | +50 % velocidad de movimiento, 3 s |
| Impulso de emergencia | `emergency_boost` | 0 | 1 | — | Movimiento | Común | +100 % velocidad de movimiento, 2 s |
| Fuego rápido | `rapid_fire` | 1 | 2 | 6 s | Ataque | Común | +75 % velocidad de ataque, 5 s |
| Cinta de munición | `ammo_belt` | 1 | 3 | 3 s | Ataque | Común | +40 % velocidad de ataque, 2,5 s |
| Munición pesada | `heavy_rounds` | 1 | 1 | — | Ataque | Común | +30 de daño, 8 s |
| Pulso EMP | `emp_burst` | 1 | 1 | — | Defensa | Común | Empuja lejos las balas enemigas en un radio grande (320 px), a la mitad de velocidad |
| Repulsor | `repulsor` | 0 | 3 | 6 s | Defensa | Común | Frena las balas enemigas cercanas (200 px) a un 35 % de su velocidad, sin desviarlas |
| Reparación de campo | `field_repairs` | 1 | 2 | 12 s | Defensa | Poco común | Repara 60 de casco |
| Parche de casco | `patch_hull` | 2 | 1 | — | Defensa | Poco común | Repara 60 de casco |
| Lente de enfoque | `focus_lens` | 2 | 2 | 8 s | Ataque | Poco común | +45 de daño, 4 s |
| Sobrecarga | `overclock` | 2 | 1 | — | Poder | Poco común | +30 % velocidad de ataque, resto del piso |
| Núcleo de plasma | `plasma_core` | 3 | 1 | — | Poder | Rara | +30 de daño y +40 % velocidad de bala, resto del piso |
| Sobremarcha | `overdrive` | 3 | 2 | 15 s | Poder | Rara | +60 % velocidad de ataque y +30 de daño, 6 s |
| Maniobra | `maneuver` | 0 | 3 | 5 s | Movimiento | Común | +60 % aceleración y +20 % velocidad de movimiento, 4 s |
| Lastre | `ballast` | 0 | 1 | — | Poder | Común | +30 de daño y −20 % velocidad de movimiento, resto del piso. Cada copia, una vez por piso |
| Bala gruesa | `heavy_slug` | 1 | 2 | 8 s | Ataque | Común | Balas el doble de grandes (dibujo y radio de impacto), 6 s |
| Fase | `phase_shift` | 1 | 2 | 4 s | Defensa | Poco común | Intangible 1,2 s: las balas y enemigos te atraviesan, nada te daña |
| Bobina de riel | `rail_coil` | 2 | 1 | — | Poder | Poco común | +50 % velocidad de bala y +40 % alcance (duración de la bala), resto del piso |
| Prisma momentáneo | `prism_burst` | 3 | 1 | — | Ataque | Rara | 3 balas en abanico, 6 s (como Prisma divisor, sin su penalización) |
| Rayo prestado | `borrowed_beam` | 3 | 1 | — | Ataque | Rara | Láser continuo, 4 s |
| Enjambre | `swarm` | 3 | 1 | — | Ataque | Rara | 2 drones con misiles, 8 s (Misiles en órbita) |
| Escudo de emergencia | `emergency_shield` | 3 | 1 | — | Defensa | Rara | Bloquea el próximo golpe de este piso (Escudo de energía) |
| Sobretensión | `power_surge` | 3 | 1 | — | Ataque | Rara | Cada impacto salta a 2 enemigos, 5 s (Cadena eléctrica) |
| Bengala térmica | `heat_flare` | 3 | 1 | — | Ataque | Rara | Balas teledirigidas, 6 s (Chip buscador) |

Las 5 de Maniobra a Bobina de riel salen de objetos de solo stats que se quitan (issue #72); las 6 raras prestan un objeto. Cifras de partida, sin jugar todavía.

Idea de diseño: las de varios usos son «herramientas» que se quedan en la mano y ocupan el hueco; las de un uso rotan el mazo más rápido. Una carta de 3 usos baratos compite con robar algo mejor.

**Mazo inicial (8, solo comunes, issue #106):** 2 Fuego rápido, 1 Cinta de munición, 1 Munición pesada, 2 Propulsores, 1 Repulsor, 1 Pulso EMP. El mazo arranca sencillo; las cartas de relleno (Propulsores, Repulsor) se repiten y el Pulso EMP es el salvavidas de un uso de los primeros pisos. Pulso EMP (empuja) y Repulsor (frena) tocan balas enemigas (una regla) aunque son comunes: excepción pedida por Juan, porque solo las apartan o frenan un momento.

## Recompensa de fin de piso
- Siempre das dinero y minerales (la cantidad la decide quien integre el piso).
- Eliges 1 de 3 cartas distintas del grupo de recompensas, con peso por rareza que depende del progreso de la run (`CardPool.PROGRESS_ANCHORS`): pisos 1-2 casi solo comunes (~90 %), las poco comunes suben poco a poco, las raras se desbloquean en el piso 5 (`RARE_UNLOCK_PROGRESS`) y suben hasta ~20 % por carta en el piso 20 (pico de poder ~75 % de la run); máximo 1 rara por oferta. Tienda y bonus de eventos usan la misma curva; las cartas de decisiones siguen con peso plano.
- Garantía (`CardRarityPity`, solo en la recompensa de fin de piso): desde el piso 5, tras 3 ofertas seguidas sin rara, la siguiente trae una rara en un lugar al azar. Con eso toda run ve su primera rara como tarde en el piso 8.
- O saltas la carta y recibes +15 de dinero.

## Cómo añadir una carta
1. En Godot, clic derecho en `game/data/cards/` → Nuevo recurso → `CardData`.
2. Rellena id, nombre, descripción, costo, tipo y rareza; en el grupo «Reuse», `uses` y `cooldown`.
3. En `effects` añade uno o varios efectos (`game/systems/cards/effects/`):
   - `StatBuffEffect`: stat, flat, percent, duration (0 = resto del piso).
   - `HealEffect`: repara casco.
   - `IntangibleEffect`: segundos de intangibilidad (`Player.make_intangible`).
   - `BorrowedItemEffect`: presta `projectile_modifiers` y/o `attachments` (escenas de arma) de un objeto durante `duration` (0 = resto del piso).
   - `ShieldCardEffect`: bloquea los próximos `blocks` golpes del piso.
4. Arrástrala a `reward_pool.tres` para que salga como recompensa.

Para que suene, añade `card_play_<id>` en `tools/audio/generate_audio.py` (ver `audio.md`); la prueba de audio lo exige.

## Para la UI (código)
`CardHand` (`game/systems/cards/card_hand.gd`) avisa con señales y deja consultar el progreso cada frame:
- Señales: `card_drawn(card, slot)`, `card_used(card, slot, uses_left)` (antes de `card_played`, solo si sigue en la mano), `card_played(card, slot)`, `card_discarded(card, slot)` (antes del robo), `slot_cooldown_started(slot, seconds)`, `slot_ready(slot)`, `slot_state_changed(slot, state)` (solo en cambios), `card_effect_started(card, play_id, duration)` / `card_effect_ended(card, play_id)` (duración −1 = resto del piso), `deck_counts_changed(draw_count, discard_count)`, `card_rejected(slot, reason)` con `empty_slot`, `no_energy`, `no_target`, `jammed`, `cooldown`, `drawing`.
- Consultas: `get_slot_state`, `get_uses_left`, `get_slot_cooldown`, `get_slot_cooldown_ratio` (1 → 0), `get_slot_draw_ratio`, `get_active_effects()`, `get_card_cost`.
- `CardData`: `uses`, `cooldown`, `get_effect_duration()`, `get_reuse_text()` («3 usos · recarga 3 s»). `set_slot_card(slot, card)` pone una carta a mano (panel de depuración).
- Lo temporal que no es un stat (modificadores de bala, armas, escudo) se apunta con `StatBuffs.add_timed(undo, duration)`: se deshace al acabar el tiempo o el piso.
- Pruebas: `godot --headless --path game -s res://tests/cards/card_depth_test.gd` y `res://tests/cards/combat_cards_test.gd`. Escena `game/tests/cards_sandbox/cards_sandbox.tscn` (F6) muestra usos, recarga y estado de cada hueco en texto.

Stats que se pueden mejorar (propiedades de la nave): `attack_speed`, `damage`, `move_speed`, `acceleration`, `projectile_speed`, `projectile_lifetime` (alcance) y `projectile_size` (tamaño de bala, 1 = normal).
