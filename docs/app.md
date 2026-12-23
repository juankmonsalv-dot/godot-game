# El juego como app — issue #230

Tres formas de tener el juego en el dispositivo:

| Forma | Enlace | Actualización |
|---|---|---|
| Web instalada (Android, iPhone, PC) | <https://juankmonsalv-dot.github.io/godot-game/> | sola |
| App de Android | <https://github.com/juankmonsalv-dot/godot-game/releases/download/app/ProyectoOleada.apk> | descargar e instalar encima |
| Windows | <https://github.com/juankmonsalv-dot/godot-game/releases/download/app/ProyectoOleada.exe> | descargar de nuevo |

El progreso es independiente en cada una (la web instalada comparte el de la web en el mismo navegador; en iPhone, no).

## Instalar
- **Web**: en Android o PC, botón «Instalar el juego en este dispositivo» o menú del navegador → *Instalar app*. En iPhone, Safari → Compartir → *Añadir a pantalla de inicio*; abrirla una vez con conexión para que descargue todo.
- **Android**: abrir el `.apk` descargado y permitir la instalación desde el navegador. Solo procesadores de 64 bits (arm64).
- **Windows**: el `.exe` no está firmado; en el aviso de SmartScreen, *Más información → Ejecutar de todas formas*.

## Cómo se construye
`.github/workflows/app.yml` exporta los presets `Android` y `Windows` en cada push a `main` y reemplaza los archivos del release `app`. En los PRs que tocan la app solo comprueba que compila y que abre en un emulador (`tools/app/smoke_android.sh`).

- **Firma**: Android solo actualiza una app firmada con la misma clave. La clave vive en un release en borrador, «android-signing-key (no borrar)», que solo ve quien puede escribir en el repo (`tools/app/signing_key.sh`). Si se borra, hay que desinstalar la app antes de instalar la siguiente, y se pierde el progreso.
- **Icono**: `python3 tools/app/make_icons.py` lo dibuja a partir del sprite de una nave.

## Diferencias en Android
- Renderizador *Compatibility*, como en la web, sin glow y con el modo ligero (`PerformanceProfile`).
- El botón atrás hace lo mismo que Esc: pausa o cierra la pantalla abierta.
- Siempre a pantalla completa y en horizontal.
