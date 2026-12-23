# Contratos: Objetos, chatarra y efectos de piso

Índice y reglas: [README.md](README.md).

## Objetos (`game/systems/items/`)
- Datos: `ItemData` (id, nombre, descripción, rareza, color, `stat_modifiers: Array[StatModifier]`, `projectile_modifiers: Array[ProjectileModifier]`, `attachments: Array[PackedScene]` = escenas que se añaden como hijas de la nave) → catálogo `ItemPool.pick_random(count, rng, excluded_ids, min_rarity = COMMON)`.
- `ItemInventory` (`player`): `add_item(item)` lo aplica a la nave al momento → `signal item_added(item)`; `has_item(id)`, `get_owned_ids()`.
- `ItemOffer`: `offer(items, center, título = "Elige un objeto")`, `clear()`, `is_open`, `get_choices()`, `choose(índice)` (pruebas, depuración) → `signal item_chosen(item)`. Con `use_cards = true` (por defecto, la partida) muestra `ItemChoiceScreen` (`game/ui/menus/item_choice/`): cartas grandes que llenan ~90 % de la pantalla, se elige con clic, toque, tecla 1-4 o flechas + Enter, y el árbol queda en pausa hasta elegir (`get_screen()`). Con `use_cards = false` pone los objetos en fila en la arena (`bounds` los mantiene dentro) y la nave vuela sobre uno; los demás desaparecen.
- `ItemPickup` (`game/entities/items/`): `signal collected(pickup)`, `collect()`.

## Chatarra y efectos de piso (objetos de economía)
- `ScrapField` (`game/entities/scrap/scrap_field.gd`, nodo `ScrapField` en `run.tscn`): `target`, `drop_chance`, `lifetime`, `pickup_radius`, `magnet`, `value_multiplier`. `drop_from_kill(position)`, `drop(position, count)`, `clear()`, `get_count()` → `signal collected(amount)`. Al recoger llama a `GameState.add_loot(amount, 0)`. Las piezas viven en arrays y las dibuja un solo nodo: nunca crea nodos.
- La partida llama `drop_from_kill` en cada `enemy_died` con `killed_by_player`.
- `ItemInventory`: export `scrap_field`; `money_multiplier`, `minerals_multiplier` (la partida multiplica la recompensa del piso) y `boss_bonus_items` (objetos gratis al vencer a un jefe).
- `WaveSpawner`, factores que cambian los objetos: `enemy_speed_factor` (también a los enemigos ya activos), `first_shot_delay_factor`, `extra_squad_chance` (se suma a `WaveData.squad_chance`; lo que pase de 1 es la probabilidad de un segundo escuadrón; la reserva de enemigos la tiene en cuenta), `enemy_projectile_speed_factor` (→ `EnemyProjectilePool.speed_factor`, jefes incluidos). `get_active_enemies()`, `damage_all_enemies(amount, include_boss, lethal)`. `signal enemy_spawned(enemy)` para cada enemigo normal que entra en juego; los de un escuadrón se emiten antes que su `squad_spawned`.
- `Enemy`: `scale_health(factor)`, `set_speed_factor(factor)`, `delay_first_shot(factor)`, `is_marked` (anillo dorado; se limpia en `activate`).
- Los scripts con `class_name` buscan `GameState` por ruta (`/root/GameState`) y no por su nombre: en las pruebas `-s` se compilan antes de que existan los autoloads.

## Ganchos del lote 2
- `ScrapField`: `gather_all()` (toda la chatarra vuela a la nave), `get_nearest_piece(desde)` (`Vector2.INF` si no hay), `collect_near(posición, radio) -> int`.
- `CardHand`: `free_plays` (cartas que aún se pueden jugar sin energía), `play_free(ranura)` (juega sin gastar energía ni usos; emite `card_used` y `card_played`).
- `CardHand`: `hull_payment` (casco que se paga si falta energía; 0 = apagado), `hull_payment_extra_plays`, `can_pay_with_hull(carta)`, `can_afford(carta)` y `signal card_paid_with_hull(card, slot)`.
- `ShipAbilityController`: `cooldown_multiplier`, `max_charges`, `get_charges()`, `get_cooldown()`. Las cargas vuelven de una en una.
- `Player`: `still_damage_bonus`, `is_still()` (40 px/s o menos). `WaveSpawner.get_target()`.
- `ItemInventory.forged_items`: objetos de relleno o mejora pendientes; `run_floor_end.gd` los entrega antes de la oferta.
- `ItemEffectNode`: `get_ability()`, `play_item_sound(id)`, `add_money(cantidad)`.
