# Contratos: Depuración

Índice y reglas: [README.md](README.md).

## Panel de depuración (`game/ui/debug/`, `DebugPanel`)
Solo en modo Test (lo crea `Game` como hijo suyo; sobrevive a recargar la escena). Es opcional: `Game` lo carga solo si `res://ui/debug/debug_panel.tscn` existe, y ningún otro archivo del juego lo usa. Quitarlo = borrar `game/ui/debug/` y `game/tests/debug_panel/`.
F1 lo oculta. Pestañas General (F2 oro, F3 pasar oleada, F4 invencible, F5 reparar, F6 energía, F7 matar a todos, F8 velocidad, F9 hitboxes, F11 estadísticas, F10 menú), Objetos, Cartas, Eventos, Enemigos y Pisos. Las listas se leen de `game/data/` por clase. Detalle en `game/ui/debug/README.md`.
Añadir una acción: una línea `add_action(texto, tecla, función)` en `_register_actions()`; la función devuelve el texto de estado.
