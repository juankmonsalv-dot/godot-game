# Cartas del MVP

Issue #3. Las cartas se juegan en tiempo real durante el piso con **Q, E y R** (una por hueco de la mano).

## Reglas
- Mano de 3 cartas. Al jugar una, va al descarte y robas otra en ese hueco.
- Energía de 0 a 3; empiezas cada piso con 1 y recargas 1 punto cada 3 s.
- Cuando el mazo se vacía, el descarte se baraja y vuelve a ser el mazo.
- Las mejoras con duración caducan solas; las de «resto del piso» se quitan al terminar el piso.
- Los porcentajes se suman, no se multiplican: dos «+75 %» dan +150 % sobre el valor sin cartas.

## Las 6 cartas iniciales

| Carta | id | Coste | Tipo | Rareza | Efecto |
| --- | --- | --- | --- | --- | --- |
| Fuego rápido | `rapid_fire` | 1 | Ataque | Común | +75 % velocidad de ataque, 5 s |
| Munición pesada | `heavy_rounds` | 1 | Ataque | Común | +1 de daño, 8 s |
| Propulsores | `thrusters` | 0 | Movimiento | Común | +50 % velocidad de movimiento, 3 s |
| Parche de casco | `patch_hull` | 2 | Defensa | Poco común | Repara 1 de casco |
| Sobrecarga | `overclock` | 2 | Poder | Poco común | +30 % velocidad de ataque, resto del piso |
| Núcleo de plasma | `plasma_core` | 3 | Poder | Rara | +1 de daño y +40 % velocidad de bala, resto del piso |

**Mazo inicial (8):** 3 Fuego rápido, 2 Munición pesada, 2 Propulsores, 1 Parche de casco.

## Recompensa de fin de piso
- Siempre das dinero y minerales (la cantidad la decide quien integre el piso).
- Eliges 1 de 3 cartas distintas del grupo de recompensas, con peso por rareza: común 6, poco común 3, rara 1.
  En 3000 pruebas, la rara salió en el 15 % de las pantallas.
- O saltas la carta y recibes +15 de dinero.

## Cómo añadir una carta
1. En Godot, clic derecho en `game/data/cards/` → Nuevo recurso → `CardData`.
2. Rellena id, nombre, descripción, coste, tipo y rareza.
3. En `effects` añade `StatBuffEffect` (stat, flat, percent, duration; duración 0 = resto del piso) o `HealEffect`.
4. Arrástrala a `reward_pool.tres` para que salga como recompensa.

Stats que se pueden mejorar (propiedades de la nave, issue #1): `attack_speed`, `damage`, `move_speed`, `projectile_speed`.
