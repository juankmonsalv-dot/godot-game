# Subestadísticas de nicho

Estadísticas secundarias de la nave, menos comunes que daño o cadencia. Juan las
pidió (2026-12-19) a partir de las Balas volátiles: «tamaño de explosión» y otras
más rebuscadas. Viven como propiedades de `Player` (grupo «Substats») salvo el
radio de recogida, que es de `ScrapField`. Se cambian con `StatModifier` (objetos)
y `StatBuffEffect` (cartas), igual que las básicas.

| Subestadística | Propiedad | Normal | Qué hace |
|---|---|---|---|
| Radio de explosión | `blast_radius_multiplier` | 1 | Agranda toda explosión tuya: Balas volátiles, Descarga, Onda repulsora, minas y la habilidad del Tanque (todo pasa por `Shockwave.blast`; las minas por `ProjectileStats`). |
| Reacción en cadena | `chain_reaction_chance` | 0 | Probabilidad de que un enemigo que muere por tu explosión explote también (un cuadro después, mismo radio y daño). |
| Empuje | `knockback` | 0 | Px/s con que tus balas apartan al enemigo (las explosiones empujan ×1,5 hacia fuera). Los jefes no se mueven. |
| Duración de cartas | `card_duration_multiplier` | 1 | Estira los efectos temporales de las cartas (`StatBuffs.duration_multiplier`); los de «todo el piso» no cambian. |
| Invulnerabilidad | `invulnerability_time` | 0,5 s | Ya existía; ahora la sube un objeto. |
| Radio de recogida | `ScrapField.pickup_radius` | 34 px | Ya existía (Imán pequeño); ahora se ve como subestadística. |

## Objetos y cartas

- **Carga hueca** (Mejora): +35 % radio de explosión. Se desbloquea con «Destruye 100 enemigos».
- **Mecha corta** (Clave): +25 % reacción en cadena. Mismo desbloqueo. Solo sirve con fuentes de explosión.
- **Ariete cinético** (Mejora): +260 de empuje. Se desbloquea con «Destruye 1000 enemigos».
- **Cinta de bucle** (Mejora): +30 % duración de cartas.
- **Amortiguador** (Relleno): +0,4 s de invulnerabilidad.
- **Sobrepresión** (carta, coste 2, 2 usos, recarga 10 s): +60 % radio de explosión durante 8 s.

## Cómo se ven

- En la carta grande del objeto, una línea ámbar bajo la descripción («+35 % radio de explosión»), sacada de `SubstatSheet`.
- Botón «Estadísticas» en el menú de pausa: casco, daño, disparos por segundo, velocidad y solo las subestadísticas que no están en su valor normal.

Añadir una subestadística: propiedad en `Player` (o `ScrapField`), entrada en `SubstatSheet.ENTRIES` y el gancho donde se aplique.
