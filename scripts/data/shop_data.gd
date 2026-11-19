class_name ShopData
extends Resource
## A helping thing floating on the map, picked up by driving through it.
## `id` is also the ring id the world uses to place it.

@export var id: StringName
@export var display_name := ""
@export var item: ItemData
## It only exists once this world change has happened (its building is built).
@export var requires_change: StringName = &""
## Who it is for; it goes away once they are helped.
@export var for_patient: StringName = &""
