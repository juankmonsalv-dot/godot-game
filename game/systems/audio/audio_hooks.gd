class_name AudioHooks
extends Node
## Wires game signals to sounds, all in one place, so gameplay code does not
## need to know about audio. Child of the Audio autoload: it watches every
## node that enters the tree and connects the ones it knows.
## Sounds without a signal to listen to are one-line Sfx calls in their scripts
## (bullets, laser, drones, enemy fire, boss telegraphs).
## Per-thing variants: "<id>_<thing id>" in the bank wins over "<id>"
## (enemy_death_bomber, boss_roar_fortress, card_play_patch_hull...).

const MENU_SCENE: String = "res://ui/menus/main_menu/main_menu.tscn"
## Enemies at least this big (radius px) explode with the big sound.
const BIG_ENEMY_RADIUS: float = 24.0
## Radius whose death plays at normal pitch; smaller = higher, bigger = lower.
const PITCH_REFERENCE_RADIUS: float = 14.0
## Hull at or below this share of max (and at most LOW_HULL_MAX) beats the alarm.
const LOW_HULL_RATIO: float = 0.25
const LOW_HULL_MAX: int = 2 * Balance.HULL_UNIT
## Ion storm strength below this is silent.
const STORM_AUDIBLE: float = 0.05
const MUSIC_FADE: float = 1.2

## Last known hull per ship (hurt vs heal on hp_changed).
var _ship_hp: Dictionary = {}
var _lasers: Array[LaserBeam] = []
var _storms: Array[IonStorm] = []
var _music_override: StringName = &""
## The boss whose phases lead the music, and the phase (0, 1, 2) of the song.
var _music_boss_id: StringName = &""
var _music_phase: int = 0
## Per card hand: last energy and hand size (energy full, card drawn).
var _hand_energy: Dictionary = {}
var _hand_size: Dictionary = {}

@onready var _audio: Node = get_parent()


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
	var game: Node = get_node_or_null(^"/root/Game")
	if game != null and game.has_signal(&"screen_changed"):
		game.connect(&"screen_changed", _on_screen_changed)
	# The first scene may already be in the tree.
	var current: Node = get_tree().current_scene
	if current != null:
		_on_node_added(current)


func _physics_process(_delta: float) -> void:
	for i: int in range(_lasers.size() - 1, -1, -1):
		var laser: LaserBeam = _lasers[i]
		if not is_instance_valid(laser):
			_lasers.remove_at(i)
			continue
		if laser.is_firing():
			_audio.call(&"start_loop", _get_laser_loop(laser), laser)
		elif _audio.call(&"is_loop_playing", laser):
			_audio.call(&"stop_loop", laser, 0.08)
	for i: int in range(_storms.size() - 1, -1, -1):
		var storm: IonStorm = _storms[i]
		if not is_instance_valid(storm):
			_storms.remove_at(i)
			continue
		var strength: float = storm.get_strength()
		if strength > STORM_AUDIBLE:
			_audio.call(&"start_loop", &"ion_storm_loop", storm, linear_to_db(strength))
			_audio.call(&"set_loop_volume", storm, linear_to_db(strength))
		elif _audio.call(&"is_loop_playing", storm):
			_audio.call(&"stop_loop", storm, 0.4)


func _on_node_added(node: Node) -> void:
	# Bullets are the most common node by far: leave early.
	if node is PlayerProjectile:
		return
	if node is Enemy:
		(node as Enemy).heal_requested.connect(_on_enemy_heal)
		(node as Enemy).spawn_requested.connect(_on_enemy_spawn)
	elif node is Player:
		_hook_player(node)
	elif node is WaveSpawner:
		_hook_spawner(node)
	elif node is BossPart:
		(node as BossPart).hit.connect(_on_boss_part_hit)
	elif node is ChainLightning:
		_on_chain_added.call_deferred(node)
	elif node is LaserBeam:
		_lasers.append(node)
	elif node is CardHand:
		_hook_card_hand(node)
	elif node is ItemPickup:
		_hook_pickup(node)
	elif node is ScrapField:
		(node as ScrapField).pieces_collected.connect(_on_scrap_collected)
	elif node is EventDirector:
		_hook_event_director(node)
	elif node is DecisionDirector:
		(node as DecisionDirector).decision_started.connect(_on_decision_started)
	elif node is DecisionScreen:
		(node as DecisionScreen).choice_made.connect(_on_decision_choice)
	elif node is RewardScreen:
		(node as RewardScreen).reward_claimed.connect(_on_reward_claimed)
	elif node is PauseMenu:
		(node as PauseMenu).opened.connect(_on_pause_toggled.bind(true))
		(node as PauseMenu).closed.connect(_on_pause_toggled.bind(false))
	elif node is BaseButton:
		_hook_button(node)
	elif node is Slider:
		(node as Slider).value_changed.connect(_on_slider_changed)
	elif node is Shockwave:
		_on_shockwave_added.call_deferred(node)
	elif node is Meteor:
		(node as Meteor).shattered.connect(_on_meteor_shattered)
	elif node is BlackHole:
		_audio.call(&"start_loop", &"black_hole_loop", node, 0.0, 1.5)
	elif node is IonStorm:
		_storms.append(node)
	elif node is Merchant:
		_hook_merchant(node)
	elif node is EventGate:
		(node as EventGate).entered.connect(_play.bind(&"portal"))
	elif node is CrystalField:
		(node as CrystalField).orb_taken.connect(_on_orb_taken)
	elif node is DistressedShip:
		(node as DistressedShip).rescued.connect(_play.bind(&"event_success"))
		(node as DistressedShip).destroyed.connect(_play_at_node.bind(&"enemy_death_big", node))
	elif node is Fugitive:
		(node as Fugitive).caught.connect(_on_fugitive_caught)
	if node.scene_file_path == MENU_SCENE:
		_play_music(&"music_menu")


# ---------------------------------------------------------------- ship

## The Láser has its own softer beam; any other ship with the item uses the common one.
func _get_laser_loop(laser: LaserBeam) -> StringName:
	var player: Player = laser.get_parent() as Player
	if player == null or player.shot_sound == &"":
		return &"laser_loop"
	return _audio.call(&"resolve", &"laser_loop", player.shot_sound)


func _hook_player(player: Player) -> void:
	_ship_hp[player.get_instance_id()] = player.hp
	player.hp_changed.connect(_on_player_hp_changed.bind(player))
	player.damage_blocked.connect(_on_player_blocked)
	player.died.connect(_on_player_died.bind(player))


func _on_player_hp_changed(hp: int, max_hp: int, player: Player) -> void:
	var key: int = player.get_instance_id()
	var before: int = _ship_hp.get(key, hp)
	_ship_hp[key] = hp
	var low: bool = hp > 0 and hp <= mini(LOW_HULL_MAX, maxi(Balance.HULL_UNIT, floori(float(max_hp) * LOW_HULL_RATIO)))
	if low:
		_audio.call(&"start_loop", &"low_hull_loop", player)
	elif _audio.call(&"is_loop_playing", player):
		_audio.call(&"stop_loop", player, 0.3)
	if hp <= 0:
		return  # died() plays the explosion.
	if hp < before:
		_play(&"player_hurt")
	elif hp > before:
		_play(&"heal")


func _on_player_blocked(_amount: int) -> void:
	_play(&"shield_block")


func _on_player_died(player: Player) -> void:
	_ship_hp.erase(player.get_instance_id())
	_audio.call(&"stop_effects")
	_play(&"player_death")
	_play(&"game_over")
	_audio.call(&"stop_music", 1.5)


# ---------------------------------------------------------------- waves, enemies, bosses

func _hook_spawner(spawner: WaveSpawner) -> void:
	spawner.wave_started.connect(_on_wave_started.bind(spawner))
	spawner.wave_cleared.connect(_on_wave_cleared)
	spawner.enemy_died.connect(_on_enemy_died)
	spawner.squad_spawned.connect(_on_squad_spawned)
	spawner.boss_spawned.connect(_on_boss_spawned)


func _on_wave_started(wave: WaveData, spawner: WaveSpawner) -> void:
	_play(&"floor_start")
	_music_override = &""
	var theme_id: StringName = spawner.current_theme.id if spawner.current_theme != null else &""
	_play_music(_floor_music(wave, theme_id))
	var arrival := StringName("theme_arrive_%s" % theme_id)
	if _audio.call(&"has_sound", arrival):
		_play(arrival)


func _on_wave_cleared(_wave: WaveData) -> void:
	_play(&"wave_clear")
	_music_override = &""


func _on_enemy_died(enemy_data: EnemyData, position: Vector2, killed_by_player: bool) -> void:
	if enemy_data == null:
		return
	var pitch: float = clampf(sqrt(PITCH_REFERENCE_RADIUS / maxf(enemy_data.radius, 4.0)), 0.6, 1.5)
	var base: StringName = &"enemy_death_big" if enemy_data.radius >= BIG_ENEMY_RADIUS else &"enemy_death"
	var id: StringName = _audio.call(&"resolve", &"enemy_death", enemy_data.id)
	if id == &"enemy_death":
		id = base
	else:
		pitch = 1.0  # Own sound: already tuned.
	_audio.call(&"play_at", id, position, 0.0 if killed_by_player else -4.0, pitch)


func _on_enemy_heal(_source: Enemy, center: Vector2, _radius: float, _amount: int) -> void:
	_audio.call(&"play_at", &"enemy_heal", center)


func _on_enemy_spawn(_enemy_data: EnemyData, _count: int, center: Vector2) -> void:
	_audio.call(&"play_at", &"enemy_spawn", center)


func _on_squad_spawned(_squad: SquadData, position: Vector2) -> void:
	_audio.call(&"play_at", &"enemy_warp", position)


func _on_boss_spawned(boss: Boss) -> void:
	var boss_id: StringName = boss.data.id if boss.data != null else &""
	_play(_audio.call(&"resolve", &"boss_roar", boss_id))
	_start_boss_music(boss_id)
	boss.phase_changed.connect(_on_boss_phase.bind(boss_id))
	boss.defeated.connect(_on_boss_defeated.bind(boss_id))


func _on_boss_phase(phase: int, boss_id: StringName) -> void:
	_play(_audio.call(&"resolve", &"boss_phase", boss_id))
	if boss_id != _music_boss_id or phase <= _music_phase:
		return  # another boss leads the music, or its twin is already further on
	var song: StringName = _boss_song(boss_id, phase)
	if _audio.call(&"has_sound", song):
		_music_phase = phase
		_music_override = song
		_audio.call(&"play_music_on_bar", song)


## A song per phase (music_boss_<id>_p1, _p2, _p3); without them, one for the whole fight.
func _start_boss_music(boss_id: StringName) -> void:
	if boss_id == _music_boss_id and _music_override != &"":
		return  # a twin joins the fight: the music goes on
	_music_boss_id = boss_id
	_music_phase = 0
	_music_override = _boss_song(boss_id, 0)
	if not _audio.call(&"has_sound", _music_override):
		_music_override = _audio.call(&"resolve", &"music_boss", boss_id)
	_play_music(_music_override)
	for phase: int in [1, 2]:
		_audio.call(&"prepare_music", _boss_song(boss_id, phase))


static func _boss_song(boss_id: StringName, phase: int) -> StringName:
	return StringName("music_boss_%s_p%d" % [boss_id, phase + 1])


func _on_boss_defeated(boss: Boss, boss_id: StringName) -> void:
	_play(_audio.call(&"resolve", &"boss_death", boss_id))
	var spawner: WaveSpawner = boss.get_parent() as WaveSpawner
	if spawner != null and spawner.current_boss != null:
		return  # its partner still fights
	_play(&"victory")
	_audio.call(&"stop_music", 2.5)


func _on_boss_part_hit(part: BossPart, _amount: int) -> void:
	_audio.call(&"play_at", &"boss_hit", part.global_position)


# ---------------------------------------------------------------- weapons, items, loot

func _on_chain_added(flash: ChainLightning) -> void:
	if not is_instance_valid(flash):
		return
	var points: PackedVector2Array = flash.get(&"_points")
	var at: Vector2 = points[0] if not points.is_empty() else flash.global_position
	_audio.call(&"play_at", &"chain_zap", at)


func _on_shockwave_added(wave: Shockwave) -> void:
	if is_instance_valid(wave):
		_audio.call(&"play_at", &"shockwave", wave.global_position)


func _hook_card_hand(hand: CardHand) -> void:
	hand.card_played.connect(_on_card_played)
	hand.card_rejected.connect(_on_card_rejected)
	hand.slot_jammed_changed.connect(_on_slot_jammed)
	hand.energy_changed.connect(_on_energy_changed.bind(hand))
	hand.hand_changed.connect(_on_hand_changed.bind(hand))
	hand.slot_ready.connect(_on_card_ready)


func _on_card_played(card: CardData, _slot: int) -> void:
	var card_id: StringName = card.id if card != null else &""
	_play(_audio.call(&"resolve", &"card_play", card_id))


func _on_card_rejected(_slot: int, _reason: StringName) -> void:
	_play(&"card_reject")


func _on_energy_changed(energy: float, max_energy: float, hand: CardHand) -> void:
	var key: int = hand.get_instance_id()
	var before: float = _hand_energy.get(key, energy)
	_hand_energy[key] = energy
	if energy >= max_energy and before < max_energy and max_energy > 0.0:
		_play(&"energy_full")


func _on_hand_changed(hand_cards: Array[CardData], hand: CardHand) -> void:
	var key: int = hand.get_instance_id()
	var count: int = 0
	for card: CardData in hand_cards:
		if card != null:
			count += 1
	var before: int = _hand_size.get(key, count)
	_hand_size[key] = count
	if count > before:
		_play(&"card_draw")


## A multi-use card finished its cooldown and can be played again.
func _on_card_ready(_slot: int) -> void:
	_play(&"card_ready")


func _on_slot_jammed(_slot: int, jammed: bool) -> void:
	if jammed:
		_play(&"card_jam")


func _hook_pickup(pickup: ItemPickup) -> void:
	pickup.collected.connect(_on_item_collected)
	if pickup is ShopPickup:
		(pickup as ShopPickup).purchase_denied.connect(_on_purchase_denied)


func _on_item_collected(pickup: ItemPickup) -> void:
	var rarity: int = int(pickup.item.rarity) if pickup.item != null else 0
	_play(_audio.call(&"resolve", &"item_pickup", StringName("r%d" % (rarity + 1))))


func _on_purchase_denied(_pickup: ShopPickup) -> void:
	_play(&"card_reject")


func _on_scrap_collected(count: int) -> void:
	if count > 0:
		_audio.call(&"play", &"scrap_pickup", 0.0, 1.0 + minf(0.03 * float(count - 1), 0.3))


# ---------------------------------------------------------------- events

func _hook_event_director(director: EventDirector) -> void:
	director.event_started.connect(_on_event_started)
	director.event_finished.connect(_on_event_finished)


func _on_event_started(event: FloorEvent) -> void:
	if event is FieldEvent:
		(event as FieldEvent).sound_requested.connect(_on_field_event_sound)
	if event == null or event.data == null:
		_play(&"event_alarm")
		return
	var id: StringName = _audio.call(&"resolve", &"event_start", event.data.id)
	if id == &"event_start":
		id = _audio.call(&"resolve", &"event_start", _category_name(event.data.category))
	if id == &"event_start" and not _audio.call(&"has_sound", id):
		id = &"event_alarm"
	_play(id)


func _on_field_event_sound(id: StringName, at: Vector2) -> void:
	_audio.call(&"play_at", id, at)


func _on_event_finished(_event_data: EventData, success: bool) -> void:
	_play(&"event_success" if success else &"event_fail")


func _on_decision_started(event: DecisionEventData) -> void:
	var event_id: StringName = event.id if event != null else &""
	_play(_audio.call(&"resolve", &"decision_open", event_id))
	_play_music(&"music_decision")


func _on_decision_choice(_index: int) -> void:
	_play(&"decision_choose")


func _on_reward_claimed(card: CardData, _money: int, _minerals: int) -> void:
	_play(&"reward_claim" if card != null else &"ui_back")


func _on_meteor_shattered(meteor: Meteor) -> void:
	_audio.call(&"play_at", &"meteor_crack", meteor.global_position)


func _hook_merchant(merchant: Merchant) -> void:
	merchant.arrived.connect(_play.bind(&"merchant_arrive"))
	merchant.warned.connect(_on_merchant_warned)
	merchant.offended.connect(_play.bind(&"merchant_angry"))


func _on_merchant_warned(_hits_left: int) -> void:
	_play(&"card_reject")


func _on_orb_taken(kind: CrystalField.Kind, _at: Vector2) -> void:
	if kind == CrystalField.Kind.CRYSTAL:
		_play(&"crystal")
	else:
		_play(StringName("orb_%s" % CrystalField.IDS[kind]))


func _on_fugitive_caught(fugitive: Fugitive) -> void:
	_audio.call(&"play_at", &"enemy_death_big", fugitive.global_position)


# ---------------------------------------------------------------- UI

func _hook_button(button: BaseButton) -> void:
	if button is CodexTile:
		return  # the codex plays its own punch card clacks
	button.pressed.connect(_on_button_pressed.bind(button))
	button.mouse_entered.connect(_on_button_hovered.bind(button))


func _on_button_pressed(button: BaseButton) -> void:
	var text: String = button.get(&"text") if &"text" in button else ""
	_play(&"ui_back" if text == "Volver" or text == "Continuar" else &"ui_click")


func _on_button_hovered(button: BaseButton) -> void:
	if not button.disabled:
		_play(&"ui_hover")


func _on_pause_toggled(open: bool) -> void:
	_play(&"pause" if open else &"ui_back")
	_audio.call(&"set_music_muffled", open)


func _on_slider_changed(_value: float) -> void:
	_play(&"ui_hover")


func _on_screen_changed(screen_name: String) -> void:
	_audio.call(&"stop_effects")
	_audio.call(&"set_music_muffled", false)
	if screen_name == "main_menu":
		_play_music(&"music_menu")


# ---------------------------------------------------------------- helpers

func _play(id: StringName) -> void:
	_audio.call(&"play", id)


func _play_at_node(id: StringName, node: Node2D) -> void:
	if is_instance_valid(node):
		_audio.call(&"play_at", id, node.global_position)


func _play_music(id: StringName, fade: float = MUSIC_FADE) -> void:
	if id == &"" or not _audio.call(&"has_sound", id):
		return
	_audio.call(&"play_music", id, fade)


## Song of the floor's theme if it has one (music_theme_<id>), else the stage's.
func _floor_music(wave: WaveData, theme_id: StringName) -> StringName:
	var song := StringName("music_theme_%s" % theme_id)
	return song if _audio.call(&"has_sound", song) else _stage_music(wave)


func _stage_music(wave: WaveData) -> StringName:
	var stage: int = clampi(wave.stage if wave != null else 1, 1, 4)
	return StringName("music_stage%d" % stage)


static func _category_name(category: EventData.Category) -> StringName:
	match category:
		EventData.Category.HAZARD:
			return &"hazard"
		EventData.Category.SPACE:
			return &"space"
		EventData.Category.OBJECTIVE:
			return &"objective"
		_:
			return &"encounter"


