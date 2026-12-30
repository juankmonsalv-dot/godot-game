# Objetos pasivos: base y rarezas

Issue #10. Objetos al estilo roguelike: una vez recogidos duran toda la run y cambian las balas o los stats de la nave.

## Cuándo aparecen
1. Limpias la oleada → pantalla de recompensa de carta (con el juego en pausa).
2. Al cerrarla, aparecen **2 objetos** flotando en la arena, encima de la nave, con su nombre y efecto escritos debajo.
3. Vuelas sobre uno para recogerlo; el otro desaparece. **Recoger el objeto empieza el siguiente piso.**
- Nunca se ofrece un objeto que ya tienes. Si ya los tienes todos, se salta este paso.
- Rareza 1-4 (Relleno, Mejora, Clave, Legendario): ver la sección "Rarezas" abajo y `docs/design/item_rarity.md`. Las columnas "Rareza" de las tablas antiguas de este documento ya no valen: manda `item_rarity.md` y el campo `rarity` de cada `.tres`.
- Un objeto recién aparecido no se puede recoger durante 0,4 s, para no cogerlo por accidente.

> **Issue #72 (2026-12-15): los objetos ya no son subidas de stats.** Las cartas se ocupan de los números de la nave (daño, cadencia, velocidad); los objetos cambian reglas del juego (oleadas, dinero, ruta, sinergias, balas). Se borraron 21 objetos de solo stats: `afterburner`, `aux_thruster`, `light_alloy`, `spare_core`, `calibrated_sight`, `sharp_rounds`, `hv_rounds`, `coolant`, `hair_trigger`, `light_mag`, `trigger_spring`, `twitchy_trigger`, `fine_powder`, `long_barrel`, `shock_absorber`, `maneuver_fins`, `tuned_engine`, `rail_coil`, `thick_slug`, `phase_drive`, `ballast` (5 de ellos vuelven como cartas en el issue #71). Las tablas de abajo que los nombran quedan como historia. «Parche de casco» (`hull_patch`) se llama ahora **Kit de soldadura** para no chocar con la carta. Ver `items-economy-waves.md` → «Objetos de oleadas y dinero».

## Los 7 objetos iniciales

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Punta de tungsteno | `tungsten_tip` | Común | Las balas atraviesan 1 enemigo más |
| Bobina de riel | `rail_coil` | Común | Balas ×1,5 de velocidad y ×1,25 de alcance |
| Gatillo fino | `hair_trigger` | Común | +25 % de velocidad de ataque |
| Chip buscador | `seeker_chip` | Poco común | Las balas giran hasta 240°/s hacia el enemigo más cercano que tengan delante (radio 450 px) |
| Calibre pesado | `heavy_caliber` | Poco común | Balas ×2 de tamaño (también al impactar), +30 de daño, ×0,8 de velocidad |
| Prisma divisor | `split_prism` | Raro | 3 balas por disparo en abanico (12° entre ellas), −35 % de velocidad de ataque |
| Núcleo de metralla | `shrapnel_core` | Raro | Cada impacto suelta 3 fragmentos en abanico con la mitad de daño (mínimo 1) |

## Cómo se combinan
- Todo se suma primero y luego se multiplica, así que el orden en que recoges los objetos no importa.
  Ejemplo: daño 1, «+1» y «×2» dan (1 + 1) × 2 = 4 siempre.
- Perforar + metralla: cada enemigo atravesado suelta fragmentos. Los fragmentos no se fragmentan otra vez.
- Las paredes paran cualquier bala, perfore o no.
- Los porcentajes de stats (Gatillo fino, Prisma divisor) se aplican sobre el valor de la nave en ese momento. Se recogen entre pisos, cuando no hay cartas activas.

## Añadir un objeto
1. Crea `game/data/items/<id>.tres` de tipo `ItemData`: nombre, descripción, rareza (0 = Relleno … 3 = Legendario), color.
2. Añade cambios de stats (`StatModifier`: stat + fijo + porcentaje) o de balas (`ProjectileModifier`).
   Si necesita lógica propia (un arma nueva), ponla en una escena y añádela a `attachments`: se crea como hija de la nave al recogerlo (así funcionan el láser, los drones y el brillo de la carga, en `game/entities/player/weapons/`).
3. Añádelo a `game/data/items/item_pool.tres`.
4. Pruébalo en `game/tests/items_sandbox/items_sandbox.tscn` (F6) y pasa `tests/items/items_test.gd`, que valida el catálogo. Los objetos de ataque tienen su prueba en `tests/items/attack_items_test.gd`.

## Rarezas (implementación)

La lista y los números están en `docs/design/item_rarity.md`. Así funciona en el juego:

- `ItemData.Rarity`: `FILLER` (1, Relleno), `UPGRADE` (2, Mejora), `KEY` (3, Clave), `LEGENDARY` (4, Legendario). Pools hoy: 21 / 22 / 15 / 9 objetos (67 en total, tras el issue #72).
- **Sorteo en dos pasos** (`ItemPool`): primero la rareza con los pesos de la etapa, luego un objeto al azar de esa rareza. Si esa rareza ya no tiene objetos, baja una; si abajo no queda nada, sube.
  - Pesos en `game/data/items/item_pool.tres`: `stage_rarity_weights` (etapa 1: 60/28/10/2, etapa 2: 45/32/18/5, etapa 3: 35/32/23/10). Sin etapa se usa `rarity_weights`.
  - Jefe y Botín de jefe: `boss_rarity_weights` (solo Clave 75 % o Legendario 25 %).
  - Nunca dos legendarios en la misma oferta.
- **Se ve en la arena**: anillo y nombre en el color neón de la rareza (gris, verde, azul, dorado), un rombo por nivel encima del objeto (1 a 4) y el texto "Clave (3) · efecto". El legendario brilla con pulso. En el HUD cada objeto sale en su color, y el aviso al recogerlo también.
- **Mercader**: precio por rareza 30 / 60 / 120 / 220 (+2 por piso).
- **Daño decimal**: el daño de la nave y de las balas es `float` (+0,25 funciona). La vida de enemigos, jefes y objetivos sigue mostrándose entera: la parte decimal se guarda y se suma al siguiente golpe (4 golpes de 1,25 quitan 5 exactos). Fragmentos, arcos y drones hacen como mínimo 1.
