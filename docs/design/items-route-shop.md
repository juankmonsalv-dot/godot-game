# Objetos de ruta y tienda (issue #74)

Cambian la ruta (balizas, portales, mapa de la etapa), la tienda y el botín de Tesoro y Élite. Todos usan `RouteEffect` (`systems/items/effects/route_effect.gd`): la parte de ruta va a cada `RunMap` (grupo `run_map`) y la de tienda/botín al `ItemInventory`, que leen `Shop` y `run.gd`. Cifras de partida, sin jugar.

| Objeto | Rareza | Efecto |
|---|---|---|
| Baliza afinada (`tuned_beacon`) | Relleno | Capturas las señales un 30 % más rápido (`RunMap.beacon_speed`). |
| Sonda (`probe`) | Relleno | Al empezar cada etapa, uno de los primeros portales ya muestra a dónde lleva. |
| Diezmo (`tithe`) | Relleno | +20 % de dinero (premios de piso y chatarra); todos los precios de la tienda +10 %. |
| Ganzúa (`lockpick`) | Relleno | Los Tesoros dejan elegir entre 2 objetos. |
| ADN titánico (`titan_dna`) | Legendario | Al acabar cada oleada (normal, élite o jefe) se elige entre 1 objeto más: 3 cartas en vez de 2 (`RouteEffect.offer_bonus_items`). |
| Brújula de mercader (`merchant_compass`) | Mejora | Entre los portales siempre hay uno a Mercader o Taller, y se ve cuál es. Si no lo hay, un lugar se convierte (primero una oleada normal, una élite como último recurso; Taller si vienes de un Mercader). |
| Ruta élite (`elite_route`) | Mejora | +1 Oleada élite en cada mapa de etapa (en la actual, más allá de los portales que ya ves) y los élites dan 1 objeto más para elegir. |
| Socio del mercader (`merchant_partner`) | Mejora | Una vez por etapa, un objeto de la tienda cuesta 0 $ (sale "GRATIS · Socio"). Si no lo compras, espera a la siguiente tienda de la etapa. |

Los dos malditos del lote (Ojo del vacío, Ecos del abismo) llegan sobre el mecanismo de malditos de `items-cursed.md`.

Prueba: `godot --headless --path game -s res://tests/items/route_items_test.gd`.

## Malditos de ruta (sobre el mecanismo del issue #73)

| Objeto | Rareza | Premio | Maldición |
|---|---|---|---|
| Ojo del vacío (`void_eye`) | Clave | Ves el mapa completo (M) y los portales muestran su lugar. | Los portales cuya señal no descifraste llevan a una Oleada élite. Las señales siguen saliendo en combate; Sonda y Brújula también cuentan como descifradas. |
| Ecos del abismo (`abyss_echoes`) | Relleno | +1 Decisión por etapa (marcada como eco). | Esa decisión siempre es un evento con una opción de maldición (`DecisionPool.pick(cursed_only)`). |

La maldición se lee antes de recoger el objeto (rojo) y queda en la lista de efectos activos.
