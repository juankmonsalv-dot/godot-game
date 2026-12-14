# Eventos de decisión

Eventos narrativos sin acción, al estilo de los "?" de Slay the Spire o FTL. Muestran un texto con 2-4 opciones y cada opción cambia la run. Son distintos de los eventos de piso (`docs/design/events.md`), que sí tienen gameplay.

## Cuándo aparecen

- Después de recoger el objeto de un piso y antes del cartel del siguiente.
- Con un 30 % de probabilidad por piso (`DecisionDirector.chance`), desde el piso 2 o el `min_floor` de cada evento.
- Un mismo evento no se repite en una run.
- El juego queda en pausa mientras la pantalla está abierta. Se elige con el ratón o con las teclas 1-4, y después se pulsa "Continuar".
- Una opción aparece apagada si no te alcanza el dinero (`money_cost`, `min_money`) o si te quedarías sin casco máximo (`max_hull_cost`).

## Efectos posibles

| Tipo | Dónde | Ejemplos |
|---|---|---|
| Dinero | `DecisionOutcome.money`, `money_fraction` | +30, doble o nada |
| Casco | `hull` (nunca mata, deja 1), `full_repair`, `max_hull` | clínica |
| Cartas | `cards` + `card_min_rarity` (del pool de recompensas) | altar, IA |
| Objetos | `items` + `item_min_rarity` (que no tengas) | mercader, desguace |
| Condiciones | `RunCondition` | maldiciones, próximos pisos |

Una `RunCondition` dura `floors` pisos (0 = toda la run) y puede:

- Cambiar a los enemigos del piso: vida, daño, velocidad, probabilidad de élites (variantes) y escuadrones extra.
- Cambiar la recompensa del piso: multiplicador de botín y objetos extra en la oferta.
- Cambiar para siempre la nave (`ship_modifiers`) o la mano de cartas (`hand_modifiers`).

Las condiciones activas se ven a la derecha de la pantalla con los pisos que les quedan, por ejemplo "Escolta ofendida (1 piso)". Con Tab se muestra también lo que hacen: "Escolta ofendida (+30 % de daño enemigo · 1 piso)". Las maldiciones van en rojo y el resto en cian.

## Los 10 eventos

| Evento | Opciones |
|---|---|
| Mercader del mercado negro | Pagar 60 por un objeto · Regatear (50 %: 30; 50 %: escolta ofendida, +30 % de daño enemigo 1 piso) · Robar (objeto, cazarrecompensas: +25 % de vida enemiga 2 pisos) · Irse |
| Peaje pirata | Pagar 40 (−20 % de vida enemiga 1 piso) · Negarse (+30 % de daño, +50 % de botín 1 piso) · Desafiar al capitán (+60 % de élites, objeto raro extra) |
| Contrato de cazarrecompensas (piso 3+) | Aceptar (+40 % de vida, +20 % de daño, botín ×2,5) · Rechazar |
| Casino orbital | Apostar 20 (45 %: +50) · Doble o nada (40 %) · Irse |
| Cápsula a la deriva | Abrir (50 % objeto / 50 % maldición Parásito: −15 % de cadencia) · Vender (+25) · Ignorar |
| Clínica clandestina | Reparar (30, casco al máximo) · Implante (40; 65 %: +1 de casco máximo; 35 %: −1 de casco) · Irse |
| Altar del vacío (piso 3+) | −1 de casco máximo por un objeto raro · 50 por una carta poco común o rara · Profanar (+60, enemigos +10 % más rápidos toda la run) |
| IA renegada | Dejarla entrar (carta poco común o rara; empiezas cada piso con 0 de energía) · Vender (+30) · Desconectar |
| Desguace de naves | Chatarra (+30) · Rebuscar (objeto; 50 %: escuadrones extra 1 piso) · Irse |
| Reactor sobrecargado | Sobrecargar (−1 de casco máximo; +15 % de velocidad, +20 % de cadencia) · Purgar (+1 de energía máxima; enemigos +20 % más rápidos 1 piso) · Irse |

Las cifras son una primera propuesta y no se han jugado a mano.

## Para crear un evento nuevo

1. Crea un `.tres` de `DecisionEventData` en `game/data/decisions/`: título, texto, color y opciones (`DecisionChoice` → `DecisionOutcome` → `RunCondition`).
2. Añádelo a `game/data/decisions/decision_pool.tres`.
3. Pruébalo en `game/tests/decision_sandbox/` (las teclas 1-9 y 0 abren los eventos de la lista).
