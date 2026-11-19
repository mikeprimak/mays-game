extends Node
## Development runs, started with arguments after `--`:
##   godot --headless --path . -- --smoke
##       drives a little with simulated input, then plays the whole game by
##       hopping from ring to ring, checks every step, and prints SMOKE PASS
##       or the failures.
##   godot --path . -- --shot=C:/out.png [--at=x,z,yaw_degrees] [--drive=2.5] [--top=metres]
##         [--look=degrees,distance,height] [--cam=x,y,z,lx,ly,lz] [--stage=N]
##         [--card=id[:after]] [--plot=id[:built]] [--win] [--pad] [--bag] [--hold=seconds]
##       saves a screenshot and quits. --at moves the bike first, --drive
##       holds accelerate for that long, --top looks straight down on that
##       many metres, --stage=N starts with the first N people helped and N
##       buildings built.

var main: Node

var _failures: Array[String] = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a == "--smoke":
			_smoke.call_deferred()
			return
		if a.begins_with("--shot="):
			_shot.call_deferred(a.trim_prefix("--shot="), args)
			return


func _wait(seconds: float) -> void:
	var frames := int(seconds * Engine.physics_ticks_per_second)
	for i in frames:
		await get_tree().physics_frame


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures.append(what)
		print("  FAIL: %s" % what)


func _release_all() -> void:
	for action: StringName in [&"accelerate", &"brake", &"steer_left", &"steer_right", &"boost", &"drift"]:
		Input.action_release(action)


func _at(x: float, z: float) -> Vector3:
	return Vector3(x, 0.1, z)


## Stop in a ring (a person, a plot), then go back to the start.
func _stop_at(ring_id: StringName) -> void:
	var bike: Bike = main.bike
	bike.teleport(main.town.ring_position(ring_id) + Vector3(0, 0.1, 0), 0.0)
	await _wait(0.3)
	bike.teleport(Town.START, Town.START_YAW)
	await _wait(0.15)


func _bag_names() -> String:
	var names: Array[String] = []
	for item in GameState.bag:
		names.append(String(item.id))
	return ", ".join(names)


## Steer the bike through the points with simulated input, like a player
## would. True if it reached the last one in time.
func _drive(points: Array[Vector2], timeout: float) -> bool:
	var bike: Bike = main.bike
	var ticks := int(timeout * Engine.physics_ticks_per_second)
	var next := 0
	while ticks > 0 and next < points.size():
		ticks -= 1
		var target := Vector3(points[next].x, bike.global_position.y, points[next].y)
		var local := bike.global_transform.basis.inverse() * (target - bike.global_position)
		var angle := atan2(local.x, -local.z)
		var dist := Vector2(local.x, local.z).length()
		if dist < 5.0:
			next += 1
			continue
		_release_all()
		if angle > 0.06:
			Input.action_press(&"steer_right")
		elif angle < -0.06:
			Input.action_press(&"steer_left")
		# Ease off for sharp corners and on arriving.
		var want := 20.0 if absf(angle) < 0.5 else 7.0
		if next == points.size() - 1:
			want = minf(want, maxf(dist * 0.8, 4.0))
		if bike.speed() < want:
			Input.action_press(&"accelerate")
		elif bike.speed() > want + 3.0:
			Input.action_press(&"brake")
		await get_tree().physics_frame
	_release_all()
	print("  rode %d of %d points, %.0f s left" % [next, points.size(), ticks / float(Engine.physics_ticks_per_second)])
	return next >= points.size()


# --- Smoke test ------------------------------------------------------------------

func _smoke() -> void:
	var bike: Bike = main.bike
	var town: Town = main.town
	var level := GameState.level
	await _wait(0.5)

	# Every ring the data names has a place on the map.
	for patient in level.patients:
		_check(town.rings.has(patient.id), "no ring for %s" % patient.id)
		_check(town.rings.has(StringName("%s_pile" % patient.id)), "no pile for %s" % patient.id)
		_check(Art.body(patient.person, false) != null and Art.body(patient.person, true) != null, "no picture of %s" % patient.id)
		_check(Art.item(patient.material.id) != null, "no picture of %s" % patient.material.id)
	for shop in level.shops:
		_check(town.rings.has(shop.id), "no ring for shop %s" % shop.id)
		_check(Art.item(shop.item.id) != null, "no picture of %s" % shop.item.id)
	for building in level.buildings:
		_check(town.rings.has(building.id), "no plot for %s" % building.id)
		_check(Art.building(building.id) != null, "no picture of %s" % building.id)

	# Driving: straight ahead from the start is the campfire and its stew.
	_check(bike.is_on_floor(), "the bike is not on the ground at the start")
	Input.action_press(&"accelerate")
	await _wait(3.2)
	_release_all()
	_check(bike.global_position.x > Town.START.x + 25.0, "accelerating did not move the bike east (x = %.1f)" % bike.global_position.x)
	_check(GameState.bag.size() == 1 and GameState.bag[0].id == &"stew", "driving ahead did not pick up the stew (trailer: %s)" % _bag_names())
	Input.action_press(&"brake")
	await _wait(1.5)
	_release_all()
	_check(bike.speed() < 7.0, "braking did not slow the bike")
	# Steering turns it.
	var yaw := bike.rotation.y
	Input.action_press(&"accelerate")
	Input.action_press(&"steer_left")
	await _wait(1.0)
	_release_all()
	_check(absf(angle_difference(yaw, bike.rotation.y)) > 0.4, "steering did not turn the bike")
	# Surfaces.
	_check(town.surface_at(_at(-200, 0)) == Town.ROAD, "Main Street is not road")
	_check(town.surface_at(_at(30, -45)) == Town.ROAD, "the bridge is not road")
	_check(town.surface_at(_at(30, 40)) == Town.MUD, "the creek is not mud")
	_check(town.surface_at(_at(60, 60)) == Town.GRASS, "the field is not grass")

	# The roads: ride from your town to the Woodcutter over the bridge, then
	# across town and home again by the dirt track and the ford.
	bike.teleport(Town.START, Town.START_YAW + PI)
	await _wait(0.2)
	var out: Array[Vector2] = [Vector2(135, 0), Vector2(85, -45), Vector2(-25, -45), Vector2(-75, 0), Vector2(-124, 0),
			Vector2(-130, -104), Vector2(-324, -110), Vector2(-330, -150), Vector2(-330, -168)]
	_check(await _drive(out, 90.0), "could not ride from your town to the Woodcutter (stuck at %s)" % bike.global_position)
	var back: Array[Vector2] = [Vector2(-330, -116), Vector2(-136, -110), Vector2(-130, 104), Vector2(-50, 138), Vector2(30, 120),
			Vector2(120, 96), Vector2(204, 70), Vector2(210, 6), Vector2(240, -70), Vector2(240, -84)]
	_check(await _drive(back, 120.0), "could not ride home by the dirt track (stuck at %s)" % bike.global_position)
	_release_all()

	# The whole game, hopping from ring to ring.
	bike.teleport(Town.START, Town.START_YAW)
	await _wait(0.2)
	# Meeting someone without what they need: they go on the list.
	await _stop_at(&"farmer")
	_check(GameState.met.has(&"farmer") and not GameState.treated.has(&"farmer"), "meeting the Hay Farmer empty-handed went wrong")
	# A pile gives nothing before its person is helped.
	await _stop_at(&"woodcutter_pile")
	_check(GameState.count_in_bag(level.patients[0].material) == 0, "the wood pile gave wood before the Woodcutter was helped")
	# The plot with nothing to unload just says what it needs.
	await _stop_at(level.buildings[0].id)
	_check(GameState.built.is_empty(), "the first building went up from nothing")

	for i in level.patients.size():
		var patient := level.patients[i]
		var building := level.buildings[i]
		var helper := patient.required_items[0]
		print("stage %d: %s -> %s -> %s -> %s" % [i + 1, helper.id, patient.id, patient.material.id, building.id])
		if not GameState.bag.has(helper):
			var shop: ShopData = level.shops[i]
			_check(shop.item == helper, "shop %d does not give %s" % [i, helper.id])
			_check((town.rings[shop.id] as Ring).active, "%s is not there to pick up" % helper.id)
			await _stop_at(shop.id)
		_check(GameState.bag.has(helper), "could not pick up %s (trailer: %s)" % [helper.id, _bag_names()])
		_check((town.rings[patient.id] as Ring).active, "%s is not waiting for help" % patient.id)
		if i + 1 < level.patients.size() and level.patients[i + 1].requires_change != &"" and not GameState.has_change(level.patients[i + 1].requires_change):
			_check(not (town.rings[level.patients[i + 1].id] as Ring).active, "%s is calling too early" % level.patients[i + 1].id)
		_check(not (town.rings[StringName("%s_pile" % patient.id)] as Ring).active, "%s's pile is out before they are helped" % patient.id)
		await _stop_at(patient.location_ring_id)
		_check(GameState.treated.has(patient.id), "%s was not helped" % patient.id)
		_check(not GameState.bag.has(helper), "%s was not used up" % helper.id)
		_check(GameState.has_change(patient.change_id()), "no world change for %s" % patient.id)
		_check(GameState.current_project() == building, "the project is not %s" % building.id)
		# Fetch and unload until it is built.
		var trips := 0
		while not GameState.is_built(building.id) and trips < 5:
			trips += 1
			for giver in level.patients:
				if GameState.treated.has(giver.id):
					await _stop_at(StringName("%s_pile" % giver.id))
			_check(GameState.bag.size() <= level.bag_slots, "the trailer holds more than it should")
			_check(not GameState.bag.is_empty(), "the piles gave nothing for %s" % building.id)
			await _stop_at(building.id)
		print("  built in %d trip(s)" % trips)
		_check(GameState.is_built(building.id), "%s was not built (trailer: %s)" % [building.id, _bag_names()])
		_check(GameState.has_change(building.change_id()), "no world change for %s" % building.id)
		_check(GameState.bag.is_empty(), "something was left in the trailer after building %s: %s" % [building.id, _bag_names()])
	_check(GameState.finished, "the game did not finish")
	_check(GameState.active_calls.is_empty(), "someone still needs help at the end")
	# After the end you can still ride about.
	bike.control_enabled = true
	bike.teleport(Town.START, Town.START_YAW)
	Input.action_press(&"accelerate")
	await _wait(1.5)
	_release_all()
	_check(bike.global_position.x > Town.START.x + 5.0, "the bike does not drive after the end")

	if _failures.is_empty():
		print("SMOKE PASS")
	else:
		print("SMOKE FAIL (%d)" % _failures.size())
		for f in _failures:
			print(" - %s" % f)
	get_tree().quit(0 if _failures.is_empty() else 1)


# --- Screenshots ----------------------------------------------------------------------

## Start with the first `count` people helped and buildings built.
func _skip_to(count: int) -> void:
	var level := GameState.level
	for i in mini(count, level.patients.size()):
		var patient := level.patients[i]
		var building := level.buildings[i]
		GameState.met.append(patient.id)
		GameState.treated.append(patient.id)
		GameState.active_calls.erase(patient)
		Events.patient_treated.emit(patient, 0)
		GameState.apply_world_change(patient.change_id())
		GameState.built.append(building.id)
		GameState.project_index += 1
		GameState.apply_world_change(building.change_id())
	Events.call_list_changed.emit()


func _shot(path: String, args: PackedStringArray) -> void:
	var bike: Bike = main.bike
	var drive := 0.0
	var top := 0.0
	var look := Vector3.ZERO
	await _wait(0.5)
	for a in args:
		if a.begins_with("--stage="):
			_skip_to(a.trim_prefix("--stage=").to_int())
	for a in args:
		if a.begins_with("--at="):
			var parts := a.trim_prefix("--at=").split(",")
			bike.teleport(_at(parts[0].to_float(), parts[1].to_float()), deg_to_rad(parts[2].to_float()) if parts.size() > 2 else 0.0)
			main.camera.snap_behind()
		elif a.begins_with("--drive="):
			drive = a.trim_prefix("--drive=").to_float()
		elif a.begins_with("--top="):
			top = a.trim_prefix("--top=").to_float()
		elif a.begins_with("--look="):
			# --look=degrees,distance,height: a close look at the bike from
			# that angle round it (0 is from behind, 90 from its right).
			var parts := a.trim_prefix("--look=").split(",")
			look = Vector3(parts[0].to_float(), parts[1].to_float() if parts.size() > 1 else 6.0, parts[2].to_float() if parts.size() > 2 else 2.0)
		elif a.begins_with("--card="):
			# --card=farmer or --card=farmer:after puts that story card up.
			var want := a.trim_prefix("--card=").split(":")
			for patient: PatientData in GameState.level.patients:
				if patient.id == StringName(want[0]):
					main.hud.preview_card(patient, want.size() > 1 and want[1] == "after")
		elif a.begins_with("--plot="):
			# --plot=barn or --plot=barn:built puts that building's card up.
			var want := a.trim_prefix("--plot=").split(":")
			for building: BuildingData in GameState.level.buildings:
				if building.id == StringName(want[0]):
					main.hud.preview_project(building, want.size() > 1 and want[1] == "built")
		elif a == "--intro":
			main.hud.auto_dismiss = false
			Events.message.emit("Welcome to your town!", "Right now it is just a tent and a campfire.", Color(1.0, 0.85, 0.4))
		elif a == "--win":
			main.hud.show_celebration()  # the winning screen
		elif a == "--pad":
			Controls.using_gamepad = true  # show the gamepad picture
		elif a == "--bag":
			# A full trailer, and a few people met, to check everything fits.
			for patient: PatientData in GameState.level.patients.slice(0, GameState.level.bag_slots):
				GameState.add_items(patient.material if GameState.bag.size() % 2 == 0 else patient.required_items[0])
			for patient: PatientData in GameState.level.patients.slice(0, 3):
				GameState.met.append(patient.id)
			Events.call_list_changed.emit()
	if drive > 0.0:
		Input.action_press(&"accelerate")
		await _wait(drive)
	if top > 0.0:
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = top
		cam.far = 2000.0
		cam.position = bike.global_position + Vector3(0, 600, 0)
		cam.rotation_degrees = Vector3(-90, 0, 0)
		main.add_child(cam)
		cam.make_current()
		for n in main.get_children():
			if n is WorldEnvironment:
				n.environment.fog_enabled = false  # the haze would hide the map from up there
	if look != Vector3.ZERO:
		_release_all()
		bike.teleport(bike.global_position, bike.rotation.y)  # hold still for the picture
		var cam := Camera3D.new()
		cam.fov = 50.0
		main.add_child(cam)
		var around := bike.global_transform.basis.z.rotated(Vector3.UP, deg_to_rad(look.x))
		var focus := bike.global_position + Vector3(0, 1.1, 0)
		cam.global_position = focus + around * look.y + Vector3(0, look.z, 0)
		cam.look_at(focus)
		cam.make_current()
	var hold := 1.0
	for a in args:
		if a.begins_with("--cam="):
			# --cam=x,y,z,look_x,look_y,look_z: a fixed camera anywhere.
			var v := a.trim_prefix("--cam=").split(",")
			var cam := Camera3D.new()
			cam.fov = 55.0
			cam.far = 1000.0
			main.add_child(cam)
			cam.global_position = Vector3(v[0].to_float(), v[1].to_float(), v[2].to_float())
			cam.look_at(Vector3(v[3].to_float(), v[4].to_float(), v[5].to_float()))
			cam.make_current()
		if a.begins_with("--hold="):
			hold = a.trim_prefix("--hold=").to_float()  # seconds before the picture
	await _wait(hold)
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(path)
	print("saved %s" % path)
	get_tree().quit()
