# Oleadas y enemigos

Cada piso es una oleada. Todo son datos (`.tres`): crear enemigos, escuadrones o pisos nuevos no requiere tocar código.

## Tres niveles de datos
1. **Enemigo** (`game/data/enemies/`, tipo `EnemyData`): vida, velocidad, daño por choque, tamaño, color y comportamiento.
   - `CHASE`: va directo hacia la nave.
   - `ORBIT`: gira alrededor de la nave y se va cerrando.
2. **Escuadrón** (`game/data/squads/`, tipo `SquadData`): un grupo con nombre que siempre aparece junto, en el mismo punto. Es el catálogo de «qué es una oleada pequeña».
3. **Piso** (`game/data/waves/`, tipo `WaveData`): una línea de tiempo de escuadrones. Cada línea (`WaveSpawn`) dice qué escuadrón, en qué segundo sale (`start_time`), cuántas veces (`times`) y cada cuánto (`interval`).

## Catálogo de escuadrones
| Archivo | Nombre | Contenido |
| --- | --- | --- |
| `chaser_trio` | Trío de perseguidores | 3 chaser |
| `chaser_pack` | Manada de perseguidores | 5 chaser |
| `chaser_swarm` | Enjambre de perseguidores | 10 chaser |
| `orbiter_pair` | Pareja de orbitadores | 2 orbiter |
| `escort` | Escolta | 2 chaser + 1 orbiter |

## Pisos actuales (cortos, solo para probar)
| Piso | Línea de tiempo | Enemigos |
| --- | --- | --- |
| 1 | `chaser_trio` ×3, desde 0 s, cada 2,5 s | 9 |
| 2 | `chaser_pack` ×3 desde 0 s cada 2 s · `escort` ×2 desde 3 s cada 3 s | 21 |
| 3 | `chaser_swarm` ×1 en 0 s · `orbiter_pair` ×3 desde 2 s cada 2 s · `chaser_pack` ×4 desde 5 s cada 1,5 s · `escort` ×2 desde 8 s cada 2 s | 42 |

## Cómo aparecen
- Cada escuadrón elige un punto al azar en un anillo alrededor de la nave (entre `spawn_radius_min` y `spawn_radius_max` del piso, 450–600 px por defecto) y dentro de la arena.
- Sus miembros se reparten en un círculo de radio `spread` alrededor de ese punto.
- Si la nave está en una esquina, el escuadrón sale hacia el centro de la arena, nunca encima de la nave.
- Los enemigos se reutilizan (pool): no se crean ni se borran nodos durante la partida.

## Crear contenido
- **Escuadrón nuevo:** duplica un archivo de `game/data/squads/`, cambia `id`, `display_name` y la lista `members` (enemigo + cantidad).
- **Piso nuevo:** duplica `game/data/waves/floor_01.tres`, cambia `display_name` y edita `spawns`. Luego añádelo a la lista `floors` de `game/levels/run/run.tscn`.
- **Enemigo nuevo:** duplica `game/data/enemies/chaser.tres` y cambia sus valores.

## Ritmo (decisión de Juan)
Partidas de 20 a 30 minutos, unos 20 pisos en 3 etapas, oleadas de 60 a 90 segundos. Jefes: fuera del MVP.
