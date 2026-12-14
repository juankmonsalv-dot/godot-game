# Estructura

Regla: cada pieza vive en una carpeta con su escena, su script y sus recursos. Lo que es solo para probar va en `game/tests/`, nunca junto al código del juego.

```
game/
├── project.godot            Escena principal, acciones de control, capas físicas (Arquitectura)
├── autoload/                Game (flujo) y GameState (piso, dinero, minerales)
├── entities/
│   ├── player/              Nave (player), su bala (player_projectile) y ProjectileStats/ProjectileModifier
│   ├── enemies/             Enemigo genérico (enemy), su tipo de datos (EnemyData) y balas enemigas (enemy_projectile + pool)
│   ├── bosses/              Base de jefes: Boss, BossData, BossPart (pieza golpeable) y AttackTelegraph (avisos)
│   │   ├── mother_leech/    Sanguijuela madre: escena, script, cuerpos (leech_body) y sus datos
│   │   └── fortress/        Fortaleza torreta: escena, script, torretas/núcleo (fortress_turret) y sus datos
│   ├── items/               Objeto en el suelo que la nave recoge (item_pickup)
│   └── events/              Piezas de eventos: asteroids (AsteroidField), fugitive (Fugitive),
│                            ion_storm (IonStorm + shader), chase (ChaseScroll)
├── systems/                 Reglas sin escena propia
│   ├── waves/               WaveSpawner + tipos de datos SquadData, SquadMember, WaveData, WaveSpawn
│   ├── cards/               Mano, mazo, mejoras temporales y efectos de carta
│   ├── items/               Objetos pasivos: ItemData, StatModifier, catálogo, inventario y oferta en la arena
│   └── events/              Eventos de piso: EventData, EventDirector, FloorEvent, GravityField
│       ├── hazards/         Peligros del entorno: meteor_shower, solar_storm, black_hole (escena + script)
│       └── chase/ asteroids/ ion_storm/ hunt/   Cambios de espacio y caza del fugitivo (escena + script)
├── levels/
│   └── run/                 Partida completa (escena principal), arena y cámara (RunCamera)
├── ui/
│   ├── hud/                 HUD de la partida, barra de vida de jefes (boss_bar) y flecha de borde (offscreen_indicator)
│   ├── cards/               Vista de una carta (se usa en el HUD y en la recompensa)
│   └── menus/reward/        Pantalla de recompensa
├── data/                    Balance en .tres, sin código (Diseño)
│   ├── enemies/             Tipos de enemigo: chaser, orbiter, leech, leechling, turret, scatter_turret
│   ├── bosses/              Balance de jefes: mother_leech, fortress
│   ├── squads/              Catálogo de escuadrones: «3 perseguidores», «2 perseguidores + 1 orbitador»…
│   ├── waves/               Pisos: qué escuadrones salen y cuándo (y si hay jefe)
│   ├── cards/               Cartas, mazo inicial y grupo de recompensas
│   ├── items/               Objetos pasivos y su catálogo (item_pool)
│   └── events/              Eventos de piso y su catálogo (event_pool)
├── assets/                  Arte y sonido compartidos (textures/, audio/, fonts/)
└── tests/
    ├── player_test/         Escena: nave contra dianas (F6)
    ├── wave_test/           Escena: nave contra los pisos, sin cartas (F6)
    ├── cards_test/          Escena: cartas y recompensa con la nave real (F6)
    ├── items_sandbox/       Escena: todos los objetos alrededor de la nave y dianas (F6)
    ├── boss_sandbox/        Escena: pelea contra cada jefe (1 / 2, K quita vida, H repara) (F6)
    ├── events_sandbox/      Escena: la partida con un evento en cada piso (F1-F4 eligen, F5 limpia la oleada) (F6)
    ├── exploration_sandbox/ Escena: la partida con persecución, asteroides, tormenta de iones o fugitivo (1-4) (F6)
    ├── events/              Pruebas automáticas: director de eventos, modos del spawner y peligros;
    │                        cámara, arena, asteroides, fugitivo, tormenta de iones y persecución
    ├── bosses/              Prueba automática: fases, división, escudo, avisos, barra y fin del piso
    ├── items/               Prueba automática: tubería de balas, perforar, tamaño, rastreo, metralla, catálogo y recogida
    ├── gameplay/            Pruebas automáticas: básicos (movimiento, paredes, cadencia, balas, aparición)
    │                        y habilidades de enemigos (división, torretas, balas enemigas)
    └── run/                 Prueba automática: partida completa de punta a punta
```

| Pieza | Dónde vive | Dueño |
| --- | --- | --- |
| Flujo del juego y estado de la run | `game/autoload/` | Arquitectura |
| Entidades | `game/entities/` | Gameplay |
| Sistemas (oleadas, cartas, objetos) | `game/systems/` | Gameplay |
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
godot --headless --path game -s res://tests/items/items_test.gd
godot --headless --path game -s res://tests/bosses/bosses_test.gd
godot --headless --path game -s res://tests/events/events_test.gd
godot --headless --path game -s res://tests/events/exploration_events_test.gd
godot --headless --path game -s res://tests/audio/audio_test.gd
```
Si se añadieron clases nuevas (`class_name`), corre antes `godot --headless --path game --import`.
Las cinco terminan con código 0 si todo va bien. Pásalas antes de abrir un PR que toque nave, balas, objetos, enemigos, jefes, oleadas o la partida.
