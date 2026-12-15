# Contratos: Objetos, chatarra y efectos de piso

Índice y reglas: [README.md](README.md).

## Objetos (`game/systems/items/`)
- Datos: `ItemData` (id, nombre, descripción, rareza, color, `stat_modifiers: Array[StatModifier]`, `projectile_modifiers: Array[ProjectileModifier]`, `attachments: Array[PackedScene]` = escenas que se añaden como hijas de la nave) → catálogo `ItemPool.pick_random(count, rng, excluded_ids, min_rarity = COMMON)`.
- `ItemInventory` (`player`): `add_item(item)` lo aplica a la nave al momento → `signal item_added(item)`; `has_item(id)`, `get_owned_ids()`.
- `ItemOffer`: `offer(items, center)` pone los objetos en fila en la arena (`bounds` los mantiene dentro), `clear()`, `is_open` → `signal item_chosen(item)` cuando la nave recoge uno; los demás desaparecen.
- `ItemPickup` (`game/entities/items/`): `signal collected(pickup)`, `collect()`.

## Chatarra y efectos de piso (objetos de economía)
- `ScrapField` (`game/entities/scrap/scrap_field.gd`, nodo `ScrapField` en `run.tscn`): `target`, `drop_chance`, `lifetime`, `pickup_radius`, `magnet`, `value_multiplier`. `drop_from_kill(position)`, `drop(position, count)`, `clear()`, `get_count()` → `signal collected(amount)`. Al recoger llama a `GameState.add_loot(amount, 0)`. Las piezas viven en arrays y las dibuja un solo nodo: nunca crea nodos.
- La partida llama `drop_from_kill` en cada `enemy_died` con `killed_by_player`.
- `ItemInventory`: export `scrap_field`; `money_multiplier`, `minerals_multiplier` (la partida multiplica la recompensa del piso) y `boss_bonus_items` (objetos gratis al vencer a un jefe).
- `WaveSpawner`, factores que cambian los objetos: `enemy_speed_factor` (también a los enemigos ya activos), `first_shot_delay_factor`, `extra_squad_chance` (copia extra de cada escuadrón; la reserva de enemigos la tiene en cuenta), `enemy_projectile_speed_factor` (→ `EnemyProjectilePool.speed_factor`, jefes incluidos). `get_active_enemies()`, `damage_all_enemies(amount, include_boss, lethal)`. `signal enemy_spawned(enemy)` para cada enemigo normal que entra en juego; los de un escuadrón se emiten antes que su `squad_spawned`.
- `Enemy`: `scale_health(factor)`, `set_speed_factor(factor)`, `delay_first_shot(factor)`, `is_marked` (anillo dorado; se limpia en `activate`).
- Los scripts con `class_name` buscan `GameState` por ruta (`/root/GameState`) y no por su nombre: en las pruebas `-s` se compilan antes de que existan los autoloads.
