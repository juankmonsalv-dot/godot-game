extends Node2D
## Run, part 1 of 4: exports, state and node references shared by every phase
## of a floor. The run's script is run.gd (run_floor_start.gd → run_floor_end.gd
## → run.gd extend this one); keep members here when more than one phase uses them.

const SPAWN_MARGIN: float = 48.0

@export var floors: Array[WaveData] = []
@export var reward_pool: CardPool
@export var item_pool: ItemPool
## Items to choose from after each floor (the player takes one).
@export var items_per_offer: int = 2
## Seconds between picking a reward and the next wave.
@export var floor_start_delay: float = 1.5
## Loot multiplier after beating a boss.
@export var boss_loot_multiplier: int = 2

@export_group("Stages and boss keys")
## Boss keys: the first kill of a stage's boss saves its key (the next stage opens
## for later runs) and the run goes on.
@export var stage_keys: StageKeyCatalog = preload("res://data/meta/stage_keys.tres")
## Starting on a later stage (Game.start_stage) gives, per stage skipped:
## Beating the last stage's boss wins the run (Núcleos, VictoryScreen, back to the menu).
@export var end_on_final_boss: bool = true
@export_range(0, 6) var start_items_per_stage: int = 3
@export_range(0, 6) var start_cards_per_stage: int = 2
@export_range(0, 1000) var start_money_per_stage: int = 120

@export_group("Route map")
## The event played on shop nodes (the merchant). Event nodes never pick it.
@export var shop_event: EventData
## Elite nodes: the floor's wave, harder, with variants.
@export_range(1.0, 5.0) var elite_health_multiplier: float = 1.5
@export_range(1.0, 5.0) var elite_damage_multiplier: float = 1.25
@export_range(0.0, 1.0) var elite_affix_chance: float = 0.4
@export var elite_affixes: Array[EnemyAffix] = []
## Extra loot of an elite node (added like an event reward).
@export var elite_reward: EventReward
## Workshop node rules (repair amount, card upgrade).
@export var workshop: Workshop = preload("res://data/map/workshop.tres")
## Treasure node: free items laid in the arena (the player takes one).
@export_range(1, 3) var treasure_items: int = 1
## Lowest rarity of a treasure item (falls back to any when none is left).
@export var treasure_min_rarity: ItemData.Rarity = ItemData.Rarity.UPGRADE

var _rng := RandomNumberGenerator.new()
## Guarantees a rare card reward after a few offers without one (this run only).
var _card_pity := CardRarityPity.new()
var _is_game_over: bool = false
var _beat_boss: bool = false
## Boss drawn for a floor with several (WaveData.boss_options), kept until the floor ends.
var _boss_wave: WaveData
var _boss_floor: int = -1
## Bonus earned by this floor's event (null = none or failed).
var _event_reward: EventReward
## This floor's event (null = none) and whether it succeeded.
var _floor_event: EventData
var _event_succeeded: bool = false
## Duplicador: items to choose from after the current pick (empty = none).
var _pending_duplicate: Array[ItemData] = []
## The item offer on screen is the Duplicador's choice.
var _choosing_duplicate: bool = false
## Chance of a random event before items add to it.
var _base_event_chance: float = 0.0
## Map node being played (null = no map).
var _node: MapNode
var _last_node_event_id: StringName = &""
## Stage this run started on (1, or an open later stage).
var _start_stage: int = 1
## Shown when a boss drops its key (created then).
var _key_screen: KeyFoundScreen
var _summary_screen: RunSummaryScreen
## The floors after a win (null until the ship keeps jumping).
var _endless: EndlessRun
var _origin_ending: OriginEnding
## Created the first time a workshop node is played.
var _workshop_screen: WorkshopScreen

@onready var _arena: Arena = $Arena
@onready var _player: Player = $Player
@onready var _spawner: WaveSpawner = $WaveSpawner
@onready var _card_hand: CardHand = $CardHand
@onready var _hud: RunHud = $RunHud
@onready var _reward_screen: RewardScreen = $RewardScreen
@onready var _inventory: ItemInventory = $ItemInventory
@onready var _item_offer: ItemOffer = $ItemOffer
@onready var _scrap: ScrapField = $ScrapField
@onready var _pause_menu: PauseMenu = $PauseMenu
@onready var _touch_controls: TouchControls = $TouchControls
@onready var _events: EventDirector = $EventDirector
@onready var _camera: RunCamera = $Camera
@onready var _decisions: DecisionDirector = $DecisionDirector
@onready var _condition_list: ConditionList = $ConditionList
@onready var _map: RunMap = get_node_or_null(^"RunMap") as RunMap
@onready var _secret: SecretSignal = get_node_or_null(^"SecretSignal") as SecretSignal
@onready var _route: RouteDirector = get_node_or_null(^"RouteDirector") as RouteDirector


func _get_floor_wave() -> WaveData:
	var number: int = GameState.floor_number
	if _endless != null:
		_endless.extend(floors, number)
	var wave: WaveData = floors[(number - 1) % floors.size()]
	if wave.boss_options.is_empty():
		return wave
	if _boss_floor != number:
		_boss_floor = number
		_boss_wave = wave.roll_boss(_rng, _spawner.get_stage_theme(wave.stage))
	return _boss_wave
