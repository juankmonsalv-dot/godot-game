# Estructura

Regla: cada pieza vive en una carpeta con su escena, su script y sus recursos. Lo que es solo para probar va en `game/tests/`, nunca junto al código del juego.

```
game/
├── project.godot            Escena principal, acciones de control, capas físicas (Arquitectura)
├── autoload/                Game (flujo) y GameState (piso, dinero, minerales)
├── entities/
│   ├── player/              Nave (player) y su bala (player_projectile)
│   └── enemies/             Enemigo genérico (enemy), su tipo de datos (EnemyData) y balas enemigas (enemy_projectile + pool)
├── systems/                 Reglas sin escena propia
│   ├── waves/               WaveSpawner + tipos de datos SquadData, SquadMember, WaveData, WaveSpawn
│   └── cards/               Mano, mazo, mejoras temporales y efectos de carta
├── levels/
│   └── run/                 Partida completa (escena principal) y arena
├── ui/
│   ├── hud/                 HUD de la partida
│   ├── cards/               Vista de una carta (se usa en el HUD y en la recompensa)
│   └── menus/reward/        Pantalla de recompensa
├── data/                    Balance en .tres, sin código (Diseño)
│   ├── enemies/             Tipos de enemigo: chaser, orbiter, leech, leechling, turret, scatter_turret
│   ├── squads/              Catálogo de escuadrones: «3 perseguidores», «2 perseguidores + 1 orbitador»…
│   ├── waves/               Pisos: qué escuadrones salen y cuándo
│   └── cards/               Cartas, mazo inicial y grupo de recompensas
├── assets/                  Arte y sonido compartidos (textures/, audio/, fonts/)
└── tests/
    ├── player_test/         Escena: nave contra dianas (F6)
    ├── wave_test/           Escena: nave contra los pisos, sin cartas (F6)
    ├── cards_test/          Escena: cartas y recompensa con la nave real (F6)
    ├── gameplay/            Pruebas automáticas: básicos (movimiento, paredes, cadencia, balas, aparición)
    │                        y habilidades de enemigos (división, torretas, balas enemigas)
    └── run/                 Prueba automática: partida completa de punta a punta
```

| Pieza | Dónde vive | Dueño |
| --- | --- | --- |
| Flujo del juego y estado de la run | `game/autoload/` | Arquitectura |
| Entidades | `game/entities/` | Gameplay |
| Sistemas (oleadas, cartas) | `game/systems/` | Gameplay |
| Niveles | `game/levels/` | Gameplay |
| Interfaz | `game/ui/` | Interfaz (por ahora Gameplay) |
| Datos de balance | `game/data/` | Diseño |
| Arte y sonido | `game/assets/` | Arte (por ahora Gameplay, con formas simples) |
| Pruebas | `game/tests/` | Arquitectura |

## Pruebas automáticas
Desde la raíz del repositorio, con Godot 4.3:
```
godot --headless --path game -s res://tests/gameplay/gameplay_basics_test.gd
godot --headless --path game -s res://tests/gameplay/enemy_abilities_test.gd
godot --headless --path game -s res://tests/run/run_smoke_test.gd
```
Las tres terminan con código 0 si todo va bien. Pásalas antes de abrir un PR que toque nave, enemigos, oleadas o la partida.
