# Oleadas y enemigos

Cada piso es una oleada. Todo son datos (`.tres`): crear enemigos, escuadrones o pisos nuevos no requiere tocar código.

## Tres niveles de datos
1. **Enemigo** (`game/data/enemies/`, tipo `EnemyData`): vida, velocidad, daño por choque, tamaño, color, forma (`look`) y comportamiento.
   - `CHASE`: va directo hacia la nave. Con `weave_amplitude` > 0 serpentea de lado a lado (más difícil de acertar).
   - `ORBIT`: gira alrededor de la nave y se va cerrando.
   - `RANGED`: se acerca si está lejos, retrocede si está cerca y se queda a `preferred_distance` (± `distance_tolerance`) moviéndose de lado. Dispara cada `fire_interval` segundos si la nave está a menos de `fire_range`; antes de cada disparo brilla `fire_windup` segundos para que el jugador pueda esquivar. `burst_count` y `burst_spread_degrees` hacen abanicos. Nunca sale de la arena (si no, se escondería tras las paredes).
   - **División** (cualquier comportamiento): si `split_into` tiene un tipo, al morir por un disparo aparecen `split_count` enemigos de ese tipo donde murió. Si muere chocando con la nave no se divide. Los hijos cuentan para la oleada: el piso no termina hasta que mueren.
2. **Escuadrón** (`game/data/squads/`, tipo `SquadData`): un grupo con nombre que siempre aparece junto, en el mismo punto. Es el catálogo de «qué es una oleada pequeña».
3. **Piso** (`game/data/waves/`, tipo `WaveData`): una línea de tiempo de escuadrones. Cada línea (`WaveSpawn`) dice qué escuadrón, en qué segundo sale (`start_time`), cuántas veces (`times`) y cada cuánto (`interval`).

## Enemigos
| Archivo | Nombre | Comportamiento | Vida | Notas |
| --- | --- | --- | --- | --- |
| `chaser` | Perseguidor | `CHASE` | 1 | Rápido y frágil |
| `orbiter` | Orbitador | `ORBIT` | 3 | Gira y se cierra |
| `leech` | Sanguijuela espacial | `CHASE` serpenteando | 4 | Lenta; al morir se divide en 2 crías |
| `leechling` | Cría de sanguijuela | `CHASE` serpenteando | 1 | Pequeña y rápida; no se divide |
| `turret` | Torreta | `RANGED` a 420 px | 3 | 1 bala cada 2 s, aviso de 0,45 s |
| `scatter_turret` | Torreta de dispersión | `RANGED` a 520 px | 5 | Abanico de 5 balas cada 3 s, aviso de 0,7 s |

Las balas enemigas hacen 1 de daño, se paran en las paredes y desaparecen al terminar la oleada o al morir la nave.

## Catálogo de escuadrones
| Archivo | Nombre | Contenido |
| --- | --- | --- |
| `chaser_trio` | Trío de perseguidores | 3 chaser |
| `chaser_pack` | Manada de perseguidores | 5 chaser |
| `chaser_swarm` | Enjambre de perseguidores | 10 chaser |
| `orbiter_pair` | Pareja de orbitadores | 2 orbiter |
| `escort` | Escolta | 2 chaser + 1 orbiter |
| `leech_pair` | Pareja de sanguijuelas | 2 leech |
| `leech_nest` | Nido de sanguijuelas | 3 leech + 4 leechling |
| `turret_pair` | Pareja de torretas | 2 turret (separadas) |
| `siege` | Asedio | 1 scatter_turret + 2 turret + 3 chaser |

## Pisos actuales (cortos, solo para probar)
| Piso | Línea de tiempo | Enemigos |
| --- | --- | --- |
| 1 | `chaser_trio` ×3, desde 0 s, cada 2,5 s | 9 |
| 2 | `chaser_pack` ×3 desde 0 s cada 2 s · `escort` ×2 desde 3 s cada 3 s · `leech_pair` ×2 desde 4 s cada 4 s | 25 (+8 crías) |
| 3 | `chaser_swarm` ×1 en 0 s · `orbiter_pair` ×3 desde 2 s cada 2 s · `turret_pair` ×2 desde 3 s cada 6 s · `chaser_pack` ×4 desde 5 s cada 1,5 s · `escort` ×2 desde 8 s cada 2 s | 46 |
| 4 | `siege` ×1 en 0 s · `leech_nest` ×1 en 4 s · `chaser_pack` ×3 desde 6 s cada 2 s · `turret_pair` ×1 en 10 s · `leech_pair` ×2 desde 12 s cada 3 s | 34 (+14 crías) |
| 5 | **Jefe: Sanguijuela madre** en 0 s · `leech_pair` ×3 desde 20 s cada 20 s | jefe + 6 |
| 6 | **Jefe: Fortaleza torreta** en 0 s · `chaser_trio` ×6 desde 8 s cada 10 s | jefe + 18 |

La columna «Enemigos» cuenta los que aparecen al principio; las crías de sanguijuela se suman al matar a sus madres.
En los pisos de jefe, vencerlo termina el piso aunque falten escuadrones por salir. Reglas de jefes: `docs/design/bosses.md`.

## Cómo aparecen
- Cada escuadrón elige un punto al azar en un anillo alrededor de la nave (entre `spawn_radius_min` y `spawn_radius_max` del piso, 450–600 px por defecto) y dentro de la arena.
- Sus miembros se reparten en un círculo de radio `spread` alrededor de ese punto.
- Si la nave está en una esquina, el escuadrón sale hacia el centro de la arena, nunca encima de la nave.
- Los enemigos se reutilizan (pool): no se crean ni se borran nodos durante la partida.

## Crear contenido
- **Escuadrón nuevo:** duplica un archivo de `game/data/squads/`, cambia `id`, `display_name` y la lista `members` (enemigo + cantidad).
- **Piso nuevo:** duplica `game/data/waves/floor_01.tres`, cambia `display_name` y edita `spawns`. Luego añádelo a la lista `floors` de `game/levels/run/run.tscn`.
- **Enemigo nuevo:** duplica `game/data/enemies/chaser.tres` (cuerpo a cuerpo), `turret.tres` (a distancia) o `leech.tres` (se divide) y cambia sus valores.

## Ritmo (decisión de Juan)
Partidas de 20 a 30 minutos, unos 20 pisos en 3 etapas, oleadas de 60 a 90 segundos. Jefes: ver `docs/design/bosses.md` (de momento, pisos 5 y 6 para probarlos).
