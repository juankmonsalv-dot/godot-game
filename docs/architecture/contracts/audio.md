# Contratos: Audio

Índice y reglas: [README.md](README.md).

## Autoload `Audio` (`game/autoload/audio.gd`)
Todo el sonido pasa por aquí. Diseño y lista de sonidos: `docs/design/audio.md`.
- Buses (los crea al arrancar): `Music`, `SFX`, `UI` → `Master` (con limitador). El volumen lo pone `Settings`.
- Banco: `SoundBank` (`game/data/audio/sound_bank.tres`) = lista de `SoundData` (`game/systems/audio/`): `id`, `streams` (variantes al azar) o, en la música, `files` (rutas: la canción se carga al ir a sonar), `bus`, `volume_db`, `pitch_jitter`, `max_voices`, `min_interval`, `positional`, `loop`.
- `play(id, volumen_extra_db = 0, tono = 1)`, `play_at(id, posición_global, …)` (si el sonido es `positional`, suena desde ahí). Pool fijo: 32 voces con posición + 16 sin posición; `max_voices` por sonido (roba la copia más vieja) y `min_interval` (descarta). Nunca crea reproductores al disparar. En web las voces son `WebSfx.Voice` (las toca el navegador; Godot 4.3 pierde memoria con cada sonido) con los mismos miembros; el lado y el volumen por distancia quedan fijos al empezar el sonido. Los bucles siguen en Godot.
- `resolve(id, variante) -> StringName`: `"<id>_<variante>"` si existe, si no `id` (sonidos por enemigo, jefe, carta, evento…). `has_sound(id)`, `register_sound(data)`.
- Bucles atados a un dueño: `start_loop(id, dueño, volumen_extra_db, fundido)`, `stop_loop(dueño, fundido)`, `set_loop_volume`, `set_loop_pitch`, `is_loop_playing`. Si el dueño se libera, el bucle se apaga solo.
- Música: `play_music(id, fundido = 1.2)` (fundido cruzado; la misma pista no reinicia), `stop_music(fundido)`, `current_music`, `set_music_muffled(bool)` → `signal music_changed(id)`. `play_music_on_bar(id)` espera al fin del compás que suena (usa `SoundData.bpm`; sin él, fundido normal) y `prepare_music(id)` descarga antes una canción en la web. Jefes: `music_boss_<jefe>_p1`, `_p2`, `_p3`, una por fase; `music_boss` si faltan. En web la toca el navegador (`WebMusic`): `current_music` cambia al momento y la canción empieza cuando termina de bajar.
- `stop_effects()` (efectos y bucles, no la música). Contadores para pruebas: `play_counts`, `dropped_count`, `stolen_count`, `get_active_voice_count()`, `get_voice_capacity()`.
- Desde scripts con `class_name` (compilan antes que los autoloads): `Sfx.play(id)`, `Sfx.play_at(id, posición)`, `Sfx.play_variant(id, variante)`, `Sfx.play_variant_at(id, variante, posición)` (`game/systems/audio/sfx.gd`). No hacen nada si no hay `Audio`.
- Ganchos: `AudioHooks` (`game/systems/audio/audio_hooks.gd`, hijo de `Audio`) escucha `SceneTree.node_added` y conecta las señales de las piezas que conoce (nave, `WaveSpawner`, jefes, cartas, objetos, chatarra, eventos, decisiones, menús, botones). Una pieza nueva con sonido se añade allí; solo lo que no tiene señal lleva una línea `Sfx.play_at(...)` en su script (balas, láser, drones, disparos y movimientos enemigos, avisos de jefe).
- Una vez por cuadro, `Audio` toma y suelta `AudioServer.lock()`: evita un cierre del motor (signal 11, godotengine/godot#124217) que aparece al cambiar volúmenes mientras se mezcla. No quitarlo hasta que Godot lo arregle; en la web no hace falta. Prueba: `tests/audio/audio_mixer_race_test.gd`.
- `OptionsMenu` (`game/ui/menus/options/options_menu.tscn`): `open()`, `close()` (guarda) → `signal closed()`. Funciona en pausa (sirve para un futuro menú de pausa).
