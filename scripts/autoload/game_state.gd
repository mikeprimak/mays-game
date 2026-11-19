extends Node
## The current game: who still needs help, who has been met, the trailer,
## what has been built and what the next building still needs. There is no
## clock and no score. Everything here advances only in physics ticks.

var level: LevelConfig
var tick := 0  ## physics ticks since the game began (stamps events)
var running := false
var finished := false
var finish_tick := 0

var bag: Array[ItemData] = []

var active_calls: Array[PatientData] = []  ## everyone still waiting for help
var met: Array[StringName] = []  ## people talked to
var treated: Array[StringName] = []

var built: Array[StringName] = []
var project_index := 0
var delivered: Dictionary = {}  ## item id -> pieces already at the current plot

var world_changes: Dictionary = {}  ## change id -> true


func start_run(config: LevelConfig) -> void:
	level = config
	tick = 0
	running = true
	finished = false
	finish_tick = 0
	bag.clear()
	active_calls = config.patients.duplicate()
	met.clear()
	treated.clear()
	built.clear()
	project_index = 0
	delivered.clear()
	world_changes.clear()


## Start as if the first `count` people were already helped and the first
## `count` buildings built. Call straight after start_run, before the map
## is made, so everything is built in that state with no fanfare.
func skip_to(count: int) -> void:
	for i in mini(count, mini(level.patients.size(), level.buildings.size())):
		var patient := level.patients[i]
		var building := level.buildings[i]
		met.append(patient.id)
		treated.append(patient.id)
		active_calls.erase(patient)
		world_changes[patient.change_id()] = true
		built.append(building.id)
		project_index += 1
		world_changes[building.change_id()] = true


func _physics_process(_dt: float) -> void:
	if running and not finished:
		tick += 1


# --- The trailer -------------------------------------------------------------

func bag_room() -> int:
	return (level.bag_slots if level != null else 6) - bag.size()


func count_in_bag(item: ItemData) -> int:
	return bag.count(item)


## Loads `count` of an item (the caller checks there is room).
func add_items(item: ItemData, count: int = 1) -> void:
	for i in count:
		bag.append(item)
	Events.item_picked.emit(item, count, tick)
	Events.bag_changed.emit()


## Which of the required items the trailer does not hold (duplicates counted).
func missing_items(required: Array[ItemData]) -> Array[ItemData]:
	var left: Array[ItemData] = bag.duplicate()
	var missing: Array[ItemData] = []
	for item in required:
		var at := left.find(item)
		if at >= 0:
			left.remove_at(at)
		else:
			missing.append(item)
	return missing


func consume_items(required: Array[ItemData]) -> void:
	for item in required:
		var at := bag.find(item)
		if at >= 0:
			bag.remove_at(at)
	Events.bag_changed.emit()


# --- Building ------------------------------------------------------------------

## What is being built now, or null once everything stands.
func current_project() -> BuildingData:
	if level == null or project_index >= level.buildings.size():
		return null
	return level.buildings[project_index]


func delivered_count(item: ItemData) -> int:
	return delivered.get(item.id, 0)


## How many more of this the current plot is waiting for.
func project_need(item: ItemData) -> int:
	var project := current_project()
	if project == null:
		return 0
	return maxi(project.cost_of(item) - delivered_count(item), 0)


func project_complete() -> bool:
	var project := current_project()
	if project == null:
		return false
	for item in project.cost_kinds():
		if project_need(item) > 0:
			return false
	return true


func is_built(id: StringName) -> bool:
	return built.has(id)


# --- World changes -----------------------------------------------------------

func has_change(id: StringName) -> bool:
	return id == &"" or world_changes.has(id)


func apply_world_change(id: StringName) -> void:
	if id == &"" or world_changes.has(id):
		return
	world_changes[id] = true
	Events.world_changed.emit(id, tick)
