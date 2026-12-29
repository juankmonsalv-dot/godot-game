class_name WaveData
extends Resource
## One floor = one wave: a timeline of squads from game/data/squads/.
## New floors are new .tres files in game/data/waves/, no code needed.

@export var display_name: String = "Floor"
## Stage of the run (1, 2, 3). Shown on the floor banner.
@export_range(1, 9) var stage: int = 1
## Every regular enemy of this floor appears with this much health (rounded up),
## moves this much faster and hits this much harder (contact and bullets,
## rounded). Bosses keep their own numbers.
@export_range(0.1, 10.0) var enemy_health_multiplier: float = 1.0
@export_range(0.1, 5.0) var enemy_speed_multiplier: float = 1.0
@export_range(0.1, 10.0) var enemy_damage_multiplier: float = 1.0
## The three numbers below always apply on this floor (endless floors), not only when
## DifficultyModifiers.use_floor_curve is on.
@export var own_curve: bool = false
## Only when DifficultyModifiers.use_floor_curve is on: enemy bullets fly this
## much faster and shooters fire this much more often. Bosses keep their own numbers.
@export_range(0.1, 5.0) var enemy_projectile_speed_multiplier: float = 1.0
@export_range(0.1, 5.0) var enemy_fire_rate_multiplier: float = 1.0
## Only when DifficultyModifiers.use_floor_curve is on: chance that each shooter aims
## where the ship is going instead of where it is (0 = never, 1 = all of them).
@export_range(0.0, 1.0) var enemy_predictive_chance: float = 0.0
@export var spawns: Array[WaveSpawn] = []
## Chance that each timeline drop is a whole squad. Otherwise it is a loose
## group: 1-2 ships of one type of that squad. Rises floor by floor; items and
## events that add WaveSpawner.extra_squad_chance raise it too. 1 = always squads.
@export_range(0.0, 1.0) var squad_chance: float = 1.0
## Size of this floor's squads, as a part of each enemy's own maximum
## (EnemyData.max_squad_size): 0.5 = half, 1.25 = 25 % over it. A squad always
## has at least 2 ships if its enemies allow it. Below 0 = as in the catalog.
@export_range(-1.0, 3.0) var squad_size: float = -1.0
## Enemies with more EnemyData.threat than this never come from the floor's
## theme (tutorial floors). 0 = no limit.
@export_range(0, 10) var max_theme_threat: int = 0
## Boss of this floor (empty = none). Defeating it clears the floor: its
## minions and any squad still to come are removed.
@export var boss: BossData
## Other bosses this floor can bring instead of `boss`. The run draws one of all
## of them (BossData.roll_weight) once per floor, see roll_boss().
@export var boss_options: Array[BossData] = []
## Second boss that fights at the same time as `boss`: the floor ends when both fall.
@export var partner_boss: BossData
## Health of a drawn boss that is_wildcard, times its own.
@export_range(0.1, 10.0) var wildcard_health_multiplier: float = 1.0
## Seconds after the wave starts when the boss begins to appear.
@export_range(0.0, 300.0) var boss_start_time: float = 0.0
## Enemy bullets created when the floor starts, so dense patterns (spiral
## turrets) never create nodes mid-fight. A boss can ask for more.
@export_range(0, 1000) var projectile_reserve: int = 0
## Floor event fixed to this floor (empty = the EventDirector may pick one).
@export var event: EventData
## False = never a random event on this floor (tutorial floors, set pieces).
@export var allow_random_event: bool = true
## Squads appear on a ring around the target between these distances (pixels).
@export var spawn_radius_min: float = 450.0
@export var spawn_radius_max: float = 600.0
## Chance that each regular enemy of a squad line without its own variant
## comes as one of `affixes` (picked at random). 0 = never.
@export_range(0.0, 1.0) var affix_chance: float = 0.0
@export var affixes: Array[EnemyAffix] = []


## A random variant for one enemy of this floor, or null.
func roll_affix(rng: RandomNumberGenerator) -> EnemyAffix:
	if affix_chance <= 0.0 or affixes.is_empty() or rng.randf() >= affix_chance:
		return null
	return affixes[rng.randi() % affixes.size()]


## This floor with its boss drawn: itself when there is nothing to draw, or a
## copy with one of `boss` + `boss_options`. With the stage's `theme` only its own
## bosses are drawn, plus the ones without a theme (Doble Espejo, El Eco).
func roll_boss(rng: RandomNumberGenerator, theme: EnemyTheme = null) -> WaveData:
	if boss == null or boss_options.is_empty():
		return self
	var bosses: Array[BossData] = [boss]
	bosses.append_array(boss_options)
	if theme != null:
		bosses = _bosses_of(theme, bosses)
	var total: float = 0.0
	for option: BossData in bosses:
		total += option.roll_weight
	var pick: BossData = bosses[0]
	var roll: float = rng.randf() * total
	for option: BossData in bosses:
		roll -= option.roll_weight
		if roll < 0.0:
			pick = option
			break
	if pick.is_wildcard and wildcard_health_multiplier != 1.0:
		pick = pick.duplicate() as BossData
		pick.max_health = roundi(float(pick.max_health) * wildcard_health_multiplier)
	var wave: WaveData = duplicate() as WaveData
	wave.boss = pick
	wave.boss_options = []
	return wave


func _bosses_of(theme: EnemyTheme, bosses: Array[BossData]) -> Array[BossData]:
	var fitting: Array[BossData] = bosses.filter(func(option: BossData) -> bool:
		return option.theme == theme.id or option.theme == &"")
	return bosses if fitting.is_empty() else fitting


func has_boss() -> bool:
	return boss != null and boss.scene != null


## Enemies the timeline brings on average (squads sized for this floor, loose
## groups count as such).
func get_total_enemies() -> int:
	var total: float = 0.0
	for spawn: WaveSpawn in spawns:
		var choices: Array[SquadData] = spawn.get_choices()
		if choices.is_empty():
			continue
		var whole: float = 0.0
		for choice: SquadData in choices:
			whole += float(get_squad_size(choice)) / float(choices.size())
		if not spawn.always_squad and squad_chance < 1.0:
			whole = lerpf(minf(whole, 1.0 + WaveRolls.LOOSE_PAIR_CHANCE), whole, squad_chance)
		total += whole * float(spawn.times)
	return roundi(total)


## Ships a squad of the catalog has on this floor.
func get_squad_size(squad: SquadData) -> int:
	var total: int = 0
	for count: int in get_member_counts(squad):
		total += count
	return total


## Ships of each member of the squad on this floor. Members share the squad: one
## that is half of the catalog's squad gets half of its enemy's maximum.
func get_member_counts(squad: SquadData) -> PackedInt32Array:
	var counts := PackedInt32Array()
	var catalog_size: int = squad.get_size()
	var total: int = 0
	for member: SquadMember in squad.members:
		var count: int = member.count
		if squad_size >= 0.0 and member.enemy != null and count > 0:
			var share: float = float(count) / float(catalog_size)
			count = maxi(1, roundi(float(member.enemy.max_squad_size) * share * squad_size))
		counts.append(count)
		total += count
	if squad_size >= 0.0 and total == 1 and squad.members[0].enemy.max_squad_size > 1:
		counts[0] = 2
	return counts


func get_total_squads() -> int:
	var total: int = 0
	for spawn: WaveSpawn in spawns:
		if spawn.has_squads():
			total += spawn.times
	return total


## Seconds from the wave start until the last squad appears.
func get_last_spawn_time() -> float:
	var last: float = 0.0
	for spawn: WaveSpawn in spawns:
		last = maxf(last, spawn.get_last_spawn_time())
	return last
