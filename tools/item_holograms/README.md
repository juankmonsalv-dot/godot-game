# Hologramas de los objetos

Genera `game/assets/textures/items/<id>.png`, lo que `ItemHologram` dibuja en la carta de cada objeto.
Necesita Python con numpy, scipy y Pillow.

```
godot --headless --path game -s "$PWD/tools/item_holograms/dump_items.gd" -- /tmp/items.json
python3 tools/item_holograms/export.py /tmp/items.json game/assets/textures/items [id,id...]
```

Sin lista de ids los hace todos (unos 5 minutos con 4 núcleos).

- `models.py`: modelos 3D a mano, uno por id en `MODELS`. Cada pieza es una forma y un material (brillo, claridad).
- `relief.py`: los objetos sin modelo salen de su icono vectorial, inflado y girado.
- `solids.py`: formas básicas y el trazado de rayos. `hologram.py`: pasa el resultado a un color, con bordes y líneas.
