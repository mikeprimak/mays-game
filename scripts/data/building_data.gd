class_name BuildingData
extends Resource
## One thing to build in your town: what it costs, and what it makes once
## it stands (something a person in Harvest Town needs).

@export var id: StringName
@export var display_name := ""
@export var color := Color.WHITE
## One entry per piece needed, so three wood is the wood item three times.
@export var cost: Array[ItemData] = []
## What it makes, picked up outside it. Null for the last building.
@export var product: ItemData
## What it is, for the card at its empty plot.
@export_multiline var about_text := ""
## Shown when it is built.
@export_multiline var built_text := ""
## What it makes and who might want it.
@export_multiline var product_text := ""


## The world change that happens when it is built (it appears).
func change_id() -> StringName:
	return StringName("built_%s" % id)


## The different things it costs, each once, in order.
func cost_kinds() -> Array[ItemData]:
	var kinds: Array[ItemData] = []
	for item in cost:
		if not kinds.has(item):
			kinds.append(item)
	return kinds


func cost_of(item: ItemData) -> int:
	return cost.count(item)
