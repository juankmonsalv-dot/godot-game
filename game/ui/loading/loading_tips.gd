class_name LoadingTips
extends RefCounted
## Short gameplay tips for the loading screens (run start and portal trips).
## The web page shows its own copy of a few of these while the game downloads
## (game/export_presets.cfg, html/head_include): keep both in Spanish and short.

const TIPS: Array[String] = [
	"Mantén el clic para disparar en ráfaga.",
	"Q, E y R juegan las cartas de tu mano.",
	"Espacio activa la habilidad propia de tu nave.",
	"Captura las balizas durante la oleada: revelan qué hay tras cada portal.",
	"Un portal con «?» lleva a un lugar que aún no conoces.",
	"Los objetos son únicos en cada partida y se combinan entre sí.",
	"Los enemigos dejan chatarra: recógela para ganar dinero.",
	"Los pisos élite son más duros, pero pagan más botín.",
	"Los jefes esperan en los pisos 7, 14 y 20.",
	"En el taller puedes reparar el casco o mejorar una carta.",
	"Superar el evento de un piso añade botín a la recompensa.",
	"Algunas decisiones cambian los pisos siguientes: lee antes de elegir.",
	"Tu mazo crece con cada recompensa y va rotando en la mano.",
	"Esc pausa la partida en cualquier momento.",
]

static var _last: int = -1


## A random tip, never the same as the previous one.
static func pick(rng: RandomNumberGenerator = null) -> String:
	var count: int = TIPS.size()
	var index: int = rng.randi_range(0, count - 1) if rng != null else randi_range(0, count - 1)
	if index == _last:
		index = (index + 1) % count
	_last = index
	return TIPS[index]
