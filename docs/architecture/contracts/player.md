# Contratos: Nave del jugador, balas y daño

Índice y reglas: [README.md](README.md).

## Nave `Player` (`game/entities/player/player.tscn`, grupo `player`)
- Stats modificables en tiempo real: `max_hp`, `hp`, `move_speed`, `acceleration`, `damage`, `attack_speed` (disparos por segundo), `projectile_speed`, `projectile_lifetime`, `invulnerability_time`.
- El casco (`hp`, `max_hp`) se cuenta en bloques de `Balance.HULL_UNIT` (60): un golpe normal quita 60. El daño del jugador va aparte, en `Balance.DAMAGE_UNIT` (30). Ver la decisión [0004](../../decisions/0004-hull-300-damage-30.md).
- `func take_damage(amount: int) -> void`, `func heal(amount: int) -> void`.
- `refresh_base_stats()`: tras cambiar los stats base desde fuera (`ShipLoadout`): casco lleno y velocidad base de bala para Balas cinéticas.
- Señales: `hp_changed(hp: int, max_hp: int)`, `died()`, `shot_fired()`.
- `projectile_parent`: nodo donde se crean las balas (si está vacío, la escena actual).
- Balas: `projectile_modifiers: Array[ProjectileModifier]`, `add_projectile_modifier()`, `remove_projectile_modifier()`, `get_projectile_stats() -> ProjectileStats`.
  Tubería: stats de la nave → suma lo fijo de cada modificador → multiplica → `ProjectileStats` → una ráfaga de `count` balas en abanico. `shot_fired` se emite una vez por ráfaga.
- Crítico: `crit_chance` (0-1) y `crit_multiplier`. `signal hit_dealt(target, at, amount, critical)` por cada golpe de bala, láser o mina.
- Escudo: `max_shield` (0 = sin escudo), `shield_recharge_delay`, `get_shield() -> PlayerShield` (null sin escudo; `points`, `capacity`, `is_full()`, `hurry(seconds)`), `signal shield_changed(shield, max_shield)`, `signal shield_broken()`. Se gasta antes que los `damage_filters`.

## Balas del jugador (`PlayerProjectile`)
- Se reutilizan: pedir una con `PlayerProjectile.create()`, luego `setup_with_stats(...)` y `add_child`. Se retira con `retire()` (nunca `queue_free()`); quien guarde una bala para después comprueba `is_retired()`.
- `setup(posición, dirección, velocidad, daño, vida)` para una bala simple; `setup_with_stats(posición, dirección, stats)` para todo lo demás (copia los stats).
- `ProjectileStats`: `damage`, `speed`, `lifetime`, `size`, `pierce`, `count`, `spread_degrees`, `homing_turn_rate`, `fragments`, `fragment_damage_ratio`, `barrels`, `rear_shot`, `bounces`, `chain_jumps`, `chain_range`, `chain_damage_ratio`, `charge_time`, `charge_damage_multiplier`.
- `ProjectileStats.deal_hit(target, at, ratio = 1.0)`: única forma de hacer un golpe que pueda ser crítico (daño, número dorado, sonido y `hit_dealt`).
- `Player.get_volley(stats) -> Array[Transform2D]`: de dónde sale y hacia dónde va cada bala de una ráfaga (origen + eje x). La usan las balas y el láser.
- `Player.bullet_weapon_enabled`: en `false` el clic no dispara balas (lo pone el láser). `Player.is_shot_charged()`: la próxima ráfaga va cargada.
- Armas con lógica propia (`game/entities/player/weapons/`): `LaserBeam`, `OrbitDrones`, `ChargeGlow` son hijos de la nave; `ChainLightning.strike(padre, origen, rid_origen, stats)` hace el daño del arco y deja el destello.
- Nunca golpean dos veces al mismo enemigo. El rastreo solo busca en la capa 2 y descarta enemigos ocultos (en el pool).

## Cualquier cosa que reciba daño
Tiene `func take_damage(amount: int) -> void`. Las balas y los choques solo usan eso.
