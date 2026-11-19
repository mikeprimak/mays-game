class_name PatientData
extends Resource
## Someone in Harvest Town who needs help: where they are, what they need,
## what they say, and the building material they hand out for ever after.

@export var id: StringName
## Who it is: the same person can need help more than once, each time as
## its own entry here. Their pictures are found by this name.
@export var person: StringName
## This call only starts once this world change has happened.
@export var requires_change: StringName = &""
@export var display_name := ""
## Colour of the placeholder portrait and story card.
@export var color := Color.WHITE
@export var location_ring_id: StringName
@export_multiline var symptom_text := ""
@export var required_items: Array[ItemData] = []
@export_multiline var hint_text := ""
@export_multiline var thank_you_text := ""
## The material they give, as often as you like, once they are helped.
@export var material: ItemData
## Shown on their thank-you card: where the material is and that it never runs out.
@export_multiline var material_text := ""
## Their advice once helped: what the material is good for and who to help next.
@export_multiline var advice_text := ""
## The to-do shown big on screen after meeting them.
@export_multiline var todo_text := ""
## What you did, shown big on screen once they are helped.
@export_multiline var helped_text := ""


## The world change that happens when they are helped (their pile appears).
func change_id() -> StringName:
	return StringName("helped_%s" % id)
