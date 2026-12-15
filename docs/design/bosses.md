# Jefes

Un jefe es el enemigo principal de un piso. Todo su balance vive en `game/data/bosses/` (`.tres`): cambiar vida, velocidad o ataques no requiere tocar código.

## Reglas comunes (todos los jefes)
- **Vida grande y una sola barra.** La barra aparece arriba, en el centro, con el nombre del jefe y la fase. Tras cada golpe queda un rastro blanco que se vacía poco a poco, y hay una muesca en cada cambio de fase.
- **Fases al 66 % y al 33 % de vida** (`phase_thresholds`). Cada fase acelera todos los ataques un 25 % (`phase_tempo_step`).
- **Ataques avisados.** Antes de golpear, el jefe brilla y marca en el suelo dónde va a caer el ataque: una franja (embestida), un cono (abanico de balas) o un anillo (espiral o crías). El aviso parpadea más rápido justo antes del golpe.
- **Entrada avisada.** Durante 1,2 s (`intro_time`) un anillo marca dónde aparece; mientras tanto no recibe ni hace daño.
- **Al vencerlo termina el piso**: desaparecen sus esbirros, sus balas y los escuadrones que faltaban por salir.
- **Recompensa especial:** el doble de dinero y minerales, y 3 objetos para elegir en vez de 2, uno de ellos raro (si quedan raros sin tener).
- Choca: tocar al jefe quita 2 de casco (`contact_damage`), con la invulnerabilidad normal de la nave.

## Sanguijuela madre (`mother_leech.tres`, piso 7, fin de la etapa 1)
Una sanguijuela enorme que se divide al perder vida.
| Fase | Vida | Cuerpos |
| --- | --- | --- |
| 1 | 100–66 % | 1 cuerpo grande |
| 2 | 66–33 % | Cada cuerpo se parte en 2 (más pequeños y un 30 % más rápidos) |
| 3 | 33–0 % | Cada cuerpo se parte otra vez: hasta 4 |

- La vida es compartida: cada cuerpo guarda su parte y al dividirse la reparte a la mitad. La barra es la suma.
- **Embestida:** cada cuerpo, cada ~4,5 s, fija una dirección, marca una franja de neón durante 0,9 s y carga por ella a 720 px/s.
- **Crías:** cada 8 s uno de los cuerpos brilla 1 s (anillo del color de las crías) y suelta 3 crías de sanguijuela (`leechling`), que cuentan para el piso.
- Vida total 480. Además, desde el segundo 20 llega una pareja de sanguijuelas cada 20 s.

## Fortaleza torreta (`fortress.tres`, piso 14, fin de la etapa 2; `fortress_elite.tres` en el piso 20)
Una estación fija: un núcleo con escudo y 4 torretas que giran a su alrededor.
- Vida = núcleo (300) + 4 torretas (175 cada una) = 1000.
- **Escudo:** mientras quede una torreta, el núcleo para las balas pero no recibe daño.
- **Abanico:** la estación se detiene, cada torreta marca un cono hacia la nave (0,9 s) y dispara 5 balas en 50°. Lo hace 2 veces seguidas.
- **Espiral:** un anillo avisa 1 s; luego la estación gira rápido 3 s y cada torreta dispara hacia fuera, dibujando brazos en espiral.
- **Núcleo expuesto:** sin torretas cae el escudo y el núcleo dispara solo: abanicos de 9 balas más anchos y una espiral de 5 brazos.
- Las fases de la fortaleza están en 67 % y 34 % para que coincidan con «la mitad de las torretas destruidas» y «núcleo expuesto».
- En el piso salen escuadrones al azar (perseguidores, bombarderos o parpadeadores) cada 10 s desde el segundo 8, para obligar a moverse.
- **Fortaleza reforzada** (piso 20, provisional hasta tener un tercer jefe): núcleo 450 + 6 torretas de 225 = 1800 de vida, fases al 63 % y 26 % (alineadas con las torretas) y cada fase un 35 % más rápida.

## Crear o ajustar un jefe
- **Ajustar:** abre el `.tres` de `game/data/bosses/` en el inspector y cambia valores.
- **Piso de jefe:** en un `WaveData` (`game/data/waves/`), rellena `boss` y `boss_start_time`. Los escuadrones de `spawns` siguen funcionando como en cualquier piso.
- **Jefe nuevo:** necesita código (Gameplay): un script que extienda `Boss`, sus piezas (`BossPart`) y sus datos (extienden `BossData`). Ver `docs/architecture/contracts/waves.md`.

## Cómo probarlos
- `game/tests/boss_sandbox/boss_sandbox.tscn` (F6): 1 = Sanguijuela madre, 2 = Fortaleza torreta, 3 = Fortaleza reforzada, K = quitar 10 % al jefe, H = reparar la nave.
- En la partida (F5) son los pisos 7, 14 y 20.
