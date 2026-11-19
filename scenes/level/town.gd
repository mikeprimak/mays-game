class_name Town
extends Node3D
## The whole map, built in code so it is quick to move things around: a fall
## afternoon in farm country.
##
## Map: +X is east, +Z is south, about 900 m by 520 m, flat apart from ramps.
##  - Harvest Town is in the west: a little grid of streets round a square,
##    with a farm at the end of each lane where someone needs help.
##  - Your town is in the east: a big loop road with a street and an avenue
##    across it, and a staked-out plot for each of the twelve buildings. It
##    starts as a tent and a campfire on an empty green.
##  - A country road joins them, over a covered bridge; a dirt track with a
##    muddy ford is the back way.
##
## Anything not road or mud is grass (slower). Mud is slippery.

const ROAD := &"road"
const GRASS := &"grass"
const MUD := &"mud"

const MIN_X := -380.0
const MAX_X := 520.0
const MIN_Z := -260.0
const MAX_Z := 260.0
const CREEK_X := 30.0
const CELL := 160.0  ## size of a culling cell for instanced scenery, m

const START := Vector3(192, 0.1, 0)
const START_YAW := -PI / 2.0  ## facing east, into your town

## Where each ring sits (x, z). People use their own name, a pile of
## material "<call id>_pile", helping things their shop id, building plots
## the building id.
const RING_POS := {
	# Harvest Town: a person at the end of each lane, their two piles on the way out.
	&"woodcutter": Vector2(-330, -168), &"woodcutter_pile": Vector2(-330, -146), &"woodcutter2_pile": Vector2(-330, -128),
	&"stonemason": Vector2(-230, -180), &"stonemason_pile": Vector2(-230, -158), &"stonemason2_pile": Vector2(-230, -140),
	&"apple_grower": Vector2(-130, -168), &"apple_grower_pile": Vector2(-130, -146), &"apple_grower2_pile": Vector2(-130, -128),
	&"farmer": Vector2(-330, 168), &"farmer_pile": Vector2(-330, 146), &"farmer2_pile": Vector2(-330, 128),
	&"corn_farmer": Vector2(-230, 180), &"corn_farmer_pile": Vector2(-230, 158), &"corn_farmer2_pile": Vector2(-230, 140),
	&"pumpkin_grower": Vector2(-130, 168), &"pumpkin_grower_pile": Vector2(-130, 146), &"pumpkin_grower2_pile": Vector2(-130, 128),
	# Your town: the plots, and where each building's thing is picked up.
	&"camp": Vector2(226, 0),
	&"workshop": Vector2(250, -164), &"workshop_out": Vector2(269, -159),
	&"barn": Vector2(310, -164), &"barn_out": Vector2(329, -159),
	&"cider_mill": Vector2(370, -164), &"cider_mill_out": Vector2(389, -159),
	&"well": Vector2(390, -14), &"well_out": Vector2(409, -10),
	&"market": Vector2(430, -164), &"market_out": Vector2(449, -159),
	&"coop": Vector2(250, 164), &"coop_out": Vector2(231, 159),
	&"pancake_house": Vector2(310, 164), &"pancake_house_out": Vector2(291, 159),
	&"weaver": Vector2(370, 164), &"weaver_out": Vector2(351, 159),
	&"bakery": Vector2(430, 164), &"bakery_out": Vector2(411, 159),
	&"school": Vector2(464, -75), &"school_out": Vector2(459, -94),
	&"flower_shop": Vector2(464, 75), &"flower_shop_out": Vector2(459, 56),
	&"festival": Vector2(270, 0),
}

## Where each building stands, and which way its door faces (towards its plot).
const BUILDING_POS := {
	&"workshop": Vector2(250, -181), &"barn": Vector2(310, -183), &"cider_mill": Vector2(370, -181),
	&"well": Vector2(390, -27), &"market": Vector2(430, -182),
	&"coop": Vector2(250, 181), &"pancake_house": Vector2(310, 181), &"weaver": Vector2(370, 181), &"bakery": Vector2(430, 181),
	&"school": Vector2(483, -75), &"flower_shop": Vector2(482, 75), &"festival": Vector2(270, 0),
}
const BUILDING_FACE := {
	&"workshop": Vector2(0, 1), &"barn": Vector2(0, 1), &"cider_mill": Vector2(0, 1), &"well": Vector2(0, 1), &"market": Vector2(0, 1),
	&"coop": Vector2(0, -1), &"pancake_house": Vector2(0, -1), &"weaver": Vector2(0, -1), &"bakery": Vector2(0, -1),
	&"school": Vector2(-1, 0), &"flower_shop": Vector2(-1, 0), &"festival": Vector2(-1, 0),
}
## Which way each building's model is made facing; it is turned to its BUILDING_FACE.
const MODEL_FRONT := {&"cider_mill": Vector2(-1, 0), &"market": Vector2(0, -1)}

## Which way each person stands from their ring.
const FIGURE_DIR := {
	&"woodcutter": Vector2(-1, -0.5), &"stonemason": Vector2(0.6, -1), &"apple_grower": Vector2(1, -0.5),
	&"farmer": Vector2(-1, 0.5), &"corn_farmer": Vector2(-0.6, 1), &"pumpkin_grower": Vector2(1, 0.5),
}

## Townsfolk keep at least this far from anywhere something happens, so
## nobody mistakes one for a person who needs help.
const FOLK_CLEARANCE := 14.0

## The horses' paddock, by the Hay Farmer's barn.
const PADDOCK_CENTER := Vector2(-302, 178)
const PADDOCK_HALF := Vector2(10, 9)

## Leaves: gold, orange, red, rust, and a little green that has not turned.
const LEAF: Array[Color] = [Color(0.93, 0.62, 0.12), Color(0.88, 0.42, 0.1), Color(0.78, 0.2, 0.1),
		Color(0.95, 0.76, 0.2), Color(0.62, 0.28, 0.12), Color(0.5, 0.55, 0.16)]


## An oriented rectangle on the ground: a surface zone or a keep-clear area.
class Zone:
	var cx := 0.0
	var cz := 0.0
	var c := 1.0  ## direction of the long axis (cos, sin)
	var s := 0.0
	var hx := 0.0  ## half length
	var hz := 0.0  ## half width
	var type: StringName = &"road"
	var pri := 1
	var change: StringName = &""

	func contains(x: float, z: float, margin: float = 0.0) -> bool:
		var dx := x - cx
		var dz := z - cz
		return absf(dx * c + dz * s) <= hx + margin and absf(-dx * s + dz * c) <= hz + margin


var level: LevelConfig
var rings: Dictionary = {}  ## ring id -> Ring
## Named places, for the map: {"name", "center": Vector2, "size": Vector2, "color", "change"}.
var landmarks: Array[Dictionary] = []
var townsfolk: Townsfolk
var smoke: ChimneySmoke

var _figures: Dictionary = {}  ## person -> PaperFigure
var _zones: Array[Zone] = []
var _clear: Array[Zone] = []
var _rng := RandomNumberGenerator.new()
var _mats: Dictionary = {}

# Instanced scenery, gathered while building and drawn in one go per kind.
var _windows: Array[Transform3D] = []
var _trunks: Array[Transform3D] = []
var _crowns: Array[Transform3D] = []
var _crown_colors: Array[Color] = []
var _firs: Array[Transform3D] = []
var _roofs: Array[Transform3D] = []
var _roof_colors: Array[Color] = []
var _gables: Array[Transform3D] = []
var _gable_colors: Array[Color] = []
var _chimneys: Array[Transform3D] = []
var _chimney_tops: Array[Vector3] = []
var _plinths: Array[Transform3D] = []
var _doors: Array[Transform3D] = []
var _posts: Array[Transform3D] = []
var _rails: Array[Transform3D] = []
var _bales: Array[Transform3D] = []
var _pumpkins: Array[Transform3D] = []
var _corn: Array[Transform3D] = []
var _apples: Array[Transform3D] = []
var _rocks: Array[Transform3D] = []
var _logs: Array[Transform3D] = []

var _grass: StandardMaterial3D
var _road_mat: StandardMaterial3D
var _dirt_mat: StandardMaterial3D
var _mud_mat: StandardMaterial3D
var _stone: StandardMaterial3D
var _wood: StandardMaterial3D
var _dark: StandardMaterial3D
var _white: StandardMaterial3D


func _ready() -> void:
	_rng.seed = 1019  # the layout is fixed: same map every game
	_grass = _mat(Color(0.5, 0.52, 0.24))
	_road_mat = _mat(Color(0.5, 0.47, 0.43))
	_dirt_mat = _mat(Color(0.62, 0.49, 0.33))
	_mud_mat = _mat(Color(0.36, 0.26, 0.17))
	_mud_mat.roughness = 0.35
	_stone = _mat(Color(0.58, 0.57, 0.55))
	_wood = _mat(Color(0.45, 0.3, 0.18))
	_dark = _mat(Color(0.16, 0.14, 0.13))
	_white = _mat(Color(0.93, 0.91, 0.85))

	_build_ground()
	_build_roads()
	_build_creek()
	_build_harvest_town()
	_build_farms()
	_build_my_town()
	_build_rings()
	_build_rows()
	_build_townsfolk()
	_build_country()
	_build_trees()
	_build_multimeshes()
	_build_smoke()
	_batch_static()
	Events.world_changed.connect(_on_world_changed)
	Events.patient_treated.connect(_on_patient_treated)
	Events.item_picked.connect(_on_item_picked)
	Events.materials_delivered.connect(_on_delivered)


## Something picked up: a fountain of sparks in its colour, and gold.
func _on_item_picked(item: ItemData, _count: int, _tick: int) -> void:
	var at := Vector3.ZERO
	var found := false
	for id: StringName in rings:
		var ring: Ring = rings[id]
		if (ring.kind == Ring.Kind.SHOP and ring.shop.item == item) or (ring.kind == Ring.Kind.MATERIAL and ring.patient.material == item):
			at = ring.global_position
			found = true
	if not found:
		return
	_burst(at + Vector3(0, 2.0, 0), item.color.lightened(0.3), 11.0, 80)
	_burst(at + Vector3(0, 2.0, 0), Color(1.0, 0.85, 0.4), 7.0, 45)


## Someone helped: their cut-out cheers up.
func _on_patient_treated(patient: PatientData, _tick: int) -> void:
	var figure: PaperFigure = _figures.get(patient.person)
	if figure != null:
		figure.set_happy(true)
	_burst(ring_position(patient.location_ring_id) + Vector3(0, 2.0, 0), Color(1.0, 0.85, 0.4), 6.0, 90)


func _on_delivered(building: BuildingData, _items: Array, _tick: int) -> void:
	_burst(ring_position(building.id) + Vector3(0, 1.5, 0), building.color.lightened(0.3), 6.0, 50)


## A building goes up: sparks and fireworks over it.
func _on_world_changed(id: StringName, _tick: int) -> void:
	if level == null:
		return
	# Someone's second call starts: they look troubled again.
	for patient in level.patients:
		if patient.requires_change == id and _figures.has(patient.person):
			(_figures[patient.person] as PaperFigure).set_happy(false)
	for building in level.buildings:
		if building.change_id() != id:
			continue
		var p: Vector2 = BUILDING_POS[building.id]
		var colors: Array[Color] = [Color(1.0, 0.3, 0.3), Color(0.4, 1.0, 0.5), Color(1.0, 0.9, 0.4)]
		for i in 3:
			_burst(Vector3(p.x + (i - 1) * 9.0, 14.0 + i * 4.0, p.y), colors[i], 14.0, 140)
		_burst(Vector3(p.x, 1.0, p.y), Color(0.8, 0.7, 0.5), 9.0, 120)


## What the bike is on at this spot. Highest priority zone wins.
func surface_at(pos: Vector3) -> StringName:
	var best := GRASS
	var best_pri := 0
	for z in _zones:
		if z.pri <= best_pri:
			continue
		if z.change != &"" and not GameState.has_change(z.change):
			continue
		if z.contains(pos.x, pos.z):
			best = z.type
			best_pri = z.pri
	return best


## Every strip of road and mud, for the map.
func map_zones() -> Array[Zone]:
	return _zones


func ring_position(id: StringName) -> Vector3:
	var p: Vector2 = RING_POS.get(id, Vector2.ZERO)
	return Vector3(p.x, 0, p.y)


# --- Ground, roads, surfaces ---------------------------------------------------

func _build_ground() -> void:
	var size := Vector3(MAX_X - MIN_X + 60.0, 2.0, MAX_Z - MIN_Z + 60.0)
	var center := Vector3((MIN_X + MAX_X) * 0.5, -1.0, (MIN_Z + MAX_Z) * 0.5)
	_box(center, size, _grass)
	# A hedge all round, with a tall unseen wall so nothing leaves the map.
	var w := MAX_X - MIN_X
	var d := MAX_Z - MIN_Z
	_edge(Vector3(center.x, 0, MIN_Z - 3.0), Vector3(w + 12.0, 3.0, 6.0))
	_edge(Vector3(center.x, 0, MAX_Z + 3.0), Vector3(w + 12.0, 3.0, 6.0))
	_edge(Vector3(MIN_X - 3.0, 0, center.z), Vector3(6.0, 3.0, d + 12.0))
	_edge(Vector3(MAX_X + 3.0, 0, center.z), Vector3(6.0, 3.0, d + 12.0))


func _edge(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, 60.0, size.z)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 30.0
	body.add_child(col)
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position.y = size.y * 0.5
	mi.material_override = _mat(Color(0.3, 0.36, 0.14))
	body.add_child(mi)
	add_child(body)


func _build_roads() -> void:
	# Harvest Town: Main Street, Centre Avenue, and a lane round the outside.
	_road(Vector2(-336, 0), Vector2(-130, 0), 12.0)
	_road(Vector2(-230, -174), Vector2(-230, 174), 12.0)
	_road(Vector2(-330, -162), Vector2(-330, 162), 10.0)
	_road(Vector2(-130, -162), Vector2(-130, 162), 10.0)
	_road(Vector2(-330, -110), Vector2(-130, -110), 10.0)
	_road(Vector2(-330, 110), Vector2(-130, 110), 10.0)
	# The country road to your town, over the covered bridge.
	var country: Array[Vector2] = [Vector2(-130, 0), Vector2(-75, 0), Vector2(-25, -45), Vector2(85, -45),
			Vector2(135, 0), Vector2(210, 0)]
	for i in country.size() - 1:
		_road(country[i], country[i + 1], 11.0, ROAD, _dirt_mat)
	# The back way: a dirt track from the pumpkin patch, through the ford.
	var track: Array[Vector2] = [Vector2(-130, 110), Vector2(-50, 138), Vector2(30, 120), Vector2(120, 96), Vector2(210, 70)]
	for i in track.size() - 1:
		_road(track[i], track[i + 1], 8.0, ROAD, _dirt_mat)
	_road(Vector2(-18, 133), Vector2(8, 125), 8.0, MUD, _mud_mat, 0.0)
	_hump(Vector2(80, 106.7), (Vector2(120, 96) - Vector2(30, 120)).normalized(), 8.0, 9.0, 1.8)
	_hump(Vector2(30, -45), Vector2(1, 0), 9.0, 10.0, 1.4)  # the bridge is humped: a little jump
	# Your town: a big loop, a street down the middle, and an avenue across
	# its east half. The west half is the green.
	_road(Vector2(210, -150), Vector2(450, -150), 12.0, ROAD, _dirt_mat)
	_road(Vector2(450, -150), Vector2(450, 150), 12.0, ROAD, _dirt_mat)
	_road(Vector2(450, 150), Vector2(210, 150), 12.0, ROAD, _dirt_mat)
	_road(Vector2(210, 150), Vector2(210, -150), 12.0, ROAD, _dirt_mat)
	_road(Vector2(330, -150), Vector2(330, 150), 12.0, ROAD, _dirt_mat)
	_road(Vector2(330, 0), Vector2(450, 0), 12.0, ROAD, _dirt_mat)


## A strip of surface from a to b. `extend` lengthens both ends so corners
## and junctions join up (negative: by half the width).
func _road(a: Vector2, b: Vector2, width: float, type: StringName = ROAD, mat: Material = null,
		extend: float = -1.0, pri: int = 0) -> void:
	var d := b - a
	var u := d.normalized()
	var z := Zone.new()
	z.cx = (a.x + b.x) * 0.5
	z.cz = (a.y + b.y) * 0.5
	z.c = u.x
	z.s = u.y
	z.hx = d.length() * 0.5 + (width * 0.5 if extend < 0.0 else extend)
	z.hz = width * 0.5
	z.type = type
	z.pri = pri if pri > 0 else (2 if type == MUD else 1)
	_zones.append(z)
	_clear.append(z)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(z.hx * 2.0, 0.04, z.hz * 2.0)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = Vector3(z.cx, 0.03 + 0.02 * z.pri - (0.008 if mat == _dirt_mat else 0.0), z.cz)
	mi.rotation.y = -atan2(u.y, u.x)
	mi.material_override = mat if mat != null else (_mud_mat if type == MUD else _road_mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Keep building rows and trees off an area.
func _keep_clear(center: Vector2, half: Vector2) -> void:
	var z := Zone.new()
	z.cx = center.x
	z.cz = center.y
	z.hx = half.x
	z.hz = half.y
	_clear.append(z)


func _is_free(center: Vector2, half: Vector2) -> bool:
	if center.x - half.x < MIN_X + 2.0 or center.x + half.x > MAX_X - 2.0:
		return false
	if center.y - half.y < MIN_Z + 2.0 or center.y + half.y > MAX_Z - 2.0:
		return false
	for z in _clear:
		if _overlaps(z, center, half):
			return false
	return true


## Oriented rectangle against an axis-aligned one (separating axes).
func _overlaps(z: Zone, center: Vector2, half: Vector2) -> bool:
	var d := Vector2(z.cx, z.cz) - center
	var u := Vector2(z.c, z.s)
	var v := Vector2(-z.s, z.c)
	if absf(d.x) > half.x + absf(u.x) * z.hx + absf(v.x) * z.hz:
		return false
	if absf(d.y) > half.y + absf(u.y) * z.hx + absf(v.y) * z.hz:
		return false
	if absf(d.dot(u)) > z.hx + absf(u.x) * half.x + absf(u.y) * half.y:
		return false
	if absf(d.dot(v)) > z.hz + absf(v.x) * half.x + absf(v.y) * half.y:
		return false
	return true


## A ramp whose low edge is flush with the ground at `start`, rising along `dir`.
func _ramp(start: Vector2, dir: Vector2, run: float, width: float, rise: float, mat: Material) -> void:
	var slope := sqrt(run * run + rise * rise)
	var thick := rise + 1.0
	var body := StaticBody3D.new()
	body.position = Vector3(start.x, 0, start.y)
	body.rotation = Vector3(atan2(rise, run), atan2(-dir.x, -dir.y), 0)
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, thick, slope)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(0, -thick * 0.5, -slope * 0.5)
	body.add_child(col)
	var mesh := BoxMesh.new()
	mesh.size = shape.size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = col.position
	mi.material_override = mat
	body.add_child(mi)
	add_child(body)


## A hump to jump: up one side, down the other, from either direction.
func _hump(center: Vector2, dir: Vector2, run: float, width: float, rise: float) -> void:
	_ramp(center - dir * run, dir, run, width, rise, _dirt_mat)
	_ramp(center + dir * run, -dir, run, width, rise, _dirt_mat)


# --- The creek and the covered bridge ---------------------------------------------

func _build_creek() -> void:
	# Shallow enough to splash through anywhere, but slow and slippery; the
	# bridge and the ford are the easy ways over.
	var water := _mat(Color(0.25, 0.45, 0.6))
	water.roughness = 0.1
	_box(Vector3(CREEK_X, 0.05, 0), Vector3(9.0, 0.06, MAX_Z - MIN_Z), water, self, false)
	for span: Vector2 in [Vector2(MIN_Z, -52), Vector2(-38, 114), Vector2(126, MAX_Z)]:
		var z := Zone.new()
		z.cx = CREEK_X
		z.cz = (span.x + span.y) * 0.5
		z.hx = 5.5
		z.hz = (span.y - span.x) * 0.5
		z.type = MUD
		z.pri = 2
		_zones.append(z)
	_keep_clear(Vector2(CREEK_X, 0), Vector2(9, MAX_Z))
	# The covered bridge: red, with a roof to drive under.
	var red := _mat(Color(0.62, 0.17, 0.13))
	for sgn: float in [-1.0, 1.0]:
		_box(Vector3(CREEK_X, 2.6, -45 + sgn * 5.6), Vector3(20.0, 2.6, 0.5), red)
		_box(Vector3(CREEK_X, 0.65, -45 + sgn * 5.6), Vector3(20.0, 1.3, 0.5), red)
		for dx: float in [-9.6, 9.6]:
			_box(Vector3(CREEK_X + dx, 2.4, -45 + sgn * 5.6), Vector3(0.7, 4.8, 0.7), _white)
	_roofs.append(Transform3D(Basis(Vector3.UP, PI * 0.5).scaled_local(Vector3(13.0, 3.0, 21.0)), Vector3(CREEK_X, 6.3, -45)))
	_roof_colors.append(Color(0.3, 0.26, 0.24))
	_box(Vector3(CREEK_X, 4.7, -45), Vector3(20.6, 0.3, 12.2), _wood, self, false)
	# Stepping stones at the ford.
	for i in 5:
		_rocks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.2, 0.35, 1.2)), Vector3(CREEK_X - 4.0 + i * 2.0, 0.1, 127.5 + (i % 2) * 0.8)))


# --- Harvest Town ------------------------------------------------------------------

func _build_harvest_town() -> void:
	# The square, with a great maple in the middle to drive round.
	_road(Vector2(-250, 0), Vector2(-210, 0), 40.0, ROAD, null, 0.0)
	_keep_clear(Vector2(-230, 0), Vector2(24, 24))
	_solid_cylinder(Vector3(-230, 0, 0), 2.2, 6.0)
	_mesh(_cylinder(0.9, 1.3, 5.0), Vector3(-230, 2.5, 0), _wood)
	for i in 5:
		var off := Vector3(cos(i * 1.3) * 2.6, 7.0 + (i % 3) * 1.6, sin(i * 1.3) * 2.6)
		_crowns.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (4.2 - (i % 3) * 0.5)), Vector3(-230, 0, 0) + off))
		_crown_colors.append(LEAF[i % 3])
	_box(Vector3(-230, 0.35, 0), Vector3(7.5, 0.7, 7.5), _stone, self, false)
	for bench: Vector2 in [Vector2(-9, 0), Vector2(9, 0), Vector2(0, -9), Vector2(0, 9)]:
		_box(Vector3(-230 + bench.x, 0.5, bench.y), Vector3(2.6 if bench.x == 0.0 else 0.8, 0.5, 0.8 if bench.x == 0.0 else 2.6), _wood)

	# Named places round the square and along Main Street.
	_building(Vector2(-262, -32), Vector2(18, 13), 7.0, Color(0.72, 0.3, 0.22), "General Store", Vector2(1, 0))
	_building(Vector2(-198, -32), Vector2(16, 13), 6.5, Color(0.86, 0.78, 0.6), "Bakery", Vector2(-1, 0))
	_building(Vector2(-262, 32), Vector2(16, 13), 6.5, Color(0.45, 0.55, 0.62), "Diner", Vector2(1, 0))
	_building(Vector2(-198, 34), Vector2(18, 16), 8.0, Color(0.75, 0.2, 0.16), "School", Vector2(-1, 0))
	_awning(Vector2(-253, -32), Vector2(1, 0), 10.0, Color(0.2, 0.4, 0.3))
	_awning(Vector2(-206, -32), Vector2(-1, 0), 10.0, Color(0.8, 0.45, 0.4))
	_awning(Vector2(-254, 32), Vector2(1, 0), 10.0, Color(0.75, 0.2, 0.2))
	for z: float in [-37.0, -27.0]:
		_mesh(_cylinder(0.7, 0.7, 1.4), Vector3(-251.5, 0.7, z), _wood)
	# School bell tower.
	_box(Vector3(-198, 10.0, 34), Vector3(4.0, 5.0, 4.0), _white, self, false)
	_mesh(_cylinder(0.0, 3.4, 3.4), Vector3(-198, 14.2, 34), _mat(Color(0.3, 0.26, 0.24)))
	# The white church, with a steeple tall enough to steer by.
	_building(Vector2(-292, -34), Vector2(16, 24), 10.0, Color(0.93, 0.91, 0.85), "Church", Vector2(0, 1))
	_box(Vector3(-292, 11.0, -26), Vector3(6.0, 22.0, 6.0), _white, self, false)
	_mesh(_cylinder(0.0, 4.4, 10.0), Vector3(-292, 27.0, -26), _mat(Color(0.3, 0.26, 0.24)))
	# The way out to your town, signposted.
	_signpost(Vector2(-100, 9.5), "To My Town", "Harvest Town")
	_signpost(Vector2(150, 9.5), "My Town", "To Harvest Town")
	_arch(Vector2(-118, 0), "Harvest Town")


## A wooden signpost by a road that runs east-west: drivers heading east
## read `going_east`, drivers heading west read `going_west`.
func _signpost(at: Vector2, going_east: String, going_west: String) -> void:
	_box(Vector3(at.x, 1.4, at.y), Vector3(0.3, 2.8, 0.3), _wood)
	_box(Vector3(at.x, 2.9, at.y), Vector3(0.2, 1.2, 5.6), _mat(Color(0.86, 0.74, 0.5)), self, false)
	for sgn: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = going_east if sgn < 0.0 else going_west
		label.font_size = 72
		label.pixel_size = 0.011
		label.outline_size = 0
		label.modulate = Color(0.25, 0.15, 0.08)
		label.position = Vector3(at.x + sgn * 0.12, 2.9, at.y)
		label.rotation.y = sgn * PI * 0.5
		add_child(label)


## A welcome arch over the road (which runs east-west here).
func _arch(at: Vector2, words: String) -> void:
	for sgn: float in [-1.0, 1.0]:
		_box(Vector3(at.x, 3.0, at.y + sgn * 7.0), Vector3(0.6, 6.0, 0.6), _wood)
	_box(Vector3(at.x, 6.4, at.y), Vector3(0.5, 1.6, 15.0), _mat(Color(0.86, 0.74, 0.5)), self, false)
	for sgn: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = words
		label.font_size = 96
		label.pixel_size = 0.014
		label.outline_size = 0
		label.modulate = Color(0.45, 0.14, 0.08)
		label.position = Vector3(at.x + sgn * 0.3, 6.4, at.y)
		label.rotation.y = sgn * PI * 0.5
		add_child(label)


## A house: walls, a stone footing, a pitched roof, a chimney, windows and a
## door. `face` is the side its door is on (Vector2.ZERO for none); a
## `label` makes it a named place with a sign over the door.
func _building(center: Vector2, size: Vector2, height: float, color: Color, label: String = "",
		face: Vector2 = Vector2.ZERO, roof: Color = Color(0, 0, 0, 0)) -> void:
	_box(Vector3(center.x, height * 0.5, center.y), Vector3(size.x, height, size.y), _mat(color))
	_plinths.append(Transform3D(Basis.IDENTITY.scaled(Vector3(size.x + 0.5, 0.7, size.y + 0.5)), Vector3(center.x, 0.35, center.y)))
	if roof.a == 0.0:
		var tiles: Array[Color] = [Color(0.36, 0.2, 0.15), Color(0.3, 0.26, 0.24), Color(0.45, 0.24, 0.16), Color(0.26, 0.3, 0.28)]
		roof = tiles[_rng.randi() % tiles.size()]
	_pitched_roof(center, size, height, color, roof)
	_add_windows(center, size * 0.5, height)
	_keep_clear(center, size * 0.5 + Vector2(1, 1))
	if label != "":
		landmarks.append({"name": label, "center": center, "size": size, "color": color, "change": &""})
	if face == Vector2.ZERO:
		return
	var reach := size.x * 0.5 if absf(face.x) > 0.5 else size.y * 0.5
	var front := center + face * (reach + 0.08)
	var turn := Basis(Vector3.UP, atan2(face.x, face.y))
	_doors.append(Transform3D(turn, Vector3(front.x, 1.25, front.y)))
	if label == "":
		return
	var board := Label3D.new()
	board.text = label
	board.font_size = 96
	board.pixel_size = 0.013
	board.outline_size = 24
	board.modulate = Color(1.0, 0.95, 0.8)
	board.position = Vector3(front.x + face.x * 0.3, minf(height - 1.2, 4.6), front.y + face.y * 0.3)
	board.rotation.y = atan2(face.x, face.y)
	add_child(board)


## A roof with its ridge along the building's long side, a gable in the wall
## colour under it, and a chimney.
func _pitched_roof(center: Vector2, size: Vector2, height: float, color: Color, roof: Color) -> void:
	var along_x := size.x >= size.y
	var span := size.y if along_x else size.x
	var length := size.x if along_x else size.y
	var rise := clampf(span * 0.42, 2.2, 6.5)
	var place := Transform3D(Basis(Vector3.UP, PI * 0.5 if along_x else 0.0), Vector3(center.x, height, center.y))
	_gables.append(place * Transform3D(Basis.IDENTITY.scaled(Vector3(span, rise, length - 0.05)), Vector3(0, rise * 0.5, 0)))
	_gable_colors.append(color)
	_roofs.append(place * Transform3D(Basis.IDENTITY.scaled(Vector3(span + 1.8, rise + 0.75, length + 1.4)), Vector3(0, rise * 0.5 + 0.3, 0)))
	_roof_colors.append(roof)
	var at := Vector3(span * 0.22 * (1.0 if _rng.randf() > 0.5 else -1.0), rise * 0.75, length * _rng.randf_range(-0.3, 0.3))
	var tall := rise * 0.7 + 1.0
	_chimneys.append(place * Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, tall, 1.0)), at))
	_chimney_tops.append(place * (at + Vector3(0, tall * 0.5 + 0.2, 0)))


func _add_windows(center: Vector2, half: Vector2, height: float) -> void:
	var rows: Array[float] = [2.0]
	if height > 6.5:
		rows.append(5.0)
	for side in 4:
		var normal := Vector2(1, 0).rotated(side * PI * 0.5).round()
		var along := Vector2(-normal.y, normal.x)
		var reach := half.x if absf(normal.x) > 0.5 else half.y
		var length := (half.y if absf(normal.x) > 0.5 else half.x) * 2.0
		var count := int(length / 3.6)
		for i in count:
			for y in rows:
				var p := center + normal * (reach + 0.04) + along * ((i - (count - 1) * 0.5) * 3.6)
				var turn := Basis(Vector3.UP, atan2(normal.x, normal.y))
				_windows.append(Transform3D(turn, Vector3(p.x, y, p.y)))


## A striped awning over a shop front.
func _awning(front: Vector2, face: Vector2, width: float, color: Color) -> void:
	var yaw := atan2(face.x, face.y)
	for i in int(width / 1.0):
		var across := (i - (int(width / 1.0) - 1) * 0.5) * 1.0
		var p := front + face * 1.0 + Vector2(-face.y, face.x) * across
		var strip := _box(Vector3(p.x, 3.5, p.y), Vector3(1.0, 0.16, 2.2), _mat(color if i % 2 == 0 else Color(0.93, 0.9, 0.82)), self, false, yaw)
		strip.rotation.x = 0.35


func _build_rows() -> void:
	# Houses along both sides of the town's streets, skipping anywhere that
	# is already spoken for (roads, rings, farms, shops).
	var streets: Array = [
		[Vector2(-324, 0), Vector2(-136, 0), 6.0],
		[Vector2(-230, -104), Vector2(-230, 104), 6.0],
		[Vector2(-324, -110), Vector2(-136, -110), 5.0],
		[Vector2(-324, 110), Vector2(-136, 110), 5.0],
		[Vector2(-330, -104), Vector2(-330, 104), 5.0],
		[Vector2(-130, -104), Vector2(-130, 104), 5.0],
	]
	for street: Array in streets:
		var from: Vector2 = street[0]
		var to: Vector2 = street[1]
		var along := (to - from).normalized()
		var side := Vector2(-along.y, along.x)
		_row(from, to, side, street[2])
		_row(from, to, -side, street[2])


func _row(from: Vector2, to: Vector2, side: Vector2, road_half: float) -> void:
	# Painted clapboard, brick and barn red.
	var palette: Array[Color] = [Color(0.9, 0.86, 0.74), Color(0.78, 0.6, 0.4), Color(0.66, 0.28, 0.2),
			Color(0.6, 0.66, 0.6), Color(0.86, 0.72, 0.42), Color(0.5, 0.58, 0.68), Color(0.82, 0.8, 0.76)]
	var along := (to - from).normalized()
	var total := from.distance_to(to)
	var t := 0.0
	while t < total - 8.0:
		var width := _rng.randf_range(9.0, 14.0)
		var depth := _rng.randf_range(9.0, 12.0)
		var height := _rng.randf_range(4.5, 7.5)
		var center := from + along * (t + width * 0.5) + side * (road_half + 4.0 + depth * 0.5)
		var size := Vector2(width, depth) if absf(along.x) > 0.5 else Vector2(depth, width)
		if _is_free(center, size * 0.5 + Vector2(1.5, 1.5)):
			_building(center, size, height, palette[_rng.randi() % palette.size()], "", -side)
		t += width + _rng.randf_range(5.0, 12.0)


# --- The farms round Harvest Town ----------------------------------------------------

func _build_farms() -> void:
	# Woodcutter, north-west: a cabin in the woods, logs stacked everywhere.
	_building(Vector2(-354, -182), Vector2(12, 10), 4.5, Color(0.5, 0.33, 0.2), "Woodcutter", Vector2(1, 0), Color(0.26, 0.3, 0.28))
	for stack: Vector2 in [Vector2(-318, -176), Vector2(-342, -150), Vector2(-318, -134), Vector2(-345, -128)]:
		_log_stack(stack, _rng.randf() * PI)
	_keep_clear(Vector2(-330, -160), Vector2(26, 34))
	_mesh(_cylinder(1.0, 1.1, 0.8), Vector3(-338, 0.4, -160), _wood)  # chopping block

	# Stonemason, north: a quarry of grey rock.
	for i in 26:
		var ang := PI + (float(i) / 25.0) * PI
		var reach := _rng.randf_range(20.0, 27.0)
		var p := Vector2(-230, -182) + Vector2(cos(ang), sin(ang) * 0.8) * reach
		p.y = maxf(p.y, MIN_Z + 4.0)
		var s := _rng.randf_range(2.5, 6.0)
		_rocks.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.7, 1.5), s)), Vector3(p.x, s * 0.3, p.y)))
		_solid_cylinder(Vector3(p.x, 0, p.y), s * 0.45, 4.0)
	for block: Vector2 in [Vector2(-242, -170), Vector2(-218, -168), Vector2(-216, -186)]:
		_box(Vector3(block.x, 0.6, block.y), Vector3(2.4, 1.2, 1.6), _mat(Color(0.7, 0.7, 0.72)), self, true, _rng.randf())
	_keep_clear(Vector2(-230, -180), Vector2(32, 30))
	landmarks.append({"name": "Quarry", "center": Vector2(-230, -196), "size": Vector2(44, 14), "color": Color(0.6, 0.6, 0.62), "change": &""})

	# Apple Grower, north-east: a cottage in an orchard.
	_building(Vector2(-106, -184), Vector2(12, 10), 4.5, Color(0.9, 0.84, 0.7), "Apple Grower", Vector2(-1, 0), Color(0.45, 0.24, 0.16))
	for gx in 5:
		for gz in 4:
			var p := Vector2(-106 + gx * 13.0, -160 + gz * 13.0)
			if gx == 0 and gz < 1:
				continue
			_apple_tree(p)
	for gx in 3:
		for gz in 2:
			_apple_tree(Vector2(-176 + gx * 13.0, -186 + gz * 13.0))
	_keep_clear(Vector2(-130, -160), Vector2(22, 30))
	_keep_clear(Vector2(-80, -150), Vector2(40, 40))

	# Hay Farmer, south-west: a big red barn, a field of bales, a paddock.
	_box(Vector3(-356, 5.0, 180), Vector3(14.0, 10.0, 18.0), _mat(Color(0.66, 0.16, 0.12)))
	_roofs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(15.6, 5.5, 19.4)), Vector3(-356, 12.7, 180)))
	_roof_colors.append(Color(0.3, 0.26, 0.24))
	_gables.append(Transform3D(Basis.IDENTITY.scaled(Vector3(14.0, 5.0, 17.95)), Vector3(-356, 12.5, 180)))
	_gable_colors.append(Color(0.66, 0.16, 0.12))
	_box(Vector3(-348.9, 2.4, 180), Vector3(0.2, 4.8, 5.0), _white, self, false)
	_mesh(_cylinder(2.6, 2.6, 11.0), Vector3(-366, 5.5, 164), _mat(Color(0.72, 0.72, 0.7)))
	_mesh(_cylinder(0.0, 3.0, 2.6), Vector3(-366, 12.3, 164), _mat(Color(0.5, 0.12, 0.1)))
	_solid_cylinder(Vector3(-366, 0, 164), 2.6, 6.0)
	landmarks.append({"name": "Hay Farm", "center": Vector2(-356, 180), "size": Vector2(14, 18), "color": Color(0.66, 0.16, 0.12), "change": &""})
	for i in 16:
		var p := Vector2(_rng.randf_range(-372, -338), _rng.randf_range(118, 156))
		_bales.append(Transform3D(Basis(Vector3.UP, _rng.randf() * PI), Vector3(p.x, 1.1, p.y)))
		_solid_cylinder(Vector3(p.x, 0, p.y), 1.2, 2.2)
	_keep_clear(Vector2(-354, 160), Vector2(22, 46))
	_fence_box(PADDOCK_CENTER, PADDOCK_HALF)
	_keep_clear(PADDOCK_CENTER, PADDOCK_HALF + Vector2(3, 3))
	# His wagon: tipped over on its broken wheel until it is mended.
	var wagon := WorldChangeObject.new()
	wagon.change_id = &"helped_farmer"
	wagon.mode = WorldChangeObject.Mode.LOWER
	wagon.raised_degrees = 16.0
	wagon.position = Vector3(-318, 0.9, 176)
	add_child(wagon)
	_box(Vector3(0, 0.3, 0), Vector3(4.4, 0.5, 2.2), _wood, wagon, false)
	_box(Vector3(0, 1.1, 0), Vector3(3.8, 1.2, 1.8), _mat(Color(0.9, 0.76, 0.3)), wagon, false)
	for wx: float in [-1.5, 1.5]:
		for wz: float in [-1.2, 1.2]:
			if wx > 0.0 and wz > 0.0:
				continue  # the missing wheel
			_wheel(Vector3(wx, -0.1, wz), wagon)
	var mended := WorldChangeObject.new()
	mended.change_id = &"helped_farmer"
	mended.position = wagon.position
	add_child(mended)
	_wheel(Vector3(1.5, -0.1, 1.2), mended)

	# Corn Farmer, south: tall corn either side of the avenue.
	_field(Vector2(-262, 162), Vector2(26, 34), _corn, 2.2, 2.6)
	_field(Vector2(-200, 164), Vector2(24, 32), _corn, 2.2, 2.6)
	_building(Vector2(-162, 192), Vector2(11, 9), 4.5, Color(0.86, 0.72, 0.42), "Corn Farmer", Vector2(-1, 0))
	_keep_clear(Vector2(-230, 168), Vector2(66, 40))
	landmarks.append({"name": "Corn", "center": Vector2(-262, 162), "size": Vector2(52, 68), "color": Color(0.72, 0.66, 0.2), "change": &""})
	landmarks.append({"name": "Corn", "center": Vector2(-200, 164), "size": Vector2(48, 64), "color": Color(0.72, 0.66, 0.2), "change": &""})
	# Crows in the corn, until there is a scarecrow.
	var crows := WorldChangeObject.new()
	crows.change_id = &"helped_corn_farmer"
	crows.mode = WorldChangeObject.Mode.DISAPPEAR
	add_child(crows)
	for i in 9:
		var p := Vector2(_rng.randf_range(-290, -175), _rng.randf_range(140, 192))
		if absf(p.x + 230.0) < 12.0:
			p.x -= 26.0
		_box(Vector3(p.x, 3.1, p.y), Vector3(0.9, 0.5, 0.4), _dark, crows, false, _rng.randf() * PI)
		_box(Vector3(p.x, 3.4, p.y), Vector3(0.3, 0.3, 0.3), _dark, crows, false)
	var guard := WorldChangeObject.new()
	guard.change_id = &"helped_corn_farmer"
	guard.position = Vector3(-246, 0, 150)
	add_child(guard)
	_scarecrow(guard)

	# Pumpkin Grower, south-east: a cottage and a wide pumpkin patch.
	_building(Vector2(-106, 190), Vector2(12, 10), 4.5, Color(0.6, 0.66, 0.6), "Pumpkin Grower", Vector2(-1, 0), Color(0.45, 0.24, 0.16))
	_field(Vector2(-84, 150), Vector2(34, 26), _pumpkins, 4.2, 0.0)
	_keep_clear(Vector2(-90, 160), Vector2(46, 44))
	landmarks.append({"name": "Pumpkins", "center": Vector2(-84, 150), "size": Vector2(68, 52), "color": Color(0.85, 0.5, 0.15), "change": &""})

	# The Apple Grower's cat: up the tree until there is milk.
	var cat := Art.animal(&"cat_ginger")
	if cat != null:
		var up := WorldChangeObject.new()
		up.change_id = &"helped_apple_grower"
		up.mode = WorldChangeObject.Mode.DISAPPEAR
		add_child(up)
		_picture(cat, Vector3(-117, 5.4, -160), 1.0, up)
		var down := WorldChangeObject.new()
		down.change_id = &"helped_apple_grower"
		add_child(down)
		_picture(cat, Vector3(-119, 0.0, -172), 1.0, down)
	_apple_tree(Vector2(-117, -160))


## A row-planted field: `list` gets one transform per plant. `tall` > 0
## makes each plant that high (corn); 0 leaves them unit-sized (pumpkins).
func _field(center: Vector2, half: Vector2, list: Array[Transform3D], spacing: float, tall: float) -> void:
	var x := center.x - half.x
	while x <= center.x + half.x:
		var z := center.y - half.y
		while z <= center.y + half.y:
			var p := Vector2(x, z) + Vector2(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.4, 0.4))
			var on_road := false
			for zone in _zones:
				if zone.contains(p.x, p.y, 2.0):
					on_road = true
					break
			var near_ring := false
			for id: StringName in RING_POS:
				if p.distance_to(RING_POS[id]) < 9.0:
					near_ring = true
					break
			if not on_road and not near_ring:
				if tall > 0.0:
					var h := tall * _rng.randf_range(0.85, 1.15)
					list.append(Transform3D(Basis(Vector3.UP, _rng.randf() * PI).scaled(Vector3(1, h, 1)), Vector3(p.x, h * 0.5, p.y)))
				else:
					var s := _rng.randf_range(0.7, 1.4)
					list.append(Transform3D(Basis(Vector3.UP, _rng.randf() * PI).scaled(Vector3(s, s * 0.75, s)), Vector3(p.x, s * 0.3, p.y)))
			z += spacing
		x += spacing


func _apple_tree(p: Vector2) -> void:
	var at := Vector3(p.x, 0, p.y)
	_trunks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.1, 1.2, 1.1)), at + Vector3(0, 1.2, 0)))
	_crowns.append(Transform3D(Basis.IDENTITY.scaled(Vector3(3.6, 3.0, 3.6)), at + Vector3(0, 4.0, 0)))
	_crown_colors.append(Color(0.36, 0.5, 0.16))
	for i in 7:
		var ang := _rng.randf() * TAU
		var up := _rng.randf_range(-0.9, 1.0)
		var r := sqrt(maxf(1.0 - up * up * 0.5, 0.1)) * 3.5
		_apples.append(Transform3D(Basis.IDENTITY, at + Vector3(cos(ang) * r, 4.0 + up * 2.2, sin(ang) * r)))
	_solid_cylinder(at, 0.5, 4.0)
	_keep_clear(p, Vector2(3.5, 3.5))


## A stack of logs lying along `yaw`.
func _log_stack(at: Vector2, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	for row in 3:
		for i in 3 - row:
			var local := Vector3(0, 0.45 + row * 0.78, (i - (2 - row) * 0.5) * 0.9)
			_logs.append(Transform3D(turn * Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(at.x, 0, at.y) + turn * local))
	_solid_cylinder(Vector3(at.x, 0, at.y), 1.6, 2.4)
	_keep_clear(at, Vector2(3, 3))


## A post-and-rail fence round a rectangle.
func _fence_box(c: Vector2, h: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		for y: float in [0.55, 1.0]:
			_rails.append(Transform3D(Basis.IDENTITY.scaled(Vector3(h.x * 2.0, 1, 1)), Vector3(c.x, y, c.y + side * h.y)))
			_rails.append(Transform3D(Basis(Vector3.UP, PI * 0.5).scaled_local(Vector3(h.y * 2.0, 1, 1)), Vector3(c.x + side * h.x, y, c.y)))
	var n := int(h.x / 2.0)
	for i in range(-n, n + 1):
		for side: float in [-1.0, 1.0]:
			_posts.append(Transform3D(Basis.IDENTITY, Vector3(c.x + i * (h.x / n), 0.6, c.y + side * h.y)))
	n = int(h.y / 2.0)
	for i in range(-n + 1, n):
		for side: float in [-1.0, 1.0]:
			_posts.append(Transform3D(Basis.IDENTITY, Vector3(c.x + side * h.x, 0.6, c.y + i * (h.y / n))))


## A rail fence along a line (not solid: drive through the gaps or over it).
func _fence_line(a: Vector2, b: Vector2) -> void:
	var d := b - a
	var mid := (a + b) * 0.5
	var turn := Basis(Vector3.UP, -atan2(d.y, d.x))
	for y: float in [0.55, 1.0]:
		_rails.append(Transform3D(turn.scaled_local(Vector3(d.length(), 1, 1)), Vector3(mid.x, y, mid.y)))
	var n := maxi(int(d.length() / 3.0), 1)
	for i in n + 1:
		var p := a + d * (float(i) / n)
		_posts.append(Transform3D(Basis.IDENTITY, Vector3(p.x, 0.6, p.y)))


func _wheel(at: Vector3, parent: Node3D) -> void:
	var mesh := _cylinder(0.75, 0.75, 0.22)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.rotation.x = PI * 0.5
	mi.material_override = _mat(Color(0.3, 0.2, 0.12))
	parent.add_child(mi)


## A scarecrow of sticks and sacking, built round the parent's origin.
func _scarecrow(parent: Node3D) -> void:
	_box(Vector3(0, 1.6, 0), Vector3(0.2, 3.2, 0.2), _wood, parent, false)
	_box(Vector3(0, 2.3, 0), Vector3(2.6, 0.18, 0.18), _wood, parent, false)
	_box(Vector3(0, 2.0, 0), Vector3(1.0, 1.2, 0.5), _mat(Color(0.3, 0.4, 0.6)), parent, false)
	_box(Vector3(0, 3.0, 0), Vector3(0.7, 0.7, 0.7), _mat(Color(0.86, 0.74, 0.5)), parent, false)
	var hat := MeshInstance3D.new()
	hat.mesh = _cylinder(0.0, 0.8, 0.7)
	hat.position = Vector3(0, 3.7, 0)
	hat.material_override = _mat(Color(0.75, 0.6, 0.25))
	parent.add_child(hat)


## A flat picture standing up, turning to face the camera.
func _picture(texture: Texture2D, at: Vector3, height: float, parent: Node3D) -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture = texture
	sprite.pixel_size = height / texture.get_height()
	sprite.offset = Vector2(0, texture.get_height() * 0.5)
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.shaded = false
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.position = at
	parent.add_child(sprite)
	return sprite


# --- Your town -----------------------------------------------------------------------

func _build_my_town() -> void:
	_keep_clear(Vector2(352, 0), Vector2(164, 216))
	_arch(Vector2(186, 0), "My Town")
	# The camp you start with: a tent, a campfire with a pot of stew on it.
	var canvas := _mat(Color(0.86, 0.78, 0.55))
	var tent := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(5.0, 3.2, 6.0)
	tent.mesh = prism
	tent.position = Vector3(232, 1.6, 16)
	tent.material_override = canvas
	add_child(tent)
	_solid_cylinder(Vector3(232, 0, 16), 2.6, 3.0)
	_box(Vector3(232, 1.0, 12.95), Vector3(1.4, 2.0, 0.1), _dark, self, false)
	for i in 6:
		var ang := i * TAU / 6.0
		_rocks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.6, 0.4, 0.6)), Vector3(226 + cos(ang) * 1.2, 0.15, sin(ang) * 1.2)))
	_box(Vector3(226, 0.3, 0), Vector3(1.2, 0.3, 0.3), _wood, self, false, 0.6)
	_box(Vector3(226, 0.3, 0), Vector3(1.2, 0.3, 0.3), _wood, self, false, -0.6)
	_box(Vector3(226, 0.55, 0), Vector3(0.5, 0.5, 0.5), _mat(Color(1.0, 0.55, 0.1), 2.0), self, false, 0.4)
	_log_stack(Vector2(240, 20), 0.3)
	landmarks.append({"name": "Camp", "center": Vector2(232, 16), "size": Vector2(6, 6), "color": Color(0.86, 0.78, 0.55), "change": &""})

	if level == null:
		return
	for building in level.buildings:
		_build_plot(building)
		var home := WorldChangeObject.new()
		home.change_id = building.change_id()
		home.rise_from = -14.0
		var at: Vector2 = BUILDING_POS[building.id]
		home.position = Vector3(at.x, 0, at.y)
		var face: Vector2 = BUILDING_FACE[building.id]
		var front: Vector2 = MODEL_FRONT.get(building.id, Vector2(0, 1))
		if building.id != &"festival":
			home.rotation.y = atan2(face.x, face.y) - atan2(front.x, front.y)
		add_child(home)
		match building.id:
			&"workshop":
				_make_workshop(home)
			&"barn":
				_make_barn(home)
			&"cider_mill":
				_make_cider_mill(home)
			&"well":
				_make_well(home)
			&"market":
				_make_market(home)
			&"coop":
				_make_coop(home)
			&"pancake_house":
				_make_shop(home, Color(0.93, 0.86, 0.7), Color(0.75, 0.25, 0.2), Color(0.85, 0.3, 0.25), Color(0.8, 0.55, 0.25))
			&"weaver":
				_make_shop(home, Color(0.5, 0.62, 0.8), Color(0.3, 0.26, 0.24), Color(0.3, 0.4, 0.7), Color(0.93, 0.91, 0.86))
			&"bakery":
				_make_shop(home, Color(0.92, 0.68, 0.7), Color(0.45, 0.24, 0.16), Color(0.9, 0.5, 0.6), Color(0.95, 0.7, 0.3))
				_box(Vector3(5.0, 8.5, -2.0), Vector3(1.6, 5.0, 1.6), _mat(Color(0.52, 0.26, 0.2)), home, false)
			&"school":
				_make_school(home)
			&"flower_shop":
				_make_shop(home, Color(0.55, 0.75, 0.55), Color(0.26, 0.3, 0.28), Color(0.3, 0.6, 0.35), Color(0.97, 0.8, 0.15))
			&"festival":
				_make_festival(home)
		var size := Vector2(16, 12) if building.id != &"festival" else Vector2(40, 40)
		landmarks.append({"name": building.display_name, "center": at, "size": size, "color": building.color, "change": building.change_id()})
	# New neighbours: two houses and their people move in with each building.
	# [where, which way the door faces]
	var lots: Array = [
		[Vector2(250, -133), Vector2(0, -1)], [Vector2(350, -133), Vector2(0, -1)],
		[Vector2(313, -110), Vector2(1, 0)], [Vector2(380, -133), Vector2(0, -1)],
		[Vector2(347, -100), Vector2(-1, 0)], [Vector2(410, -133), Vector2(0, -1)],
		[Vector2(355, -17), Vector2(0, 1)], [Vector2(425, -17), Vector2(0, 1)],
		[Vector2(436, -133), Vector2(0, -1)], [Vector2(433, -95), Vector2(1, 0)],
		[Vector2(250, 133), Vector2(0, 1)], [Vector2(313, 110), Vector2(1, 0)],
		[Vector2(350, 133), Vector2(0, 1)], [Vector2(347, 100), Vector2(-1, 0)],
		[Vector2(380, 133), Vector2(0, 1)], [Vector2(360, 17), Vector2(0, -1)],
		[Vector2(410, 133), Vector2(0, 1)], [Vector2(436, 133), Vector2(0, 1)],
		[Vector2(433, -55), Vector2(1, 0)], [Vector2(347, -65), Vector2(-1, 0)],
		[Vector2(433, 55), Vector2(1, 0)], [Vector2(433, 95), Vector2(1, 0)],
		[Vector2(390, 17), Vector2(0, -1)], [Vector2(420, 17), Vector2(0, -1)],
	]
	var paint: Array[Color] = [Color(0.9, 0.86, 0.74), Color(0.66, 0.28, 0.2), Color(0.5, 0.58, 0.68), Color(0.86, 0.72, 0.42)]
	for i in level.buildings.size():
		var moved := WorldChangeObject.new()
		moved.change_id = level.buildings[i].change_id()
		moved.rise_from = -10.0
		add_child(moved)
		for k in 2:
			var lot: Array = lots[(i * 2 + k) % lots.size()]
			var spot: Vector2 = lot[0]
			var face: Vector2 = lot[1]
			_house(moved, spot, Vector2(10, 9), 4.6, paint[(i + k) % paint.size()], Color(0.36, 0.2, 0.15), face)
			var who := Art.townsfolk(StringName("tf_%02d" % (60 + i * 2 + k)), true)
			if who != null:
				var door := spot + face * 7.0
				_picture(who, Vector3(door.x, 0, door.y), 2.3, moved)


## The staked-out plot where a building will go: corner posts, a rope, and a
## board with its name. It goes when the building is built.
func _build_plot(building: BuildingData) -> void:
	var plot := WorldChangeObject.new()
	plot.change_id = building.change_id()
	plot.mode = WorldChangeObject.Mode.DISAPPEAR
	var at: Vector2 = BUILDING_POS[building.id]
	plot.position = Vector3(at.x, 0, at.y)
	add_child(plot)
	var half := Vector2(8, 6) if building.id != &"festival" else Vector2(14, 14)
	var face: Vector2 = BUILDING_FACE[building.id]
	if absf(face.x) > 0.5 and building.id != &"festival":
		half = Vector2(6, 8)
	var rope := _mat(Color(0.95, 0.9, 0.75))
	var flag := _mat(building.color)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_box(Vector3(corner.x * half.x, 0.8, corner.y * half.y), Vector3(0.25, 1.6, 0.25), _wood, plot, false)
		_box(Vector3(corner.x * half.x + 0.35, 1.45, corner.y * half.y), Vector3(0.6, 0.4, 0.06), flag, plot, false)
	for sgn: float in [-1.0, 1.0]:
		_box(Vector3(0, 1.0, sgn * half.y), Vector3(half.x * 2.0, 0.08, 0.08), rope, plot, false)
		_box(Vector3(sgn * half.x, 1.0, 0), Vector3(0.08, 0.08, half.y * 2.0), rope, plot, false)
	# The board, on the side facing the road.
	var front := face * ((half.x if absf(face.x) > 0.5 else half.y) + 0.6)
	if building.id == &"festival":
		front = Vector2(0, -10)
	_box(Vector3(front.x, 1.2, front.y), Vector3(0.25, 2.4, 0.25), _wood, plot, false)
	var yaw := atan2(face.x, face.y)
	_box(Vector3(front.x, 2.6, front.y), Vector3(5.0, 1.6, 0.2), _mat(Color(0.86, 0.74, 0.5)), plot, false, yaw)
	for sgn: float in [-1.0, 1.0]:
		var label := Label3D.new()
		label.text = "%s\nto be built here" % building.display_name
		label.font_size = 64
		label.pixel_size = 0.011
		label.outline_size = 0
		label.line_spacing = -6
		label.modulate = Color(0.25, 0.15, 0.08)
		label.position = Vector3(front.x, 2.6, front.y) + Vector3(sin(yaw), 0, cos(yaw)) * 0.12 * sgn
		label.rotation.y = yaw + (0.0 if sgn > 0.0 else PI)
		plot.add_child(label)


## A simple house under `parent`, at `at` in the parent's own space: walls,
## a one-piece roof, a door and a couple of windows.
func _house(parent: Node3D, at: Vector2, size: Vector2, height: float, wall: Color, roof: Color,
		face: Vector2 = Vector2.ZERO) -> void:
	_box(Vector3(at.x, height * 0.5, at.y), Vector3(size.x, height, size.y), _mat(wall), parent)
	var along_x := size.x >= size.y
	var span := size.y if along_x else size.x
	var length := size.x if along_x else size.y
	var rise := clampf(span * 0.42, 2.0, 6.5)
	var prism := PrismMesh.new()
	prism.size = Vector3(span + 1.6, rise, length + 1.2)
	var top := MeshInstance3D.new()
	top.mesh = prism
	top.position = Vector3(at.x, height + rise * 0.5, at.y)
	top.rotation.y = PI * 0.5 if along_x else 0.0
	top.material_override = _mat(roof)
	parent.add_child(top)
	if face == Vector2.ZERO:
		return
	var reach := size.x * 0.5 if absf(face.x) > 0.5 else size.y * 0.5
	var front := at + face * (reach + 0.06)
	var yaw := atan2(face.x, face.y)
	_box(Vector3(front.x, 1.25, front.y), Vector3(1.6, 2.5, 0.2), _mat(Color(0.3, 0.18, 0.1)), parent, false, yaw)
	var across := Vector2(-face.y, face.x)
	for sgn: float in [-1.0, 1.0]:
		var w := front + across * sgn * minf(length, size.x if absf(face.y) > 0.5 else size.y) * 0.3
		_box(Vector3(w.x, 2.2, w.y), Vector3(1.2, 1.2, 0.16), _mat(Color(0.72, 0.84, 0.92)), parent, false, yaw)


func _make_workshop(p: Node3D) -> void:
	_house(p, Vector2.ZERO, Vector2(16, 12), 6.0, Color(0.62, 0.44, 0.27), Color(0.3, 0.26, 0.24), Vector2(0, 1))
	_box(Vector3(-4.5, 2.0, 6.1), Vector3(4.0, 4.0, 0.2), _mat(Color(0.36, 0.24, 0.14)), p, false)  # big sliding door
	_box(Vector3(5.5, 0.5, 8.0), Vector3(2.4, 1.0, 1.0), _wood, p, false)  # workbench
	_wheel(Vector3(7.4, 0.85, 6.4), p)
	_box(Vector3(6.0, 7.5, -2.0), Vector3(1.2, 4.0, 1.2), _mat(Color(0.5, 0.24, 0.18)), p, false)


func _make_barn(p: Node3D) -> void:
	_house(p, Vector2.ZERO, Vector2(14, 16), 8.0, Color(0.7, 0.18, 0.13), Color(0.3, 0.26, 0.24))
	_box(Vector3(0, 2.6, 8.1), Vector3(5.0, 5.2, 0.2), _white, p, false)
	_box(Vector3(0, 2.6, 8.2), Vector3(4.2, 4.6, 0.2), _mat(Color(0.5, 0.12, 0.1)), p, false)
	var silo := MeshInstance3D.new()
	silo.mesh = _cylinder(2.4, 2.4, 11.0)
	silo.position = Vector3(10.5, 5.5, -3.0)
	silo.material_override = _mat(Color(0.74, 0.74, 0.72))
	p.add_child(silo)
	var cap := MeshInstance3D.new()
	cap.mesh = _cylinder(0.0, 2.8, 2.4)
	cap.position = Vector3(10.5, 12.2, -3.0)
	cap.material_override = _mat(Color(0.5, 0.12, 0.1))
	p.add_child(cap)
	# The cow, by the door (a box cow: white with black patches).
	_box(Vector3(-5.0, 1.2, 10.5), Vector3(2.4, 1.3, 1.0), _white, p, false)
	_box(Vector3(-4.6, 1.5, 10.5), Vector3(0.9, 0.75, 1.04), _dark, p, false)
	_box(Vector3(-6.5, 1.7, 10.5), Vector3(0.9, 0.8, 0.7), _white, p, false)
	for lx: float in [-5.9, -4.1]:
		_box(Vector3(lx, 0.3, 10.5), Vector3(0.3, 0.6, 0.8), _dark, p, false)


func _make_cider_mill(p: Node3D) -> void:
	_house(p, Vector2.ZERO, Vector2(12, 16), 6.5, Color(0.78, 0.74, 0.66), Color(0.45, 0.24, 0.16), Vector2(-1, 0))
	# A big wheel on the side, and barrels out front.
	var wheel := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.6
	torus.outer_radius = 3.2
	wheel.mesh = torus
	wheel.position = Vector3(0, 3.4, 8.4)
	wheel.rotation.x = PI * 0.5
	wheel.material_override = _wood
	p.add_child(wheel)
	for i in 4:
		_box(Vector3(0, 3.4, 8.4), Vector3(6.0, 0.3, 0.3), _wood, p, false).rotation.z = i * PI / 4.0
	for b: Vector2 in [Vector2(-7.4, -5.0), Vector2(-7.4, -6.6), Vector2(-7.4, 5.4)]:
		var barrel := MeshInstance3D.new()
		barrel.mesh = _cylinder(0.7, 0.7, 1.4)
		barrel.position = Vector3(b.x, 0.7, b.y)
		barrel.material_override = _mat(Color(0.55, 0.36, 0.2))
		p.add_child(barrel)


func _make_well(p: Node3D) -> void:
	var ring := MeshInstance3D.new()
	ring.mesh = _cylinder(2.0, 2.2, 1.4)
	ring.position = Vector3(0, 0.7, 0)
	ring.material_override = _stone
	p.add_child(ring)
	var water := MeshInstance3D.new()
	water.mesh = _cylinder(1.6, 1.6, 0.1)
	water.position = Vector3(0, 1.36, 0)
	water.material_override = _mat(Color(0.25, 0.5, 0.7))
	p.add_child(water)
	var body := StaticBody3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 2.2
	shape.height = 3.0
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = 1.5
	body.add_child(col)
	p.add_child(body)
	for sgn: float in [-1.0, 1.0]:
		_box(Vector3(0, 2.4, sgn * 1.9), Vector3(0.3, 3.4, 0.3), _wood, p, false)
	_box(Vector3(0, 3.6, 0), Vector3(0.2, 0.2, 4.0), _wood, p, false)
	var top := MeshInstance3D.new()
	var prism := PrismMesh.new()
	prism.size = Vector3(4.0, 1.6, 5.2)
	top.mesh = prism
	top.position = Vector3(0, 4.9, 0)
	top.material_override = _mat(Color(0.45, 0.24, 0.16))
	p.add_child(top)
	_box(Vector3(0, 2.4, 0), Vector3(0.5, 0.6, 0.5), _wood, p, false)  # the bucket


func _make_market(p: Node3D) -> void:
	# Three stalls with striped awnings, and a little hall behind.
	_house(p, Vector2(0, 5), Vector2(16, 7), 5.0, Color(0.86, 0.78, 0.6), Color(0.26, 0.3, 0.28))
	var stripes: Array[Color] = [Color(0.8, 0.2, 0.18), Color(0.2, 0.45, 0.7), Color(0.9, 0.6, 0.15)]
	var goods: Array[Color] = [Color(0.95, 0.55, 0.12), Color(0.82, 0.2, 0.18), Color(0.95, 0.82, 0.25)]
	for i in 3:
		var x := (i - 1) * 5.4
		_box(Vector3(x, 0.6, -2.6), Vector3(4.2, 1.2, 1.8), _wood, p)
		for k in 4:
			var strip := _box(Vector3(x - 1.5 + k * 1.0, 3.2, -2.9), Vector3(1.0, 0.14, 3.0), _mat(stripes[i] if k % 2 == 0 else Color(0.95, 0.92, 0.85)), p, false)
			strip.rotation.x = -0.3
		for sgn: float in [-1.0, 1.0]:
			_box(Vector3(x + sgn * 2.0, 1.7, -4.1), Vector3(0.16, 3.4, 0.16), _wood, p, false)
		for k in 3:
			_box(Vector3(x - 1.2 + k * 1.2, 1.45, -2.6), Vector3(0.7, 0.5, 0.7), _mat(goods[(i + k) % 3]), p, false)


## A little shop: painted walls, a striped awning over the door, and a row
## of boxes of whatever it sells out front. Its front is +Z.
func _make_shop(p: Node3D, wall: Color, roof: Color, stripe: Color, goods: Color) -> void:
	_house(p, Vector2.ZERO, Vector2(14, 11), 5.6, wall, roof, Vector2(0, 1))
	for k in 8:
		var strip := _box(Vector3(-3.5 + k * 1.0, 3.6, 6.5), Vector3(1.0, 0.14, 2.4), _mat(stripe if k % 2 == 0 else Color(0.95, 0.92, 0.85)), p, false)
		strip.rotation.x = 0.3
	for k in 3:
		_box(Vector3(3.6 + k * 1.1, 0.45, 6.6), Vector3(0.9, 0.9, 0.9), _wood, p, false)
		_box(Vector3(3.6 + k * 1.1, 1.05, 6.6), Vector3(0.7, 0.35, 0.7), _mat(goods), p, false)


## A low yellow coop with a fenced run and a few box hens. Its front is +Z.
func _make_coop(p: Node3D) -> void:
	_house(p, Vector2.ZERO, Vector2(12, 8), 3.4, Color(0.92, 0.78, 0.35), Color(0.6, 0.2, 0.15), Vector2(0, 1))
	for sgn: float in [-1.0, 1.0]:
		_box(Vector3(sgn * 6.0, 0.6, 7.0), Vector3(0.2, 1.2, 6.0), _wood, p, false)
	for h: Vector2 in [Vector2(-4.0, 6.0), Vector2(-2.0, 8.2), Vector2(3.5, 7.0), Vector2(4.6, 9.0)]:
		_box(Vector3(h.x, 0.4, h.y), Vector3(0.7, 0.6, 0.5), _white, p, false)
		_box(Vector3(h.x + 0.35, 0.85, h.y), Vector3(0.3, 0.35, 0.3), _white, p, false)
		_box(Vector3(h.x + 0.35, 1.08, h.y), Vector3(0.12, 0.14, 0.12), _mat(Color(0.85, 0.15, 0.1)), p, false)


## A red brick schoolhouse with a bell tower over the door. Its front is +Z.
func _make_school(p: Node3D) -> void:
	_house(p, Vector2.ZERO, Vector2(16, 12), 7.0, Color(0.72, 0.3, 0.22), Color(0.3, 0.26, 0.24), Vector2(0, 1))
	_box(Vector3(0, 9.5, 4.0), Vector3(3.4, 5.0, 3.4), _white, p, false)
	var cap := MeshInstance3D.new()
	cap.mesh = _cylinder(0.0, 3.0, 3.0)
	cap.position = Vector3(0, 13.5, 4.0)
	cap.material_override = _mat(Color(0.3, 0.26, 0.24))
	p.add_child(cap)
	_box(Vector3(0, 10.2, 5.75), Vector3(1.0, 1.2, 0.1), _mat(Color(0.9, 0.75, 0.25)), p, false)  # the bell
	_box(Vector3(-5.5, 2.0, 9.0), Vector3(0.2, 4.0, 0.2), _white, p, false)  # flagpole
	_box(Vector3(-4.7, 3.5, 9.0), Vector3(1.4, 0.9, 0.06), _mat(Color(0.2, 0.4, 0.75)), p, false)


func _make_festival(p: Node3D) -> void:
	# A striped big top in the middle of the green, bunting to four poles,
	# long tables, pumpkins, hay bales to sit on, and everyone you helped.
	var cream := _mat(Color(0.96, 0.92, 0.82))
	var red := _mat(Color(0.82, 0.2, 0.16))
	var tent := MeshInstance3D.new()
	tent.mesh = _cylinder(0.3, 7.5, 5.0)
	tent.position = Vector3(16, 6.0, 0)
	tent.material_override = red
	p.add_child(tent)
	var skirt := MeshInstance3D.new()
	skirt.mesh = _cylinder(7.5, 7.5, 3.5)
	skirt.position = Vector3(16, 1.75, 0)
	skirt.material_override = cream
	p.add_child(skirt)
	var body := StaticBody3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 7.5
	shape.height = 4.0
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(16, 2.0, 0)
	body.add_child(col)
	p.add_child(body)
	_box(Vector3(16, 9.4, 0), Vector3(0.16, 2.0, 0.16), _wood, p, false)
	_box(Vector3(16.6, 10.0, 0), Vector3(1.2, 0.7, 0.06), _mat(Color(0.95, 0.75, 0.2)), p, false)
	var flags: Array[Color] = [Color(0.85, 0.2, 0.15), Color(0.95, 0.65, 0.12), Color(0.95, 0.85, 0.3), Color(0.5, 0.6, 0.2)]
	for corner: Vector2 in [Vector2(-22, -22), Vector2(22, -22), Vector2(22, 22), Vector2(-22, 22)]:
		_box(Vector3(corner.x, 3.0, corner.y), Vector3(0.3, 6.0, 0.3), _wood, p, false)
		for k in 14:
			var t := (k + 1) / 15.0
			var at := Vector3(corner.x, 5.8, corner.y).lerp(Vector3(16, 8.4, 0), t)
			at.y -= sin(t * PI) * 1.6
			_box(at, Vector3(0.6, 0.7, 0.06), _mat(flags[k % 4]), p, false, atan2(corner.x - 16.0, corner.y))
	for t: Vector2 in [Vector2(-2, -17), Vector2(-2, 17)]:
		_box(Vector3(t.x, 0.9, t.y), Vector3(8.0, 0.2, 2.0), _wood, p)
		_box(Vector3(t.x, 1.05, t.y), Vector3(7.6, 0.06, 1.6), _mat(Color(0.9, 0.5, 0.15)), p, false)
		for k in 4:
			_box(Vector3(t.x - 3.0 + k * 2.0, 1.35, t.y), Vector3(0.6, 0.45, 0.6), _mat(flags[k % 4]), p, false)
	for k in 10:
		var ang := k * TAU / 10.0 + 0.3
		var at := Vector3(16 + cos(ang) * 11.0, 0.5, sin(ang) * 11.0)
		var pumpkin := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.7
		ball.height = 1.0
		ball.radial_segments = 10
		ball.rings = 5
		pumpkin.mesh = ball
		pumpkin.position = at
		pumpkin.material_override = _mat(Color(0.95, 0.55, 0.12))
		p.add_child(pumpkin)
	# Everyone from Harvest Town comes.
	if level != null:
		for i in mini(level.patients.size(), 6):
			var who := Art.body(level.patients[i].person, true)
			if who != null:
				_picture(who, Vector3(-12.0 + absf(i - 2.5) * 1.5, 0, (i - 2.5) * 4.5), 3.0, p)


# --- Rings and people --------------------------------------------------------------------------

func _build_rings() -> void:
	if level == null:
		return
	for shop in level.shops:
		var ring := Ring.new()
		ring.kind = Ring.Kind.SHOP
		ring.shop = shop
		ring.title = shop.item.display_name
		ring.color = shop.item.color
		ring.radius = 3.5
		_add_ring(ring, shop.id)
	for patient in level.patients:
		var ring := Ring.new()
		ring.kind = Ring.Kind.PATIENT
		ring.patient = patient
		ring.title = patient.display_name
		ring.color = Color(1.0, 0.86, 0.45)
		_add_ring(ring, patient.id, patient.location_ring_id)
		var pile := Ring.new()
		pile.kind = Ring.Kind.MATERIAL
		pile.patient = patient
		pile.title = patient.material.display_name
		pile.color = patient.material.color
		pile.radius = 3.5
		_add_ring(pile, StringName("%s_pile" % patient.id))
		if _figures.has(patient.person) or patient.requires_change != &"":
			continue  # one cut-out per person
		var dir: Vector2 = FIGURE_DIR.get(patient.location_ring_id, Vector2(0, -1))
		var at: Vector2 = RING_POS[patient.location_ring_id] + dir.normalized() * 7.4
		if Art.body(patient.person, false) != null:
			var figure := PaperFigure.new()
			figure.person = patient.person
			figure.position = Vector3(at.x, 0, at.y)
			figure.happy = GameState.treated.has(patient.id)
			add_child(figure)
			_figures[patient.person] = figure
		else:
			_box(Vector3(at.x, 1.0, at.y), Vector3(0.8, 2.0, 0.5), _mat(patient.color), self, false)
	for building in level.buildings:
		var ring := Ring.new()
		ring.kind = Ring.Kind.BUILD
		ring.building = building
		ring.title = "Build the %s here" % building.display_name
		ring.color = Color(0.5, 0.9, 1.0)
		ring.radius = 6.0 if building.id != &"festival" else 8.0
		_add_ring(ring, building.id)


## `at` is the RING_POS entry to stand it on, if that is not its own id
## (a person's second call shares their spot).
func _add_ring(ring: Ring, id: StringName, at: StringName = &"") -> void:
	if at == &"":
		at = id
	ring.ring_id = id
	ring.position = ring_position(at)
	ring.name = "Ring_%s" % id
	add_child(ring)
	rings[id] = ring
	_keep_clear(RING_POS[at], Vector2(ring.radius + 2.0, ring.radius + 2.0))


# --- Townsfolk --------------------------------------------------------------------------------

## People, dogs and cats along the streets of Harvest Town, a few chatting
## in the square, horses in the paddock. Placed before the trees, so `_clear`
## holds only roads, buildings and rings.
func _build_townsfolk() -> void:
	townsfolk = Townsfolk.new()
	townsfolk.name = "Townsfolk"
	add_child(townsfolk)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1020
	var streets: Array = [
		[Vector2(-324, 0), Vector2(-136, 0), 6.0], [Vector2(-230, -104), Vector2(-230, 104), 6.0],
		[Vector2(-324, -110), Vector2(-136, -110), 5.0], [Vector2(-324, 110), Vector2(-136, 110), 5.0],
		[Vector2(-330, -104), Vector2(-330, 104), 5.0], [Vector2(-130, -104), Vector2(-130, 104), 5.0],
	]
	for street: Array in streets:
		var from: Vector2 = street[0]
		var to: Vector2 = street[1]
		var along := (to - from).normalized()
		var side := Vector2(-along.y, along.x)
		var pavement: float = street[2] + 1.6
		var total := from.distance_to(to)
		var t := rng.randf_range(8.0, 30.0)
		while t < total - 8.0:
			var sgn := 1.0 if rng.randf() < 0.5 else -1.0
			var p := from + along * t + side * sgn * pavement
			var roll := rng.randf()
			if roll < 0.5 and townsfolk.looks_left() > 14:
				var q := p + along * rng.randf_range(10.0, 22.0) * (1.0 if rng.randf() < 0.5 else -1.0)
				if _folk_spot(p) and _folk_spot(q):
					townsfolk.add_person(p, q)
			elif _folk_spot(p):
				if roll < 0.7 and townsfolk.looks_left() > 14:
					townsfolk.add_person(p)
				elif roll < 0.85:
					townsfolk.add_dog(p)
				else:
					townsfolk.add_cat(p + side * sgn * 0.4)
			t += rng.randf_range(20.0, 40.0)
	# Neighbours chatting in the square, in twos.
	for spot: Vector2 in [Vector2(-244, 14), Vector2(-216, -14), Vector2(-246, -12)]:
		townsfolk.add_person(spot)
		townsfolk.add_person(spot + Vector2(1.3, 0.4))
	townsfolk.add_dog(Vector2(-218, 15))
	townsfolk.add_twins(Vector2(-222, 16), 0)
	townsfolk.add_twins(Vector2(-240, -17), 1)
	# The farms.
	for i in 3:
		townsfolk.add_horse(PADDOCK_CENTER, PADDOCK_HALF - Vector2(2, 2))
	townsfolk.add_dog(Vector2(-342, 186))
	townsfolk.add_cat(Vector2(-100, 176))
	townsfolk.add_dog(Vector2(-346, -176))
	# A dog keeps you company at the camp.
	townsfolk.add_dog(Vector2(238, 10))


## True if a townsperson can stand here: not inside a building and well
## away from every ring.
func _folk_spot(p: Vector2) -> bool:
	for id: StringName in RING_POS:
		if p.distance_to(RING_POS[id]) < FOLK_CLEARANCE:
			return false
	var roads := {}
	for z in _zones:
		roads[z] = true
	for z in _clear:
		if not roads.has(z) and z.contains(p.x, p.y):
			return false
	return true


func _build_smoke() -> void:
	smoke = ChimneySmoke.new()
	smoke.name = "ChimneySmoke"
	add_child(smoke)
	smoke.setup(_chimney_tops)


# --- The country between the towns -------------------------------------------------------------

func _build_country() -> void:
	# Rail fences along the country road, hay bales in the fields beside it.
	_fence_line(Vector2(-70, 9), Vector2(-28, -30))
	_fence_line(Vector2(-16, -37), Vector2(16, -37))
	_fence_line(Vector2(44, -37), Vector2(80, -37))
	_fence_line(Vector2(-16, -53), Vector2(16, -53))
	_fence_line(Vector2(44, -53), Vector2(88, -53))
	_fence_line(Vector2(95, -30), Vector2(128, 3))
	for i in 50:
		var p := Vector2(_rng.randf_range(-100, 170), _rng.randf_range(-230, 230))
		if _is_free(p, Vector2(3, 3)):
			_bales.append(Transform3D(Basis(Vector3.UP, _rng.randf() * PI), Vector3(p.x, 1.1, p.y)))
			_solid_cylinder(Vector3(p.x, 0, p.y), 1.2, 2.2)
			_keep_clear(p, Vector2(2.5, 2.5))
	# A wild pumpkin patch and a stand of corn by the road, just for looks.
	_field(Vector2(-40, 30), Vector2(18, 14), _pumpkins, 5.0, 0.0)
	_field(Vector2(100, -100), Vector2(24, 20), _corn, 2.4, 2.6)
	_keep_clear(Vector2(-40, 30), Vector2(20, 16))
	_keep_clear(Vector2(100, -100), Vector2(26, 22))
	# Boulders here and there.
	for i in 14:
		var p := Vector2(_rng.randf_range(-110, 180), _rng.randf_range(-190, 190))
		if _is_free(p, Vector2(3, 3)):
			var s := _rng.randf_range(1.4, 3.0)
			_rocks.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * 0.8, s)), Vector3(p.x, s * 0.25, p.y)))
			_solid_cylinder(Vector3(p.x, 0, p.y), s * 0.45, 3.0)
			_keep_clear(p, Vector2(2.5, 2.5))


func _build_trees() -> void:
	# The woods round the Woodcutter: thick, with dark firs among the maples.
	for i in 380:
		var p := Vector2(_rng.randf_range(MIN_X + 4.0, -280.0), _rng.randf_range(MIN_Z + 4.0, -118.0))
		_try_tree(p, 2.0, 0.35)
	# The edges of the map, and the country between the towns.
	for i in 900:
		var p := Vector2(_rng.randf_range(MIN_X + 4.0, MAX_X - 4.0), _rng.randf_range(MIN_Z + 4.0, MAX_Z - 4.0))
		var edge := minf(minf(p.x - MIN_X, MAX_X - p.x), minf(p.y - MIN_Z, MAX_Z - p.y))
		if edge < 40.0 or (p.x > -112.0 and p.x < 180.0) or _rng.randf() < 0.18:
			_try_tree(p, 3.0, 0.12)


func _try_tree(p: Vector2, margin: float, fir_share: float) -> void:
	for z in _clear:
		if z.contains(p.x, p.y, margin):
			return
	var s := _rng.randf_range(0.8, 1.5)
	var at := Vector3(p.x, 0, p.y)
	if _rng.randf() < fir_share:
		_trunks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), at + Vector3(0, 1.0 * s, 0)))
		_firs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s, s, s)), at + Vector3(0, 4.4 * s, 0)))
	else:
		_trunks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(s, s * 1.4, s)), at + Vector3(0, 1.4 * s, 0)))
		var wide := s * _rng.randf_range(2.6, 3.4)
		_crowns.append(Transform3D(Basis.IDENTITY.scaled(Vector3(wide, wide * _rng.randf_range(0.8, 1.05), wide)), at + Vector3(0, 2.6 * s + wide * 0.75, 0)))
		_crown_colors.append(LEAF[_rng.randi() % LEAF.size()].lerp(Color(0.8, 0.5, 0.15), _rng.randf() * 0.3))
	_solid_cylinder(at, 0.45 * s, 4.0)
	_keep_clear(p, Vector2(1.5, 1.5))


func _build_multimeshes() -> void:
	var unit := BoxMesh.new()
	unit.size = Vector3.ONE
	var tinted := StandardMaterial3D.new()
	tinted.vertex_color_use_as_albedo = true
	tinted.vertex_color_is_srgb = true
	tinted.roughness = 0.9
	var window := BoxMesh.new()
	window.size = Vector3(1.1, 1.3, 0.12)
	var glass := _mat(Color(0.72, 0.84, 0.92))
	glass.roughness = 0.2
	_multimesh(window, glass, _windows)
	_multimesh(unit, _mat(Color(0.52, 0.26, 0.2)), _chimneys)
	_multimesh(unit, _stone, _plinths)
	var prism := PrismMesh.new()
	prism.size = Vector3.ONE
	_multimesh(prism, tinted, _gables, _gable_colors)
	_multimesh(prism, tinted, _roofs, _roof_colors)
	var door := BoxMesh.new()
	door.size = Vector3(1.6, 2.5, 0.3)
	_multimesh(door, _mat(Color(0.3, 0.18, 0.1)), _doors)
	_multimesh(_cylinder(0.3, 0.4, 2.0), _wood, _trunks)
	_multimesh(_cylinder(0.0, 2.2, 5.6), _mat(Color(0.14, 0.3, 0.17)), _firs)
	var crown := SphereMesh.new()
	crown.radius = 0.5
	crown.height = 1.0
	crown.radial_segments = 8
	crown.rings = 5
	_multimesh(crown, tinted, _crowns, _crown_colors)
	var apple := SphereMesh.new()
	apple.radius = 0.22
	apple.height = 0.44
	apple.radial_segments = 6
	apple.rings = 3
	_multimesh(apple, _mat(Color(0.85, 0.12, 0.1)), _apples)
	var post := BoxMesh.new()
	post.size = Vector3(0.22, 1.2, 0.22)
	_multimesh(post, _wood, _posts)
	var rail := BoxMesh.new()
	rail.size = Vector3(1.0, 0.14, 0.1)
	_multimesh(rail, _mat(Color(0.6, 0.45, 0.3)), _rails)
	var bale := CylinderMesh.new()
	bale.top_radius = 1.1
	bale.bottom_radius = 1.1
	bale.height = 1.8
	bale.radial_segments = 12
	bale.rings = 1
	var lying := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3.ZERO)
	var bales: Array[Transform3D] = []
	for t in _bales:
		bales.append(t * lying)
	_multimesh(bale, _mat(Color(0.86, 0.7, 0.3)), bales)
	var pumpkin := SphereMesh.new()
	pumpkin.radius = 0.5
	pumpkin.height = 1.0
	pumpkin.radial_segments = 8
	pumpkin.rings = 4
	_multimesh(pumpkin, _mat(Color(0.95, 0.52, 0.1)), _pumpkins)
	var stalk := BoxMesh.new()
	stalk.size = Vector3(0.5, 1.0, 0.5)
	_multimesh(stalk, _mat(Color(0.7, 0.66, 0.22)), _corn)
	var rock := SphereMesh.new()
	rock.radius = 0.5
	rock.height = 1.0
	rock.radial_segments = 7
	rock.rings = 4
	_multimesh(rock, _mat(Color(0.6, 0.6, 0.62)), _rocks)
	var log := CylinderMesh.new()
	log.top_radius = 0.42
	log.bottom_radius = 0.42
	log.height = 3.2
	log.radial_segments = 8
	log.rings = 1
	_multimesh(log, _mat(Color(0.52, 0.36, 0.22)), _logs)


## Instanced copies of one mesh, split into map cells so the camera only
## draws the cells it can see.
func _multimesh(mesh: Mesh, mat: Material, xforms: Array[Transform3D], colors: Array[Color] = []) -> void:
	var cells: Dictionary = {}  ## Vector2i -> Array of indices
	for i in xforms.size():
		var o := xforms[i].origin
		var key := Vector2i(floori(o.x / CELL), floori(o.z / CELL))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(i)
	for key: Vector2i in cells:
		var picks: Array = cells[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = not colors.is_empty()
		mm.mesh = mesh
		mm.instance_count = picks.size()
		for n in picks.size():
			var i: int = picks[n]
			mm.set_instance_transform(n, xforms[i])
			if i < colors.size():
				mm.set_instance_color(n, colors[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if mesh is SphereMesh or mesh is PrismMesh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


## Every box and cylinder above is its own draw call, and there are
## hundreds. Once the map is built, the ones that never move or change are
## merged: one mesh per material per map cell. Collision stays as it was.
## Anything under a world change, ring or figure is left alone.
func _batch_static() -> void:
	var groups: Dictionary = {}  ## [material, shadow, cell] -> Array of MeshInstance3D
	for child in get_children():
		var found: Array[MeshInstance3D] = []
		if child is MeshInstance3D:
			found.append(child)
		elif child is StaticBody3D:
			for sub in child.get_children():
				if sub is MeshInstance3D:
					found.append(sub)
		for mi in found:
			if not (mi.mesh is PrimitiveMesh) or mi.material_override == null:
				continue
			var xf := mi.global_transform
			var box := xf * mi.mesh.get_aabb()
			if box.size.x > CELL * 1.5 or box.size.z > CELL * 1.5:
				continue  # long strips: merging them would stop their cell ever being culled
			var at := box.get_center()
			var key := [mi.material_override, mi.cast_shadow, floori(at.x / CELL), floori(at.z / CELL)]
			if not groups.has(key):
				groups[key] = []
			groups[key].append(mi)
	for key: Array in groups:
		var list: Array = groups[key]
		if list.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for mi: MeshInstance3D in list:
			st.append_from(mi.mesh, 0, mi.global_transform)
		var merged := MeshInstance3D.new()
		merged.mesh = st.commit()
		merged.material_override = key[0]
		merged.cast_shadow = key[1]
		add_child(merged)
		for mi: MeshInstance3D in list:
			mi.queue_free()


## A one-off shower of sparks. Cosmetic.
func _burst(at: Vector3, color: Color, power: float, amount: int) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.14
	mesh.height = 0.28
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mesh.material = mat
	var p := CPUParticles3D.new()
	p.mesh = mesh
	p.position = at
	p.amount = amount
	p.lifetime = 2.0
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = power * 0.5
	p.initial_velocity_max = power
	p.gravity = Vector3(0, -5.0, 0)
	add_child(p)
	p.emitting = true
	get_tree().create_timer(4.0).timeout.connect(p.queue_free)


# --- Small builders ----------------------------------------------------------------------------------

func _mat(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f" % [color.to_html(), glow]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m


## A box, solid by default. Returns the node so things can be parented to it.
func _box(center: Vector3, size: Vector3, mat: Material, parent: Node3D = self, solid: bool = true,
		yaw: float = 0.0) -> Node3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	if not solid:
		mi.position = center
		mi.rotation.y = yaw
		parent.add_child(mi)
		return mi
	var body := StaticBody3D.new()
	body.position = center
	body.rotation.y = yaw
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	body.add_child(mi)
	parent.add_child(body)
	return body


func _mesh(mesh: Mesh, at: Vector3, mat: Material, parent: Node3D = self) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.material_override = mat
	parent.add_child(mi)


func _cylinder(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 10
	mesh.rings = 1
	return mesh


func _solid_cylinder(at: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.position = at + Vector3(0, height * 0.5, 0)
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	add_child(body)
