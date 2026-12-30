# Etapa 4 secreta: el origen de la señal

Idea aprobada por Juan (2026-12-23, issue #249). Las cifras son propuestas sin jugar.

## Los tres fragmentos
Van en orden y cada uno cuesta algo. Una partida que empieza en la etapa 2 o 3 no puede reunirlos.

| Etapa | Cómo se consigue | Qué cuesta |
|---|---|---|
| 1 | Carta «Fragmento de señal I» entre los objetos del jefe | El objeto del jefe |
| 2 | Un portal con el aviso «Señal extraña» lleva a un élite marcado | Un élite con ×1,3 de vida y +30 % de afijos. Si vas por otro lado, reaparece en los pisos siguientes; no sale en el último piso antes del jefe |
| 3 | Limpiar un piso con enemigos (el del jefe también vale) sin perder casco | Que el escudo absorba no cuenta como daño; el casco que pide un pacto tampoco |

Al tener el primero aparece un contador bajo el minimapa con la pista del siguiente.

## La grieta
- Con los tres, vencer al jefe del piso 20 **cuenta la victoria** (Núcleos y estadística) y la run sigue: se abre un portal «La grieta».
- Pisos 21 «Umbral», 22 «Estática», 23 «Horizonte»: oleadas cortas, sin tienda, taller ni tesoro. Vida ×2,2 a ×2,4.
- Piso 24: **Núcleo Singular** (ver `bosses.md`).
- Fondo `signal_origin`, música `music_stage4` y `music_boss_singular`.

## Final y premio
- Final propio (`OriginEnding`) y después el final normal. El resumen dice «FINAL VERDADERO».
- En modo Test se ve el premio pero no cuenta.
- La primera vez: logro «El origen de la señal» (25 Núcleos) y la reliquia **Horizonte de sucesos** (legendaria) entra en los objetos de las partidas siguientes: cada 10 s, con 3 balas enemigas o más a menos de 230 px, las absorbe y suelta una onda de 320 px con 100 de daño + 30 por bala (máximo 25 balas).

## Cambiar cosas
Todo en `game/data/secret_stage/secret_stage.tres` (pisos, mapa, textos, dureza del élite), `game/data/waves/secret_2*.tres`, `game/data/bosses/singular.tres` y `game/data/items/event_horizon.tres`.

## Probar
- Modo Test → panel → General → «Abrir la grieta (etapa 4)»: salta al jefe del piso 20 con los tres fragmentos.
- Solo el jefe: `game/tests/boss_sandbox/boss_sandbox.tscn`, tecla 8.
- `godot --headless --path game -s res://tests/secret_stage/secret_stage_test.gd`. Capturas: `secret_stage_capture.gd`.
