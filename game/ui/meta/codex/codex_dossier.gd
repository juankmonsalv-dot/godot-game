class_name CodexDossier
extends Control
## The codex page of one entry: its art under a projector, name, what it does,
## stat bars, how to beat it and the player's history with it.

const ART_HEIGHT: float = 262.0
const MAX_ENEMY_HEALTH: float = 600.0
const MAX_ENEMY_SPEED: float = 240.0
const MAX_HIT: float = 180.0
const MAX_THREAT: float = 6.0

var entry: Dictionary = {}
var seen: bool = true
var _profile: Node
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS
	_profile = get_node_or_null(^"/root/Profile")


func show_entry(new_entry: Dictionary, is_seen: bool) -> void:
	entry = new_entry
	seen = is_seen
	queue_redraw()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	if entry.is_empty():
		return
	var palette: NeonPalette = NeonPalette.current()
	var color: Color = CodexCatalog.color_of(entry) if seen else palette.text_dim
	var middle: float = size.x * 0.5
	MetaInk.cone(self, Vector2(middle, ART_HEIGHT), minf(size.x, 360.0), ART_HEIGHT - 12.0, color)
	var spot := Vector2(middle, 122.0 + sin(_time * 1.5) * 5.0)
	var drawable: bool = seen or entry["design"] != &""
	if drawable:
		CodexIcon.draw_entry(self, entry, spot, 220.0, Color.WHITE if seen else CodexTile.UNSEEN_TINT)
	else:
		MetaInk.text(self, spot + Vector2(0.0, 40.0), "?", 130, CodexTile.UNSEEN_TINT.lightened(0.15), HORIZONTAL_ALIGNMENT_CENTER)
	MetaInk.text_fit(self, Vector2(0.0, 312.0), (String(entry["name"]) if seen else "???").to_upper(), 44, color, size.x)
	if not seen:
		MetaInk.paragraph(self, Vector2(0.0, 342.0), "Aún no lo has visto. Sigue volando.", 20, palette.text, size.x)
		return
	var resource: Resource = entry["resource"]
	var y: float = 340.0
	match entry["kind"]:
		CodexCatalog.ENEMY:
			var enemy: EnemyData = resource as EnemyData
			var texts: Array = CodexNotes.texts(enemy.id, enemy)
			y = _body(texts[0], y, palette)
			y = _bar("Vida", str(enemy.max_health), enemy.max_health / MAX_ENEMY_HEALTH, palette.heal, y)
			y = _bar("Velocidad", str(int(enemy.speed)), enemy.speed / MAX_ENEMY_SPEED, palette.primary, y)
			var hit: int = maxi(enemy.contact_damage, enemy.projectile_damage if enemy.fire_range > 0.0 else 0)
			y = _bar("Golpe", str(hit), hit / MAX_HIT, palette.danger, y)
			y = _bar("Amenaza", CodexNotes.threat_name(enemy.threat), enemy.threat / MAX_THREAT, palette.accent, y)
			y = _advice(texts[1], y, palette)
			_history("Vencidos", "Te derribó", y, palette)
		CodexCatalog.BOSS:
			var boss: BossData = resource as BossData
			var texts: Array = CodexNotes.texts(boss.id)
			y = _body(texts[0], y, palette)
			y = _bar("Vida", MetaInk.number(boss.max_health), boss.max_health / float(_top_boss_health()), palette.heal, y)
			y = _bar("Golpe", str(maxi(boss.contact_damage, boss.projectile_damage)), maxi(boss.contact_damage, boss.projectile_damage) / MAX_HIT, palette.danger, y)
			y = _bar("Fases", str(boss.phase_thresholds.size() + 1), (boss.phase_thresholds.size() + 1) / 4.0, palette.accent, y)
			y = _advice(texts[1], y, palette)
			_history("Vencido", "Te derribó", y, palette)
		CodexCatalog.ITEM:
			var item: ItemData = resource as ItemData
			MetaInk.text(self, Vector2(0.0, y), "Objeto · %s%s" % [ItemData.name_of_rarity(item.rarity), " · Maldito" if item.is_cursed() else ""], 20, palette.text_dim)
			y = _body(item.description, y + 34.0, palette, 22)
			var substats: String = SubstatSheet.describe_item(item)
			if substats != "":
				y += MetaInk.paragraph(self, Vector2(0.0, y), substats, 20, SubstatSheet.COLOR, size.x) + 10.0
			if item.is_cursed():
				y += MetaInk.paragraph(self, Vector2(0.0, y), "Maldición: %s" % item.get_curse_text(), 20, ItemData.CURSE_COLOR, size.x) + 10.0
			_history("Tomado", "", maxf(y, 470.0), palette)
		CodexCatalog.CARD:
			var card: CardData = resource as CardData
			var type_name: String = CardView.TYPE_NAMES[card.card_type].capitalize()
			MetaInk.text(self, Vector2(0.0, y), "Carta de %s · Energía %d" % [type_name.to_lower(), card.cost], 20, palette.text_dim)
			y = _body(card.description, y + 34.0, palette, 22)
			var reuse: String = card.get_reuse_text() if card.has_method(&"get_reuse_text") else ""
			if reuse != "":
				MetaInk.text(self, Vector2(0.0, y), reuse, 20, palette.accent)
			_history("Jugada", "", 470.0, palette)
		CodexCatalog.SHIP:
			_draw_ship(resource as ShipData, y, palette)


func _draw_ship(ship: ShipData, y: float, palette: NeonPalette) -> void:
	y = _body(ship.description, y, palette)
	y = _bar("Casco", str(ship.max_hp), ship.max_hp / 600.0, palette.heal, y)
	y = _bar("Velocidad", str(int(ship.move_speed)), ship.move_speed / 360.0, palette.primary, y)
	y = _bar("Daño", String.num(ship.damage, 1), ship.damage / 80.0, palette.danger, y)
	y += 6.0
	var runs: int = _stat(ProfileStats.ship_runs(ship.id))
	var best_score: int = _stat(ProfileStats.ship_best(ship.id, RunSummary.SCORE))
	for row: Array in [["Partidas", str(runs)], ["Victorias", str(_stat(ProfileStats.ship_wins(ship.id)))],
			["Mejor rango", "%s · %s" % [RunSummary.rank_for(best_score), MetaInk.number(best_score)] if best_score > 0 else "-"],
			["Mejor piso", str(_stat(ProfileStats.ship_best(ship.id, RunSummary.FLOOR)))],
			["Más bajas", MetaInk.number(_stat(ProfileStats.ship_best(ship.id, RunSummary.KILLS)))],
			["Más daño", MetaInk.number(_stat(ProfileStats.ship_best(ship.id, RunSummary.DAMAGE)))]]:
		MetaInk.text(self, Vector2(0.0, y), row[0], 20, palette.text_dim)
		MetaInk.text(self, Vector2(size.x, y), row[1], 22, palette.accent, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 26.0


func _body(text: String, y: float, palette: NeonPalette, font_size: int = 20) -> float:
	return y + MetaInk.paragraph(self, Vector2(0.0, y), text, font_size, palette.text, size.x) + 12.0


func _bar(title: String, value: String, ratio: float, color: Color, y: float) -> float:
	MetaInk.text(self, Vector2(0.0, y), title, 20, NeonPalette.current().text_dim)
	MetaInk.leds(self, Rect2(112.0, y - 13.0, size.x - 205.0, 13.0), ratio, color)
	MetaInk.text(self, Vector2(size.x, y + 1.0), value, 22, color, HORIZONTAL_ALIGNMENT_RIGHT)
	return y + 28.0


func _advice(text: String, y: float, palette: NeonPalette) -> float:
	MetaInk.text(self, Vector2(0.0, y + 8.0), "CÓMO VENCERLO", 18, palette.accent)
	return y + 34.0 + MetaInk.paragraph(self, Vector2(0.0, y + 34.0), text, 20, palette.text, size.x) + 2.0


## How often it was beaten or used, how often it won, and the way to the next mark.
func _history(used: String, lost: String, y: float, palette: NeonPalette) -> void:
	var count: int = CodexCatalog.uses(_profile, entry)
	draw_line(Vector2(0.0, y - 8.0), Vector2(size.x, y - 8.0), Color(palette.primary, 0.3), 1.0)
	MetaInk.text(self, Vector2(0.0, y + 18.0), "%s: %d" % [used, count], 22, palette.text)
	if lost != "":
		var defeats: int = _stat(ProfileStats.killed_by(entry["id"]))
		MetaInk.text(self, Vector2(size.x, y + 18.0), "%s: %d" % [lost, defeats], 22, palette.danger if defeats > 0 else palette.text_dim, HORIZONTAL_ALIGNMENT_RIGHT)
	var goals: Array = CodexCatalog.MASTERY[entry["kind"]]
	var level: int = CodexCatalog.mastery(entry["kind"], count)
	var goal: int = goals[mini(level, goals.size() - 1)]
	var line: String = "Dominio completo" if level >= goals.size() else "Dominio %d de 3 · faltan %d" % [level, goal - count]
	MetaInk.text(self, Vector2(0.0, y + 44.0), line, 18, palette.accent)
	MetaInk.leds(self, Rect2(0.0, y + 52.0, size.x, 11.0), float(count) / float(goal), palette.accent)


func _top_boss_health() -> int:
	var top: int = 1
	for boss: Dictionary in CodexCatalog.get_entries(CodexCatalog.BOSS):
		top = maxi(top, (boss["resource"] as BossData).max_health)
	return top


func _stat(id: StringName) -> int:
	return int(_profile.get_stat(id)) if _profile != null else 0
