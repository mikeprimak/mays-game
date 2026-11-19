class_name MiniMap
extends Control
## The map in the corner: the whole countryside turned on its side to fit a
## tall narrow corner (east, where your town is, is up; north is left), with
## the bike on it.
## It is your memory, like the list: roads and big landmarks are always
## there, but a helping thing shows only once it has been found, and a
## person only once they have been met. Your own town is always shown: the
## plot to build on next pulses. Set `show_everything` to mark everyone and
## everything from the start instead.

const PAD := 6.0

var town: Town
var bike: Bike
var show_everything := false

var _found_shops: Dictionary = {}  ## shop id -> true
var _t := 0.0
var _since_draw := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Events.shop_ring_entered.connect(func(shop: ShopData) -> void: _found_shops[shop.id] = true)


func _process(dt: float) -> void:
	_t += dt
	_since_draw += dt
	if _since_draw >= 0.066:  # fifteen times a second is plenty for a map
		_since_draw = 0.0
		queue_redraw()


## World metres (x east, z south) to map pixels: south runs right across
## the map and east runs up it.
func _at(x: float, z: float) -> Vector2:
	var span_x := Town.MAX_X - Town.MIN_X
	var span_z := Town.MAX_Z - Town.MIN_Z
	var scale_px := minf((size.x - PAD * 2.0) / span_z, (size.y - PAD * 2.0) / span_x)
	var origin := size * 0.5 - Vector2(span_z, span_x) * scale_px * 0.5
	return origin + Vector2(z - Town.MIN_Z, Town.MAX_X - x) * scale_px


## How tall the map wants to be for a given width, so the countryside fills it.
static func height_for(width: float) -> float:
	return (width - PAD * 2.0) * (Town.MAX_X - Town.MIN_X) / (Town.MAX_Z - Town.MIN_Z) + PAD * 2.0


func _box(x0: float, z0: float, x1: float, z1: float, color: Color) -> void:
	var a := _at(x0, z0)
	draw_rect(Rect2(a, _at(x1, z1) - a).abs(), color)


func _draw() -> void:
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.07, 0.09, 0.2, 0.9)
	frame.border_color = Color(1.0, 0.85, 0.4)
	frame.set_border_width_all(3)
	frame.set_corner_radius_all(10)
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	if town == null:
		return

	_box(Town.MIN_X, Town.MIN_Z, Town.MAX_X, Town.MAX_Z, Color(0.55, 0.62, 0.3, 0.75))  # fields
	_box(Town.CREEK_X - 4, Town.MIN_Z, Town.CREEK_X + 4, Town.MAX_Z, Color(0.3, 0.55, 0.85))  # the creek

	# Roads, then mud on top.
	for pass_mud: bool in [false, true]:
		for z in town.map_zones():
			if (z.type == Town.MUD) != pass_mud or z.type == Town.GRASS:
				continue
			if pass_mud and absf(z.cx - Town.CREEK_X) < 1.0:
				continue  # the creek is already drawn
			var u := Vector2(z.c, z.s) * z.hx
			var v := Vector2(-z.s, z.c) * z.hz
			var c := Vector2(z.cx, z.cz)
			var corners := PackedVector2Array()
			for corner: Vector2 in [c - u - v, c + u - v, c + u + v, c - u + v]:
				corners.append(_at(corner.x, corner.y))
			draw_colored_polygon(corners, Color(0.45, 0.32, 0.2) if pass_mud else Color(0.95, 0.9, 0.78))

	for mark in town.landmarks:
		var change: StringName = mark["change"]
		if not GameState.has_change(change):
			continue  # not built yet
		var center: Vector2 = mark["center"]
		var half: Vector2 = (mark["size"] as Vector2) * 0.5
		var color: Color = mark["color"]
		_box(center.x - half.x, center.y - half.y, center.x + half.x, center.y + half.y, color.lightened(0.15))

	if GameState.level == null:
		return
	# Your town: what stands, and the plot to build on next.
	for building in GameState.level.buildings:
		var spot: Vector2 = Town.BUILDING_POS[building.id]
		var at := Vector3(spot.x, 0, spot.y)
		if GameState.is_built(building.id):
			_icon(Art.building(building.id), at, 24.0, building.color)
		elif building == GameState.current_project():
			var pulse := 4.0 + 4.0 * sin(_t * 5.0)
			var p := _at(spot.x, spot.y)
			draw_arc(p, 13.0 + pulse * 0.5, 0.0, TAU, 24, Color(0.5, 0.9, 1.0), 3.0)
			_icon(Art.building(building.id), at, 20.0 + pulse * 0.5, building.color)
	# Helping things found, people met, and the piles of those helped.
	for shop in GameState.level.shops:
		var live := GameState.has_change(shop.requires_change) and not GameState.treated.has(shop.for_patient)
		if live and (show_everything or _found_shops.has(shop.id) or shop.requires_change != &""):
			_icon(Art.item(shop.item.id), town.ring_position(shop.id), 20.0, shop.item.color)
	for patient in GameState.level.patients:
		if not GameState.has_change(patient.requires_change):
			continue  # their second call has not started
		var helped := GameState.treated.has(patient.id)
		if show_everything or helped or GameState.met.has(patient.id):
			var at := town.ring_position(patient.location_ring_id)
			var want := 0.0 if helped else 1.5 + 1.5 * sin(_t * 4.0)  # still waiting: a gentle pulse
			_icon(Art.head(patient.person, helped), at, 24.0 + want, patient.color)
			if helped:
				var pile := town.ring_position(StringName("%s_pile" % patient.id))
				var inward := signf(-pile.z) * 26.0  # drawn beside the face, towards the middle of the map
				_icon(Art.item(patient.material.id), pile + Vector3(0, 0, inward), 20.0, patient.material.color)

	# The bike: an arrow pointing the way it faces.
	if bike != null:
		var p := _at(bike.global_position.x, bike.global_position.z)
		var fwd := -bike.global_transform.basis.z
		var dir := Vector2(fwd.z, -fwd.x).normalized()  # turned like the map
		var side := Vector2(-dir.y, dir.x)
		var arrow := PackedVector2Array([p + dir * 11.0, p - dir * 7.0 + side * 7.0, p - dir * 3.0, p - dir * 7.0 - side * 7.0])
		var edge := PackedVector2Array()
		for q in arrow:
			edge.append(p + (q - p) * 1.35)
		draw_colored_polygon(edge, Color(0.1, 0.12, 0.25))
		draw_colored_polygon(arrow, Color(1.0, 0.3, 0.25))


func _icon(picture: Texture2D, world: Vector3, px: float, fallback: Color) -> void:
	var p := _at(world.x, world.z)
	if picture != null:
		draw_texture_rect(picture, Rect2(p - Vector2(px, px) * 0.5, Vector2(px, px)), false)
	else:
		draw_circle(p, px * 0.4, Color(0.1, 0.12, 0.25))
		draw_circle(p, px * 0.4 - 2.0, fallback)
