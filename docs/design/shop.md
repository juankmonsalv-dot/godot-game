# Tienda

Nodo **Mercader** (tienda) del mapa de ruta: sin combate, se abre una pantalla con el juego en pausa.
Sustituye al evento del mercader en ese nodo (el evento sigue existiendo como respaldo si la escena no tiene tienda).

## Qué se vende

| Fila | Contenido | Precio base |
|---|---|---|
| Tarjetas perforadas | 3 cartas del pool de recompensas (pesadas por rareza). Entran al mazo. | común 45 · infrecuente 70 · rara 110 |
| Objetos | 3 objetos con su icono propio (nunca como carta): uno cualquiera, uno de rareza Mejora o más, uno Clave o más. Nunca uno que ya tengas; máximo un legendario. | relleno 30 · mejora 60 · clave 120 · legendario 220 |
| Reparar casco | +1 de casco por compra; se repite mientras falte casco. | 12, +4 por cada reparación en la misma tienda |
| Aumentar casco máximo | +1 de casco máximo para toda la partida; el punto nuevo llega lleno. 1 por tienda. | 60, +30 por cada aumento comprado en la partida |
| Quitar una carta | Abre el mazo y eliges la tarjeta que sale. 1 por tienda; el mazo nunca baja de 3 cartas. | 50, +25 por cada carta quitada en la partida |

Todo sube **+2 $ por piso** (la reparación, +1 por piso).

## Código

- `game/systems/shop/shop.gd` (`Shop`): inventario de la tienda, precios y reglas de compra. `await visit(piso, etapa)`.
- `game/systems/shop/shop_config.gd` + `game/data/shop/shop_config.tres`: cifras de balance.
- `game/ui/menus/shop/`: `ShopScreen` (pantalla) y `ShopItemTile` (casilla de objeto).
- `run.gd`: rama `SHOP` de `_start_floor` → `_visit_shop()` y luego `_finish_peaceful_floor()`.

## Cómo probar

- Escena `game/tests/shop_sandbox/shop_sandbox.tscn`: T abre la tienda, M +100 $, H −1 de casco.
- `godot --headless --path game -s res://tests/shop/shop_test.gd`.
