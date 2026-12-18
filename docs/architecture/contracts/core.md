# Contratos: Núcleo: autoloads, menú, controles y capas

Índice y reglas: [README.md](README.md).

## Autoload `Game` (`game/autoload/game.gd`)
- `func change_screen(screen_name: String) -> void`: cambia a una pantalla de `Game.SCREENS` (`"main_menu"`, `"ship_select"`, `"run"`). Quita la pausa y sale del modo Test. `"run"` se abre detrás de la pantalla de carga (`LoadingScreen`): el cambio llega unos cuadros después y `current_screen` cambia entonces; otra llamada a `"run"` mientras carga se ignora. `func is_loading() -> bool` dice si la pantalla de carga está arriba.
- `signal screen_changed(screen_name: String)`: se emite después de cambiar. `current_screen` dice dónde estamos (`"test"` en modo Test).
- `func start_test() -> bool`: abre la escena de `test_config` con el panel de depuración encima (`is_test_mode = true`). Devuelve `false` si no hay escena configurada o no existe.
- `test_config: TestLaunchConfig`, cargado de `game/tests/test_launch/test_launch.tres` (`scene_path`, `button_text`, `note`). Para probar otra cosa se edita ese recurso.
- `func quit() -> void`.

## Menú principal (`game/ui/menus/main_menu/main_menu.tscn`, escena principal)
Jugar → `Game.change_screen("ship_select")` (elige nave, guarda `Game.selected_ship: ShipData` y abre `"run"`; `null` = la nave de `player.tscn` tal cual); Opciones → `OptionsMenu`; Salir → `Game.quit()`; Test → `Game.start_test()` (si está vacío, aviso en pantalla).
Estilo compartido: `game/ui/menus/neon_theme.tres` (variaciones `TestButton`, `DebugButton`, `DebugPanel`).

## Autoload `Settings` (`game/autoload/settings.gd`)
- `master_volume`, `music_volume`, `sfx_volume: float` (0 a 1), `fullscreen: bool`. Se cargan y aplican al arrancar desde `user://settings.cfg`.
- `set_master_volume(value)`, `set_music_volume(value)` (bus Music), `set_sfx_volume(value)` (buses SFX y UI), `set_fullscreen(enabled)` → `signal settings_changed()`; `save_settings()`; `apply_volumes()` (lo llama `Audio` al crear sus buses).

## Autoload `GameState` (`game/autoload/game_state.gd`)
Estado de la run en curso. Decisión: el dinero y los minerales viven aquí porque los leen el HUD, la recompensa y, más adelante, la tienda y la metaprogresión.
- `var floor_number: int` (empieza en 1), `var money: int`, `var minerals: int`.
- `func reset() -> void`: deja todo como al empezar una run. Emite `state_reset`, `floor_changed` y `loot_changed`.
- `func add_loot(money_amount: int, minerals_amount: int) -> void` → `signal loot_changed(money: int, minerals: int)`.
- `func advance_floor() -> void` → `signal floor_changed(floor_number: int)`.

## Acciones de control (`project.godot`)
| Acción | Teclas |
| --- | --- |
| `move_up` / `move_down` / `move_left` / `move_right` | W S A D y flechas (tecla física, sirve en cualquier distribución de teclado) |
| `shoot` | clic izquierdo (mantener = ráfaga) |
| `card_1` / `card_2` / `card_3` | Q / E / R |
| `ship_ability` | Espacio / clic derecho (habilidad propia de la nave) |

Ningún script crea acciones en tiempo de ejecución: si falta una, se añade aquí y en `project.godot`.

## Capas físicas (2D)
| Capa | Nombre | Quién está | Detecta (máscara) |
| --- | --- | --- | --- |
| 1 | `player` | Nave (`CharacterBody2D`) | 5 (choca con las paredes) |
| 2 | `enemies` | Enemigos (`Area2D`) | 1 (choque con la nave) |
| 3 | `player_projectiles` | Reservada (las balas no son cuerpos, ver abajo) | — |
| 4 | `enemy_projectiles` | Reservada (las balas enemigas tampoco son cuerpos, ver abajo) | — |
| 5 | `world` | Paredes de la arena (`StaticBody2D`) | — |

Las balas del jugador barren su círculo de impacto cada frame por el tramo que recorren (máscara 2 + 5), así nunca atraviesan un enemigo aunque vayan muy rápido, las grandes golpean con todo su tamaño, y se paran en las paredes.
Las balas enemigas (`EnemyProjectile`) lanzan un rayo cada frame con máscara 1 + 5: dañan a la nave con `take_damage` y se paran en las paredes.
Los objetos en el suelo (`ItemPickup`) no tienen capa (nadie los golpea) y su máscara es 1: solo notan la nave.
