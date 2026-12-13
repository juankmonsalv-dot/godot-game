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
