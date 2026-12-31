extends Node

const SimScript = preload("res://scripts/sim.gd")

var sim
var world: Node3D
var camera: Camera3D
var hud: CanvasLayer
var title_layer: CanvasLayer
var playing := false
var quality := 1 # 0 low, 1 high
var sound_on := false
var actors := {}
var telegraphs := {}
var fire_light: OmniLight3D
var fire_mesh: MeshInstance3D
var firebrand_beam: MeshInstance3D
var click_marker: MeshInstance3D
var cam_pos := Vector3(-7.5, 9.5, 8.5)
var cam_yaw := -0.72
var cam_pitch := 0.92
var cam_dist := 12.5
var orbit_drag := false
var shot_mode := ""
var shot_frames := 0
var demo := false
var audio_players := {}
var occluders: Array = []
var firebrand_core: MeshInstance3D
var firebrand_bits: CPUParticles3D
var firebrand_flame: Node3D
var firebrand_tongues: Array = []

func _ready() -> void:
	_parse_args()
	_build_audio()
	_show_title()
	if shot_mode != "" or demo:
		_start_game()
		_apply_shot_setup()

func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_mode = a.substr(7)
		elif a == "--demo":
			demo = true
		elif a == "--quality=low":
			quality = 0

func _show_title() -> void:
	playing = false
	if world:
		world.queue_free()
		world = null
	if hud:
		hud.queue_free()
		hud = null
	_build_world(true)
	title_layer = CanvasLayer.new()
	add_child(title_layer)
	var root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_layer.add_child(root)
	var dim = ColorRect.new()
	dim.color = Color(0.06, 0.05, 0.04, 0.18)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var box = VBoxContainer.new()
	box.position = Vector2(72, 140)
	box.add_theme_constant_override("separation", 12)
	root.add_child(box)
	var eyebrow = _label("A SOLO ACTION RPG", 16, Color(0.86, 0.62, 0.32))
	var title = _label("Cinderborn", 64, Color(0.95, 0.90, 0.80))
	title.add_theme_font_override("font", load("res://assets/fonts/NotoSerif-Bold.ttf"))
	var sub = _label("A borrowed name.\nA flame no crown can own.", 22, Color(0.82, 0.76, 0.66))
	box.add_child(eyebrow)
	box.add_child(title)
	box.add_child(sub)
	box.add_child(_button("New Game", _start_game))
	box.add_child(_button("How to Play", _show_help))
	var hint = _label("WASD or click to move · arrows or middle mouse orbit · scroll zoom · Space steel · 2 Firebrand · E talk", 14, Color(0.78, 0.70, 0.56))
	hint.position = Vector2(72, 640)
	root.add_child(hint)

func _show_help() -> void:
	if title_layer:
		title_layer.queue_free()
	title_layer = CanvasLayer.new()
	add_child(title_layer)
	var root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_layer.add_child(root)
	var panel = ColorRect.new()
	panel.color = Color(0.08, 0.07, 0.07, 0.92)
	panel.position = Vector2(80, 60)
	panel.size = Vector2(1120, 600)
	root.add_child(panel)
	var text = _label("Move with WASD or click the ground. Click an enemy or press Tab to target.\nArrow keys or middle mouse orbit the camera. Scroll zooms.\nSpace or 1 strikes with Steel. 2 casts Firebrand and raises suspicion.\n3 Mends. 4 Veilsteps through a marked strike. Q drinks a draught.\nE talks or rests at the hearth. Leave red ground before the hit lands.\nThe Arbiter braces, then opens for 2.4 seconds after each attack.\nEsc returns.", 22, Color(0.93, 0.88, 0.76))
	text.position = Vector2(110, 90)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(1060, 480)
	root.add_child(text)
	var back = _button("Back", _show_title)
	back.position = Vector2(110, 580)
	root.add_child(back)

func _start_game() -> void:
	if title_layer:
		title_layer.queue_free()
		title_layer = null
	sim = SimScript.new()
	playing = true
	_build_world(false)
	_build_hud()
	_play("ui")

func _build_world(cinematic: bool) -> void:
	if world:
		world.queue_free()
	world = Node3D.new()
	world.name = "World"
	add_child(world)
	actors.clear()
	telegraphs.clear()
	occluders.clear()

	var env = WorldEnvironment.new()
	var we = Environment.new()
	we.background_mode = Environment.BG_SKY
	var sky = Sky.new()
	var sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky.sky_material = sky_mat
	we.sky = sky
	we.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.ambient_light_color = Color(0.50, 0.50, 0.46)
	we.ambient_light_energy = 0.95
	we.fog_enabled = true
	we.fog_light_color = Color(0.40, 0.38, 0.34)
	we.fog_density = 0.008 if quality == 1 else 0.005
	we.fog_aerial_perspective = 0.55
	we.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = we
	world.add_child(env)

	var sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.light_energy = 1.28
	sun.shadow_enabled = quality == 1
	sun.directional_shadow_max_distance = 55.0
	sun.rotation_degrees = Vector3(-46, 125, 0)
	world.add_child(sun)

	var fill = DirectionalLight3D.new()
	fill.light_color = Color(0.45, 0.52, 0.62)
	fill.light_energy = 0.22
	fill.rotation_degrees = Vector3(-50, -40, 0)
	world.add_child(fill)

	var road_light = OmniLight3D.new()
	road_light.light_color = Color(0.55, 0.48, 0.42)
	road_light.light_energy = 2.4
	road_light.omni_range = 16.0
	road_light.position = Vector3(24.0, 4.0, 0.0)
	world.add_child(road_light)
	var arena_light = OmniLight3D.new()
	arena_light.light_color = Color(0.62, 0.42, 0.32)
	arena_light.light_energy = 2.2
	arena_light.omni_range = 18.0
	arena_light.position = Vector3(68.0, 5.0, 0.0)
	world.add_child(arena_light)

	_build_terrain()
	_build_water()
	_place_camp()
	_place_forest()
	_place_road_and_arena()
	_spawn_fire()

	camera = Camera3D.new()
	camera.fov = 38.0
	camera.near = 0.1
	camera.far = 180.0
	world.add_child(camera)
	if cinematic:
		_place_title_tableau()
		camera.position = Vector3(-5.4, 3.8, 6.6)
		camera.look_at(Vector3(0.2, 1.15, 0.1))
	else:
		_spawn_actors()
		_place_camera_now()

func _build_terrain() -> void:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n = 72
	var size = 100.0
	var origin = Vector3(-18, 0, -28)
	for z in n:
		for x in n:
			var p00 = _terrain_point(origin, size, n, x, z)
			var p10 = _terrain_point(origin, size, n, x + 1, z)
			var p01 = _terrain_point(origin, size, n, x, z + 1)
			var p11 = _terrain_point(origin, size, n, x + 1, z + 1)
			_tri(st, p00, p10, p11)
			_tri(st, p00, p11, p01)
	st.generate_normals()
	var mesh = st.commit()
	var mi = MeshInstance3D.new()
	mi.mesh = mesh
	var mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain.gdshader")
	mi.material_override = mat
	world.add_child(mi)

	var body = StaticBody3D.new()
	var col = CollisionShape3D.new()
	var shape = ConcavePolygonShape3D.new()
	shape.set_faces(mesh.get_faces())
	col.shape = shape
	body.add_child(col)
	world.add_child(body)

func _terrain_point(origin: Vector3, size: float, n: int, x: int, z: int) -> Vector3:
	var wx = origin.x + size * float(x) / float(n)
	var wz = origin.z + size * float(z) / float(n)
	return Vector3(wx, _height(wx, wz), wz)

func _height(x: float, z: float) -> float:
	var h = 0.0
	h += 0.16 * sin(x * 0.07) * cos(z * 0.09)
	h += 0.06 * sin(x * 0.19 + 1.7) * sin(z * 0.15)
	# Camp sits on a gentle shelf.
	var camp = Vector2(x, z).length()
	h += clamp(1.0 - camp / 14.0, 0.0, 1.0) * 0.35
	# River cut.
	if x > 39.5 and x < 48.5:
		h -= 1.6 * (1.0 - abs(x - 44.0) / 4.5)
	# Arena is a flat stone shelf.
	var arena = Vector2(x - 68.0, z).length()
	if arena < 12.0:
		h = lerp(h, 0.15, 1.0 - arena / 12.0)
	# Road stays readable.
	if abs(z) < 3.2 and x > -2.0 and x < 78.0 and not (x > 40.0 and x < 48.0):
		h *= 0.35
	return h

func _ground_color(x: float, z: float) -> Color:
	var grass = Color(0.30, 0.38, 0.22)
	var dirt = Color(0.42, 0.32, 0.20)
	var ash = Color(0.34, 0.31, 0.27)
	var stone = Color(0.40, 0.39, 0.36)
	var wobble = 0.04 * sin(x * 0.35) * cos(z * 0.31)
	grass = grass.lightened(wobble)
	var road = 1.0 - smoothstep(1.6, 3.4, abs(z))
	if x < -1.0 or x > 76.0:
		road = 0.0
	var camp = 1.0 - smoothstep(6.5, 11.0, Vector2(x, z).length())
	var arena = 1.0 - smoothstep(7.5, 11.5, Vector2(x - 68.0, z).length())
	var col = grass.lerp(dirt, road)
	col = col.lerp(ash, camp * 0.72)
	col = col.lerp(stone, arena)
	if x > 40.0 and x < 48.0:
		col = col.lerp(Color(0.24, 0.28, 0.22), 0.55)
	return col

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.set_color(_ground_color(a.x, a.z))
	st.add_vertex(a)
	st.set_color(_ground_color(b.x, b.z))
	st.add_vertex(b)
	st.set_color(_ground_color(c.x, c.z))
	st.add_vertex(c)

func _build_water() -> void:
	var mi = MeshInstance3D.new()
	var plane = PlaneMesh.new()
	plane.size = Vector2(10.0, 56.0)
	mi.mesh = plane
	mi.position = Vector3(44.0, -0.85, 0.0)
	var mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	mi.material_override = mat
	world.add_child(mi)

func _instance_model(path: String, pos: Vector3, yaw := 0.0, scale := 1.0) -> Node3D:
	var packed: PackedScene = load(path)
	var node: Node3D = packed.instantiate()
	node.position = pos
	node.rotation.y = yaw
	node.scale = Vector3.ONE * scale
	world.add_child(node)
	_use_vertex_colors(node)
	return node

func _use_vertex_colors(node: Node) -> void:
	if node is MeshInstance3D and node.mesh:
		for i in node.mesh.get_surface_count():
			var src = node.get_active_material(i)
			var mat: StandardMaterial3D
			if src is StandardMaterial3D:
				mat = src.duplicate()
			else:
				mat = StandardMaterial3D.new()
			mat.vertex_color_use_as_albedo = true
			mat.albedo_color = Color.WHITE
			mat.roughness = 0.9
			mat.metallic = 0.0
			node.set_surface_override_material(i, mat)
	for child in node.get_children():
		_use_vertex_colors(child)

func _place_camp() -> void:
	_instance_model("res://assets/models/campfire.glb", Vector3(0, _height(0, 0), 0))
	_instance_model("res://assets/models/tent.glb", Vector3(-5.2, _height(-5.2, -3.4), -3.4), 0.4, 1.05)
	_instance_model("res://assets/models/tent.glb", Vector3(5.6, _height(5.6, -3.8), -3.8), -0.5, 0.95)
	_instance_model("res://assets/models/tent.glb", Vector3(-6.0, _height(-6.0, 4.2), 4.2), 2.4, 1.15)
	_instance_model("res://assets/models/lean_to.glb", Vector3(6.4, _height(6.4, 4.6), 4.6), -0.8)
	_instance_model("res://assets/models/crate.glb", Vector3(-3.4, _height(-3.4, -2.2), -2.2), 0.3)
	_instance_model("res://assets/models/barrel.glb", Vector3(4.2, _height(4.2, 2.2), 2.2))
	_instance_model("res://assets/models/log.glb", Vector3(-1.8, _height(-1.8, 1.6), 1.6), 0.6)
	_instance_model("res://assets/models/stump.glb", Vector3(2.2, _height(2.2, 2.8), 2.8))
	# Foreground tent like the concept framing.
	_instance_model("res://assets/models/tent.glb", Vector3(-8.4, _height(-8.4, 7.2), 7.2), 0.9, 1.25)
	for i in 5:
		var fx = -8.0 + i * 3.4
		_occlude(_instance_model("res://assets/models/fence.glb", Vector3(fx, _height(fx, -7.2), -7.2), 0.0, 1.0))
	# Forest wall behind camp.
	for i in 14:
		var x = -14.0 + i * 1.7
		var z = -10.5 - (i % 3) * 1.4
		var tree = "res://assets/models/oak.glb" if i % 4 == 0 else "res://assets/models/pine.glb"
		_occlude(_instance_model(tree, Vector3(x, _height(x, z), z), i * 0.4, 1.05 + (i % 3) * 0.1))

func _place_forest() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 137
	var count = 110 if quality == 1 else 50
	for i in count:
		var x = rng.randf_range(-16.0, 80.0)
		var z = rng.randf_range(-22.0, 22.0)
		if abs(z) < 9.0 and x > -2.0:
			continue
		if Vector2(x, z).length() < 10.0:
			continue
		if x > 39.0 and x < 49.0:
			continue
		if Vector2(x - 68.0, z).length() < 12.0:
			continue
		var s = rng.randf_range(0.9, 1.35)
		var tree = "res://assets/models/oak.glb" if rng.randf() > 0.62 else "res://assets/models/pine.glb"
		_occlude(_instance_model(tree, Vector3(x, _height(x, z), z), rng.randf() * TAU, s))
		if rng.randf() > 0.72:
			_instance_model("res://assets/models/rock.glb", Vector3(x + 1.2, _height(x + 1.2, z), z + 0.6), rng.randf() * TAU, rng.randf_range(0.7, 1.2))

func _place_road_and_arena() -> void:
	_instance_model("res://assets/models/bridge.glb", Vector3(44.0, _height(44.0, 0.0) + 0.05, 0.0))
	for i in 8:
		var a = i / 8.0 * TAU
		var x = 68.0 + cos(a) * 9.0
		var z = sin(a) * 9.0
		var broken = i % 3 == 0
		_instance_model("res://assets/models/broken_pillar.glb" if broken else "res://assets/models/pillar.glb", Vector3(x, _height(x, z), z), a)
	for i in 6:
		var x = 14.0 + i * 4.0
		_instance_model("res://assets/models/rock.glb", Vector3(x, _height(x, 5.5), 5.5), i * 0.4, 0.8)
	for i in 8:
		var x = 12.0 + i * 3.2
		_occlude(_instance_model("res://assets/models/fence.glb", Vector3(x, _height(x, 4.6), 4.6), 0.0, 1.0))
		_occlude(_instance_model("res://assets/models/fence.glb", Vector3(x, _height(x, -4.6), -4.6), 0.0, 1.0))

func _occlude(node: Node3D) -> void:
	occluders.append(node)

func _place_title_tableau() -> void:
	var ash = _make_actor("res://assets/models/ash.glb", 0.6, 1.6, 1.18)
	ash.rotation.y = 0.4
	var rook = _make_actor("res://assets/models/rook.glb", 2.4, -1.2, 1.2)
	rook.rotation.y = 3.4
	var iona = _make_actor("res://assets/models/iona.glb", -2.2, 1.4, 1.12)
	iona.rotation.y = 0.8
	_play_idle(ash)
	_play_idle(rook)
	_play_idle(iona)

func _play_idle(node: Node3D) -> void:
	var player := _find_anim(node)
	if player and player.has_animation("idle"):
		player.play("idle")

func _spawn_fire() -> void:
	fire_light = OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.55, 0.22)
	fire_light.light_energy = 3.6
	fire_light.omni_range = 14.0
	fire_light.shadow_enabled = quality == 1
	fire_light.position = Vector3(0, 1.1, 0)
	world.add_child(fire_light)
	# Mesh flame reads as fire on the Compatibility renderer, which has no glow pass.
	var flame_root = Node3D.new()
	flame_root.position = Vector3(0, 0.55, 0)
	world.add_child(flame_root)
	var core = MeshInstance3D.new()
	var core_mesh = SphereMesh.new()
	core_mesh.radius = 0.38
	core_mesh.height = 0.9
	core.mesh = core_mesh
	var core_mat = StandardMaterial3D.new()
	core_mat.albedo_color = Color(1.0, 0.78, 0.32)
	core_mat.emission_enabled = true
	core_mat.emission = Color(1.0, 0.62, 0.18)
	core_mat.emission_energy_multiplier = 4.5
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.material_override = core_mat
	core.position = Vector3(0, 0.55, 0)
	flame_root.add_child(core)
	fire_mesh = core
	for i in 6:
		var tongue = MeshInstance3D.new()
		var tmsh = SphereMesh.new()
		tmsh.radius = 0.18
		tmsh.height = 0.85
		tongue.mesh = tmsh
		var tmat = StandardMaterial3D.new()
		tmat.albedo_color = Color(1.0, 0.38 + (i % 3) * 0.08, 0.08)
		tmat.emission_enabled = true
		tmat.emission = Color(1.0, 0.34, 0.06)
		tmat.emission_energy_multiplier = 2.8
		tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tongue.material_override = tmat
		var ang = i / 6.0 * TAU
		tongue.position = Vector3(cos(ang) * 0.22, 0.85 + (i % 2) * 0.18, sin(ang) * 0.22)
		tongue.scale = Vector3(0.8, 1.3, 0.8)
		flame_root.add_child(tongue)
	_add_embers(Vector3(0, 0.6, 0))

func _add_embers(pos: Vector3) -> void:
	var p = GPUParticles3D.new()
	p.amount = 28 if quality == 1 else 12
	p.lifetime = 1.8
	p.position = pos
	var mat = ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 18.0
	mat.initial_velocity_min = 0.6
	mat.initial_velocity_max = 1.4
	mat.gravity = Vector3(0, 0.4, 0)
	mat.scale_min = 0.04
	mat.scale_max = 0.09
	mat.color = Color(1.0, 0.55, 0.18)
	p.process_material = mat
	var draw = SphereMesh.new()
	draw.radius = 0.05
	draw.height = 0.1
	var spark_mat = StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.62, 0.22)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(1.0, 0.5, 0.16)
	spark_mat.emission_energy_multiplier = 2.4
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	draw.material = spark_mat
	p.draw_pass_1 = draw
	world.add_child(p)

func _spawn_actors() -> void:
	actors["ash"] = _make_actor("res://assets/models/ash.glb", sim.player.x, sim.player.z, 1.12)
	for n in sim.npcs:
		actors[n.id] = _make_actor("res://assets/models/%s.glb" % n.id, n.x, n.z, 1.12)
		_nameplate(actors[n.id], n.name)
	for e in sim.enemies:
		var path = "res://assets/models/wolf.glb" if e.type == "wolf" else "res://assets/models/arbiter.glb"
		var sc = 1.28 if e.type == "wolf" else 1.12
		actors[e.id] = _make_actor(path, e.x, e.z, sc)
		if e.type == "arbiter":
			_nameplate(actors[e.id], "Arbiter of the Crossing", 3.7)
	click_marker = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 0.28
	torus.outer_radius = 0.38
	click_marker.mesh = torus
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(0.9, 0.75, 0.4)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	click_marker.material_override = m
	click_marker.visible = false
	world.add_child(click_marker)
	firebrand_flame = Node3D.new()
	firebrand_flame.visible = false
	world.add_child(firebrand_flame)
	firebrand_core = MeshInstance3D.new()
	var core = SphereMesh.new()
	core.radius = 0.42
	core.height = 0.84
	firebrand_core.mesh = core
	var fm = StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.72, 0.28)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.55, 0.16)
	fm.emission_energy_multiplier = 5.0
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	firebrand_core.material_override = fm
	firebrand_flame.add_child(firebrand_core)
	firebrand_tongues.clear()
	for i in 5:
		var tongue = MeshInstance3D.new()
		var flame = SphereMesh.new()
		flame.radius = 0.20
		flame.height = 0.78
		tongue.mesh = flame
		var tm = StandardMaterial3D.new()
		tm.albedo_color = Color(1.0, 0.42 + i * 0.06, 0.10)
		tm.emission_enabled = true
		tm.emission = Color(1.0, 0.38, 0.08)
		tm.emission_energy_multiplier = 3.2
		tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tongue.material_override = tm
		firebrand_flame.add_child(tongue)
		firebrand_tongues.append(tongue)
	firebrand_bits = CPUParticles3D.new()
	firebrand_bits.amount = 22
	firebrand_bits.lifetime = 0.32
	firebrand_bits.emitting = false
	firebrand_bits.direction = Vector3(0, 1, 0)
	firebrand_bits.spread = 48.0
	firebrand_bits.initial_velocity_min = 0.4
	firebrand_bits.initial_velocity_max = 1.3
	firebrand_bits.gravity = Vector3(0, 1.2, 0)
	firebrand_bits.scale_amount_min = 0.06
	firebrand_bits.scale_amount_max = 0.14
	firebrand_bits.color = Color(1.0, 0.55, 0.16)
	var spark = SphereMesh.new()
	spark.radius = 0.07
	spark.height = 0.14
	var sm = StandardMaterial3D.new()
	sm.albedo_color = Color(1.0, 0.7, 0.25)
	sm.emission_enabled = true
	sm.emission = Color(1.0, 0.5, 0.12)
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.material = sm
	firebrand_bits.mesh = spark
	firebrand_flame.add_child(firebrand_bits)
	firebrand_beam = firebrand_core

func _make_actor(path: String, x: float, z: float, scale: float) -> Node3D:
	var node = _instance_model(path, Vector3(x, _height(x, z), z), 0.0, scale)
	return node

func _nameplate(actor: Node3D, text: String, height := 2.25) -> void:
	var lab = Label3D.new()
	lab.text = text
	lab.font_size = 28
	lab.modulate = Color(0.95, 0.90, 0.78)
	lab.outline_modulate = Color(0.05, 0.05, 0.05)
	lab.outline_size = 8
	lab.position = Vector3(0, height, 0)
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.no_depth_test = true
	actor.add_child(lab)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var root = Control.new()
	root.name = "HUD"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)

func _label(text: String, size: int, color: Color) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_override("font", load("res://assets/fonts/NotoSans-Regular.ttf"))
	return l

func _button(text: String, cb: Callable) -> Button:
	var b = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(220, 42)
	b.pressed.connect(cb)
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color(0.22, 0.16, 0.11, 0.96)
	normal.border_color = Color(0.70, 0.56, 0.34)
	normal.set_border_width_all(3)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	var hover = normal.duplicate()
	hover.bg_color = Color(0.18, 0.14, 0.10, 0.96)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_color_override("font_color", Color(0.95, 0.90, 0.80))
	b.add_theme_font_size_override("font_size", 18)
	return b

func _build_audio() -> void:
	for name in ["sword", "hit", "firebrand", "mend", "dash", "ui", "growl", "telegraph", "death", "campfire", "wind"]:
		var p = AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/%s.wav" % name)
		p.volume_db = -8.0
		add_child(p)
		audio_players[name] = p
	audio_players.campfire.volume_db = -14.0
	audio_players.wind.volume_db = -18.0

func _play(name: String) -> void:
	if not sound_on and shot_mode == "" and not demo:
		return
	if audio_players.has(name):
		audio_players[name].play()

func _process(dt: float) -> void:
	if fire_light:
		fire_light.light_energy = 3.4 + sin(Time.get_ticks_msec() * 0.012) * 0.4
	pass
	if not playing:
		if camera and shot_mode == "title":
			camera.position = Vector3(-5.4, 3.8, 6.6)
			camera.look_at(Vector3(0.2, 1.15, 0.1))
		_maybe_capture()
		return
	_handle_keys()
	_steer_camera(dt)
	var input = _move_input()
	if demo:
		input = _demo_input()
	sim.tick(dt, input)
	if shot_mode == "fire":
		if sim.fire_fx.is_empty():
			sim.player.energy = 80.0
			sim.cooldowns.fire = 0.0
			sim.cast("fire")
		if not sim.fire_fx.is_empty():
			sim.fire_fx.span = 2.0
			sim.fire_fx.life = 0.7
	_sync_actors()
	_update_camera(dt)
	_fade_occluders()
	_draw_hud()
	_maybe_capture()

func _move_input() -> Dictionary:
	var ix = (1.0 if Input.is_key_pressed(KEY_D) else 0.0) - (1.0 if Input.is_key_pressed(KEY_A) else 0.0)
	var iz = (1.0 if Input.is_key_pressed(KEY_S) else 0.0) - (1.0 if Input.is_key_pressed(KEY_W) else 0.0)
	var forward = Vector2(-sin(cam_yaw), -cos(cam_yaw))
	var right = Vector2(cos(cam_yaw), -sin(cam_yaw))
	var move = right * ix + forward * -iz
	return {"move_x": move.x, "move_z": move.y, "attack": Input.is_key_pressed(KEY_SPACE)}

func _steer_camera(dt: float) -> void:
	if Input.is_key_pressed(KEY_LEFT):
		cam_yaw -= dt * 1.6
	if Input.is_key_pressed(KEY_RIGHT):
		cam_yaw += dt * 1.6

func _handle_keys() -> void:
	pass

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if not playing:
			if event.keycode == KEY_ESCAPE and title_layer:
				_show_title()
			return
		if sim.dialogue != "":
			if event.keycode == KEY_ESCAPE:
				sim.dialogue = ""
			return
		match event.keycode:
			KEY_1, KEY_SPACE:
				if sim.cast("slash"):
					_play("sword")
			KEY_2:
				if sim.cast("fire"):
					_play("firebrand")
			KEY_3:
				if sim.cast("mend"):
					_play("mend")
			KEY_4:
				if sim.cast("dash"):
					_play("dash")
			KEY_Q:
				sim.cast("potion")
			KEY_E:
				var n = sim.nearby_interact()
				if not n.is_empty():
					sim.talk(n.id)
					_play("ui")
			KEY_TAB:
				sim.cycle_target()
			KEY_ESCAPE:
				playing = false
				_show_title()
			KEY_F:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_WINDOWED)
	if event is InputEventMouseButton and playing:
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			orbit_drag = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist = clamp(cam_dist - 1.1, 7.0, 18.0)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = clamp(cam_dist + 1.1, 7.0, 18.0)
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT and sim.dialogue == "":
			_click_world(event.position)
	if event is InputEventMouseMotion and orbit_drag and playing:
		cam_yaw -= event.relative.x * 0.008
		cam_pitch = clamp(cam_pitch + event.relative.y * 0.006, 0.72, 1.15)

func _click_world(screen: Vector2) -> void:
	var from = camera.project_ray_origin(screen)
	var dir = camera.project_ray_normal(screen)
	# Prefer enemies.
	var best_id := ""
	var best_t := 999.0
	for e in sim.alive():
		var pos = Vector3(e.x, _height(e.x, e.z) + 0.9, e.z)
		var to = pos - from
		var t = to.dot(dir)
		if t < 0.0:
			continue
		var closest = from + dir * t
		if closest.distance_to(pos) < (1.6 if e.type == "arbiter" else 0.9) and t < best_t:
			best_t = t
			best_id = e.id
	if best_id != "":
		sim.select_target(best_id)
		return
	if abs(dir.y) < 0.001:
		return
	var tground = -from.y / dir.y
	# Intersect a plane near terrain height under the ray — iterate once.
	var hit = from + dir * tground
	hit.y = _height(hit.x, hit.z)
	tground = (hit.y - from.y) / dir.y
	hit = from + dir * tground
	if sim.blocked(hit.x, hit.z):
		sim.notice("That ground cannot be reached.")
		return
	sim.path = [Vector2(hit.x, hit.z)]
	sim.auto = false
	click_marker.visible = true
	click_marker.position = Vector3(hit.x, _height(hit.x, hit.z) + 0.05, hit.z)

func _sync_actors() -> void:
	_place_actor(actors.ash, sim.player.x, sim.player.z, sim.player.face, "run" if sim.player.moving else ("dodge" if sim.player.dash > 0.0 else "idle"))
	for n in sim.npcs:
		var face = atan2(0.0 - n.x, 0.0 - n.z)
		_place_actor(actors[n.id], n.x, n.z, face, "idle")
	for e in sim.enemies:
		var node: Node3D = actors[e.id]
		node.visible = not e.dead or e.anim == "death"
		if e.dead and e.anim != "death":
			node.visible = false
		_place_actor(node, e.x, e.z, e.face, e.anim if not e.dead else "death")
		_sync_telegraph(e)
	if click_marker and sim.path.is_empty():
		click_marker.visible = false
	if firebrand_flame:
		if sim.fire_fx.is_empty():
			firebrand_flame.visible = false
			if firebrand_bits:
				firebrand_bits.emitting = false
		else:
			firebrand_flame.visible = true
			var a = Vector3(sim.fire_fx.x, _height(sim.fire_fx.x, sim.fire_fx.z) + 1.55, sim.fire_fx.z)
			var b = Vector3(sim.fire_fx.tx, _height(sim.fire_fx.tx, sim.fire_fx.tz) + 1.25, sim.fire_fx.tz)
			var span = float(sim.fire_fx.get("span", 0.42))
			var t = 1.0 - float(sim.fire_fx.life) / max(span, 0.01)
			var pos = a.lerp(b, clamp(t, 0.0, 1.0))
			firebrand_flame.position = pos
			var flick = Time.get_ticks_msec() * 0.012
			for i in firebrand_tongues.size():
				var tongue: MeshInstance3D = firebrand_tongues[i]
				var ang = flick + i * 1.25
				tongue.position = Vector3(sin(ang) * 0.18, 0.28 + abs(sin(ang * 1.7)) * 0.28, cos(ang) * 0.18)
				tongue.scale = Vector3(0.85, 1.25 + 0.3 * sin(ang), 0.85)
			if firebrand_bits:
				firebrand_bits.emitting = true

func _place_actor(node: Node3D, x: float, z: float, face: float, anim: String) -> void:
	node.position = Vector3(x, _height(x, z), z)
	node.rotation.y = face
	var player := _find_anim(node)
	if player and player.has_animation(anim):
		if player.current_animation != anim:
			player.play(anim)
	elif player and player.has_animation("idle") and player.current_animation != "idle":
		player.play("idle")

func _find_anim(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for c in node.get_children():
		var found = _find_anim(c)
		if found:
			return found
	return null

func _sync_telegraph(e: Dictionary) -> void:
	var key = e.id
	if e.windup <= 0.0 or e.mark.is_empty():
		if telegraphs.has(key):
			telegraphs[key].visible = false
		return
	var mi: MeshInstance3D
	if telegraphs.has(key):
		mi = telegraphs[key]
	else:
		mi = MeshInstance3D.new()
		world.add_child(mi)
		telegraphs[key] = mi
	mi.visible = true
	var mark = e.mark
	if mark.get("shape", "circle") == "lane":
		var box = BoxMesh.new()
		box.size = Vector3(mark.r * 2.0, 0.04, mark.length)
		mi.mesh = box
		mi.position = Vector3(mark.x + cos(mark.angle) * mark.length * 0.5, _height(mark.x, mark.z) + 0.06, mark.z + sin(mark.angle) * mark.length * 0.5)
		mi.rotation.y = -mark.angle + PI * 0.5
	else:
		var cyl = CylinderMesh.new()
		cyl.top_radius = mark.r
		cyl.bottom_radius = mark.r
		cyl.height = 0.04
		mi.mesh = cyl
		mi.position = Vector3(mark.x, _height(mark.x, mark.z) + 0.05, mark.z)
		mi.rotation = Vector3.ZERO
	var mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/telegraph.gdshader")
	mat.set_shader_parameter("pulse", sim.time * 8.0)
	mi.material_override = mat

func _camera_offset() -> Vector3:
	var flat = cam_dist * cos(cam_pitch)
	return Vector3(sin(cam_yaw) * flat, cam_dist * sin(cam_pitch), cos(cam_yaw) * flat)

func _place_camera_now() -> void:
	var target = Vector3(sim.player.x, _height(sim.player.x, sim.player.z) + 1.15, sim.player.z)
	cam_pos = target + _camera_offset()
	camera.position = cam_pos
	camera.look_at(target)

func _update_camera(dt: float) -> void:
	var target = Vector3(sim.player.x, _height(sim.player.x, sim.player.z) + 1.15, sim.player.z)
	var desired = target + _camera_offset()
	if shot_mode == "arbiter":
		target = Vector3(66.0, 1.7, 0.2)
		desired = target + Vector3(-4.5, 9.5, 8.5)
	cam_pos = cam_pos.lerp(desired, 1.0 - exp(-dt * 5.0))
	var shake = Vector3.ZERO
	if sim.shake > 0.0:
		shake = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * sim.shake * 0.28
	camera.position = cam_pos + shake
	camera.look_at(target)

func _fade_occluders() -> void:
	if camera == null or sim == null:
		return
	var from = camera.global_position
	var to = Vector3(sim.player.x, _height(sim.player.x, sim.player.z) + 1.0, sim.player.z)
	for prop in occluders:
		if not is_instance_valid(prop):
			continue
		var p: Vector3 = prop.global_position + Vector3(0, 1.4, 0)
		var closest = Geometry3D.get_closest_point_to_segment(p, from, to)
		var blocks = p.distance_to(closest) < 1.8 and closest.distance_to(to) > 1.2 and closest.distance_to(from) > 0.8
		_set_fade(prop, 0.82 if blocks else 0.0)

func _set_fade(node: Node, amount: float) -> void:
	if node is GeometryInstance3D:
		node.transparency = amount
	for child in node.get_children():
		_set_fade(child, amount)

func _draw_hud() -> void:
	var root: Control = hud.get_node("HUD")
	for c in root.get_children():
		c.queue_free()
	# Status
	_hud_panel(root, Vector2(16, 16), Vector2(280, 92))
	root.add_child(_hud_text("Ash  ·  Lv %d" % sim.player.level, Vector2(28, 22), 16))
	root.add_child(_hud_text("Health  %d / %d" % [int(ceil(sim.player.hp)), int(sim.player.max_hp)], Vector2(28, 44), 14))
	_bar(root, Vector2(28, 64), Vector2(250, 10), sim.player.hp / sim.player.max_hp, Color(0.72, 0.28, 0.24))
	root.add_child(_hud_text("Focus  %d / 80" % int(sim.player.energy), Vector2(28, 78), 14))
	_bar(root, Vector2(120, 82), Vector2(158, 8), sim.player.energy / 80.0, Color(0.45, 0.62, 0.78))
	if sim.heat >= 1.0:
		var heat_l = _hud_text("Suspicion  %d%s" % [int(sim.heat), "  EXPOSED" if sim.heat >= 60.0 else ""], Vector2(16, 114), 14)
		heat_l.add_theme_color_override("font_color", Color(0.95, 0.55, 0.28))
		root.add_child(heat_l)
	# Quest
	var obj = sim.objective()
	var vw = root.get_viewport_rect().size.x
	_hud_panel(root, Vector2(vw - 336, 16), Vector2(320, 118))
	root.add_child(_hud_text(obj.title, Vector2(vw - 320, 24), 16))
	var qt = _hud_text(obj.text, Vector2(vw - 320, 50), 13)
	qt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	qt.custom_minimum_size = Vector2(288, 72)
	root.add_child(qt)
	# Target
	var t = sim.enemy_by_id(sim.target_id)
	if not t.is_empty() and not t.dead:
		_hud_panel(root, Vector2(470, 16), Vector2(340, 64))
		var nm = "Arbiter of the Crossing" if t.type == "arbiter" else "Ash wolf"
		root.add_child(_hud_text(nm, Vector2(486, 22), 16))
		_bar(root, Vector2(486, 50), Vector2(308, 12), t.hp / t.max_hp, Color(0.7, 0.32, 0.26))
	# Combat cue
	var cue = sim.combat_readout()
	if not cue.is_empty():
		_hud_panel(root, Vector2(400, 92), Vector2(480, 58))
		var title = _hud_text(cue.title, Vector2(416, 98), 16)
		title.add_theme_color_override("font_color", Color(0.95, 0.45, 0.32) if cue.tone == "danger" else Color(0.85, 0.78, 0.45))
		root.add_child(title)
		root.add_child(_hud_text(cue.text, Vector2(416, 122), 13))
	# Abilities
	var skills = [["1", "Steel"], ["2", "Firebrand"], ["3", "Mend"], ["4", "Veilstep"], ["Q", "Draught"]]
	var icons: Texture2D = load("res://assets/textures/icons.png")
	for i in skills.size():
		var x = 318 + i * 128
		_hud_panel(root, Vector2(x, 612), Vector2(118, 92))
		var icon = TextureRect.new()
		var atlas = AtlasTexture.new()
		atlas.atlas = icons
		atlas.region = Rect2(i * 64, 0, 64, 64)
		icon.texture = atlas
		icon.position = Vector2(x + 39, 622)
		icon.size = Vector2(40, 40)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(icon)
		var key = _hud_text(skills[i][0], Vector2(x + 8, 616), 12)
		key.add_theme_color_override("font_color", Color(0.95, 0.82, 0.48))
		root.add_child(key)
		var name_l = _hud_text(skills[i][1], Vector2(x + 8, 668), 12)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_l.custom_minimum_size = Vector2(102, 16)
		root.add_child(name_l)
		var ids = ["slash", "fire", "mend", "dash", "potion"]
		var cd = sim.cooldowns[ids[i]]
		if cd > 0.05:
			root.add_child(_hud_text("%.1f" % cd, Vector2(x + 78, 616), 12))
	# Interact
	var near = sim.nearby_interact()
	if not near.is_empty() and sim.dialogue == "":
		root.add_child(_hud_text("E  %s" % ("Rest at hearth" if near.id == "hearth" else "Speak to %s" % near.name), Vector2(520, 600), 16))
	# Notices
	var ny = 140
	for n in sim.notices:
		root.add_child(_hud_text(n.text, Vector2(16, ny), 13))
		ny += 20
	# Dialogue
	if sim.dialogue != "":
		var d = sim.dialogue_for(sim.dialogue)
		_hud_panel(root, Vector2(240, 360), Vector2(800, 280))
		root.add_child(_hud_text(d.speaker + "  ·  " + d.get("role", ""), Vector2(264, 376), 14))
		var title = _hud_text(d.title, Vector2(264, 400), 22)
		title.add_theme_font_override("font", load("res://assets/fonts/NotoSerif-Bold.ttf"))
		root.add_child(title)
		var body = _hud_text(d.text, Vector2(264, 436), 15)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(752, 90)
		root.add_child(body)
		var cy = 536
		for ch in d.choices:
			var b = _button(ch.label, func(): sim.choose(ch.id))
			b.position = Vector2(264, cy)
			b.mouse_filter = Control.MOUSE_FILTER_STOP
			root.add_child(b)
			cy += 46
	if sim.mode == "fallen":
		_hud_panel(root, Vector2(400, 280), Vector2(480, 140))
		root.add_child(_hud_text("Ash has fallen.", Vector2(424, 300), 24))
		var b = _button("Return to the hearth", func(): sim.revive())
		b.position = Vector2(424, 350)
		root.add_child(b)
	if sim.mode == "won":
		_hud_panel(root, Vector2(360, 260), Vector2(560, 140))
		root.add_child(_hud_text("The Arbiter falls. The crossing is open.", Vector2(384, 286), 20))
		root.add_child(_hud_text("Slice complete. Phase 2 carries the campaign onward.", Vector2(384, 322), 14))

func _hud_panel(root: Control, pos: Vector2, size: Vector2) -> void:
	var outer = ColorRect.new()
	outer.color = Color(0.28, 0.20, 0.12, 0.96)
	outer.position = pos
	outer.size = size
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(outer)
	var frame = ColorRect.new()
	frame.color = Color(0.62, 0.50, 0.32, 0.98)
	frame.position = pos + Vector2(3, 3)
	frame.size = size - Vector2(6, 6)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)
	var p = ColorRect.new()
	p.color = Color(0.16, 0.13, 0.10, 0.94)
	p.position = pos + Vector2(7, 7)
	p.size = size - Vector2(14, 14)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(p)

func _hud_text(text: String, pos: Vector2, size: int) -> Label:
	var l = _label(text, size, Color(0.92, 0.88, 0.78))
	l.position = pos
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _bar(root: Control, pos: Vector2, size: Vector2, ratio: float, color: Color) -> void:
	var bg = ColorRect.new()
	bg.color = Color(0.12, 0.12, 0.13, 0.9)
	bg.position = pos
	bg.size = size
	root.add_child(bg)
	var fg = ColorRect.new()
	fg.color = color
	fg.position = pos
	fg.size = Vector2(size.x * clamp(ratio, 0.0, 1.0), size.y)
	root.add_child(fg)

func _apply_shot_setup() -> void:
	sound_on = false
	match shot_mode:
		"title":
			playing = false
			if hud:
				hud.visible = false
			_show_title()
		"camp":
			sim.player.x = 1.4
			sim.player.z = 1.2
			cam_pos = Vector3(-5.6, 5.6, 8.2)
		"road":
			sim.quests.met_rook = true
			sim.player.x = 24.0
			sim.player.z = 0.4
			sim.select_target("wolf-b")
			for e in sim.enemies:
				if e.type == "wolf":
					e.aggro = true
		"fire":
			sim.quests.met_rook = true
			sim.player.x = 22.0
			sim.player.z = 1.6
			sim.enemies[1].x = 26.5
			sim.enemies[1].z = -1.4
			sim.player.energy = 80
			sim.select_target("wolf-b")
			sim.enemies[1].aggro = true
			sim.cast("fire")
			if not sim.fire_fx.is_empty():
				sim.fire_fx.life = 0.7
				sim.fire_fx.span = 2.0
		"arbiter":
			sim.quests.met_rook = true
			sim.player.x = 64.5
			sim.player.z = 1.2
			sim.select_target("arbiter")
			sim.enemies[3].aggro = true
			sim.enemies[3].hp = 400
			sim.enemies[3].mark = {"x": 68.0, "z": 0.0, "r": 4.2, "shape": "circle", "name": "Iron sweep", "hint": "Back away from the boss", "duration": 1.25}
			sim.enemies[3].windup = 1.1
			sim.player.x = 63.2
			sim.player.z = 2.4
			cam_pos = Vector3(56.5, 7.4, 10.2)
		"rook":
			sim.player.x = 2.2
			sim.player.z = -0.4
			sim.talk("rook")
		"hud":
			sim.quests.met_rook = true
			sim.player.x = 1.5
			sim.player.z = 1.0
			sim.heat = 24
			sim.player.hp = 76
	if demo:
		sim.quests.met_rook = true
		sim.player.x = 0.5
		sim.player.z = 2.0

func _demo_input() -> Dictionary:
	var t = sim.time
	var input = {"left": false, "right": false, "up": false, "down": false, "attack": false}
	if t < 2.5:
		input.right = true
	elif t < 4.0:
		input.up = true
	elif t < 7.5:
		input.right = true
		if int(t * 2.0) % 3 == 0:
			sim.cast("slash")
	elif t < 9.0:
		sim.cast("fire")
	elif t < 12.0:
		input.right = true
		input.attack = true
	elif t < 13.0:
		sim.cast("dash")
	else:
		input.right = true
	return input

func _maybe_capture() -> void:
	if shot_mode == "":
		return
	shot_frames += 1
	if shot_frames == 18:
		await RenderingServer.frame_post_draw
		var img = get_viewport().get_texture().get_image()
		var path = "/tmp/cinderborn_shot_%s.png" % shot_mode
		img.save_png(path)
		print("SHOT_SAVED ", path)
		get_tree().quit()
