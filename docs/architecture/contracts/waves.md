# Contratos: Oleadas y jefes

Índice y reglas: [README.md](README.md).

## Oleadas (`game/systems/waves/`)
- Datos: `EnemyData` (un tipo de enemigo) → `SquadData` (escuadrón con nombre: lista de `SquadMember` = enemigo + cantidad) → `WaveData` (un piso: lista de `WaveSpawn` = escuadrón + `start_time` + `times` + `interval`).
- `WaveSpawn.squad_options`: si no está vacío, cada salida elige uno al azar (`pick_squad(rng)`); `get_choices()`, `has_squads()`. `get_total_enemies()` da la media si hay opciones.
- `WaveData.squad_chance` (1 por defecto): probabilidad de que cada salida sea un escuadrón completo; si no, `WaveRolls.roll_drop()` lo reduce a un grupo suelto (`id = &"loose_group"`, 1-2 naves de un tipo). `WaveSpawn.always_squad` lo evita en una línea (emboscadas). `WaveSpawner.spawn_squad()` siempre suelta el escuadrón del catálogo sin cambios. `WaveData.squad_size`: tamaño de los escuadrones de la línea de tiempo como parte de `EnemyData.max_squad_size` (0,5 = la mitad; negativo = cantidades del catálogo); lo aplica `WaveRolls.size_squad()` y lo consulta `get_squad_size(squad)`. `WaveData.max_theme_threat`: amenaza máxima por enemigo que puede traer la temática (0 = sin límite).
- `WaveData.stage` (1-3, sale en el cartel), `enemy_health_multiplier` y `enemy_speed_multiplier` (para enemigos normales, no jefes), `projectile_reserve` (balas creadas al empezar el piso).
- `WaveSpawner.start_wave(wave: WaveData, target: Node2D)`, `stop_wave()`, `spawn_bounds: Rect2` (zona donde pueden aparecer).
- `WaveSpawner.peek_theme(etapa) -> EnemyTheme`: temática que tendrá el próximo piso con temática de esa etapa, antes de empezarlo (null si están apagadas).
- Temática del piso (`EnemyTheme`, `data/themes/`): solo salen sus enemigos, los neutrales (`EnemyData.theme` vacío) y los invitados de sus propios escuadrones (`is_home(enemigo)`, `has_strangers(escuadrón)`). `WaveRolls.fit_theme()` cambia los escuadrones con enemigos de otra facción, y el 65 % de los neutrales (`ThemeCatalog.THEME_CHANCE`), por uno de la temática con amenaza parecida. `WaveSpawner.fit_theme(escuadrón)` hace lo mismo para refuerzos. Un escuadrón de `data/themes/` no debe llevar enemigos de otra temática.
- `BossData.theme`: temática del piso de ese jefe (vacía = la sorteada). `WaveSpawner.next_wave`: el piso que viene, para que `peek_theme` ya conozca su jefe (lo pone la partida). Los pisos de modo `LOOP` también tienen temática; los `NONE`, no.
- `WaveSpawner.favored_squads`: ids de escuadrones de la temática que salen más (peso ×3); los pone `PixelBackdrop` con cada fondo (`PLACES` en `backdrop_picker.gd`). Temática nueva = su `.tres` + sus fondos y escuadrones en `PLACES`.
- Señales: `wave_started(wave)`, `squad_spawned(squad, position)`, `enemy_died(enemy_data, position, killed_by_player)`, `wave_cleared(wave)`.
- Enemigo (`Enemy`, `Area2D` capa 2, máscara 1): al tocar la nave llama su `take_damage(contact_damage)` y desaparece (`killed_by_player = false`). Mientras está en el pool su forma de colisión está desactivada.
- Comportamientos de `EnemyData`: `CHASE`, `ORBIT`, `RANGED` (mantiene distancia y dispara), `DASH` (avisa y embiste), `BLINK` (avisa y se teletransporta), `TRACE` (líneas rectas con giros de 90°). `RANGED`, `DASH`, `BLINK` y `TRACE` no salen de `spawn_bounds`.
- Variantes: `EnemyAffix` (`game/entities/enemies/enemy_affix.gd`, datos en `game/data/enemies/affixes/`). `SquadMember.affix` la fija para una línea; `WaveData.affix_chance` + `affixes` (`roll_affix(rng)`) la sortean por enemigo. `Enemy.affix` dice cuál lleva (null = normal).
- Láser, valla y estela (`Enemy`) dañan al objetivo con `take_damage` comprobando la distancia a un segmento, como mucho cada 0,5 s. Un fantasma (`Enemy.is_ghost()`) pasa a capa 0: balas y rastreo no lo ven. Los imanes añaden un pozo a `GravityField` con radio de muerte 0 (los pozos con radio 0 nunca tragan).
- `Enemy.activate(data, target, position, projectiles, health_scale, speed_scale, damage_scale, affix)`; `max_health`, `shield`, `heal(amount)`.
- Habilidades que necesitan a otros enemigos van por señales que atiende el `WaveSpawner` (diferido, nunca en mitad de un paso de física): `spawn_requested(enemy_data, count, center)` (minas, perseguidores de la nodriza; cuentan en `alive_count`) y `heal_requested(source, center, radius, amount)` (cura a los enemigos activos del radio, menos a quien cura).
- Estallido al morir (`death_burst_count`) y vida limitada (`lifetime`, muere con `killed_by_player = false`) los resuelve el propio `Enemy`.
- División: si `EnemyData.splits()`, al morir por el jugador el spawner suelta `split_count` enemigos `split_into` en ese punto **antes** de emitir `enemy_died`; cuentan en `alive_count` y `wave_cleared` los espera.
- Balas enemigas: en pool dentro del `WaveSpawner` (`EnemyProjectilePool`); `get_projectile_count()` dice cuántas vuelan. Se borran al emitir `wave_cleared` y en `stop_wave()`.

## Jefes (`game/entities/bosses/`)
- Datos: `BossData` (nombre, escena, vida, `phase_thresholds`, `phase_tempo_step`, color, daño por choque, `intro_time`, balas). Cada jefe lo extiende con sus ataques: `MotherLeechData`, `FortressData`. Instancias en `game/data/bosses/`.
- Un piso trae jefe con `WaveData.boss` + `boss_start_time`; `WaveData.has_boss()`.
- Varios jefes para un piso: `WaveData.boss_options`. `roll_boss(rng)` devuelve una copia con uno sorteado (`BossData.roll_weight`); el Run lo hace una vez por piso en `_get_floor_wave()`. `BossData.is_wildcard` + `WaveData.wildcard_health_multiplier` suben la vida del comodín.
- `Boss` (`Node2D`, base de `MotherLeech` y `Fortress`): `setup(data, target, projectiles, bounds)` y `start(position)` (los llama el `WaveSpawner`), `apply_damage(amount)`, `health`, `max_health`, `phase` (0, 1, 2), `is_fighting`, `is_defeated`, `get_tempo()`.
  - Señales: `health_changed(health, max_health)`, `phase_changed(phase)`, `defeated(boss)`, `minions_requested(enemy_data, count, center)`.
  - Todas sus piezas se crean al aparecer (nada se crea en mitad de la pelea). Tras `defeated` se libera sola después de su explosión (`Boss.DEATH_TIME`).
- `BossPart` (`Area2D`, capa 2, máscara 1): lo que las balas golpean y la nave choca. `take_damage(amount)` → `signal hit(part, amount)`; el jefe decide qué hace el daño. Con `shielded` las balas se paran en ella sin hacer daño. Mientras la nave la toca, le hace `contact_damage` (la invulnerabilidad de la nave marca el ritmo).
- `BossHazards` (`boss.get_hazards()`): `add_blast(center, radius, delay, damage, color, done)` y `add_pool(center, radius, seconds, damage, color)`. Todo daño que no sea bala ni choque pasa por `Boss.hurt_target(amount)`.
- `BossSprites.get_art(id, edge)`: PNG de `assets/textures/bosses/` con su anillo.
- `AttackTelegraph`: avisos en coordenadas globales `warn_line`, `warn_cone`, `warn_circle` (duración = tiempo hasta el golpe).
- `WaveSpawner` con jefe: `current_boss`, señales `boss_spawned(boss)` y `boss_defeated(boss_data, position)`. El jefe cuenta como 1 en `alive_count`; sus esbirros (`minions_requested`) también cuentan. Al vencerlo se quitan los enemigos vivos y los escuadrones pendientes, y se emite `wave_cleared`. `stop_wave()` libera al jefe. Reserva `BossData.projectile_reserve` balas enemigas al empezar el piso (`EnemyProjectilePool.reserve()`).
- Barra (`game/ui/hud/boss_bar.tscn`, `BossBar`): `show_boss(boss)`; se esconde sola al vencerlo o si el jefe desaparece. El `RunHud` la conecta a `boss_spawned`.
