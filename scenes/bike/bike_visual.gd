class_name BikeVisual
extends Node3D
## The motorcycle, its rider (a girl with long brown hair under her helmet)
## and the little wooden farm trailer she tows, built in code from rounded
## shapes. The bike leans into turns, pops a small wheelie when the turbo
## kicks in, squats and dives, and bounces on bumps and landings. The
## trailer is simulated as a towed thing on springs: it trails the hitch,
## fishtails when grip is low (mud, a drift), leans out of turns and
## bounces. Whatever is in the bag rides in the trailer.
## Looks only: nothing here changes where the bike goes.
##
## Layout (forward is -Z, origin on the ground under the middle): front
## wheel at z = -1.75, back wheel at z = -0.3, hitch at z = +0.2, trailer
## out to about z = +2.15.

const WHEEL_R := 0.42
const TRAILER_WHEEL_R := 0.34
## Hitch to the trailer's axle. Shorter swings round faster.
const TOW_LENGTH := 1.3
const SWING_LIMIT := 0.95
const MAX_LEAN := 0.45
## How many things the trailer shows (the bag's size).
const CARGO_SLOTS := 6

const DUST_ROAD := Color(0.78, 0.72, 0.62)
const DUST_GRASS := Color(0.74, 0.66, 0.42)
const DUST_MUD := Color(0.36, 0.25, 0.16)

var _bike: Node3D  ## leans and wheelies; its origin is where the back tyre meets the ground
var _body: Node3D  ## frame, tank, seat and rider: everything on the springs
var _fork: Node3D
var _rider: Node3D
var _hair: Node3D
var _scarf: Node3D
var _flame: MeshInstance3D
var _front_wheel: Node3D
var _rear_wheel: Node3D
var _trailer: Node3D
var _trailer_wheels: Array[Node3D] = []
var _cargo: Node3D
var _dust: CPUParticles3D
var _dust_mat: StandardMaterial3D
var _trailer_dust: CPUParticles3D
var _exhaust: CPUParticles3D
var _puff: CPUParticles3D

var _mats: Dictionary = {}
var _phase := 0.0
var _spin := 0.0
var _trailer_spin := 0.0
var _pitch := 0.0
var _lean := 0.0
var _wheelie := 0.0
var _wheelie_v := 0.0
var _squat := 0.0  ## body pitch from pulling away and braking
var _squat_v := 0.0
var _lift := 0.0  ## body bounce on its springs
var _lift_v := 0.0
var _swing := 0.0  ## trailer yaw relative to the bike
var _swing_v := 0.0
var _roll := 0.0  ## trailer lean
var _roll_v := 0.0
var _hop := 0.0  ## trailer bounce
var _hop_v := 0.0
var _last_forward := 0.0
var _was_boosting := false


func _ready() -> void:
	var paint := _mat(Color(0.08, 0.62, 0.66))  # teal
	paint.roughness = 0.35
	var cream := _mat(Color(0.97, 0.93, 0.82))
	var chrome := _mat(Color(0.8, 0.82, 0.86))
	chrome.metallic = 0.8
	chrome.roughness = 0.25
	var steel := _mat(Color(0.3, 0.31, 0.35))
	var black := _mat(Color(0.08, 0.08, 0.1))
	var leather := _mat(Color(0.3, 0.17, 0.1))
	var orange := _mat(Color(0.95, 0.5, 0.12))
	var red := _mat(Color(0.82, 0.14, 0.12))
	var wood := _mat(Color(0.62, 0.42, 0.24))
	var dark_wood := _mat(Color(0.42, 0.27, 0.15))
	var jacket := _mat(Color(0.75, 0.24, 0.16))  # a rust-red riding jacket
	var jeans := _mat(Color(0.2, 0.3, 0.5))
	var skin := _mat(Color(0.96, 0.78, 0.64))
	var hair := _mat(Color(0.4, 0.22, 0.1))
	var side_turn := Vector3(0, 0, PI / 2.0)  # lays a tube across the bike
	var long_turn := Vector3(PI / 2.0, 0, 0)  # lays a tube along it

	# --- The bike ---------------------------------------------------------------
	_bike = Node3D.new()
	_bike.position = Vector3(0, 0, -0.3)
	add_child(_bike)
	_rear_wheel = _wheel(_bike, Vector3(0, WHEEL_R, 0), WHEEL_R, 0.2, black, paint, cream)
	_rod(_bike, Vector3(0, 0.45, 0.3), Vector3(0, 0.45, 0.52), 0.035, steel)  # the hitch
	_ball(_bike, Vector3(0, 0.45, 0.5), Vector3(0.12, 0.12, 0.12), chrome)

	_body = Node3D.new()
	_bike.add_child(_body)
	# Frame: head to back axle, down to the engine, and the swing arms.
	_rod(_body, Vector3(0, 1.0, -1.1), Vector3(0, 0.62, -0.25), 0.05, steel)
	_rod(_body, Vector3(0, 1.0, -1.1), Vector3(0, 0.34, -0.95), 0.045, steel)
	_rod(_body, Vector3(0, 0.34, -0.95), Vector3(0, 0.34, -0.4), 0.045, steel)
	for x: float in [-0.16, 0.16]:
		_rod(_body, Vector3(x, 0.4, -0.45), Vector3(x, WHEEL_R, 0), 0.04, steel)
		_rod(_body, Vector3(x, 0.86, -0.15), Vector3(x, WHEEL_R, 0), 0.03, chrome)  # back springs
	# Engine: a block, a finned cylinder leaning forward, and a round cover.
	_box(_body, Vector3(0, 0.5, -0.68), Vector3(0.4, 0.34, 0.5), steel)
	_rod(_body, Vector3(0, 0.62, -0.72), Vector3(0, 0.84, -0.84), 0.15, chrome)
	for x: float in [-0.21, 0.21]:
		_tube(_body, Vector3(x, 0.48, -0.62), 0.14, 0.04, chrome, side_turn)
	# Tank, seat, back mudguard, tail light.
	_ball(_body, Vector3(0, 0.98, -0.82), Vector3(0.5, 0.42, 0.78), paint)
	_ball(_body, Vector3(0, 1.0, -0.82), Vector3(0.16, 0.42, 0.8), cream)  # a racing stripe
	_pill(_body, Vector3(0, 0.9, -0.22), 0.17, 0.78, leather, long_turn)
	var guard := _box(_body, Vector3(0, 0.9, 0.14), Vector3(0.28, 0.06, 0.5), paint)
	guard.rotation.x = -0.35
	_ball(_body, Vector3(0, 0.84, 0.4), Vector3(0.12, 0.1, 0.08), red)
	# Exhaust: a chrome pipe down the right side, with a fat end.
	_rod(_body, Vector3(0.2, 0.4, -0.85), Vector3(0.27, 0.36, -0.2), 0.05, chrome)
	_rod(_body, Vector3(0.27, 0.36, -0.2), Vector3(0.3, 0.44, 0.38), 0.075, chrome)
	_flame = _tube(_body, Vector3(0.31, 0.47, 0.62), 0.07, 0.4, _mat(Color(1.0, 0.6, 0.15), 2.5), Vector3(PI / 2.0 - 0.14, 0, 0), 0.0)
	_flame.visible = false
	# Foot pegs.
	_tube(_body, Vector3(0, 0.42, -0.5), 0.03, 0.74, chrome, side_turn)

	# --- The rider ----------------------------------------------------------------
	_rider = Node3D.new()
	_rider.position = Vector3(0, 0.97, -0.3)
	_body.add_child(_rider)
	_rod(_rider, Vector3(0, 0.0, 0.02), Vector3(0, 0.56, -0.2), 0.2, jacket, true)  # torso, leaning to the bars
	for x: float in [-1.0, 1.0]:
		_rod(_rider, Vector3(x * 0.25, 0.5, -0.2), Vector3(x * 0.33, 0.3, -0.48), 0.075, jacket, true)  # upper arm
		_rod(_rider, Vector3(x * 0.33, 0.3, -0.48), Vector3(x * 0.34, 0.3, -0.66), 0.065, jacket, true)  # forearm
		_ball(_rider, Vector3(x * 0.34, 0.3, -0.69), Vector3(0.15, 0.15, 0.15), leather)  # gloves
		_rod(_rider, Vector3(x * 0.13, -0.02, 0.0), Vector3(x * 0.29, -0.08, -0.42), 0.1, jeans, true)  # thigh
		_rod(_rider, Vector3(x * 0.29, -0.08, -0.42), Vector3(x * 0.31, -0.5, -0.24), 0.08, jeans, true)  # shin
		_ball(_rider, Vector3(x * 0.31, -0.55, -0.3), Vector3(0.17, 0.15, 0.32), leather)  # boots
	# Head: a face under an open helmet with a stripe and a little peak.
	var head := Vector3(0, 0.86, -0.3)
	_ball(_rider, head, Vector3(0.4, 0.42, 0.4), skin)
	_ball(_rider, head + Vector3(0, 0.07, 0.05), Vector3(0.5, 0.42, 0.5), cream)  # helmet
	_ball(_rider, head + Vector3(0, 0.09, 0.05), Vector3(0.14, 0.44, 0.52), orange)  # stripe
	var peak := _box(_rider, head + Vector3(0, 0.14, -0.24), Vector3(0.34, 0.04, 0.16), orange)
	peak.rotation.x = -0.2
	_ball(_rider, head + Vector3(0, -0.02, -0.2), Vector3(0.08, 0.08, 0.1), _mat(Color(0.95, 0.6, 0.55)))  # nose
	_ball(_rider, head + Vector3(0, -0.1, -0.17), Vector3(0.12, 0.045, 0.06), _mat(Color(0.85, 0.3, 0.35)))  # a smile
	for x: float in [-0.13, 0.13]:
		_ball(_rider, head + Vector3(x, -0.06, -0.15), Vector3(0.09, 0.07, 0.05), _mat(Color(1.0, 0.62, 0.62)))  # rosy cheeks
	for x: float in [-0.08, 0.08]:
		_ball(_rider, head + Vector3(x, 0.03, -0.185), Vector3(0.05, 0.06, 0.03), black)
	for x: float in [-0.2, 0.2]:
		_pill(_rider, head + Vector3(x, -0.12, 0.02), 0.07, 0.3, hair)  # a lock each side of her face
	# Long hair down her back, and a scarf: both stream out with speed.
	_hair = Node3D.new()
	_hair.position = head + Vector3(0, -0.06, 0.2)
	_rider.add_child(_hair)
	for x: float in [-0.11, 0.0, 0.11]:
		_pill(_hair, Vector3(x, -0.3, 0.02), 0.085, 0.7 - absf(x) * 1.2, hair)
	_ball(_hair, Vector3(0, -0.1, 0.02), Vector3(0.4, 0.34, 0.18), hair)
	_tube(_rider, Vector3(0, 0.63, -0.22), 0.2, 0.1, orange, Vector3(-0.35, 0, 0))  # scarf round her neck
	_scarf = Node3D.new()
	_scarf.position = Vector3(0.13, 0.62, -0.06)
	_rider.add_child(_scarf)
	_box(_scarf, Vector3(0, -0.02, 0.28), Vector3(0.15, 0.04, 0.56), orange)
	_box(_scarf, Vector3(0, -0.02, 0.6), Vector3(0.15, 0.04, 0.1), cream)

	# --- The front end: turns with the steering -------------------------------------
	_fork = Node3D.new()
	_fork.position = Vector3(0, 1.0, -1.1)
	_body.add_child(_fork)
	var axle := Vector3(0, WHEEL_R - 1.0, -0.35)
	for x: float in [-0.15, 0.15]:
		_rod(_fork, Vector3(x, 0.12, 0.04), Vector3(x, axle.y, axle.z), 0.045, chrome)
	_tube(_fork, Vector3(0, 0.1, 0.03), 0.045, 0.4, steel, side_turn)
	_front_wheel = _wheel(_fork, axle, WHEEL_R, 0.18, black, paint, cream)
	var front_guard := _box(_fork, axle + Vector3(0, WHEEL_R + 0.06, 0.02), Vector3(0.24, 0.05, 0.56), paint)
	front_guard.rotation.x = 0.1
	# Handlebars, grips, a mirror each side, and the headlight.
	_tube(_fork, Vector3(0, 0.28, 0.12), 0.03, 0.78, chrome, side_turn)
	_rod(_fork, Vector3(0, 0.1, 0.03), Vector3(0, 0.28, 0.12), 0.035, chrome)
	for x: float in [-0.36, 0.36]:
		_pill(_fork, Vector3(x, 0.28, 0.12), 0.045, 0.2, black, side_turn)
		_rod(_fork, Vector3(x * 0.8, 0.28, 0.12), Vector3(x * 0.95, 0.5, 0.08), 0.015, chrome)
		_ball(_fork, Vector3(x * 0.95, 0.52, 0.08), Vector3(0.15, 0.11, 0.04), chrome)
	_ball(_fork, Vector3(0, 0.02, -0.2), Vector3(0.32, 0.32, 0.3), chrome)
	_ball(_fork, Vector3(0, 0.02, -0.3), Vector3(0.25, 0.25, 0.14), _mat(Color(1.0, 0.95, 0.7), 1.2))

	# --- The trailer. It swings about the hitch, just behind the back wheel. ---------
	_trailer = Node3D.new()
	_trailer.position = Vector3(0, 0, 0.2)
	add_child(_trailer)
	_rod(_trailer, Vector3(0, 0.45, 0.0), Vector3(0, 0.47, 0.6), 0.04, steel)  # drawbar
	_box(_trailer, Vector3(0, 0.5, 1.25), Vector3(1.24, 0.08, 1.44), wood)  # the bed
	for x: float in [-0.6, 0.6]:
		_box(_trailer, Vector3(x, 0.63, 1.25), Vector3(0.06, 0.12, 1.44), wood)
		_box(_trailer, Vector3(x, 0.8, 1.25), Vector3(0.06, 0.12, 1.44), wood)
		for z: float in [0.6, 1.25, 1.9]:
			_box(_trailer, Vector3(x * 1.07, 0.7, z), Vector3(0.05, 0.42, 0.08), dark_wood)  # stakes
		_trailer_wheels.append(_wheel(_trailer, Vector3(x * 1.25, TRAILER_WHEEL_R, TOW_LENGTH), TRAILER_WHEEL_R, 0.14, black, dark_wood, cream))
	for z: float in [0.55, 1.95]:
		_box(_trailer, Vector3(0, 0.63, z), Vector3(1.2, 0.12, 0.06), wood)
		_box(_trailer, Vector3(0, 0.8, z), Vector3(1.2, 0.12, 0.06), wood)
	_tube(_trailer, Vector3(0, TRAILER_WHEEL_R, TOW_LENGTH), 0.03, 1.5, steel, side_turn)  # axle
	_ball(_trailer, Vector3(0, 0.72, 1.99), Vector3(0.16, 0.16, 0.05), red)  # a reflector on the tailboard
	_cargo = Node3D.new()
	_trailer.add_child(_cargo)

	# Fewer things to draw: each moving part's plain pieces become one mesh
	# per material.
	for part: Node3D in [_bike, _body, _rider, _fork, _trailer]:
		_merge(part)

	# --- Dust, exhaust ----------------------------------------------------------------
	_dust_mat = _particle_mat(DUST_GRASS)
	_dust = _particles(_bike, Vector3(0, 0.12, 0.25), 36, 0.6, _dust_mat, false)
	_dust.direction = Vector3(0, 0.6, 1)
	_dust.spread = 35.0
	_dust.initial_velocity_min = 1.5
	_dust.initial_velocity_max = 4.0
	_trailer_dust = _particles(_trailer, Vector3(0, 0.1, TOW_LENGTH + 0.3), 24, 0.5, _dust_mat, false)
	_trailer_dust.direction = Vector3(0, 0.6, 1)
	_trailer_dust.spread = 50.0
	_trailer_dust.initial_velocity_min = 1.0
	_trailer_dust.initial_velocity_max = 3.0
	_exhaust = _particles(_body, Vector3(0.31, 0.47, 0.45), 10, 0.7, _particle_mat(Color(0.8, 0.8, 0.82)), false)
	_exhaust.direction = Vector3(0, 0.5, 1)
	_exhaust.spread = 18.0
	_exhaust.initial_velocity_min = 0.6
	_exhaust.initial_velocity_max = 1.4
	_exhaust.gravity = Vector3(0, 1.2, 0)  # it drifts up
	_exhaust.emitting = true
	_puff = _particles(self, Vector3(0, 0.3, 0.2), 30, 0.6, _dust_mat, true)
	_puff.direction = Vector3.UP
	_puff.spread = 80.0
	_puff.initial_velocity_min = 2.5
	_puff.initial_velocity_max = 6.0

	var bike := get_parent() as Bike
	if bike != null:
		bike.bumped.connect(_on_thump)
		bike.landed.connect(_on_thump)
	Events.bag_changed.connect(_show_cargo)
	_show_cargo()


func animate(dt: float, bike: Bike) -> void:
	var speed := bike.speed()
	var forward := bike.forward_speed
	var grounded := bike.air_time < 0.08
	var pull := (forward - _last_forward) / maxf(dt, 0.0001)
	_last_forward = forward
	var stream := clampf(speed / 20.0, 0.0, 1.0)
	var ease := 1.0 - exp(-7.0 * dt)
	_phase += (speed * 0.9 + 0.2) * dt

	# --- Wheels and steering --------------------------------------------------------
	# Rolling forward (-Z) turns the top of the wheel forward. In the air the
	# back wheel keeps spinning under power.
	_spin = fposmod(_spin - forward / WHEEL_R * dt, TAU)
	_trailer_spin = fposmod(_trailer_spin - forward / TRAILER_WHEEL_R * dt, TAU)
	_front_wheel.rotation.x = _spin
	_rear_wheel.rotation.x = _spin
	for wheel in _trailer_wheels:
		wheel.rotation.x = _trailer_spin
	_fork.rotation.y = lerpf(_fork.rotation.y, -bike.steer * 0.5, 1.0 - exp(-12.0 * dt))

	# --- Lean, wheelie, squat, bounce -----------------------------------------------
	# Into the turn, harder the faster it is taken; a touch even standing still.
	var want_lean := clampf(bike.yaw_rate * forward * 0.022 - bike.steer * 0.05, -MAX_LEAN, MAX_LEAN)
	if not grounded:
		want_lean *= 0.4
	_lean = lerpf(_lean, want_lean, 1.0 - exp(-8.0 * dt))
	if bike.boosting and not _was_boosting and grounded:
		_wheelie_v += 2.6  # the turbo kicks: up comes the front wheel
	_was_boosting = bike.boosting
	var hold := 0.1 if bike.boosting and grounded else 0.0
	_wheelie_v += (-70.0 * (_wheelie - hold) - 9.0 * _wheelie_v) * dt
	_wheelie = clampf(_wheelie + _wheelie_v * dt, -0.04, 0.42)
	_bike.rotation.z = _lean
	_bike.rotation.x = _wheelie
	# The body on its springs: tail down pulling away, nose down under braking.
	_squat_v += (-60.0 * _squat - 9.0 * _squat_v + clampf(pull, -30.0, 30.0) * 0.2) * dt
	_squat = clampf(_squat + _squat_v * dt, -0.09, 0.08)
	if grounded:
		var rough := 0.02 if bike.surface == &"road" else 0.06
		_lift_v += randf_range(-1.0, 1.0) * speed * rough
	_lift_v += (-150.0 * _lift - 11.0 * _lift_v) * dt
	_lift = clampf(_lift + _lift_v * dt, -0.08, 0.25)
	_body.rotation.x = _squat
	# The engine's idle shiver fades as she gets going.
	_body.position.y = _lift + sin(_phase * 9.0 + Time.get_ticks_msec() * 0.03) * 0.006 * (1.0 - stream)

	# Nose up on ramps and going up in the air, down coming back to earth.
	var want_pitch := 0.0
	if speed > 0.5:
		want_pitch = clampf(atan2(bike.velocity.y, maxf(speed, 4.0)), -0.5, 0.5)
		if forward < 0.0:
			want_pitch = -want_pitch
	_pitch = lerpf(_pitch, want_pitch, 1.0 - exp(-10.0 * dt))
	rotation.x = _pitch

	# --- The rider ------------------------------------------------------------------
	# She leans further into the turn than the bike, tucks down with speed
	# and on the turbo, and is thrown about a little by the bumps.
	_rider.rotation.z = lerpf(_rider.rotation.z, _lean * 0.4, 1.0 - exp(-6.0 * dt))
	var tuck := -0.12 * stream - (0.14 if bike.boosting else 0.0)
	_rider.rotation.x = lerpf(_rider.rotation.x, tuck - _squat * 1.5 + _lift_v * 0.03, 1.0 - exp(-9.0 * dt))
	_hair.rotation.x = lerpf(_hair.rotation.x, -(0.05 + stream * 1.1 + sin(_phase * 1.5) * 0.1 * stream), ease)
	_hair.rotation.z = lerpf(_hair.rotation.z, -_lean * 0.8 + sin(_phase * 1.1) * 0.08 * stream, ease)
	_scarf.rotation.x = lerpf(_scarf.rotation.x, 1.1 - stream * 1.05 + sin(_phase * 1.7) * 0.12 * stream, ease)
	_scarf.rotation.y = lerpf(_scarf.rotation.y, -_lean * 0.5 + sin(_phase * 1.1) * 0.2 * stream, ease)

	# --- The towed trailer ------------------------------------------------------------
	# It wants to trail straight behind wherever the hitch is going. How
	# quickly it gets there depends on how well its tyres bite: on the road
	# it tracks, in mud and in a drift it swings wide and wags back.
	var bite := 12.0
	if not grounded:
		bite = 1.5
	elif bike.drifting:
		bite = 3.0
	elif bike.surface == &"mud":
		bite = 2.5
	elif bike.surface == &"grass":
		bite = 8.0
	var trail := atan2(-bike.side_speed, maxf(absf(forward), 2.0))
	var want_v := -(maxf(speed, 0.0) / TOW_LENGTH) * sin(_swing - trail) - bike.yaw_rate
	_swing_v = lerpf(_swing_v, want_v, 1.0 - exp(-bite * dt))
	_swing += _swing_v * dt
	if absf(_swing) > SWING_LIMIT:
		_swing = signf(_swing) * SWING_LIMIT
		_swing_v *= -0.35  # the drawbar stops it and knocks it back
	_trailer.rotation.y = _swing
	# Thrown outwards by the turn and by its own swinging.
	var thrown := forward * bike.yaw_rate * 0.35 + _swing_v * 1.6
	_roll_v += (-70.0 * _roll - 7.0 * _roll_v - thrown) * dt
	_roll = clampf(_roll + _roll_v * dt, -0.3, 0.3)
	if grounded:
		var rattle := 0.04 if bike.surface == &"road" else 0.1
		_hop_v += randf_range(-1.0, 1.0) * speed * rattle
	_hop_v += (-140.0 * _hop - 9.0 * _hop_v) * dt
	_hop = clampf(_hop + _hop_v * dt, -0.05, 0.6)
	_trailer.rotation.z = _roll
	_trailer.rotation.x = _hop_v * 0.02
	_trailer.position.y = maxf(_hop, 0.0)
	# The load jiggles with the trailer.
	_cargo.position.y = maxf(_hop_v * 0.012, 0.0)

	# --- Dust, mud, exhaust -------------------------------------------------------------
	var kicking := false
	match bike.surface:
		&"grass":
			_dust_mat.albedo_color = DUST_GRASS
			kicking = speed > 4.0
		&"mud":
			_dust_mat.albedo_color = DUST_MUD
			kicking = speed > 2.0
		_:
			_dust_mat.albedo_color = DUST_ROAD
			kicking = bike.boosting and speed > 6.0
	if bike.drifting and speed > 3.0:
		kicking = true
	kicking = kicking and grounded
	_dust.emitting = kicking
	_dust.initial_velocity_max = 4.0 + speed * 0.2 + (3.0 if bike.drifting else 0.0)
	_trailer_dust.emitting = kicking and bike.surface != &"road"
	_exhaust.speed_scale = 1.0 + stream + (1.5 if bike.boosting else 0.0)
	_flame.visible = bike.boosting
	if bike.boosting:
		var flicker := 0.8 + 0.4 * absf(sin(_phase * 3.0))
		_flame.scale = Vector3(flicker, flicker * 1.2, flicker)


## Everything at rest (after a teleport).
func settle() -> void:
	_lean = 0.0
	_wheelie = 0.0
	_wheelie_v = 0.0
	_squat = 0.0
	_squat_v = 0.0
	_lift = 0.0
	_lift_v = 0.0
	_swing = 0.0
	_swing_v = 0.0
	_roll = 0.0
	_roll_v = 0.0
	_hop = 0.0
	_hop_v = 0.0
	_pitch = 0.0
	_last_forward = 0.0


## A wall or a landing: the bike bounces on its springs, and the trailer
## jumps, rocks and whips its tail.
func _on_thump(strength: float) -> void:
	var hit := clampf(strength / 12.0, 0.25, 1.0)
	_lift_v += 2.2 * hit
	_hop_v += 4.5 * hit
	var side := signf(_swing) if absf(_swing) > 0.05 else (1.0 if randf() > 0.5 else -1.0)
	_swing_v += side * 3.0 * hit
	_roll_v += -side * 2.5 * hit
	_puff.restart()
	_puff.emitting = true


## What is in the bag rides in the trailer: its picture standing up in the
## bed, or a coloured crate if it has none.
func _show_cargo() -> void:
	for child in _cargo.get_children():
		_cargo.remove_child(child)
		child.queue_free()
	var bag: Array[ItemData] = GameState.bag
	for i in mini(bag.size(), CARGO_SLOTS):
		var item := bag[i]
		if item == null:
			continue
		var at := Vector3(-0.28 if i % 2 == 0 else 0.28, 0.54, 0.85 + floorf(i * 0.5) * 0.4)
		var picture := Art.item(item.id)
		if picture != null:
			var sprite := Sprite3D.new()
			sprite.texture = picture
			sprite.pixel_size = 0.56 / maxf(picture.get_height(), 1.0)
			sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			sprite.shaded = false
			sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
			sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sprite.position = at + Vector3(0, 0.3, 0)
			_cargo.add_child(sprite)
		else:
			var crate := _box(_cargo, at + Vector3(0, 0.19, 0), Vector3(0.38, 0.38, 0.34), _mat(item.color))
			crate.rotation.y = (i * 0.37) - 0.5


# --- Small builders ----------------------------------------------------------------------

## A wheel that spins about its axle: set `rotation.x` on what this returns.
## The pale bars across the hub are there so the spinning shows.
func _wheel(parent: Node3D, at: Vector3, radius: float, width: float, tyre_mat: Material, hub_mat: Material,
		spoke_mat: Material) -> Node3D:
	var spinner := Node3D.new()
	spinner.position = at
	parent.add_child(spinner)
	var tyre := TorusMesh.new()
	tyre.inner_radius = radius - width
	tyre.outer_radius = radius
	tyre.rings = 20
	tyre.ring_segments = 8
	var tyre_at := MeshInstance3D.new()
	tyre_at.mesh = tyre
	tyre_at.rotation.z = PI / 2.0
	tyre_at.scale = Vector3(1.0, 1.25, 1.0)  # a fat tyre
	tyre_at.material_override = tyre_mat
	spinner.add_child(tyre_at)
	_tube(spinner, Vector3.ZERO, radius - width * 0.9, width * 0.5, hub_mat, Vector3(0, 0, PI / 2.0))
	for turn: float in [0.0, PI / 2.0]:
		var bar := _box(spinner, Vector3.ZERO, Vector3(width * 0.62, (radius - width * 0.8) * 2.0, 0.07), spoke_mat)
		bar.rotation.x = turn
	return spinner


## A ball, or an egg: `size` is its width, height and depth.
func _ball(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 16
	mesh.rings = 8
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.scale = size
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## A round-ended sausage, upright unless turned. `length` is end to end.
func _pill(parent: Node3D, at: Vector3, radius: float, length: float, mat: Material, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(length, radius * 2.0)
	mesh.radial_segments = 14
	mesh.rings = 4
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.rotation = turn
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## A flat-ended tube, upright unless turned. A different `top` radius makes
## it a cone or a taper.
func _tube(parent: Node3D, at: Vector3, radius: float, length: float, mat: Material, turn: Vector3 = Vector3.ZERO,
		top: float = -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0.0 else top
	mesh.height = length
	mesh.radial_segments = 14
	mesh.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.rotation = turn
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## A tube from one point to another; `rounded` gives it round ends (a limb).
func _rod(parent: Node3D, from: Vector3, to: Vector3, radius: float, mat: Material, rounded: bool = false) -> MeshInstance3D:
	var length := from.distance_to(to)
	var mi: MeshInstance3D
	if rounded:
		mi = _pill(parent, (from + to) * 0.5, radius, length + radius * 2.0, mat)
	else:
		mi = _tube(parent, (from + to) * 0.5, radius, length, mat)
	var up := (to - from).normalized()
	var side := up.cross(Vector3.FORWARD)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	mi.basis = Basis(side, up, side.cross(up))
	return mi


func _box(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.material_override = mat
	parent.add_child(mi)
	return mi


## One material per colour, shared, so pieces of the same colour can merge.
func _mat(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f" % [color.to_html(), glow]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m


## Joins a part's unscaled pieces into one mesh per material. Only its direct
## children: anything under its own node (wheels, hair, scarf, cargo) moves
## by itself and is left alone, as are stretched pieces (balls), whose
## shading would not survive.
func _merge(parent: Node3D) -> void:
	var groups: Dictionary = {}  ## Material -> Array of MeshInstance3D
	for child in parent.get_children():
		var mi := child as MeshInstance3D
		if mi == null or mi.material_override == null or mi == _flame:
			continue
		if not mi.scale.is_equal_approx(Vector3.ONE):
			continue
		if not groups.has(mi.material_override):
			groups[mi.material_override] = []
		groups[mi.material_override].append(mi)
	for mat: Material in groups:
		var list: Array = groups[mat]
		if list.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for mi: MeshInstance3D in list:
			st.append_from(mi.mesh, 0, mi.transform)
		var merged := MeshInstance3D.new()
		merged.mesh = st.commit()
		merged.material_override = mat
		parent.add_child(merged)
		for mi: MeshInstance3D in list:
			parent.remove_child(mi)
			mi.queue_free()


func _particle_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	return mat


func _particles(parent: Node3D, at: Vector3, amount: int, life: float, mat: StandardMaterial3D, one_shot: bool) -> CPUParticles3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.09
	mesh.height = 0.18
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.material = mat
	var p := CPUParticles3D.new()
	p.mesh = mesh
	p.position = at
	p.amount = amount
	p.lifetime = life
	p.one_shot = one_shot
	p.explosiveness = 0.9 if one_shot else 0.0
	p.emitting = false
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	parent.add_child(p)
	return p
