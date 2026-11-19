extends Node3D
## One game: builds the countryside, the bike, the camera, the rules and the
## HUD, then starts. Restarting just reloads this scene, so no state is left
## over from the last game.

## For testing: start with this many people already helped and buildings
## already built. 0 is the real game, from the tent and the campfire.
const START_AT_STAGE := 5

const BikeScene: PackedScene = preload("res://scenes/bike/bike.tscn")
const DevRunner := preload("res://scripts/dev/dev_runner.gd")

var town: Town
var bike: Bike
var camera: ChaseCamera
var hud: Hud
var level: LevelConfig

var _leaves: GPUParticles3D


func _ready() -> void:
	level = GameData.build()
	GameState.start_run(level)
	var testing := (OS.get_cmdline_user_args().is_empty() or "--teststart" in OS.get_cmdline_user_args()) and START_AT_STAGE > 0
	if testing:
		GameState.skip_to(START_AT_STAGE)
	_build_afternoon()

	town = Town.new()
	town.name = "Town"
	town.level = level
	add_child(town)

	bike = BikeScene.instantiate() as Bike
	bike.position = Town.START
	bike.rotation.y = Town.START_YAW
	bike.surface_query = town.surface_at
	add_child(bike)
	var engine := BikeAudio.new()
	engine.name = "BikeAudio"
	engine.bike = bike
	bike.add_child(engine)

	camera = ChaseCamera.new()
	camera.name = "ChaseCamera"
	camera.target = bike
	add_child(camera)

	var rules := Rules.new()
	rules.name = "Rules"
	add_child(rules)

	hud = Hud.new()
	hud.name = "Hud"
	hud.bike = bike
	hud.town = town
	hud.auto_dismiss = not OS.get_cmdline_user_args().is_empty()  # dev runs do not stop to read
	add_child(hud)

	_build_leaf_fall()
	Events.restart_requested.connect(_restart)
	Events.run_finished.connect(_on_run_finished)
	Events.call_list_changed.emit()
	if testing:
		Events.message.emit("Testing from building %d" % (START_AT_STAGE + 1),
				"The first %d people are helped and the first %d buildings are built. (Set START_AT_STAGE to 0 in scenes/main/main.gd for the real game.)" % [START_AT_STAGE, START_AT_STAGE],
				Color(1.0, 0.85, 0.4))
	else:
		Events.message.emit("Welcome to your town!",
				"Right now it is just a tent and a campfire. The people of Harvest Town have everything you need to build it, but each of them needs a little help first.",
				Color(1.0, 0.85, 0.4))

	if not OS.get_cmdline_user_args().is_empty():
		var dev := DevRunner.new()
		dev.main = self
		add_child(dev)


func _process(_dt: float) -> void:
	# The leaves fall around the camera rather than over the whole map.
	if _leaves != null and camera != null:
		var cam := camera.camera
		_leaves.global_position = cam.global_position - cam.global_transform.basis.z * 14.0 + Vector3.UP * 9.0


func _on_run_finished(_tick: int) -> void:
	bike.control_enabled = false


func _restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


## A sunny afternoon in the fall: a low, warm sun, a soft blue sky, long
## shadows, and a golden haze in the distance (which also lets the camera
## stop drawing at VIEW_DISTANCE without a visible edge).
func _build_afternoon() -> void:
	var haze := Color(0.8, 0.74, 0.62)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.3, 0.52, 0.85)
	sky_mat.sky_horizon_color = haze
	sky_mat.ground_bottom_color = Color(0.5, 0.45, 0.3)
	sky_mat.ground_horizon_color = haze
	sky_mat.sun_angle_max = 12.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.9)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = false  # a glow pass costs a quarter of the frame on a small GPU
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = haze
	env.fog_depth_begin = 130.0
	env.fog_depth_end = ChaseCamera.VIEW_DISTANCE - 20.0
	env.fog_depth_curve = 1.6
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 40, 0)
	sun.light_color = Color(1.0, 0.9, 0.72)
	sun.light_energy = 0.4
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS  # 4 splits draws every caster 4 times
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)


func _build_leaf_fall() -> void:
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(30, 10, 30)
	mat.direction = Vector3(0.5, -1, 0.2)
	mat.spread = 25.0
	mat.initial_velocity_min = 1.0
	mat.initial_velocity_max = 2.5
	mat.gravity = Vector3(0.4, -0.6, 0)
	mat.angle_min = 0.0
	mat.angle_max = 360.0
	mat.angular_velocity_min = -120.0
	mat.angular_velocity_max = 120.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.95, 0.65, 0.12))
	ramp.set_color(1, Color(0.8, 0.22, 0.1))
	ramp.add_point(0.5, Color(0.9, 0.42, 0.1))
	var colors := GradientTexture1D.new()
	colors.gradient = ramp
	mat.color_initial_ramp = colors
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.22, 0.16)
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	leaf_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	leaf_mat.vertex_color_use_as_albedo = true
	leaf.material = leaf_mat
	_leaves = GPUParticles3D.new()
	_leaves.process_material = mat
	_leaves.draw_pass_1 = leaf
	_leaves.amount = 260
	_leaves.lifetime = 8.0
	_leaves.preprocess = 8.0
	_leaves.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 50, 80))
	_leaves.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_leaves)
