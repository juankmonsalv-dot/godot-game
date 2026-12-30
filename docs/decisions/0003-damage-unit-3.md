# 0003 · Daño en unidades de 3

**Fecha:** 2026-12-16 · **Issue:** #117 · **Decide:** Juan

> Ampliada por [0004](0004-hull-300-damage-30.md): las cifras de abajo ya no son las actuales (hoy la unidad es 30).

## Decisión
La nave inicial hace **3 de daño** por disparo (antes 1). Todo lo que se mide en
«daño que hace el jugador» se multiplicó por 3 en los datos, para mantener las
proporciones y poder afinar con números más finos:

- Vida de enemigos (`data/enemies`) y jefes (`data/bosses`, núcleo y torretas).
- Escudos, recarga de escudo y curas de enemigos (Guardián, Médico, Portaescudos).
- Daño de objetos (Calibre pesado, Descarga, Onda de rechazo, Balas volátiles, Radiación)
  y de cartas (+daño de Munición pesada, Núcleo de plasma, Sobremarcha, Lastre, Lente).
- Lo que el jugador dispara en eventos: meteoros (3/12/30) y el fugitivo (75).
- Mínimo del daño repartido (fragmentos, arcos, drones): `Balance.MIN_SPLIT_DAMAGE` = 3.

**No cambia:** el casco de la nave (5), el daño que hacen los enemigos (1-3), las curas
del jugador ni la vida del núcleo y la nave en apuros (los golpean los enemigos).

## Dónde se afina
`game/systems/balance/balance.gd` (`Balance`): `DAMAGE_UNIT`, `MIN_SPLIT_DAMAGE` y
`ENEMY_HEALTH_TUNING` (multiplicador global de la vida de los enemigos normales, 1.0 = datos tal cual).
