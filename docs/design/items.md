# Objetos pasivos

Issue #10. Objetos al estilo roguelike: una vez recogidos duran toda la run y cambian las balas o los stats de la nave.

## Cuándo aparecen
1. Limpias la oleada → pantalla de recompensa de carta (con el juego en pausa).
2. Al cerrarla, aparecen **2 objetos** flotando en la arena, encima de la nave, con su nombre y efecto escritos debajo.
3. Vuelas sobre uno para recogerlo; el otro desaparece. **Recoger el objeto empieza el siguiente piso.**
- Nunca se ofrece un objeto que ya tienes. Si ya los tienes todos, se salta este paso.
- Peso por rareza al sortear: común 6, poco común 3, raro 1 (igual que las cartas).
- Un objeto recién aparecido no se puede recoger durante 0,4 s, para no cogerlo por accidente.

## Los 7 objetos iniciales

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Punta de tungsteno | `tungsten_tip` | Común | Las balas atraviesan 1 enemigo más |
| Bobina de riel | `rail_coil` | Común | Balas ×1,5 de velocidad y ×1,25 de alcance |
| Gatillo fino | `hair_trigger` | Común | +25 % de velocidad de ataque |
| Chip buscador | `seeker_chip` | Poco común | Las balas giran hasta 240°/s hacia el enemigo más cercano que tengan delante (radio 450 px) |
| Calibre pesado | `heavy_caliber` | Poco común | Balas ×2 de tamaño (también al impactar), +1 de daño, ×0,8 de velocidad |
| Prisma divisor | `split_prism` | Raro | 3 balas por disparo en abanico (12° entre ellas), −15 % de velocidad de ataque |
| Núcleo de metralla | `shrapnel_core` | Raro | Cada impacto suelta 3 fragmentos en abanico con la mitad de daño (mínimo 1) |

## Cómo se combinan
- Todo se suma primero y luego se multiplica, así que el orden en que recoges los objetos no importa.
  Ejemplo: daño 1, «+1» y «×2» dan (1 + 1) × 2 = 4 siempre.
- Perforar + metralla: cada enemigo atravesado suelta fragmentos. Los fragmentos no se fragmentan otra vez.
- Las paredes paran cualquier bala, perfore o no.
- Los porcentajes de stats (Gatillo fino, Prisma divisor) se aplican sobre el valor de la nave en ese momento. Se recogen entre pisos, cuando no hay cartas activas.

## Añadir un objeto
1. Crea `game/data/items/<id>.tres` de tipo `ItemData`: nombre, descripción, rareza, color.
2. Añade cambios de stats (`StatModifier`: stat + fijo + porcentaje) o de balas (`ProjectileModifier`).
3. Añádelo a `game/data/items/item_pool.tres`.
4. Pruébalo en `game/tests/items_sandbox/items_sandbox.tscn` (F6) y pasa `tests/items/items_test.gd`, que valida el catálogo.

## Objetos de defensa y de cartas

Estos objetos tienen lógica propia (no solo cambian stats o balas): usan `ItemData.effects` (ver «Efectos con lógica» abajo).

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Escudo de energía | `energy_shield` | Poco común | Bloquea un golpe entero por piso. Se recarga al empezar cada oleada. Un anillo azul alrededor de la nave muestra que está cargado |
| Nanobots | `nanobots` | Común | Reparas 1 de vida al limpiar cada piso (nunca por encima del máximo) |
| Fase | `phase_drive` | Común | Tras recibir daño eres intangible 1 s en vez de 0,5 s (+0,5 s de invulnerabilidad) |
| Última chispa | `last_spark` | Raro | Una vez por run, un golpe mortal te deja con 1 de vida |
| Batería extra | `extra_battery` | Poco común | +1 de energía máxima para las cartas (3 → 4) |
| Eco | `echo` | Raro | Cada tercera carta que juegas se juega otra vez gratis. El eco no cuenta para el siguiente; la cuenta sigue entre pisos |
| Reciclaje | `recycler` | Común | Al destruir un enemigo, 12 % de probabilidad de recuperar 1 de energía (solo si no la tienes llena) |

- Un golpe bloqueado (escudo, o última chispa con 1 de vida) también da la invulnerabilidad normal, para que tocar a un jefe no gaste el escudo y te golpee en el mismo instante.
- Escudo y última chispa juntos: el escudo siempre se gasta primero, sin importar el orden en que los recogiste.
- Cuando un objeto se activa sale un texto flotante sobre la nave («Escudo», «¡Última chispa!», «+1», «Eco: …», «+1 energía»).

## Efectos con lógica (`ItemEffect`)
- `ItemEffect` (`game/systems/items/item_effect.gd`) es un recurso con los números de balance. Al recoger el objeto, `ItemInventory` llama `attach(inventory)`, que crea un `ItemEffectNode` hijo del inventario: ese nodo guarda el estado de la run (cargas, contadores) y escucha a la partida a través de `inventory.player`, `inventory.card_hand` e `inventory.spawner`.
- Así el `.tres` nunca cambia durante la run y dos runs no se mezclan.
- Efectos de `game/systems/items/effects/`: `EnergyShieldEffect`, `LastSparkEffect`, `FloorHealEffect`, `CardHandStatEffect` (cambia una propiedad de `CardHand` con un `StatModifier`), `CardEchoEffect`, `KillEnergyEffect`.
- La nave tiene `damage_filters` (`func(amount) -> int`) que `take_damage` aplica antes de restar vida, y la señal `damage_blocked(amount)`. `CardHand` tiene `add_energy(amount)`.
- Prueba manual: `game/tests/defense_sandbox/defense_sandbox.tscn` (F6). Prueba automática: `tests/items/defense_items_test.gd`.
