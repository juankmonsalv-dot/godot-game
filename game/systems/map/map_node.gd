class_name MapNode
extends RefCounted
## One stop on the run map: a floor of the stage with what the player finds
## there. Rows go from the stage's first floor (row 0) to its boss (last row).
## `next` are the nodes of the following row reachable from this one.

enum Type { COMBAT, ELITE, EVENT, DECISION, SHOP, BOSS, WORKSHOP, TREASURE, HOME, ENDLESS }

const NAMES: Dictionary = {
	Type.COMBAT: "Oleada",
	Type.ELITE: "Oleada élite",
	Type.EVENT: "Evento",
	Type.DECISION: "Decisión",
	Type.SHOP: "Mercader",
	Type.BOSS: "Jefe",
	Type.WORKSHOP: "Taller",
	Type.TREASURE: "Tesoro",
	Type.HOME: "Volver a casa",
	Type.ENDLESS: "Seguir saltando",
}
const DESCRIPTIONS: Dictionary = {
	Type.COMBAT: "Enemigos del piso. Recompensa: carta, dinero y un objeto.",
	Type.ELITE: "Enemigos más duros y con variantes. Más botín y un objeto mejor.",
	Type.EVENT: "Oleada con un evento: peligro, objetivo o exploración. Premio extra si lo superas.",
	Type.DECISION: "Sin combate: una situación con decisiones y consecuencias.",
	Type.SHOP: "Sin combate: compra objetos con tu dinero.",
	Type.BOSS: "El jefe de la etapa. Todos los caminos llevan aquí.",
	Type.WORKSHOP: "Sin combate: repara el casco o mejora una carta de tu mazo.",
	Type.TREASURE: "Sin combate: un objeto gratis te espera.",
	Type.HOME: "Termina la partida y cobra la victoria.",
	Type.ENDLESS: "Pisos sin fin, con la victoria ya guardada.",
}

var type: Type = Type.COMBAT
## Row in the map (0 = first floor of the stage).
var row: int = 0
## Column in the map grid (0 = leftmost).
var column: int = 0
## Floor number this node is played on (GameState.floor_number).
var floor_number: int = 1
var next: Array[MapNode] = []
var previous: Array[MapNode] = []
var visited: bool = false
## Known before flying there: its beacon was captured in combat, a quest
## lit it up, or the star map shows everything. Unknown portals say "?".
var revealed: bool = false
## Non-empty = a quest step points here (QuestDirector). The portal glows
## with the quest color and shows quest_text.
var quest_tag: StringName = &""
var quest_text: String = ""
## Ecos del abismo: a decision added by the item; its event always offers a curse.
var echo: bool = false
## The stage's mandatory merchant: its whole row is shops, so no path avoids
## it. Always revealed; quests and items never change it.
var mandatory: bool = false


func _init(node_type: Type = Type.COMBAT, node_row: int = 0, node_column: int = 0) -> void:
	type = node_type
	row = node_row
	column = node_column


func connect_to(other: MapNode) -> void:
	if other == null or next.has(other):
		return
	next.append(other)
	other.previous.append(self)


func is_connected_to(other: MapNode) -> bool:
	return next.has(other)


## True for nodes without a wave (no card reward, no item offer).
func is_peaceful() -> bool:
	return type == Type.DECISION or type == Type.SHOP or type == Type.WORKSHOP \
			or type == Type.TREASURE


func get_display_name() -> String:
	return type_name(type)


static func type_name(node_type: Type) -> String:
	return NAMES.get(node_type, "?")


static func type_description(node_type: Type) -> String:
	return DESCRIPTIONS.get(node_type, "")
