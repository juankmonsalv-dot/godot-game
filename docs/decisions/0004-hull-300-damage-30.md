# 0004 · Casco en cientos y daño en decenas

**Fecha:** 2026-12-30 · **Issue:** #312 · **Decide:** Juan · **Amplía:** 0003

## Decisión
Los números se agrandan sin cambiar el balance. Son **dos escalas separadas**:

| Qué | Factor | Unidad en `Balance` | Ejemplo |
|---|---|---|---|
| Casco, daño que hacen los enemigos, reparaciones y escudo de la nave | ×60 | `HULL_UNIT` = 60 | Caza: 4 → 240 de casco |
| Daño del jugador, vida de enemigos y jefes, sus escudos y curas | ×10 | `DAMAGE_UNIT` = 30 | Caza: 3 → 30 de daño; primer jefe: 400 → 4000 de vida |

## Reglas
- Un golpe normal enemigo quita 60; uno fuerte, 120.
- El casco se mueve en **bloques de 60**: `Balance.round_hull()` y `Balance.ceil_hull()`
  conservan los redondeos de antes. Para que el daño enemigo suba poco a poco por piso
  basta con cambiar esas dos funciones (irá en otro PR).
- Lo que antes dejaba la nave con 1 de casco ahora la deja con 60.
- Lo que contaba «por punto de casco» (Cultista, escudo) cuenta por bloque de 60.
- Ningún golpe nuevo se escribe como `1`: se usa `Balance.HULL_UNIT` o `Balance.DAMAGE_UNIT`.
- El perfil pasa a la versión 2; `ProfileRescale` convierte los Ecos y récords guardados.
