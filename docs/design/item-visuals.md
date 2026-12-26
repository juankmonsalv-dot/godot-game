# Visual de los objetos

Issue #56. Juan quiere que **cartas y objetos no se confundan nunca**:

- **Cartas** = tarjetas perforadas de la nave (recompensa piso a piso). Las llevan los hilos de cartas.
- **Objetos** = hardware que se atornilla a la nave: armas, escudos, motores, módulos, contratos...
  Nada de rectángulos ni marcos de carta: cada objeto se ve como **lo que es**.

## Iconos

- Cada uno de los 82 objetos tiene su propio icono vectorial neón (`game/entities/items/item_art/`).
  Un lanzagranadas parece un lanzagranadas: Doble cañón son dos cañones, Escudo de energía es un escudo,
  Seguro es un paraguas, Apuesta son dos dados, Miedo es una calavera...
- Estilo igual que las naves (PR #49): relleno oscuro, contorno que brilla, líneas finas de detalle y núcleos blancos.
- El color del icono es `ItemData.color`; el marco va en el color de la rareza.
- Dibujo barato: cada icono se precalcula una vez por tamaño (`ItemIcon.get_icon`) y se dibuja con unas pocas líneas.
- Añadir un objeto nuevo: una rama en `ItemIconDesigns._build` con su `id` (o poner `ItemData.icon` para reutilizar otro dibujo).
  La prueba `tests/items/item_visuals_test.gd` falla si un objeto no tiene icono propio.

## Holograma de la carta

Juan eligió (2026-12-26) que **todos los objetos se vean como holograma en su carta**: al elegir objeto y en la tienda.
En la arena, el HUD y la pausa siguen con su icono de pixel art.

- `ItemHologram` dibuja `assets/textures/items/<id>.png` (96×96, un solo color de luz) y le añade el halo y el parpadeo.
- Las imágenes salen de `tools/item_holograms/`. `models.py` tiene los modelos 3D hechos a mano; el resto sale solo del
  icono vectorial del objeto (`relief.py`), con volumen y visto de lado.
- Añadir un objeto: tras dibujar su icono, seguir los pasos de `tools/item_holograms/README.md`. Mientras no tenga
  holograma, la carta muestra su icono. La prueba `item_visuals_test.gd` avisa.

## Marco por rareza (`ItemFrame`)

| Rareza | Marco |
|---|---|
| 1 Relleno (gris) | dos esquinas |
| 2 Mejora (verde) | cuatro esquinas |
| 3 Clave (azul) | cuatro esquinas + anillo discontinuo que gira |
| 4 Legendario (dorado) | doble anillo, rayos de luz que giran y esquinas |

Debajo, un rombo por nivel (1-4).

## En la nave y la arena

Juan eligió (2026-12-26) que lo que un objeto pone en la nave o en la arena use **el mismo pixel art de las naves**.

- Los sprites salen de `tools/item_sprites/export_item_sprites.py`, con el mismo motor que las naves y los enemigos:
  volumen, contorno oscuro y anillo cian del jugador. Van en `assets/textures/item_props/`, 1 texel = 0,5 unidades.
- Se dibujan con `PropSprites.get_art("item_props", &"<nombre>").draw_at(...)`.
- Son objetos sólidos: sombrero escudo, setas, dron chatarrero, vagoneta, antena, carga adhesiva, pelota de goma,
  misiles orbitales, pepitas de la veta madre, mina, bola de nieve y las sinergias de sierra y planeta.
- La energía (escudos, rayos, anillos, halos) sigue siendo luz neón encima, igual que los motores de las naves.

## Recogible en la arena

El objeto es un **holograma** que flota sobre un pequeño proyector, con su nombre, rareza y efecto debajo.

Aparición según rareza:

1. **Relleno**: aparece de golpe con un pequeño rebote.
2. **Mejora**: se "imprime" de arriba abajo con una línea de escaneo; las esquinas se cierran.
3. **Clave**: cae un rayo de luz desde arriba y el objeto sale con una onda.
4. **Legendario**: columna dorada, chispas que giran hacia el centro, destello, onda doble y temblor de cámara.

Al elegir:

- El elegido **vuela hacia la nave** encogiéndose y estalla en el color de su rareza (más grande cuanto más raro).
- Los demás **se apagan como una pantalla vieja** (se aplastan en una línea y desaparecen).

## HUD

- Los objetos de la run se ven como una fila de iconos pequeños con su marco de rareza (antes era una lista de nombres).
  El último en llegar entra con un destello. Los duplicados llevan "×2".
- El aviso de objeto nuevo muestra su icono encima del nombre.

## Cómo verlo

- `game/tests/item_icons/item_icons.tscn` (F6): **G** galería de los 82, **1-4** filtrar por rareza,
  **P / Espacio** recogibles de cada rareza apareciendo, **T** recoger uno.
- Capturas: `godot --path game res://tests/item_icons/item_icons.tscn -- --capture=<carpeta>`.
