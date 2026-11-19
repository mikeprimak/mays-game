class_name LevelConfig
extends Resource
## The whole game: who needs help, what there is to build (in order), and
## where the helping things are picked up.

@export var patients: Array[PatientData] = []
@export var buildings: Array[BuildingData] = []
@export var shops: Array[ShopData] = []
@export var bag_slots := 6
