# Contratos: Naves jugables

Índice y reglas: [README.md](README.md). Diseño: [docs/design/ships.md](../../design/ships.md).

## Datos (`game/systems/ships/`, `game/data/ships/`)
- `ShipData` (recurso): `id`, textos (`display_name`, `description`, `advantage`, `disadvantage`, `weapon_name`), aspecto (`design` de `ShipDesigns.PLAYER_IDS`, `color`), stats base del `Player` (`max_hp`, `move_speed`, `acceleration`, `damage`, `attack_speed`, `projectile_speed`, `projectile_lifetime`, `projectile_size`; daño en la escala ×3 de `Balance`), `projectile_modifiers` del casco, `starting_items: Array[ItemData]`, `starter_deck: CardPool`, `energy_regen_multiplier`, `ability: ShipAbility`, `unlocked_by_default`, `unlock_hint`.
- `ShipCatalog` (`data/ships/ship_catalog.tres`, `Game.SHIP_CATALOG_PATH`): `ships`, `get_ship(id)`, `get_unlocked()`. Nave nueva = `.tres` nuevo + una línea en el catálogo.

## Aplicar una nave
- `ShipLoadout.apply(ship, player, card_hand = null, inventory = null, spawner = null) -> ShipAbilityController`. Llamar antes de que la `CardHand` reparta (en `run.gd`, antes del primer piso). Los objetos iniciales entran por `ItemInventory.add_item` (cuentan como poseídos).

## Habilidad propia
- `ShipAbility` (recurso): `id`, `display_name`, `description`, `cooldown`, `color`, `activate(controller) -> bool`, `get_sound_id()` = `ship_ability_<id>` (obligatorio en el banco de sonidos).
- Disparo: `shot_<id de nave>` es obligatorio en el banco de sonidos (`audio_test` lo exige). `ShipLoadout` llama a `Player.set_shot_sound(id)`; `laser_loop_<id>` es opcional.
- `ShipData.attachments`: escenas hijas del `Player` toda la partida (Enjambre: `SwarmDrones`; Reactor: `HeatCore`; Cultista: `BloodRite`); `support_damage_ratio` solo cambia la barra de Daño/s de la selección.
- `Player`: `weapon_locked` (ningún arma dispara), `fire_rate_factor` (cadencia aparte de `attack_speed`), `pay_hull(n) -> bool` y señal `hull_paid` (precio, no golpe: no rompe "Intocable").
- Sprites a mano: `assets/textures/ships/<design>.png` (68 px, morro a +x, sin anillo), generados por `tools/ship_sprites/export_ship_sprites.py`; `PixelShipArt` los usa si existen. El diseño necesita además su entrada en `ShipDesigns` (motores).
- `DroneDiveAbility` (`dive_seconds`, `ram_ratio`), `DrillChargeAbility` (`charge_speed`, `charge_seconds`, `damage`, `refund_seconds`), `DecoyJumpAbility` (`max_distance`, `decoy_seconds`, `damage`, `radius`). `HeatPurgeAbility` (`min_damage`, `max_damage`, `min_radius`, `max_radius`), `BloodPactAbility` (`hull_price`, `pact_seconds`, `damage_bonus`, `kills_per_heal`). `ShipAbilityController.reduce_cooldown(s)`; `Enemy.get_target()`.
- Tipos: `DashAbility`, `ShockwaveAbility`, `CardEffectsAbility` (lista de `CardEffect`, usa los `StatBuffs` de la `CardHand`).
- `ShipAbilityController` (hijo de `Player`, grupo `ship_ability_controller`): acción `ship_ability`; `try_activate() -> bool`, `is_ready()`, `get_cooldown_left()`, `get_cooldown_ratio()`, `get_buffs()`. Señales `ability_used(ability)`, `ability_ready(ability)`. No gasta energía de cartas.
- HUD: `AbilityIndicator` (`game/ui/hud/`), `bind(controller)`.

## Selección
- `game/ui/menus/ship_select/ship_select.tscn` (pantalla `"ship_select"`): puente de mando con mesa holográfica. Cada nave del catálogo es un botón en el borde de la mesa (`get_ship_buttons()`, bloqueadas = `disabled`); pulsarla la proyecta (`get_projected_ship()`) y las consolas muestran sus datos; pulsarla otra vez o DESPEGAR guarda `Game.selected_ship` y abre `"run"`; Esc/Volver vuelve al menú.
