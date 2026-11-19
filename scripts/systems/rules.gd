class_name Rules
extends Node
## Turns ring events into what happens.
##  - Driving through a helping thing (stew, a wagon wheel) loads it.
##  - Stopping by someone helps them if the trailer has what they need;
##    otherwise they say what is wrong. Once helped, their pile of building
##    material appears and never runs out.
##  - Driving through a pile loads just what the next building still needs.
##  - Stopping at the building plot unloads it; when the plot has everything,
##    the building goes up. The last building ends the game.

const WARN := Color(1.0, 0.75, 0.4)


func _ready() -> void:
	Events.shop_ring_entered.connect(_on_shop)
	Events.material_ring_entered.connect(_on_material)
	Events.patient_ring_stopped.connect(_on_patient)
	Events.build_ring_stopped.connect(_on_build)


func _on_shop(shop: ShopData) -> void:
	# Driving through something already carried does nothing.
	if GameState.finished or GameState.bag.has(shop.item):
		return
	if GameState.bag_room() <= 0:
		Events.notice.emit("Your trailer is full!", WARN)
		return
	GameState.add_items(shop.item)


func _on_material(patient: PatientData) -> void:
	if GameState.finished or not GameState.treated.has(patient.id):
		return
	var item := patient.material
	var project := GameState.current_project()
	if project == null:
		return
	if project.cost_of(item) == 0:
		Events.notice.emit("The %s doesn't need %s. Save it for later!" % [project.display_name, item.display_name], WARN)
		return
	var want := GameState.project_need(item) - GameState.count_in_bag(item)
	if want <= 0:
		Events.notice.emit("That's all the %s the %s needs!" % [item.display_name, project.display_name], WARN)
		return
	var room := GameState.bag_room()
	if room <= 0:
		Events.notice.emit("Your trailer is full! Unload it at your town.", WARN)
		return
	GameState.add_items(item, mini(want, room))


func _on_patient(patient: PatientData) -> void:
	if GameState.finished or not GameState.active_calls.has(patient):
		return
	var first_meeting := not GameState.met.has(patient.id)
	if first_meeting:
		GameState.met.append(patient.id)
	if not GameState.missing_items(patient.required_items).is_empty():
		# Not yet. They say what is wrong; from now on they are on the list.
		if first_meeting:
			Events.patient_met.emit(patient, GameState.tick)
		Events.hint_shown.emit(patient)
		Events.call_list_changed.emit()
		return
	GameState.consume_items(patient.required_items)
	GameState.treated.append(patient.id)
	GameState.active_calls.erase(patient)
	Events.patient_treated.emit(patient, GameState.tick)
	GameState.apply_world_change(patient.change_id())
	Events.call_list_changed.emit()


func _on_build(building: BuildingData) -> void:
	if GameState.finished or building != GameState.current_project():
		return
	var given: Array[ItemData] = []
	for item: ItemData in GameState.bag.duplicate():
		if GameState.project_need(item) > 0:
			GameState.bag.erase(item)
			GameState.delivered[item.id] = GameState.delivered_count(item) + 1
			given.append(item)
	if given.is_empty():
		Events.project_shown.emit(building)
		return
	Events.bag_changed.emit()
	if not GameState.project_complete():
		Events.materials_delivered.emit(building, given, GameState.tick)
		Events.call_list_changed.emit()
		return
	GameState.built.append(building.id)
	GameState.project_index += 1
	GameState.delivered.clear()
	var last := GameState.current_project() == null
	if last:
		GameState.finish_tick = GameState.tick
		GameState.finished = true
	Events.building_built.emit(building, GameState.tick)
	GameState.apply_world_change(building.change_id())
	Events.call_list_changed.emit()
	if last:
		Events.run_finished.emit(GameState.tick)
