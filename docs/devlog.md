# Bitácora

## Semana del 2026-12-13
- Se crea el repositorio con la estructura base, las reglas (`CLAUDE.md`) y las plantillas.
- Decisiones: Godot 4.x con GDScript tipado; código en inglés y documentos en español; board en GitHub Issues; departamentos activos: Arquitectura, Gameplay y Diseño.
- Se fusionan nave (#1), oleadas (#2) y cartas (#3). La partida completa (`game/levels/run/run.tscn`) es la escena principal: F5 la abre.
- Arquitectura: acciones de control y capas físicas en `project.godot`; dinero, minerales y piso en `GameState`; pruebas movidas a `game/tests/`.
- Las balas usan un rayo por frame (no atraviesan enemigos a ninguna velocidad) y la cadencia de disparo es exacta.
- Oleadas por catálogo de escuadrones (`game/data/squads/`): los pisos dicen qué escuadrón sale y cuándo.
- Objetos pasivos (#10): tras la recompensa de cada piso aparecen 2 objetos en la arena; recoger uno empieza el siguiente piso. 7 objetos que cambian las balas (perforar, abanico, rastreo, tamaño, metralla) o los stats.
- Jefes (#13): base común (vida grande, fases al 66 % y 33 %, barra arriba, ataques avisados con brillo, recompensa doble y un objeto raro). Sanguijuela madre (se divide 1 → 2 → 4) en el piso 5 y Fortaleza torreta (4 torretas, escudo, abanicos y espiral) en el piso 6. Escena de prueba `game/tests/boss_sandbox/`.
- Oleadas (#15): 9 enemigos nuevos (embestidor, bombardero, acorazado, parpadeador, francotirador, minador con minas, nodriza, reparador, torreta espiral), 20 escuadrones nuevos y líneas de piso que eligen escuadrón al azar. 20 pisos en 3 etapas con vida y velocidad crecientes; jefes en los pisos 7, 14 y 20. Escena de prueba `game/tests/enemy_sandbox/`.

## 2026-12-14
- Audio (#46): autoload `Audio` (buses Música/Efectos/Interfaz, pool de 48 voces con límite por sonido, bucles y música con fundido) y 148 sonidos sintéticos propios: muerte distinta para cada enemigo, voces para cada jefe, sonido por arma, carta, rareza de objeto, evento y decisión, y 11 temas synthwave (menú, 2 por etapa, jefes y decisiones). Opciones tiene volumen de Música y Efectos. Sala de sonido en `game/tests/audio_sandbox/`.

## Temáticas de enemigos por etapa (issue #113, tanda 1)
- `EnemyData.theme` y `threat`; `EnemyTheme` (`data/themes/`, 8 temas) y `ThemeCatalog` (peso 1,0 en su etapa, 0,15 fuera; presupuesto de amenaza = 8 + 10·(etapa−1) + piso).
- `WaveSpawner.themes_enabled` (solo la partida lo activa): cada línea de la línea de tiempo cambia su escuadrón por uno del tema con 50 % mientras quede presupuesto. Aviso «Flota: X» al empezar el piso.
- Nebulosa: `jammer` (bloquea una carta, `jam_*`) y `siphon` (drena energía, `drain_*`). Arte reutilizado; sonidos de muerte añadidos.
- Prueba: `tests/gameplay/enemy_themes_test.gd`. Pendiente tandas 2+: 1-2 enemigos nuevos por tema.

## 2026-12-16 · Enemigos por temática, tanda 2 (#115)
- 5 enemigos nuevos, uno por tema: Enjambre (Criaturas), Chatarrero (Piratas), Torreta muerta (Derrelictos), Escudero (Orden galáctico) y Fantasma (Nebulosa). Cada uno con escuadrón en su tema, diseño simple y sonido de muerte.
- Mecánicas nuevas mínimas: `heal_as_shield` (el escudero da escudo en vez de vida) y `blink_fires` (el fantasma dispara al aparecer). Cualquier enemigo que carga un disparo brilla, no solo las torretas.
- Catálogo ilustrado: `tests/enemy_catalog/enemy_catalog_capture.gd` dibuja todos los enemigos y guarda PNG + JSON.
