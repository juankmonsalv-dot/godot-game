class_name EventData
extends Resource
## One floor event (hazard, camera change, objective, encounter). Data only:
## the behaviour lives in `scene`, whose root is a FloorEvent. New events are
## a scene + a .tres in game/data/events/, added to the EventPool.

enum Category { HAZARD, SPACE, OBJECTIVE, ENCOUNTER }
## Who ends the floor.
## WAVE_CLEARED: the normal rule (kill everything); the event runs alongside
## and is judged when the wave is cleared (FloorEvent._judge()).
## EVENT_FINISHED: the event decides (FloorEvent.finish()); clearing the wave
## does not end the floor, and enemies left are removed when it finishes.
enum FloorEnd { WAVE_CLEARED, EVENT_FINISHED }
## What the floor's own enemies do. NORMAL plays the timeline once, LOOP
## repeats it until the floor ends (survive), NONE spawns nothing (merchant,
## portal: the event spawns what it needs through the WaveSpawner).
enum WaveMode { NORMAL, LOOP, NONE }

@export var id: StringName = &""
## Shown on the floor banner and the event panel (Spanish).
@export var display_name: String = "Evento"
## One line for the event panel: what to do or what to watch out for.
@export_multiline var description: String = ""
@export var category: Category = Category.HAZARD
## Root must extend FloorEvent.
@export var scene: PackedScene
@export var floor_end: FloorEnd = FloorEnd.WAVE_CLEARED
@export var wave_mode: WaveMode = WaveMode.NORMAL
## Paid when the event succeeds. Each run gets a copy the event can change.
@export var reward: EventReward
@export var color: Color = Color(1.0, 0.75, 0.3)

@export_group("Escort")
## Elite variant that spawns with this event (immune to natural hazards).
@export var companion_affix: EnemyAffix
@export_range(0.0, 1.0) var companion_chance: float = 0.0

@export_group("When it appears")
## First and last floor where the director may pick it at random (0 = no limit).
@export_range(1, 99) var min_floor: int = 2
@export_range(0, 99) var max_floor: int = 0
## Relative chance against the other events of the pool.
@export_range(0.0, 100.0) var weight: float = 1.0
## Random events never land on boss floors unless this is on.
@export var allow_on_boss_floors: bool = false


func can_appear_on(floor_number: int, wave: WaveData) -> bool:
	if scene == null or weight <= 0.0 or floor_number < min_floor:
		return false
	if max_floor > 0 and floor_number > max_floor:
		return false
	return allow_on_boss_floors or wave == null or not wave.has_boss()
