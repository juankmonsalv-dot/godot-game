# Objetos de defensa y de cartas

Estos objetos tienen lógica propia (no solo cambian stats o balas): usan `ItemData.effects` (ver «Efectos con lógica» abajo).

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Escudo de energía | `energy_shield` | Poco común | Bloquea un golpe entero por piso. Se recarga al empezar cada oleada. Un anillo azul alrededor de la nave muestra que está cargado |
| Nanobots | `nanobots` | Común | Reparas 60 de vida al limpiar cada piso (nunca por encima del máximo) |
| Fase | `phase_drive` | Común | Tras recibir daño eres intangible 1 s en vez de 0,5 s (+0,5 s de invulnerabilidad) |
| Última chispa | `last_spark` | Raro | Una vez por run, un golpe mortal te deja con 60 de vida |
| Batería extra | `extra_battery` | Poco común | +1 de energía máxima para las cartas (3 → 4) |
| Eco | `echo` | Raro | Cada tercera carta que juegas se juega otra vez gratis. El eco no cuenta para el siguiente; la cuenta sigue entre pisos |
| Reciclaje | `recycler` | Común | Al destruir un enemigo, 12 % de probabilidad de recuperar 1 de energía (solo si no la tienes llena) |

- Un golpe bloqueado (escudo, o última chispa con 60 de vida) también da la invulnerabilidad normal, para que tocar a un jefe no gaste el escudo y te golpee en el mismo instante.
- Escudo y última chispa juntos: el escudo siempre se gasta primero, sin importar el orden en que los recogiste.
- Cuando un objeto se activa sale un texto flotante sobre la nave («Escudo», «¡Última chispa!», «+1», «Eco: …», «+1 energía»).

## Efectos con lógica (`ItemEffect`)
- `ItemEffect` (`game/systems/items/item_effect.gd`) es un recurso con los números de balance. Al recoger el objeto, `ItemInventory` llama `attach(inventory)`, que crea un `ItemEffectNode` hijo del inventario: ese nodo guarda el estado de la run (cargas, contadores) y escucha a la partida a través de `inventory.player`, `inventory.card_hand` e `inventory.spawner`.
- Así el `.tres` nunca cambia durante la run y dos runs no se mezclan.
- Efectos de `game/systems/items/effects/`: `EnergyShieldEffect`, `LastSparkEffect`, `FloorHealEffect`, `CardHandStatEffect` (cambia una propiedad de `CardHand` con un `StatModifier`), `CardEchoEffect`, `KillEnergyEffect`.
- La nave tiene `damage_filters` (`func(amount) -> int`) que `take_damage` aplica antes de restar vida, y la señal `damage_blocked(amount)`. `CardHand` tiene `add_energy(amount)`.
- Prueba manual: `game/tests/defense_sandbox/defense_sandbox.tscn` (F6). Prueba automática: `tests/items/defense_items_test.gd`.

## Sinergias entre objetos
- Cada objeto se tiene una sola vez por run (no se repite en las ofertas). Lo que se «apila» son sus efectos: los objetos se combinan entre sí.
- Descarga + Pacto de sangre: sin energía, cambias casco por cartas dobles y cada una suelta además su onda (según el coste original de la carta).
- Fundición + Imán de chatarra / Cazarrecompensas / Apuesta: más chatarra = más energía para las cartas.
