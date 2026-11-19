extends Node
## Global signal bus. Gameplay events carry the run tick they happened on.

@warning_ignore_start("unused_signal")

# Run events.
signal item_picked(item: ItemData, count: int, tick: int)
signal patient_met(patient: PatientData, tick: int)
signal patient_treated(patient: PatientData, tick: int)
signal materials_delivered(building: BuildingData, items: Array, tick: int)
signal building_built(building: BuildingData, tick: int)
signal world_changed(id: StringName, tick: int)
signal run_finished(tick: int)

# Rings: the bike drove through one (items, material piles) or stopped
# inside one (people, the building plot).
signal shop_ring_entered(shop: ShopData)
signal material_ring_entered(patient: PatientData)
signal patient_ring_stopped(patient: PatientData)
signal build_ring_stopped(building: BuildingData)

# State changes the UI listens to.
signal bag_changed()
signal call_list_changed()
signal hint_shown(patient: PatientData)
signal project_shown(building: BuildingData)
signal message(title: String, text: String, color: Color)
## A short line on screen while driving ("Your trailer is full!").
signal notice(text: String, color: Color)

signal restart_requested()
