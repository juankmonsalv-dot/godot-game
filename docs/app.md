# El juego como app — issue #230

Tres formas de tener el juego en el dispositivo:

| Forma | Enlace | Actualización |
|---|---|---|
| Web instalada (Android, iPhone, PC) | <https://juankmonsalv-dot.github.io/godot-game/> | sola |
| App de Android | <https://github.com/juankmonsalv-dot/godot-game/releases/download/app/ProyectoOleada.apk> | aviso en el menú: descarga e instala |
| Windows | <https://github.com/juankmonsalv-dot/godot-game/releases/download/app/ProyectoOleada.exe> | aviso en el menú: abre la descarga |

El progreso es independiente en cada una (la web instalada comparte el de la web en el mismo navegador; en iPhone, no).

## Instalar
- **Web**: en Android o PC, botón «Instalar el juego en este dispositivo» o menú del navegador → *Instalar app*. En iPhone, Safari → Compartir → *Añadir a pantalla de inicio*; abrirla una vez con conexión para que descargue todo.
- **Android**: abrir el `.apk` descargado y permitir la instalación desde el navegador. Solo procesadores de 64 bits (arm64).
- **Windows**: el `.exe` no está firmado; en el aviso de SmartScreen, *Más información → Ejecutar de todas formas*.

## Cómo se construye
`.github/workflows/app.yml` exporta los presets `Android` y `Windows` en cada push a `main` y reemplaza los archivos del release `app`. En los PRs que tocan la app solo comprueba que compila y que abre en un emulador (`tools/app/smoke_android.sh`).

- **Firma**: Android solo actualiza una app firmada con la misma clave. La clave vive en un release en borrador, «android-signing-key (no borrar)», que solo ve quien puede escribir en el repo (`tools/app/signing_key.sh`). Si se borra, hay que desinstalar la app antes de instalar la siguiente, y se pierde el progreso.
- **Icono**: `python3 tools/app/make_icons.py` lo dibuja a partir del sprite de una nave.

## Aviso de versión nueva
`UpdateNotice` (`game/ui/menus/main_menu/update_notice.gd`) consulta `version.json` del release al abrir el menú y, si hay una build posterior, muestra «Nueva versión · Toca para instalar».
- **Android**: descarga el `.apk` dentro del juego y abre el instalador del sistema. La primera vez Android pide permitir que el juego instale apps. El progreso se conserva.
- **Windows**: abre la descarga en el navegador; hay que reemplazar el `.exe` a mano.
- `app.yml` escribe `application/config/build_number` al exportar; en builds hechas a mano vale 0 y no se consulta nada. Sin conexión no aparece.
- El check del PR recorre la actualización completa en el emulador.

## Diferencias en Android
- Renderizador *Compatibility*, como en la web, sin glow y con el modo ligero (`PerformanceProfile`).
- El botón atrás hace lo mismo que Esc: pausa o cierra la pantalla abierta.
- Siempre a pantalla completa y en horizontal.
