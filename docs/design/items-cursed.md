# Malditos (issue #73)

Familia propia: **un premio grande a cambio de subir la dificultad**. Se ven en **rojo**: el holograma y el icono llevan un anillo rojo con espinas que late, y debajo de la descripción sale la línea "Maldición: …", así se lee el precio **antes** de recogerlo. El aviso al recogerlo también la muestra.

Al recogerlo, su maldición pasa a la lista de efectos activos (a la derecha, como las de los eventos de decisión, en rojo; Tab muestra el detalle). No hay motor nuevo: cada maldito trae una o más `RunCondition` en `ItemData.curses` y el `DecisionDirector` las activa cuando el inventario recibe el objeto.

| Objeto | Rareza | Premio | Maldición |
|---|---|---|---|
| Corona del tirano | Clave (3) | Dinero ×2 en cada piso | Enemigos +25 % de vida el resto de la partida |
| Reloj roto | Mejora (2) | Si limpias el piso en 60 s, recompensa del piso ×2 | Si no, llegan 2 escuadrones de refuerzo del piso |
| Marca de cazador | Clave (3) | Cada jefe vencido suelta un objeto legendario (gratis, directo al inventario) | Jefes +50 % de vida |
| Contrato con el vacío | Legendario (4) | Cada oferta de objetos trae 1 objeto más | Cada piso +10 % de variantes (Sobrecargado, Kamikaze, Titán), acumulativo: 10 %, 20 %, 30 %… |
| Hambre de chatarra | Mejora (2) | La chatarra vale ×3 | −60 de casco **máximo** cada 3 pisos (nunca baja de 60) |
| Gemelo oscuro | Legendario (4) | Tu próximo objeto cuenta doble (como el Duplicador; no dobla otro duplicador) | El siguiente piso, todos los enemigos son Titán (los jefes no cambian) |

Cifras de partida, sin jugar.

## Cómo funciona
- `RunCondition` tiene reglas nuevas (grupo *Item curses*) que también puede usar un evento de decisión: `time_limit` + `time_limit_reward_multiplier` + `reinforcement_squads`, `boss_health_multiplier`, `boss_reward_items` + `boss_reward_min_rarity`, `max_hull_loss` cada `max_hull_loss_every` pisos, `forced_affix` (todo el piso con una variante) y `affix_chance_per_floor` (crece cada piso que la condición lleva activa).
- `DecisionDirector` escucha al inventario (`item_added`) y al spawner (`wave_started`, `boss_spawned`, `boss_defeated`). El reloj corre solo durante la oleada y se detiene con la pausa; la lista de efectos muestra los segundos ("Reloj roto (42 s)"). Señales nuevas: `time_left_changed`, `time_ran_out`, `condition_triggered`.
- Una maldición ganada **a mitad de piso** (por ejemplo desde el panel de Test) empieza a contar en el piso siguiente: el Titán del Gemelo oscuro no se pierde.
- `DuplicateNextEffect` (Gemelo oscuro): espera al siguiente objeto y llama a `ItemInventory.duplicate_item()`.
- Dibujo: `ItemFrame.draw_curse()` (anillo rojo) en el holograma, el HUD y el aviso; `ItemData.CURSE_COLOR`; iconos propios en `ItemIconDesigns`.

Prueba: `godot --headless --path game -s res://tests/items/cursed_items_test.gd`.
