class_name ItemData
extends Resource
## Something carried in the trailer: either a thing that helps someone
## (hot stew, a wagon wheel) or a building material (wood, hay).

@export var id: StringName
@export var display_name := ""
## How it reads in "You gave the Woodcutter ___": "a pot of hot stew".
## Empty means "the" and the name.
@export var given_name := ""
## Colour of the placeholder chip shown until an icon exists.
@export var color := Color.WHITE
## True for building materials, which come from a helped person's pile and
## are unloaded at the building plot.
@export var is_material := false
