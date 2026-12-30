# Objetos del lote 2 (chatarra, habilidad, tiempo y dinero)

24 objetos elegidos por Juan (2026-12-21). Críticos, escudos y movimiento de bala van en otro lote.

| Objeto | id | Rareza | Efecto |
| --- | --- | --- | --- |
| Red de carga | `cargo_net` | Relleno | La chatarra tarda el doble en desaparecer y, al limpiar el piso, la que quede en la arena se recoge sola |
| Caja negra | `flight_recorder` | Relleno | Cada vez que recibes daño recuperas 1 de energía |
| Medalla de vuelo | `flight_medal` | Relleno | Si limpias un piso sin recibir daño, ganas 15 de dinero |
| Catapulta de salida | `launch_catapult` | Relleno | Los primeros 6 s de cada piso te mueves un 30 % más rápido y disparas un 20 % más rápido |
| Refrigerante | `coolant_tank` | Relleno | La habilidad de tu nave se recarga un 15 % más rápido |
| Taxímetro | `taximeter` | Relleno | Cada carta que juegas te da 1 de dinero |
| Campana final | `last_bell` | Relleno | El último enemigo de cada oleada suelta 5 piezas de chatarra |
| Bobina de retorno | `return_coil` | Mejora | Usar la habilidad de tu nave te da 1 de energía |
| Ancla gravitatoria | `gravity_anchor` | Mejora | Mientras no te mueves, haces un 30 % más de daño |
| Compactadora | `scrap_compactor` | Mejora | Cada 12 piezas de chatarra que recoges sueltan una onda que hace 90 de daño alrededor |
| Perforadora | `ticket_punch` | Mejora | La primera carta que juegas en cada piso no cuesta energía |
| Estela de plasma | `plasma_wake` | Mejora | Tu habilidad enciende el motor 3 s: dejas una estela que hace 60 de daño por segundo a quien la cruce |
| Parachoques de púas | `spiked_bumper` | Mejora | Si un enemigo choca contigo, suelta 1 de chatarra y las púas hacen 150 de daño a los que estén a 120 px |
| Contador de racha | `streak_counter` | Mejora | Cada 10 enemigos destruidos sin recibir daño, +5 % de velocidad de ataque (hasta +25 %). Un golpe lo pone a cero |
| Señuelo | `decoy_projector` | Clave | Tu habilidad deja un holograma 3 s: los enemigos lo persiguen y le disparan a él |
| Freno temporal | `chrono_brake` | Clave | Al recibir daño, los enemigos y sus balas van a la mitad de velocidad durante 3 s |
| Guillotina láser | `laser_guillotine` | Clave | Destruyes al instante a los enemigos que se queden con menos del 15 % de vida (no a los jefes) |
| Reactor gemelo | `twin_reactor` | Clave | Guardas 2 cargas de la habilidad de tu nave en vez de 1 |
| Dron chatarrero | `salvage_drone` | Clave | Un dron vuela solo a por la chatarra. Cada 25 piezas que trae, repara 60 de vida |
| Agujero de bolsillo | `pocket_hole` | Clave | Cada 10 s se abre un agujero junto a los enemigos más juntos y los arrastra al centro 1,5 s. No hace daño |
| Corazón de Cronos | `chronos_heart` | Legendario | Cuando te quedas quieto, los enemigos y sus balas van al 45 % de velocidad |
| Casco de oro | `golden_hull` | Legendario | Mientras tengas 25 de dinero, un golpe te quita 25 de dinero en vez de vida |
| IA de combate | `combat_ai` | Legendario | Cada 12 s juega gratis una carta al azar de tu mano, sin gastarla |
| Forja estelar | `star_forge` | Legendario | Cada 60 enemigos que destruyes fabrican un objeto gratis de relleno o mejora; se entrega al acabar el piso |

## Cómo funcionan
- Cada efecto vive en un solo archivo de `game/systems/items/effects/` con sus números exportados y una clase interna `Runtime` (el `ItemEffectNode`).
- Los 24 suenan con `item_<id>` del banco, menos Refrigerante y Ancla gravitatoria, que no tienen disparador.
- Iconos en `ItemIconDesignsFine`: `fine()` hornea a 64 texeles y `tint(color)` da color propio al material de las piezas siguientes.
- Los objetos de habilidad no hacen nada si la partida no tiene nave elegida (escenas de prueba).
- Señuelo no actúa en eventos donde los enemigos van a por otra cosa (el núcleo).
- Freno temporal y Corazón de Cronos frenan enemigos normales y todas las balas enemigas; los jefes se mueven igual.
- Casco de oro va en `Player.damage_filters`: paga golpes enteros, sean de 1 o más de daño.
- IA de combate cuenta como carta jugada (activa Núcleo sobrecargado, Descarga, Taxímetro y Eco), pero no gasta usos ni energía.
- Forja estelar espera al final del piso para que los objetos de stats no se apliquen encima de los buffs de cartas.

## Desbloqueo
Los 7 de relleno y Bobina de retorno, Ancla gravitatoria y Perforadora están abiertos desde el principio. Los otros 14 se reparten en los hitos que ya existían, para que un perfil nuevo siga empezando con cerca de la mitad del catálogo.

Prueba: `godot --headless --path game -s res://tests/items/batch_2_items_test.gd`.
