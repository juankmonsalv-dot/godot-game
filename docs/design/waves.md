# Oleadas y enemigos

Cada piso es una oleada. Las oleadas y los enemigos son datos (`.tres`), así que crear un piso nuevo no requiere tocar código.

## Piezas
- `EnemyData` (`game/entities/enemies/enemy_data.gd`): vida, velocidad, daño por choque, tamaño, color y comportamiento.
  - `CHASE`: va directo hacia el jugador.
  - `ORBIT`: gira alrededor del jugador y se va cerrando.
- `WaveGroup` (`game/systems/waves/wave_group.gd`): un grupo de un tipo de enemigo: cuántos (`count`), cuándo empieza (`start_delay`) y cada cuánto sale uno (`spawn_interval`, 0 = todos a la vez).
- `WaveData` (`game/systems/waves/wave_data.gd`): un piso = lista de grupos + distancia a la que aparecen alrededor del jugador.
- `WaveSpawner` (`game/systems/waves/wave_spawner.gd`): lanza una oleada y avisa cuando termina. Reutiliza enemigos (pool) para no crear ni borrar nodos durante la partida.

## Crear un piso nuevo
1. En Godot, duplica `game/data/waves/floor_01.tres` y renómbralo (`floor_04.tres`).
2. En el inspector cambia `display_name` y edita los grupos: tipo de enemigo, cantidad, retraso e intervalo.
3. Para un enemigo nuevo, duplica `game/data/enemies/chaser.tres` y cambia sus valores.

## Ritmo (decisión de Juan)
Partidas de 20 a 30 minutos, unos 20 pisos en 3 etapas, oleadas de 60 a 90 segundos. Con `start_delay` se reparten los grupos a lo largo de ese tiempo. Los 3 pisos actuales son cortos, solo para probar. Jefes: fuera del MVP.

## Interfaz para otras piezas
- `start_wave(wave: WaveData, target: Node2D)`, `stop_wave()`.
- Señales: `wave_started(wave)`, `enemy_died(enemy_data, position, killed_by_player)`, `wave_cleared(wave)`. Recompensas escucha `wave_cleared`.
- Enemigo: `Area2D` en la capa 2, máscara 1. `take_damage(amount: int)`. Al chocar con el jugador llama su `take_damage(amount: int)` y muere (`killed_by_player = false`).
