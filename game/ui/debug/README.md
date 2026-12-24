# Herramienta de depuración (modo Test)

Todo lo de depuración vive en esta carpeta. El juego no depende de ella: `Game` carga `debug_panel.tscn` solo si existe. Para quitar la herramienta basta con borrar `game/ui/debug/` y su prueba `game/tests/debug_panel/`.

## Cómo se abre
Menú principal → **Test**. El panel aparece arriba a la derecha. **F1** lo oculta. Fuera del modo Test no existe.

## Pestañas
- **General** (atajos): F2 +100 oro · F3 pasar oleada · F4 invencible · F5 reparar casco · F6 energía llena · F7 matar a todos · F8 velocidad (×0,25 a ×4) · F9 hitboxes · F11 estadísticas · F10 menú. Sin tecla: +1000 oro, +1 casco máximo, borrar balas enemigas, piso abierto (no termina al matar a todos), destruir nave, abrir la grieta (jefe del piso 20 con los tres fragmentos de señal).
- **Objetos**: todos los `ItemData` de `game/data/`, con id y rareza. Buscar, «Dar objeto» (o doble clic) y «3 al azar». ✓ marca los que ya tienes.
- **Cartas**: «Al mazo» o «A la mano (Q)».
- **Eventos**: eventos de piso (`EventData`) y, si existen, eventos de decisión (`DecisionEventData`). «Lanzar ahora» o «Fijar en cada piso» (★ marca el fijo); «Quitar fijos».
- **Enemigos**: enemigos, escuadrones y jefes. «Generar» con la cantidad elegida cerca de la nave; un jefe empieza su pelea al momento. «Arena vacía» quita la oleada y deja el piso abierto para generar a mano.
- **Pisos**: «Ir al piso N» (con su banner, eventos y decisiones), «Repetir piso» y la lista de oleadas de `game/data/` para jugarlas ya.
- **Modificadores**: deslizadores de dificultad (puntería predictiva, velocidad de balas, cadencia, o «Curva por piso»; vida, velocidad y daño de enemigos, escuadrones dobles; velocidad de la nave, tamaño de la arena, obstáculos y su tamaño). «Repetir piso» y «Restablecer». Al salir del modo Test todo vuelve a neutro.

Mientras escribes en un buscador el juego se pausa (WASD y Q/E/R no llegan a la nave).

## Archivos
- `debug_panel.gd/.tscn`: ventana, pestañas, atajos.
- `debug_run_tools.gd`: lo que el panel hace en la escena (busca Player, WaveSpawner, EventDirector… por clase).
- `debug_catalog.gd`: lee todos los recursos de `game/data/` y los agrupa por clase. Los objetos, enemigos o eventos nuevos aparecen solos.
- `debug_list_tab.gd`: pestaña con buscador, lista y botones.
- `debug_modifiers_tab.gd`: pestaña Modificadores (los valores de enemigos viven en `DifficultyModifiers`, del juego, neutros por defecto).
- `debug_overlay.gd`: estadísticas (FPS, ms, nodos, enemigos, balas, piso, evento).

## Añadir algo
- Una acción en General: una línea `add_action(texto, tecla, función)` en `_register_actions()` de `debug_panel.gd`; la función devuelve el texto de estado.
- Una pestaña de lista: `_add_list_tab(título, catalog.get_all(&"Clase"))` y `add_button()`.
