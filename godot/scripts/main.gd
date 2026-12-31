extends Node

const SimScript = preload("res://scripts/sim.gd")
const TouchScript = preload("res://scripts/touch_controls.gd")
const ProgressScript = preload("res://scripts/progress.gd")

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
var cam_pitch := 0.50
var cam_dist := 12.4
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
var firebrand_trail: Array = []
var firebrand_light: OmniLight3D
var fire_burst: Node3D
var fire_burst_life := 0.0
var fire_was_active := false
var fire_impact := Vector3.ZERO
var touch_device := false
var touch_ui := false
var touch_controls: CanvasLayer
var overlay: CanvasLayer
var overlay_sig := ""
var last_touch_ms := 0
var pending_talk := ""
var mobile_fit := false
var tip_until_ms := 0
var _safe_cache := Vector4(-1, -1, -1, -1)
var _safe_cache_ms := 0
var _fit_size := Vector2.ZERO
var _hud_sig := ""
var skills_open := false
var save_clock := 0.0
var toast_text := ""
var toast_until := 0
var arrow_mesh: MeshInstance3D
var dressed_sig := ""
var creating := false
var draft_look := {
	"name": "Ash",
	"body": "even",
	"skin": 1,
	"hair": 0,
	"hair_style": "crop",
	"starting_look": "hooded",
}
var name_field: LineEdit

func _ready() -> void:
	_parse_args()
	touch_device = _detect_touch_device()
	touch_ui = touch_device
	if touch_device or _css_size().x < 980.0:
		quality = 0
		mobile_fit = true
		_fit_display()
		get_viewport().scaling_3d_scale = 0.68
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	_build_audio()
	_show_title()
	if shot_mode != "" or demo:
		_begin_session(false)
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
	creating = false
	if title_layer:
		title_layer.queue_free()
		title_layer = null
	if world:
		world.queue_free()
		world = null
	if hud:
		hud.queue_free()
		hud = null
	if touch_controls:
		touch_controls.queue_free()
		touch_controls = null
	if overlay:
		overlay.queue_free()
		overlay = null
	overlay_sig = ""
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
	var vp = get_viewport().get_visible_rect().size
	var safe = safe_insets()
	var compact = vp.x < 700.0 or vp.y < 520.0
	var short = vp.y < 520.0
	var box = VBoxContainer.new()
	box.position = Vector2(24.0 + safe.w, (16.0 if short else (36.0 if compact else 140.0)) + safe.x)
	box.add_theme_constant_override("separation", 6 if short else 10)
	root.add_child(box)
	var eyebrow = _label("A SOLO ACTION RPG", 16, Color(0.86, 0.62, 0.32))
	var title = _label("Cinderborn", 40 if compact else 64, Color(0.95, 0.90, 0.80))
	title.add_theme_font_override("font", load("res://assets/fonts/NotoSerif-Bold.ttf"))
	var sub = _label("A borrowed name.\nA flame no crown can own.", 18 if compact else 22, Color(0.82, 0.76, 0.66))
	box.add_child(eyebrow)
	box.add_child(title)
	box.add_child(sub)
	var entries = [["New Game", _show_creation], ["How to Play", _show_help], ["Classic version", _open_classic]]
	if ProgressScript.has_save():
		entries.insert(0, ["Continue", _continue_game])
	for pair in entries:
		var b = _button(pair[0], pair[1])
		b.custom_minimum_size = Vector2(min(280.0, vp.x - 48.0), 40 if short else 48)
		box.add_child(b)
	var hint_text = "Tap New Game. Joystick moves. Drag with two fingers to orbit. Pinch to zoom." if touch_device else "WASD or click to move · arrows or middle mouse orbit · scroll zoom · Space steel · 2 Firebrand · E talk"
	var hint = _label(hint_text, 13 if short else 14, Color(0.78, 0.70, 0.56))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(vp.x - 48.0, 36)
	# Short landscape screens keep the hint on the right so it cannot cover Classic version.
	if short:
		hint.position = Vector2(vp.x * 0.48, vp.y - 52.0 - safe.z)
		hint.custom_minimum_size = Vector2(vp.x * 0.48 - 16.0 - safe.y, 40)
	else:
		hint.position = Vector2(24.0 + safe.w, vp.y - 56.0 - safe.z)
	root.add_child(hint)

func _open_classic() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.location.href = './classic/'", true)
	else:
		_show_help()

func _show_help() -> void:
	if title_layer:
		title_layer.queue_free()
	title_layer = CanvasLayer.new()
	add_child(title_layer)
	var root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_layer.add_child(root)
	var vp = get_viewport().get_visible_rect().size
	var safe = safe_insets()
	var panel = ColorRect.new()
	panel.color = Color(0.08, 0.07, 0.07, 0.92)
	panel.position = Vector2(16.0 + safe.w, 16.0 + safe.x)
	var panel_w = vp.x - 32.0 - safe.w - safe.y
	var panel_h = vp.y - 32.0 - safe.x - safe.z
	panel.size = Vector2(panel_w, panel_h)
	root.add_child(panel)
	var font_size = 15 if vp.y < 520.0 or vp.x < 700.0 else 22
	var help = "Joystick or tap the ground to move. Tap an enemy to target. Steel and Firebrand also hit the nearest foe.\nTwo-finger drag, or hold Orbit and drag, turns the camera. Pinch zooms.\nSteel, Firebrand, Mend, Veilstep, and Draught are the right-hand buttons. Talk speaks or rests.\nSkills opens the skill list. Swordplay, Archery, Fire, Stealth, and Endurance rise when you use them. Gather silverleaf and ore, then craft at the camp forge.\nLeave red ground before a hit lands. The Arbiter opens for 2.4 seconds after each attack.\nLandscape is wider on a phone. Portrait stays playable." if touch_device else "Move with WASD or click the ground. Click an enemy or press Tab to target.\nArrow keys or middle mouse orbit the camera. Scroll zooms.\nSpace or 1 strikes with Steel. 2 casts Firebrand and raises suspicion.\n3 Mends. 4 Veilsteps through a marked strike. Q drinks a draught.\nE talks, gathers, crafts, or rests. K opens skills. Skills rise as you use them.\nLeave red ground before the hit lands.\nThe Arbiter braces, then opens for 2.4 seconds after each attack.\nEsc returns."
	# Keep Back pinned. Long help text scrolls instead of pushing the button off a short or tall screen.
	var footer = 64.0
	var scroll = ScrollContainer.new()
	scroll.position = panel.position + Vector2(12, 10)
	scroll.size = Vector2(panel_w - 24.0, max(48.0, panel_h - footer - 16.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(scroll)
	var text = _label(help, font_size, Color(0.93, 0.88, 0.76))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(scroll.size.x - 8.0, 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(text)
	var back = _button("Back", _show_title)
	back.custom_minimum_size = Vector2(160, 44)
	back.size = Vector2(160, 44)
	back.position = Vector2(panel.position.x + panel.size.x - 178.0, panel.position.y + panel.size.y - 54.0)
	root.add_child(back)

func _start_game() -> void:
	_begin_session(false)

const SKIN_COLORS := [
	Color(0.93, 0.78, 0.64),
	Color(0.78, 0.60, 0.46),
	Color(0.58, 0.40, 0.30),
	Color(0.38, 0.26, 0.20),
]
const HAIR_COLORS := [
	Color(0.10, 0.08, 0.07),
	Color(0.34, 0.20, 0.12),
	Color(0.62, 0.42, 0.18),
	Color(0.74, 0.72, 0.68),
]
const LOOK_CAPE := {
	"hooded": Color(0.24, 0.26, 0.32),
	"road": Color(0.28, 0.38, 0.48),
	"ember": Color(0.46, 0.22, 0.14),
}

func _show_creation(rebuild_world := true) -> void:
	creating = true
	playing = false
	if title_layer:
		title_layer.queue_free()
		title_layer = null
	if rebuild_world or sim == null or world == null or not actors.has("ash"):
		sim = SimScript.new()
		sim.progress.look = draft_look.duplicate(true)
		_build_world(false)
		_dress_ash()
		cam_yaw = -0.35
		cam_pitch = 0.42
		cam_dist = 6.4
		_place_camera_now()
	else:
		sim.progress.look = draft_look.duplicate(true)
		dressed_sig = ""
		_dress_ash()
	title_layer = CanvasLayer.new()
	title_layer.layer = 6
	add_child(title_layer)
	var root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_layer.add_child(root)
	var vp = get_viewport().get_visible_rect().size
	var safe = safe_insets()
	var w = min(360.0, vp.x - 20.0 - safe.w - safe.y)
	var panel_x = 12.0 + safe.w
	var panel_y = 12.0 + safe.x
	var panel_h = vp.y - 24.0 - safe.x - safe.z
	var portrait = vp.y > vp.x
	if vp.x > 820.0:
		panel_x = vp.x - w - 16.0 - safe.y
	elif portrait:
		# Portrait keeps the full figure above the choices, including cape and worn gear.
		panel_y = vp.y * 0.48
		panel_h = vp.y - panel_y - 12.0 - safe.z
		w = vp.x - 24.0 - safe.w - safe.y
	_hud_panel(root, Vector2(panel_x, panel_y), Vector2(w, panel_h))
	root.add_child(_hud_text("Make your look", Vector2(panel_x + 16.0, panel_y + 8.0), 18 if portrait else 20))
	var scroll = ScrollContainer.new()
	scroll.position = Vector2(panel_x + 10.0, panel_y + (34.0 if portrait else 40.0))
	scroll.size = Vector2(w - 20.0, panel_h - (96.0 if portrait else 104.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(scroll)
	var list = VBoxContainer.new()
	list.custom_minimum_size = Vector2(scroll.size.x - 8.0, 0)
	list.add_theme_constant_override("separation", 4 if portrait else 8)
	scroll.add_child(list)
	list.add_child(_label("Name", 13 if portrait else 14, Color(0.86, 0.78, 0.58)))
	name_field = LineEdit.new()
	name_field.text = str(draft_look.name)
	name_field.max_length = 16
	name_field.custom_minimum_size = Vector2(w - 48.0, 34 if portrait else 40)
	name_field.text_changed.connect(func(value): draft_look.name = value.strip_edges() if value.strip_edges() != "" else "Ash")
	list.add_child(name_field)
	_creation_choices(list, "Body", ["slight", "even", "broad"], "body")
	_creation_swatches(list, "Skin", SKIN_COLORS, "skin")
	_creation_swatches(list, "Hair", HAIR_COLORS, "hair")
	_creation_choices(list, "Hair style", ["crop", "tied", "loose", "hooded"], "hair_style")
	_creation_choices(list, "Starting look", ["hooded", "road", "ember"], "starting_look")
	var back = _button("Back", _leave_creation)
	back.position = Vector2(panel_x + 12.0, panel_y + panel_h - 52.0)
	back.custom_minimum_size = Vector2(110, 40)
	back.size = Vector2(110, 40)
	root.add_child(back)
	var begin = _button("Begin", _begin_created)
	begin.position = Vector2(panel_x + w - 138.0, panel_y + panel_h - 52.0)
	begin.custom_minimum_size = Vector2(122, 40)
	begin.size = Vector2(122, 40)
	root.add_child(begin)
	name_field.focus_entered.connect(_show_name_keyboard)
	if rebuild_world:
		name_field.call_deferred("grab_focus")

func _show_name_keyboard() -> void:
	if name_field == null:
		return
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_show(name_field.text, name_field.get_global_rect())

func _creation_choices(list: VBoxContainer, title: String, options: Array, key: String) -> void:
	var portrait = get_viewport().get_visible_rect().size.y > get_viewport().get_visible_rect().size.x
	list.add_child(_label(title, 13 if portrait else 14, Color(0.86, 0.78, 0.58)))
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for option in options:
		var choice = str(option)
		var b = _button(choice.capitalize(), func(): _set_draft(key, choice))
		b.custom_minimum_size = Vector2(70 if portrait else 78, 32 if portrait else 36)
		b.add_theme_font_size_override("font_size", 14 if portrait else 18)
		if str(draft_look[key]) == choice:
			var picked = StyleBoxFlat.new()
			picked.bg_color = Color(0.34, 0.24, 0.12, 0.98)
			picked.border_color = Color(0.95, 0.86, 0.55)
			picked.set_border_width_all(3)
			picked.content_margin_left = 12
			picked.content_margin_right = 12
			b.add_theme_stylebox_override("normal", picked)
			b.add_theme_stylebox_override("hover", picked)
			b.add_theme_stylebox_override("pressed", picked)
		row.add_child(b)
	list.add_child(row)

func _creation_swatches(list: VBoxContainer, title: String, colors: Array, key: String) -> void:
	var portrait = get_viewport().get_visible_rect().size.y > get_viewport().get_visible_rect().size.x
	list.add_child(_label(title, 13 if portrait else 14, Color(0.86, 0.78, 0.58)))
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for i in colors.size():
		var idx = i
		var b = Button.new()
		b.custom_minimum_size = Vector2(40 if portrait else 44, 30 if portrait else 36)
		b.focus_mode = Control.FOCUS_NONE
		var sb = StyleBoxFlat.new()
		sb.bg_color = colors[i]
		sb.border_color = Color(0.95, 0.86, 0.55) if int(draft_look[key]) == i else Color(0.30, 0.24, 0.16)
		sb.set_border_width_all(3)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.pressed.connect(func(): _set_draft(key, idx))
		row.add_child(b)
	list.add_child(row)

func _set_draft(key: String, value) -> void:
	draft_look[key] = value
	if name_field:
		draft_look.name = name_field.text.strip_edges() if name_field.text.strip_edges() != "" else "Ash"
	_show_creation(false)

func _leave_creation() -> void:
	creating = false
	_show_title()

func _begin_created() -> void:
	if name_field:
		draft_look.name = name_field.text.strip_edges() if name_field.text.strip_edges() != "" else "Ash"
	creating = false
	_begin_session(false)
	sim.progress.look = draft_look.duplicate(true)
	sim.gear_dirty = true
	_dress_ash()
	_write_save()

func _continue_game() -> void:
	_begin_session(true)

func _begin_session(load_save: bool) -> void:
	if title_layer:
		title_layer.queue_free()
		title_layer = null
	sim = SimScript.new()
	if load_save:
		sim.load_blob(ProgressScript.load_local())
	else:
		sim.progress.look = draft_look.duplicate(true)
	playing = true
	creating = false
	skills_open = false
	save_clock = 0.0
	# Creation uses a close portrait frame. Gameplay returns to the camp camera.
	cam_yaw = -0.72
	cam_pitch = 0.50
	cam_dist = 12.4
	_build_world(false)
	_build_hud()
	_build_touch()
	overlay_sig = ""
	_hud_sig = ""
	tip_until_ms = Time.get_ticks_msec() + 8000
	_unlock_audio()
	_play("ui")
	_write_save()

func _write_save() -> void:
	if sim == null:
		return
	sim.progress.save_local(sim.save_blob())
	sim.dirty = false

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
	_fit_camera_aspect()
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

func _tint_ore(node: Node, ember: bool) -> void:
	if node is MeshInstance3D and node.mesh:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.86, 0.38, 0.16) if ember else Color(0.62, 0.48, 0.36)
		mat.emission_enabled = true
		mat.emission = Color(0.55, 0.18, 0.06) if ember else Color(0.28, 0.18, 0.10)
		mat.emission_energy_multiplier = 0.45 if ember else 0.18
		mat.roughness = 0.7
		node.material_override = mat
	for child in node.get_children():
		_tint_ore(child, ember)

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
			# Alpha so a tree between the camera and Ash can fade instead of hiding the fight.
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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
	_instance_model("res://assets/models/crate.glb", Vector3(-4.1, _height(-4.1, -1.6), -1.6), 1.1, 0.85)
	_instance_model("res://assets/models/barrel.glb", Vector3(4.2, _height(4.2, 2.2), 2.2))
	_instance_model("res://assets/models/barrel.glb", Vector3(4.9, _height(4.9, 1.5), 1.5), 0.4, 0.9)
	_instance_model("res://assets/models/log.glb", Vector3(-1.8, _height(-1.8, 1.6), 1.6), 0.6)
	_instance_model("res://assets/models/log.glb", Vector3(1.4, _height(1.4, -2.6), -2.6), 1.8, 0.9)
	_instance_model("res://assets/models/stump.glb", Vector3(2.2, _height(2.2, 2.8), 2.8))
	_instance_model("res://assets/models/stump.glb", Vector3(-2.6, _height(-2.6, -4.6), -4.6), 0.5, 0.85)
	_instance_model("res://assets/models/rock.glb", Vector3(-7.4, _height(-7.4, 1.2), 1.2), 0.7, 0.8)
	_instance_model("res://assets/models/rock.glb", Vector3(7.2, _height(7.2, -1.4), -1.4), 1.2, 0.7)
	for i in 8:
		var bx = -8.5 + i * 2.3
		_instance_model("res://assets/models/bush.glb", Vector3(bx, _height(bx, -5.4), -5.4), i * 0.6, 0.8)
		_instance_model("res://assets/models/grass.glb", Vector3(bx + 0.8, _height(bx + 0.8, 6.2), 6.2), i * 0.4, 1.05)
		if i % 2 == 0:
			_instance_model("res://assets/models/bush.glb", Vector3(bx + 0.5, _height(bx + 0.5, 5.1), 5.1), i * 0.3, 0.75)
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
	var count = 150 if quality == 1 else 70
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
		if rng.randf() > 0.55:
			_instance_model("res://assets/models/bush.glb", Vector3(x + 0.8, _height(x + 0.8, z - 0.7), z - 0.7), rng.randf() * TAU, rng.randf_range(0.7, 1.15))
	_scatter_ground_cover()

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
	var road_props = 12 if quality == 1 else 6
	for i in road_props:
		var x = 12.0 + i * 2.4
		_instance_model("res://assets/models/bush.glb", Vector3(x, _height(x, 6.4), 6.4), i * 0.5, 0.85)
		_instance_model("res://assets/models/grass.glb", Vector3(x + 0.7, _height(x + 0.7, -6.2), -6.2), i * 0.3, 1.1)
		if i % 2 == 0:
			_instance_model("res://assets/models/rock.glb", Vector3(x, _height(x, -6.8), -6.8), i * 0.4, 0.7)
			_instance_model("res://assets/models/stump.glb", Vector3(x + 1.1, _height(x + 1.1, 7.2), 7.2), 0.2, 0.9)
			_instance_model("res://assets/models/log.glb", Vector3(x + 0.4, _height(x + 0.4, 7.6), 7.6), 0.8, 0.85)
	# Path-side trees frame Mistwood Road without closing the walkable strip.
	var frame_trees = 16 if quality == 1 else 8
	for i in frame_trees:
		var x = 11.0 + i * (2.05 if quality == 1 else 4.1)
		var side = 8.4 if i % 2 == 0 else -8.6
		if x > 39.0 and x < 49.0:
			continue
		var tree = "res://assets/models/oak.glb" if i % 3 == 0 else "res://assets/models/pine.glb"
		_occlude(_instance_model(tree, Vector3(x, _height(x, side), side), i * 0.5, 0.95 + (i % 3) * 0.08))
		_instance_model("res://assets/models/bush.glb", Vector3(x + 0.7, _height(x + 0.7, side * 0.82), side * 0.82), i * 0.3, 0.8)
		_instance_model("res://assets/models/grass.glb", Vector3(x - 0.5, _height(x - 0.5, side * 0.7), side * 0.7), i * 0.2, 1.05)

func _scatter_ground_cover() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 91
	var bushes = 56 if quality == 1 else 22
	for i in bushes:
		var x = rng.randf_range(-12.0, 74.0)
		var z = rng.randf_range(-16.0, 16.0)
		if abs(z) < 3.4:
			continue
		if Vector2(x, z).length() < 7.5:
			continue
		if x > 40.0 and x < 48.0:
			continue
		if Vector2(x - 68.0, z).length() < 8.0:
			continue
		_instance_model("res://assets/models/bush.glb", Vector3(x, _height(x, z), z), rng.randf() * TAU, rng.randf_range(0.65, 1.1))
	var tufts = 112 if quality == 1 else 40
	for i in tufts:
		var x = rng.randf_range(-10.0, 62.0)
		var z = rng.randf_range(-8.5, 8.5)
		if abs(z) < 2.2:
			z += 3.2 if z >= 0.0 else -3.2
		if x > 40.0 and x < 48.0:
			continue
		_instance_model("res://assets/models/grass.glb", Vector3(x, _height(x, z), z), rng.randf() * TAU, rng.randf_range(0.8, 1.3))
	for i in 6:
		var x = -7.5 + i * 2.4
		_instance_model("res://assets/models/grass.glb", Vector3(x, _height(x, 5.6), 5.6), i * 0.7, 1.0)
		_instance_model("res://assets/models/bush.glb", Vector3(x + 0.6, _height(x + 0.6, -6.4), -6.4), i * 0.4, 0.8)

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
	dressed_sig = ""
	_dress_ash()
	arrow_mesh = MeshInstance3D.new()
	var shaft = BoxMesh.new()
	shaft.size = Vector3(0.08, 0.08, 0.95)
	arrow_mesh.mesh = shaft
	var arrow_mat = StandardMaterial3D.new()
	arrow_mat.albedo_color = Color(0.92, 0.78, 0.38)
	arrow_mat.emission_enabled = true
	arrow_mat.emission = Color(0.72, 0.52, 0.18)
	arrow_mat.emission_energy_multiplier = 0.7
	arrow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arrow_mesh.material_override = arrow_mat
	arrow_mesh.visible = false
	world.add_child(arrow_mesh)
	for n in sim.npcs:
		actors[n.id] = _make_actor("res://assets/models/%s.glb" % n.id, n.x, n.z, 1.12)
		_nameplate(actors[n.id], n.name)
	for e in sim.enemies:
		var path = "res://assets/models/wolf.glb" if e.type == "wolf" else "res://assets/models/arbiter.glb"
		var sc = 1.15 if e.type == "wolf" else 1.12
		actors[e.id] = _make_actor(path, e.x, e.z, sc)
		if e.type == "arbiter":
			_nameplate(actors[e.id], "Arbiter of the Crossing", 3.15)
	_spawn_trade_nodes()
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
	core.radius = 0.16
	core.height = 0.32
	firebrand_core.mesh = core
	var fm = StandardMaterial3D.new()
	fm.albedo_color = Color(1.0, 0.98, 0.88)
	fm.emission_enabled = true
	fm.emission = Color(1.0, 0.96, 0.72)
	fm.emission_energy_multiplier = 12.0
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	firebrand_core.material_override = fm
	firebrand_flame.add_child(firebrand_core)
	firebrand_tongues.clear()
	for i in 9:
		var tongue = MeshInstance3D.new()
		var flame = CapsuleMesh.new()
		flame.radius = 0.11 - i * 0.004
		flame.height = 0.78 - i * 0.03
		tongue.mesh = flame
		tongue.rotation_degrees = Vector3(90, 0, 0)
		var tm = StandardMaterial3D.new()
		tm.albedo_color = Color(1.0, 0.42 + i * 0.04, 0.06)
		tm.emission_enabled = true
		tm.emission = Color(1.0, 0.38, 0.05)
		tm.emission_energy_multiplier = 5.4
		tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tongue.material_override = tm
		firebrand_flame.add_child(tongue)
		firebrand_tongues.append(tongue)
	firebrand_bits = CPUParticles3D.new()
	firebrand_bits.amount = 72
	firebrand_bits.lifetime = 0.42
	firebrand_bits.emitting = false
	firebrand_bits.direction = Vector3(0, 0.55, 1)
	firebrand_bits.spread = 38.0
	firebrand_bits.initial_velocity_min = 1.1
	firebrand_bits.initial_velocity_max = 2.8
	firebrand_bits.gravity = Vector3(0, 1.4, 0)
	firebrand_bits.scale_amount_min = 0.16
	firebrand_bits.scale_amount_max = 0.34
	firebrand_bits.color = Color(1.0, 0.58, 0.12)
	var spark = SphereMesh.new()
	spark.radius = 0.09
	spark.height = 0.18
	var sm = StandardMaterial3D.new()
	sm.albedo_color = Color(1.0, 0.78, 0.28)
	sm.emission_enabled = true
	sm.emission = Color(1.0, 0.58, 0.14)
	sm.emission_energy_multiplier = 3.4
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.material = sm
	firebrand_bits.mesh = spark
	firebrand_flame.add_child(firebrand_bits)
	firebrand_trail.clear()
	for i in 6:
		var bead = MeshInstance3D.new()
		var bead_mesh = SphereMesh.new()
		bead_mesh.radius = 0.16 - i * 0.016
		bead_mesh.height = 0.42 - i * 0.03
		bead.mesh = bead_mesh
		var bm = StandardMaterial3D.new()
		bm.albedo_color = Color(1.0, 0.42, 0.10, 0.9)
		bm.emission_enabled = true
		bm.emission = Color(1.0, 0.36, 0.06)
		bm.emission_energy_multiplier = 3.2 - i * 0.35
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bead.material_override = bm
		bead.visible = false
		world.add_child(bead)
		firebrand_trail.append(bead)
	firebrand_light = OmniLight3D.new()
	firebrand_light.light_color = Color(1.0, 0.55, 0.18)
	firebrand_light.light_energy = 0.0
	firebrand_light.omni_range = 6.0
	world.add_child(firebrand_light)
	fire_burst = Node3D.new()
	fire_burst.visible = false
	world.add_child(fire_burst)
	for i in 7:
		var shard = MeshInstance3D.new()
		var smesh = SphereMesh.new()
		smesh.radius = 0.12
		smesh.height = 0.28
		shard.mesh = smesh
		var shm = StandardMaterial3D.new()
		shm.albedo_color = Color(1.0, 0.62, 0.18)
		shm.emission_enabled = true
		shm.emission = Color(1.0, 0.42, 0.08)
		shm.emission_energy_multiplier = 3.4
		shm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shard.material_override = shm
		fire_burst.add_child(shard)
	firebrand_beam = firebrand_core
	fire_was_active = false
	fire_burst_life = 0.0

func _spawn_trade_nodes() -> void:
	for node in sim.nodes:
		var marker = Node3D.new()
		marker.position = Vector3(node.x, _height(node.x, node.z), node.z)
		world.add_child(marker)
		actors[node.id] = marker
		if node.kind == "herb":
			_instance_model("res://assets/models/bush.glb", marker.position, 0.4, 0.7)
			var bloom = MeshInstance3D.new()
			var ball = SphereMesh.new()
			ball.radius = 0.16
			ball.height = 0.28
			bloom.mesh = ball
			bloom.position = Vector3(0, 0.55, 0)
			var bm = StandardMaterial3D.new()
			bm.albedo_color = Color(0.42, 0.72, 0.38)
			bm.emission_enabled = true
			bm.emission = Color(0.28, 0.55, 0.22)
			bm.emission_energy_multiplier = 0.6
			bloom.material_override = bm
			marker.add_child(bloom)
		else:
			var rock = _instance_model("res://assets/models/rock.glb", marker.position, 0.3, 1.15 if node.item == "ember_ore" else 0.95)
			rock.name = "ore-" + str(node.id)
			_tint_ore(rock, node.item == "ember_ore")
		_nameplate(marker, str(node.name), 1.55)
	var forge = Node3D.new()
	forge.position = Vector3(sim.station.x, _height(sim.station.x, sim.station.z), sim.station.z)
	world.add_child(forge)
	actors["station"] = forge
	_instance_model("res://assets/models/crate.glb", forge.position + Vector3(-0.6, 0, 0.2), 0.2)
	var anvil = MeshInstance3D.new()
	var block = BoxMesh.new()
	block.size = Vector3(0.7, 0.38, 0.42)
	anvil.mesh = block
	anvil.position = Vector3(0.15, 0.28, 0)
	var am = StandardMaterial3D.new()
	am.albedo_color = Color(0.38, 0.36, 0.34)
	am.metallic = 0.4
	am.roughness = 0.55
	anvil.material_override = am
	forge.add_child(anvil)
	_nameplate(forge, "Camp forge", 1.5)

func _find_skel(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found = _find_skel(child)
		if found:
			return found
	return null

func _gear_mat(color: Color, metal := 0.0) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = 0.55 if metal > 0.2 else 0.85
	return mat

func _attach_box(skel: Skeleton3D, bone: String, size: Vector3, offset: Vector3, color: Color, metal := 0.15) -> void:
	var att = BoneAttachment3D.new()
	att.bone_name = bone
	att.name = "worn_gear"
	skel.add_child(att)
	var mi = MeshInstance3D.new()
	var box = BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.position = offset
	mi.material_override = _gear_mat(color, metal)
	att.add_child(mi)

func _dress_ash() -> void:
	if sim == null or not actors.has("ash"):
		return
	var look = sim.progress.look
	var sig = "%s|%s|%s|%s|%s|%s|%s|%s|%s" % [sim.progress.worn.weapon, sim.progress.worn.armor, sim.progress.worn.bow, sim.progress.style, look.body, look.skin, look.hair, look.hair_style, look.starting_look]
	if sig == dressed_sig and not sim.gear_dirty:
		return
	dressed_sig = sig
	sim.gear_dirty = false
	var ash: Node3D = actors.ash
	var skel = _find_skel(ash)
	if skel == null:
		return
	for child in skel.get_children():
		if str(child.name).begins_with("worn_gear"):
			child.queue_free()
	var weapon_mesh = skel.get_node_or_null("gear_weapon")
	var tier_color = {
		"worn": Color(0.55, 0.52, 0.46),
		"scrap": Color(0.48, 0.46, 0.42),
		"road": Color(0.62, 0.64, 0.68),
		"ember": Color(0.86, 0.42, 0.18),
	}
	if weapon_mesh is MeshInstance3D:
		weapon_mesh.visible = sim.progress.style != "ranged"
		var wm = _gear_mat(tier_color.get(sim.progress.weapon_tier(), Color(0.55, 0.52, 0.46)), 0.35)
		weapon_mesh.material_override = wm
	var armor_tier = sim.progress.armor_tier()
	if armor_tier != "worn":
		var plate = tier_color.get(armor_tier, Color(0.5, 0.5, 0.5))
		_attach_box(skel, "chest", Vector3(0.46, 0.38, 0.28), Vector3(0, 0.08, 0.02), plate, 0.45)
		_attach_box(skel, "chest", Vector3(0.16, 0.12, 0.18), Vector3(0.28, 0.16, 0.0), plate.lightened(0.08), 0.4)
		_attach_box(skel, "chest", Vector3(0.16, 0.12, 0.18), Vector3(-0.28, 0.16, 0.0), plate.lightened(0.08), 0.4)
		if armor_tier == "ember" or armor_tier == "road":
			_attach_box(skel, "head", Vector3(0.28, 0.16, 0.28), Vector3(0, 0.16, 0.0), plate, 0.5)
	_apply_look(ash, skel)
	if str(sim.progress.worn.bow) != "":
		var bow_color = tier_color.get(str(sim.progress.gear(str(sim.progress.worn.bow)).get("tier", "worn")), Color(0.45, 0.32, 0.18))
		# A readable stave, limbs, and string so the bow shows from the camp camera.
		_attach_box(skel, "hand.L", Vector3(0.07, 1.05, 0.07), Vector3(0.16, -0.02, 0.10), Color(0.46, 0.30, 0.16), 0.05)
		_attach_box(skel, "hand.L", Vector3(0.05, 0.05, 0.28), Vector3(0.16, 0.46, -0.02), bow_color, 0.15)
		_attach_box(skel, "hand.L", Vector3(0.05, 0.05, 0.28), Vector3(0.16, -0.50, -0.02), bow_color, 0.15)
		_attach_box(skel, "hand.L", Vector3(0.02, 0.92, 0.02), Vector3(0.16, -0.02, -0.16), Color(0.86, 0.80, 0.62), 0.0)

func _tint_mesh(skel: Skeleton3D, mesh_name: String, color: Color) -> void:
	var mesh = skel.get_node_or_null(mesh_name)
	if mesh is MeshInstance3D:
		var mat = _gear_mat(color, 0.0)
		mat.vertex_color_use_as_albedo = false
		mesh.material_override = mat

func _apply_look(ash: Node3D, skel: Skeleton3D) -> void:
	var look = sim.progress.look
	var body = str(look.body)
	var scale = 1.12
	if body == "slight":
		ash.scale = Vector3(scale * 0.92, scale * 0.96, scale * 0.92)
	elif body == "broad":
		ash.scale = Vector3(scale * 1.12, scale * 1.02, scale * 1.10)
	else:
		ash.scale = Vector3.ONE * scale
	var skin_i = clamp(int(look.skin), 0, SKIN_COLORS.size() - 1)
	var hair_i = clamp(int(look.hair), 0, HAIR_COLORS.size() - 1)
	_tint_mesh(skel, "mesh_skin", SKIN_COLORS[skin_i])
	var hair_style = str(look.hair_style)
	var hooded = hair_style == "hooded"
	var helm = skel.get_node_or_null("gear_helm")
	var hair = skel.get_node_or_null("gear_hair")
	if helm is MeshInstance3D:
		helm.visible = hooded
	if hair is MeshInstance3D:
		hair.visible = not hooded
		_tint_mesh(skel, "gear_hair", HAIR_COLORS[hair_i])
	var cape = LOOK_CAPE.get(str(look.starting_look), Color(0.24, 0.26, 0.32))
	_tint_mesh(skel, "gear_cape", cape)
	if not hooded and hair_style == "tied":
		_attach_box(skel, "head", Vector3(0.12, 0.12, 0.12), Vector3(0.0, 0.18, 0.12), HAIR_COLORS[hair_i], 0.0)
	elif not hooded and hair_style == "loose":
		_attach_box(skel, "head", Vector3(0.22, 0.28, 0.10), Vector3(0.0, -0.02, 0.14), HAIR_COLORS[hair_i], 0.0)

func _sync_arrow() -> void:
	if arrow_mesh == null or sim == null:
		return
	if sim.arrow_fx.is_empty():
		arrow_mesh.visible = false
		return
	arrow_mesh.visible = true
	var a = Vector3(sim.arrow_fx.x, _height(sim.arrow_fx.x, sim.arrow_fx.z) + 1.35, sim.arrow_fx.z)
	var b = Vector3(sim.arrow_fx.tx, _height(sim.arrow_fx.tx, sim.arrow_fx.tz) + 1.0, sim.arrow_fx.tz)
	var span = float(sim.arrow_fx.get("span", 0.28))
	var t = clamp(1.0 - float(sim.arrow_fx.life) / max(span, 0.01), 0.0, 1.0)
	var pos = a.lerp(b, t)
	arrow_mesh.position = pos
	if a.distance_to(b) > 0.05:
		arrow_mesh.look_at(b, Vector3.UP)

func _make_actor(path: String, x: float, z: float, scale: float) -> Node3D:
	var node = _instance_model(path, Vector3(x, _height(x, z), z), 0.0, scale)
	return node

func _nameplate(actor: Node3D, text: String, height := 2.25) -> void:
	var lab = Label3D.new()
	lab.text = text
	lab.font_size = 42
	lab.pixel_size = 0.007
	lab.modulate = Color(0.95, 0.90, 0.78)
	lab.outline_modulate = Color(0.05, 0.05, 0.05)
	lab.outline_size = 10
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
	if not sound_on:
		return
	if audio_players.has(name):
		audio_players[name].play()

func _unlock_audio() -> void:
	sound_on = true
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__cinderUnlock && window.__cinderUnlock()", true)

func _process(dt: float) -> void:
	if fire_light:
		fire_light.light_energy = 3.4 + sin(Time.get_ticks_msec() * 0.012) * 0.4
	if mobile_fit:
		_fit_display()
	_fit_camera_aspect()
	if not playing:
		if creating and actors.has("ash"):
			_place_actor(actors.ash, sim.player.x, sim.player.z, 0.35, "idle")
			_dress_ash()
			var vp = get_viewport().get_visible_rect().size
			if vp.y > vp.x:
				camera.position = Vector3(sim.player.x - 0.4, _height(sim.player.x, sim.player.z) + 1.9, sim.player.z + 6.2)
				camera.look_at(Vector3(sim.player.x, _height(sim.player.x, sim.player.z) + 0.85, sim.player.z))
			else:
				_update_camera(dt)
		elif camera and shot_mode == "title":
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
	_watch_skills(dt)
	if shot_mode == "fire":
		if sim.fire_fx.is_empty():
			sim.player.energy = 80.0
			sim.cooldowns.fire = 0.0
			sim.cast("fire")
		if not sim.fire_fx.is_empty():
			sim.fire_fx.span = 2.0
			sim.fire_fx.life = 1.0
	_sync_actors()
	_update_camera(dt)
	_cull_nameplates()
	_fade_occluders()
	_draw_hud()
	_finish_pending_talk()
	_sync_overlay()
	if touch_controls:
		touch_controls.visible = touch_ui and playing and sim != null and sim.dialogue == "" and sim.mode == "playing" and not skills_open and not sim.craft_open
		if touch_controls.visible:
			touch_controls.refresh()
	_maybe_capture()

func _move_input() -> Dictionary:
	var ix = (1.0 if Input.is_key_pressed(KEY_D) else 0.0) - (1.0 if Input.is_key_pressed(KEY_A) else 0.0)
	var iz = (1.0 if Input.is_key_pressed(KEY_S) else 0.0) - (1.0 if Input.is_key_pressed(KEY_W) else 0.0)
	if touch_controls and touch_ui:
		ix += touch_controls.joy.x
		iz += touch_controls.joy.y
	var forward = Vector2(-sin(cam_yaw), -cos(cam_yaw))
	var right = Vector2(cos(cam_yaw), -sin(cam_yaw))
	var move = right * ix + forward * -iz
	if move.length() > 1.0:
		move = move.normalized()
	return {"move_x": move.x, "move_z": move.y, "attack": Input.is_key_pressed(KEY_SPACE)}

func _steer_camera(dt: float) -> void:
	if Input.is_key_pressed(KEY_LEFT):
		cam_yaw -= dt * 1.6
	if Input.is_key_pressed(KEY_RIGHT):
		cam_yaw += dt * 1.6

func _handle_keys() -> void:
	pass

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton or event is InputEventKey:
		_unlock_audio()
	if event is InputEventScreenTouch and event.pressed:
		last_touch_ms = Time.get_ticks_msec()
		touch_ui = true
	elif event is InputEventKey and event.pressed and not event.echo:
		touch_ui = false
	elif event is InputEventMouseButton and event.pressed and Time.get_ticks_msec() - last_touch_ms > 700:
		touch_ui = false
	if touch_controls and touch_ui and touch_controls.visible and touch_controls.handle_screen(event):
		return
	if event is InputEventScreenTouch and event.pressed and playing and sim and sim.dialogue == "" and sim.mode == "playing" and camera:
		if touch_controls == null or not touch_controls.blocks(event.position):
			_click_world(event.position)
		return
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
				var acted = false
				if pending_talk != "":
					_finish_pending_talk()
					acted = pending_talk == ""
				if not acted:
					var n = sim.nearby_interact()
					if not n.is_empty():
						sim.talk(n.id)
						acted = true
				if acted:
					_play("ui")
			KEY_TAB:
				sim.cycle_target()
			KEY_K:
				_toggle_skills()
			KEY_R:
				_cycle_style()
			KEY_ESCAPE:
				if skills_open:
					_toggle_skills()
					return
				if sim.craft_open:
					sim.craft_open = false
					_hud_sig = ""
					return
				_write_save()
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
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT and sim.dialogue == "" and sim.mode == "playing":
			if touch_controls and touch_ui and touch_controls.blocks(event.position):
				return
			if Time.get_ticks_msec() - last_touch_ms < 400:
				return
			_click_world(event.position)
	if event is InputEventMouseMotion and orbit_drag and playing:
		cam_yaw -= event.relative.x * 0.008
		cam_pitch = clamp(cam_pitch + event.relative.y * 0.006, 0.38, 0.92)

func _click_world(screen: Vector2) -> void:
	if sim == null or sim.mode != "playing" or sim.dialogue != "" or skills_open or sim.craft_open:
		return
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
	# Tap a person, a gather node, or the forge. The closer hit wins, so Sable
	# standing beside the scrap vein does not steal a click meant for the ore.
	var npc_id := ""
	var npc_miss := 999.0
	var npc_pos := Vector3.ZERO
	for n in sim.npcs:
		var npos = Vector3(n.x, _height(n.x, n.z) + 0.9, n.z)
		var nto = npos - from
		var nt = nto.dot(dir)
		if nt < 0.0:
			continue
		var nclosest = from + dir * nt
		var nmiss = nclosest.distance_to(npos)
		if nmiss < 1.25 and nmiss < npc_miss:
			npc_miss = nmiss
			npc_id = n.id
			npc_pos = npos
	var spot_hit := {}
	var spot_miss := 999.0
	var spots: Array = sim.nodes.duplicate()
	spots.append(sim.station)
	for spot in spots:
		var spos = Vector3(spot.x, _height(spot.x, spot.z) + 0.6, spot.z)
		var sto = spos - from
		var st = sto.dot(dir)
		if st < 0.0:
			continue
		var sclosest = from + dir * st
		var smiss = sclosest.distance_to(spos)
		if smiss < 1.55 and smiss < spot_miss:
			spot_miss = smiss
			spot_hit = spot
	if npc_id != "" and (spot_hit.is_empty() or npc_miss <= spot_miss):
		var near = sim.nearby_interact()
		if not near.is_empty() and near.id == npc_id:
			sim.talk(npc_id)
			_play("ui")
		else:
			sim.walk_to(npc_pos.x, npc_pos.z)
			click_marker.visible = true
			click_marker.position = Vector3(npc_pos.x, _height(npc_pos.x, npc_pos.z) + 0.05, npc_pos.z)
		return
	if not spot_hit.is_empty():
		if sim.dist(sim.player.x, sim.player.z, float(spot_hit.x), float(spot_hit.z)) <= 2.6:
			sim.talk(str(spot_hit.id))
			_play("ui")
		else:
			sim.walk_to(float(spot_hit.x), float(spot_hit.z))
			pending_talk = str(spot_hit.id)
			click_marker.visible = true
			click_marker.position = Vector3(spot_hit.x, _height(spot_hit.x, spot_hit.z) + 0.05, spot_hit.z)
		return
	if abs(dir.y) < 0.001:
		return
	var tground = -from.y / dir.y
	# Intersect a plane near terrain height under the ray — iterate once.
	var hit = from + dir * tground
	hit.y = _height(hit.x, hit.z)
	tground = (hit.y - from.y) / dir.y
	hit = from + dir * tground
	# A tap on the river, or the bank beside it, means cross the bridge.
	var river = hit.x > 38.5 and hit.x < 49.5
	if sim.blocked(hit.x, hit.z) and not river:
		sim.notice("That ground cannot be reached.")
		return
	if river:
		hit.x = clamp(hit.x, 39.0, 49.0)
		hit.z = 0.0
	sim.walk_to(hit.x, hit.z)
	click_marker.visible = true
	click_marker.position = Vector3(hit.x, _height(hit.x, hit.z) + 0.05, hit.z)

func _sync_actors() -> void:
	_place_actor(actors.ash, sim.player.x, sim.player.z, sim.player.face, "run" if sim.player.moving else ("dodge" if sim.player.dash > 0.0 else "idle"))
	_dress_ash()
	_sync_arrow()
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
	_sync_firebrand()
	_sync_nameplates()

func _sync_firebrand() -> void:
	if firebrand_flame == null:
		return
	if sim.fire_fx.is_empty():
		if fire_was_active:
			_start_fire_burst(fire_impact)
		fire_was_active = false
		firebrand_flame.visible = false
		if firebrand_bits:
			firebrand_bits.emitting = false
		for bead in firebrand_trail:
			bead.visible = false
		if firebrand_light and fire_burst_life <= 0.0:
			firebrand_light.light_energy = 0.0
	else:
		fire_was_active = true
		firebrand_flame.visible = true
		var a = Vector3(sim.fire_fx.x, _height(sim.fire_fx.x, sim.fire_fx.z) + 1.55, sim.fire_fx.z)
		var b = Vector3(sim.fire_fx.tx, _height(sim.fire_fx.tx, sim.fire_fx.tz) + 1.05, sim.fire_fx.tz)
		var span = float(sim.fire_fx.get("span", 0.42))
		var t = clamp(1.0 - float(sim.fire_fx.life) / max(span, 0.01), 0.0, 1.0)
		var travel = b - a
		# Leave the caster immediately so the flame reads as a shot, not a blob on the shoulder.
		var pos = a.lerp(b, clampf(t * 0.82 + 0.18, 0.0, 1.0))
		fire_impact = b
		firebrand_flame.position = pos
		if travel.length() > 0.05:
			firebrand_flame.look_at(pos + travel, Vector3.UP)
		var flick = Time.get_ticks_msec() * 0.028
		firebrand_core.scale = Vector3.ONE * (1.05 + 0.22 * sin(flick * 2.1))
		for i in firebrand_tongues.size():
			var tongue: MeshInstance3D = firebrand_tongues[i]
			var ang = flick + i * 0.7
			tongue.position = Vector3(sin(ang) * 0.16, 0.04 + abs(sin(ang * 1.6)) * 0.18, 0.18 + i * 0.07)
			tongue.scale = Vector3(0.9, 0.9, 1.05 + 0.45 * abs(sin(ang)))
		var back = (a - b).normalized()
		for i in firebrand_trail.size():
			var bead: MeshInstance3D = firebrand_trail[i]
			bead.visible = true
			bead.position = pos + back * (0.42 + i * 0.34) + Vector3(0, 0.08 * sin(flick + i), 0)
			bead.scale = Vector3(0.7, 0.7, 1.55 - i * 0.16)
			if back.length() > 0.05:
				bead.look_at(bead.position + back, Vector3.UP)
		if firebrand_bits:
			firebrand_bits.emitting = true
		if firebrand_light:
			firebrand_light.position = pos
			firebrand_light.light_energy = 3.2 + sin(flick) * 0.8
	_tick_fire_burst()

func _start_fire_burst(at: Vector3) -> void:
	if fire_burst == null:
		return
	fire_burst.visible = true
	fire_burst.position = at
	fire_burst_life = 0.28
	if firebrand_light:
		firebrand_light.position = at
		firebrand_light.light_energy = 5.5

func _tick_fire_burst() -> void:
	if fire_burst == null or fire_burst_life <= 0.0:
		if fire_burst:
			fire_burst.visible = false
		return
	fire_burst_life -= get_process_delta_time()
	var t = 1.0 - clamp(fire_burst_life / 0.28, 0.0, 1.0)
	for i in fire_burst.get_child_count():
		var shard: MeshInstance3D = fire_burst.get_child(i)
		var ang = i / 7.0 * TAU
		shard.position = Vector3(cos(ang), 0.35 + t * 0.8, sin(ang)) * (0.15 + t * 0.85)
		shard.scale = Vector3.ONE * (1.1 - t)
	if firebrand_light:
		firebrand_light.light_energy = 5.5 * (1.0 - t)
	if fire_burst_life <= 0.0:
		fire_burst.visible = false

func _sync_nameplates() -> void:
	if sim == null:
		return
	for e in sim.enemies:
		if not actors.has(e.id):
			continue
		var actor: Node3D = actors[e.id]
		for child in actor.get_children():
			if child is Label3D:
				# The target bar already names the selected foe.
				child.visible = sim.target_id != e.id and not e.dead

func _cull_nameplates() -> void:
	if camera == null or sim == null:
		return
	var vw = get_viewport().get_visible_rect().size.x
	# Reserved HUD bands. World labels stay out of these so they cannot cover the warning banner.
	var vh = get_viewport().get_visible_rect().size.y
	var stacked = vw < 980.0 or vh < 560.0
	var top_band = 250.0 if stacked else 180.0
	if vh < 520.0:
		top_band = 220.0
	# The middle of the camp view is open sky. Keep names there, including Rook.
	var open_top = 250.0 if stacked else 112.0
	var reserved: Array[Rect2] = [
		Rect2(0, 0, min(320.0, vw * 0.48), top_band),
		Rect2(max(0.0, vw - 348.0), 0, 348, top_band),
		Rect2(vw * 0.5 - 120.0, 0, 240, open_top),
		Rect2(0, vh - (250.0 if touch_ui else 210.0), vw, 250.0 if touch_ui else 210.0),
	]
	for id in actors.keys():
		var actor: Node3D = actors[id]
		if actor == null or not is_instance_valid(actor):
			continue
		for child in actor.get_children():
			if not (child is Label3D):
				continue
			# Cull used to skip hidden labels, so a name that left the HUD band never came back.
			child.visible = true
			if camera.is_position_behind(child.global_position):
				child.visible = false
				continue
			var sp = camera.unproject_position(child.global_position)
			# Phone labels are shorter on screen. A 220 px box hid every camp node name.
			var half = 64.0 if vw < 700.0 else 96.0
			var box = Rect2(sp.x - half, sp.y - 16.0, half * 2.0, 32.0)
			# Keep the name center on screen. A little edge clip is still readable.
			if sp.x < 18.0 or sp.x > vw - 18.0 or sp.y < 18.0 or sp.y > vh - 18.0:
				child.visible = false
				continue
			for band in reserved:
				if box.intersects(band):
					child.visible = false
					break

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

func _fit_camera_aspect() -> void:
	# Portrait phones keep a narrow horizontal view with the default vertical FOV.
	# Width-locked FOV keeps the camp forge, silverleaf, and ore on screen.
	if camera == null:
		return
	var vp = get_viewport().get_visible_rect().size
	# Creation keeps a close portrait frame so the figure and worn gear stay large.
	if playing and vp.y > vp.x:
		camera.keep_aspect = Camera3D.KEEP_WIDTH
		camera.fov = 50.0
	else:
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		camera.fov = 38.0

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
		desired = target + Vector3(-5.4, 6.8, 8.8)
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
		_set_fade(prop, 0.88 if blocks else 0.0)

func _set_fade(node: Node, amount: float) -> void:
	if node is GeometryInstance3D:
		node.transparency = amount
	for child in node.get_children():
		_set_fade(child, amount)

func _hud_signature() -> String:
	var t = sim.enemy_by_id(sim.target_id)
	var cue = sim.combat_readout()
	var near = sim.nearby_interact()
	var notes = ""
	for n in sim.notices:
		notes += str(n.text) + ";"
	var cds = ""
	for id in ["slash", "fire", "mend", "dash", "potion"]:
		cds += "%.1f," % float(sim.cooldowns[id])
	var vp = get_viewport().get_visible_rect().size
	var tip = narrow_tip_visible()
	# Join fields directly. A fixed % format string dropped new skill values and froze the HUD.
	var parts: Array = [
		int(ceil(sim.player.hp)),
		int(sim.player.energy),
		int(sim.heat),
		sim.target_id,
		"" if t.is_empty() else str(int(t.hp)),
		"" if cue.is_empty() else str(cue.title) + str(cue.text),
		"" if near.is_empty() else str(near.id),
		notes,
		cds,
		sim.objective().text,
		str(vp),
		str(touch_ui),
		str(tip),
		sim.dialogue,
		sim.mode,
		str(skills_open),
		str(sim.craft_open),
		str(sim.progress.count_item("silverleaf")),
		str(sim.progress.count_item("scrap_ore")),
		str(sim.progress.count_item("ember_ore")),
		toast_text if Time.get_ticks_msec() < toast_until else "",
		str(sim.progress.style),
		str(sim.progress.worn.weapon),
		str(sim.progress.worn.armor),
		str(sim.progress.worn.bow),
		str(sim.progress.look.name),
	]
	for skill_id in sim.progress.SKILLS + sim.progress.TRADES:
		parts.append(str(sim.progress.level_of(skill_id)))
		parts.append(str(sim.progress.xp_of(skill_id)))
	var bits: PackedStringArray = []
	for part in parts:
		bits.append(str(part))
	return "|".join(bits)

func narrow_tip_visible() -> bool:
	var vp = get_viewport().get_visible_rect().size
	return vp.x < 720.0 and touch_ui and vp.y > vp.x and Time.get_ticks_msec() < tip_until_ms

func _draw_hud() -> void:
	var sig = _hud_signature()
	if sig == _hud_sig and hud.get_node("HUD").get_child_count() > 0:
		return
	_hud_sig = sig
	var root: Control = hud.get_node("HUD")
	for c in root.get_children():
		c.queue_free()
	var vp = root.get_viewport_rect().size
	var safe = safe_insets()
	var vw = vp.x
	var vh = vp.y
	var narrow = vw < 720.0
	var short = vh < 520.0
	var left = 12.0 + safe.w
	var top = 10.0 + safe.x
	var status_h = 92.0 if short else 104.0
	var status_w = min(280.0, vw * (0.46 if narrow else 0.28))
	if short:
		status_w = min(status_w, 220.0)
	_hud_panel(root, Vector2(left, top), Vector2(status_w, status_h))
	root.add_child(_hud_text("%s  ·  Lv %d" % [str(sim.progress.look.name), sim.player.level], Vector2(left + 12, top + 4), 15 if short else 16))
	root.add_child(_hud_text("Health  %d / %d" % [int(ceil(sim.player.hp)), int(sim.player.max_hp)], Vector2(left + 12, top + (22.0 if short else 28.0)), 13 if short else 14))
	_bar(root, Vector2(left + 12, top + (40.0 if short else 48.0)), Vector2(status_w - 28, 8 if short else 10), sim.player.hp / sim.player.max_hp, Color(0.72, 0.28, 0.24))
	root.add_child(_hud_text("Focus  %d / 80" % int(sim.player.energy), Vector2(left + 12, top + (52.0 if short else 62.0)), 13 if short else 14))
	_bar(root, Vector2(left + 12, top + (72.0 if short else 84.0)), Vector2(status_w - 28, 7 if short else 8), sim.player.energy / 80.0, Color(0.45, 0.62, 0.78))
	var heat_bottom = top + status_h
	if sim.heat >= 1.0:
		var heat_l = _hud_text("Suspicion  %d%s" % [int(sim.heat), "  EXPOSED" if sim.heat >= 60.0 else ""], Vector2(left, top + status_h + 4.0), 13 if short else 14)
		heat_l.add_theme_color_override("font_color", Color(0.95, 0.55, 0.28))
		root.add_child(heat_l)
		heat_bottom = top + status_h + 22.0
	var obj = sim.objective()
	var quest_w = min(320.0, vw - status_w - 28.0 - safe.w - safe.y)
	if short:
		quest_w = min(quest_w, 280.0)
	var quest_x = vw - safe.y - quest_w - 12.0
	var quest_y = top if not narrow else top + status_h + 8.0
	var quest_h = 96.0 if short else (128.0 if narrow else 118.0)
	var quest_shown = quest_w > 140.0
	if quest_shown:
		_hud_panel(root, Vector2(quest_x, quest_y), Vector2(quest_w, quest_h))
		root.add_child(_hud_text(obj.title, Vector2(quest_x + 12, quest_y + 6), 14 if short else 15))
		var quest_copy = str(obj.text)
		if touch_ui:
			quest_copy = quest_copy.replace("Press E", "Tap Talk")
		var qt = _hud_text(quest_copy, Vector2(quest_x + 12, quest_y + (26.0 if short else 32.0)), 12 if short else 13)
		qt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		qt.custom_minimum_size = Vector2(quest_w - 24, quest_h - 36.0)
		root.add_child(qt)
	var top_bottom = heat_bottom
	if quest_shown:
		top_bottom = max(top_bottom, quest_y + quest_h)
	var t = sim.enemy_by_id(sim.target_id)
	var target_h = 48.0 if short else 58.0
	var cue_h = 48.0 if short else 58.0
	var tw = min(340.0, vw - 24.0 - safe.w - safe.y)
	var mid_left = left + status_w + 8.0
	var mid_right = (quest_x - 8.0) if quest_shown and not narrow else vw - 12.0 - safe.y
	# Side-by-side only when the gap between the status and quest panels can hold the bar.
	var beside = not narrow and quest_shown and (mid_right - mid_left) >= tw
	var band_y = top if beside else top_bottom + 6.0
	if narrow:
		band_y = quest_y + quest_h + 8.0
	if not t.is_empty() and not t.dead:
		var tx = (vw - tw) * 0.5
		if beside:
			tx = clamp(tx, mid_left, mid_right - tw)
			band_y = top
		_hud_panel(root, Vector2(tx, band_y), Vector2(tw, target_h))
		var nm = "Arbiter of the Crossing" if t.type == "arbiter" else "Ash wolf"
		root.add_child(_hud_text(nm, Vector2(tx + 12, band_y + 4), 15 if short else 16))
		_bar(root, Vector2(tx + 12, band_y + (26.0 if short else 34.0)), Vector2(tw - 24, 10 if short else 12), t.hp / t.max_hp, Color(0.7, 0.32, 0.26))
	var cue = sim.combat_readout() if sim.mode == "playing" and sim.dialogue == "" else {}
	var cue_bottom = band_y
	if not t.is_empty() and not t.dead:
		cue_bottom = band_y + target_h
	if not cue.is_empty():
		var cw = min(480.0, vw - 24.0 - safe.w - safe.y)
		var cx = (vw - cw) * 0.5
		var cy = band_y + target_h + 6.0
		if beside and (mid_right - mid_left) >= cw and (t.is_empty() or t.dead):
			cy = top + target_h + 8.0
		elif beside:
			# The target bar already sits in the top gap. Drop the warning under the taller top panel.
			cy = max(top + target_h + 8.0, top_bottom + 6.0)
		_hud_panel(root, Vector2(cx, cy), Vector2(cw, cue_h))
		var title = _hud_text(cue.title, Vector2(cx + 12, cy + 4), 15 if short else 16)
		title.add_theme_color_override("font_color", Color(0.95, 0.45, 0.32) if cue.tone == "danger" else Color(0.85, 0.78, 0.45))
		root.add_child(title)
		var cue_text = _hud_text(cue.text, Vector2(cx + 12, cy + (24.0 if short else 30.0)), 12 if short else 13)
		cue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cue_text.custom_minimum_size = Vector2(cw - 24, 22)
		root.add_child(cue_text)
		cue_bottom = cy + cue_h
	if not touch_ui:
		var strike = "Steel"
		if sim.progress.style == "ranged":
			strike = "Shot"
		elif sim.progress.style == "fire":
			strike = "Firebrand"
		var skills = [["1", strike], ["2", "Firebrand"], ["3", "Mend"], ["4", "Veilstep"], ["Q", "Draught"]]
		var icons: Texture2D = load("res://assets/textures/icons.png")
		var slot = min(118.0, (vw - 16.0 - safe.w - safe.y) / float(skills.size()))
		var bar_h = 92.0 if slot >= 100.0 else 58.0
		var bar_w = slot * skills.size()
		var bar_x = (vw - bar_w) * 0.5
		var bar_y = vh - bar_h - 12.0 - safe.z
		for i in skills.size():
			var x = bar_x + i * slot
			_hud_panel(root, Vector2(x, bar_y), Vector2(slot - 4.0, bar_h))
			var icon = TextureRect.new()
			var atlas = AtlasTexture.new()
			atlas.atlas = icons
			atlas.region = Rect2(i * 64, 0, 64, 64)
			icon.texture = atlas
			var icon_s = 40.0 if slot >= 100.0 else 18.0
			icon.position = Vector2(x + (slot - 4.0 - icon_s) * 0.5, bar_y + (10.0 if slot >= 100.0 else 14.0))
			icon.size = Vector2(icon_s, icon_s)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(icon)
			var key = _hud_text(skills[i][0], Vector2(x + 4, bar_y + 2), 11)
			key.add_theme_color_override("font_color", Color(0.95, 0.82, 0.48))
			root.add_child(key)
			var short_name = skills[i][1]
			if slot < 78.0:
				short_name = {"Firebrand": "Fire", "Veilstep": "Step", "Draught": "Drink"}.get(short_name, short_name)
			var name_l = _hud_text(short_name, Vector2(x + 1, bar_y + (56.0 if slot >= 100.0 else 36.0)), 10 if slot < 78.0 else (11 if slot < 100.0 else 12))
			name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_l.custom_minimum_size = Vector2(slot - 6.0, 16)
			name_l.clip_text = true
			root.add_child(name_l)
			var ids = ["slash", "fire", "mend", "dash", "potion"]
			var cd = sim.cooldowns[ids[i]]
			if cd > 0.05:
				root.add_child(_hud_text("%.1f" % cd, Vector2(x + slot - 28.0, bar_y + 2), 11))
	var near = sim.nearby_interact()
	if not near.is_empty() and sim.dialogue == "" and not touch_ui:
		var verb = "Speak to %s" % near.name
		if near.id == "hearth":
			verb = "Rest at hearth"
		elif str(near.get("kind", "")) == "herb" or str(near.get("kind", "")) == "ore":
			verb = "Gather %s" % near.name
		elif str(near.id) == "station":
			verb = "Use the camp forge"
		var prompt = _hud_text("E  %s" % verb, Vector2(left, vh - 148.0 - safe.z), 15)
		prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		prompt.custom_minimum_size = Vector2(vw - left - 12.0 - safe.y, 20)
		root.add_child(prompt)
	if narrow and touch_ui and vh > vw and Time.get_ticks_msec() < tip_until_ms:
		# Sit the hint above the joystick and ability buttons so it stays off the camp.
		var tip = _hud_text("Landscape gives a wider view. Portrait stays playable.", Vector2(left, vh - 228.0 - safe.z), 13)
		tip.custom_minimum_size = Vector2(vw - 24.0 - safe.w - safe.y, 20)
		root.add_child(tip)
	var ny = top + status_h + 16.0
	if narrow or not beside:
		ny = max(ny, cue_bottom + 8.0)
	elif not cue.is_empty() or (not t.is_empty() and not t.dead):
		ny = max(ny, cue_bottom + 8.0)
	# Keep gather, rest, and level notices below the skill bar and the Skills button.
	var skill_bottom = top + status_h + (22.0 if sim.heat >= 1.0 else 4.0) + 80.0
	ny = max(ny, skill_bottom)
	# Dialogue and the fallen or victory panel cover the lower screen.
	var shown_notices = sim.notices if sim.dialogue == "" and sim.mode == "playing" else []
	for n in shown_notices:
		var note_w = min(360.0, vw - 24.0 - safe.w - safe.y)
		if quest_w > 140.0 and ny < quest_y + quest_h + 8.0:
			note_w = min(note_w, max(140.0, quest_x - left - 16.0))
		var backing = ColorRect.new()
		backing.color = Color(0.08, 0.06, 0.05, 0.78)
		backing.position = Vector2(left - 4.0, ny - 2.0)
		backing.size = Vector2(note_w + 8.0, 22.0)
		backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(backing)
		var note = _hud_text(n.text, Vector2(left, ny), 13)
		note.custom_minimum_size = Vector2(note_w, 18)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		root.add_child(note)
		ny += 24
	_draw_skill_chrome(root, left, top, status_w, status_h, vw, vh, safe, short)
	if toast_text != "" and Time.get_ticks_msec() < toast_until:
		var toast_w = min(360.0, vw - 32.0)
		var toast = _hud_text(toast_text, Vector2((vw - toast_w) * 0.5, top + 8.0), 18)
		toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		toast.custom_minimum_size = Vector2(toast_w, 28)
		toast.add_theme_color_override("font_color", Color(0.98, 0.86, 0.42))
		root.add_child(toast)
	if skills_open:
		_draw_skills_panel(root, vw, vh, safe)
	if sim.craft_open:
		_draw_craft_panel(root, vw, vh, safe)

func _watch_skills(dt: float) -> void:
	if sim == null:
		return
	if sim.progress.level_ups.size() > 0:
		toast_text = str(sim.progress.level_ups.pop_front())
		toast_until = Time.get_ticks_msec() + 2800
		_hud_sig = ""
		_play("ui")
	save_clock += dt
	if sim.dirty or save_clock >= 4.0:
		save_clock = 0.0
		_write_save()

func _toggle_skills() -> void:
	if sim == null or not playing:
		return
	skills_open = not skills_open
	_hud_sig = ""
	_play("ui")

func _draw_skill_chrome(root: Control, left: float, top: float, status_w: float, status_h: float, vw: float, vh: float, safe: Vector4, short: bool) -> void:
	var skill_id = "swordplay"
	if sim.progress.style == "ranged":
		skill_id = "archery"
	elif sim.progress.style == "fire":
		skill_id = "fire"
	var skill_lv = sim.progress.level_of(skill_id)
	var bar_y = top + status_h + (22.0 if sim.heat >= 1.0 else 4.0)
	root.add_child(_hud_text("%s %d" % [sim.progress.SKILL_NAMES[skill_id], skill_lv], Vector2(left, bar_y), 12 if short else 13))
	_bar(root, Vector2(left, bar_y + 18.0), Vector2(status_w, 12), sim.progress.ratio(skill_id), Color(0.96, 0.78, 0.32))
	var skills_btn = _button("Skills", _toggle_skills)
	skills_btn.custom_minimum_size = Vector2(92, 36)
	skills_btn.size = Vector2(92, 36)
	skills_btn.position = Vector2(left, bar_y + 34.0)
	skills_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(skills_btn)
	var style_btn = _button(str(sim.progress.style).capitalize(), _cycle_style)
	style_btn.custom_minimum_size = Vector2(92, 36)
	style_btn.size = Vector2(92, 36)
	style_btn.position = Vector2(left + 100.0, bar_y + 34.0)
	style_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(style_btn)

func _cycle_style() -> void:
	if sim == null:
		return
	var order = ["melee", "ranged", "fire"]
	var idx = order.find(sim.progress.style)
	for step in 3:
		idx = (idx + 1) % 3
		var next = order[idx]
		if next == "ranged" and str(sim.progress.worn.bow) == "":
			continue
		sim.set_style(next)
		_hud_sig = ""
		_play("ui")
		return
	sim.notice("Take a bow from Sable to use the ranged style.")

func _wear_piece(id: String) -> void:
	if sim and sim.wear_gear(id):
		_play("ui")
	_hud_sig = ""

func _draw_skills_panel(root: Control, vw: float, vh: float, safe: Vector4) -> void:
	var dim = ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.03, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	var w = min(420.0, vw - 24.0 - safe.w - safe.y)
	var h = min(vh - 24.0 - safe.x - safe.z, 520.0)
	var pos = Vector2((vw - w) * 0.5, max(safe.x + 12.0, (vh - h) * 0.5))
	_hud_panel(root, pos, Vector2(w, h))
	root.add_child(_hud_text("Skills", pos + Vector2(16, 12), 20))
	var scroll = ScrollContainer.new()
	scroll.position = pos + Vector2(12, 44)
	scroll.size = Vector2(w - 24.0, h - 108.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(scroll)
	var list = VBoxContainer.new()
	list.custom_minimum_size = Vector2(scroll.size.x - 8.0, 0)
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for id in sim.progress.SKILLS + sim.progress.TRADES:
		var row = VBoxContainer.new()
		var lv = sim.progress.level_of(id)
		var need = sim.progress.xp_to_next(lv)
		var label = "%s  %d" % [sim.progress.SKILL_NAMES[id], lv]
		if need > 0:
			label += "   %d / %d" % [sim.progress.xp_of(id), need]
		else:
			label += "   max"
		row.add_child(_label(label, 15, Color(0.93, 0.88, 0.76)))
		var track = ColorRect.new()
		track.color = Color(0.12, 0.12, 0.13, 0.95)
		track.custom_minimum_size = Vector2(w - 56.0, 10)
		var fill = ColorRect.new()
		fill.color = Color(0.78, 0.62, 0.32)
		fill.size = Vector2((w - 56.0) * sim.progress.ratio(id), 10)
		track.add_child(fill)
		row.add_child(track)
		list.add_child(row)
	list.add_child(_label("Worn  %s · %s · %s" % [
		sim.progress.gear(str(sim.progress.worn.weapon)).get("name", "Blade"),
		sim.progress.gear(str(sim.progress.worn.armor)).get("name", "Cloth"),
		sim.progress.gear(str(sim.progress.worn.bow)).get("name", "No bow") if str(sim.progress.worn.bow) != "" else "No bow",
	], 13, Color(0.86, 0.78, 0.58)))
	for gear_id in sim.progress.GEAR.keys():
		var owned = gear_id == "worn_blade" or gear_id == "travel_cloth" or sim.progress.count_item(gear_id) > 0 or str(sim.progress.worn.weapon) == gear_id or str(sim.progress.worn.armor) == gear_id or str(sim.progress.worn.bow) == gear_id
		if not owned:
			continue
		var piece = sim.progress.gear(gear_id)
		var gid = str(gear_id)
		var wear_btn = _button("Wear %s" % piece.name, func(): _wear_piece(gid))
		wear_btn.custom_minimum_size = Vector2(w - 56.0, 36)
		list.add_child(wear_btn)
	var close = _button("Close", _toggle_skills)
	close.position = Vector2(pos.x + w - 132.0, pos.y + h - 52.0)
	close.custom_minimum_size = Vector2(116, 40)
	close.size = Vector2(116, 40)
	close.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(close)

func _close_craft() -> void:
	if sim:
		sim.craft_open = false
	_hud_sig = ""

func _craft_recipe(recipe_id: String) -> void:
	if sim and sim.craft(recipe_id):
		_play("ui")
	_hud_sig = ""

func _draw_craft_panel(root: Control, vw: float, vh: float, safe: Vector4) -> void:
	var dim = ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.03, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	var w = min(460.0, vw - 24.0 - safe.w - safe.y)
	var h = min(vh - 24.0 - safe.x - safe.z, 540.0)
	var pos = Vector2((vw - w) * 0.5, max(safe.x + 12.0, (vh - h) * 0.5))
	_hud_panel(root, pos, Vector2(w, h))
	root.add_child(_hud_text("Camp forge", pos + Vector2(16, 10), 20))
	var bag = "Silverleaf %d   Scrap %d   Ember %d" % [
		sim.progress.count_item("silverleaf"),
		sim.progress.count_item("scrap_ore"),
		sim.progress.count_item("ember_ore"),
	]
	root.add_child(_hud_text(bag, pos + Vector2(16, 38), 13))
	var scroll = ScrollContainer.new()
	scroll.position = pos + Vector2(12, 64)
	scroll.size = Vector2(w - 24.0, h - 128.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(scroll)
	var list = VBoxContainer.new()
	list.custom_minimum_size = Vector2(scroll.size.x - 8.0, 0)
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for recipe in sim.progress.RECIPES:
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var cost_bits: Array = []
		for item in recipe.cost.keys():
			cost_bits.append("%s %d" % [str(item).replace("_", " "), int(recipe.cost[item])])
		var info = _label("%s\n%s %d · %s" % [recipe.name, sim.progress.SKILL_NAMES[recipe.trade], int(recipe.need), ", ".join(cost_bits)], 13, Color(0.93, 0.88, 0.76))
		info.custom_minimum_size = Vector2(w - 150.0, 40)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(info)
		var rid = str(recipe.id)
		var craft_btn = _button("Craft", func(): _craft_recipe(rid))
		craft_btn.custom_minimum_size = Vector2(88, 40)
		craft_btn.disabled = not sim.progress.can_craft(recipe)
		row.add_child(craft_btn)
		list.add_child(row)
	var close = _button("Close", _close_craft)
	close.position = Vector2(pos.x + w - 132.0, pos.y + h - 52.0)
	close.custom_minimum_size = Vector2(116, 40)
	close.size = Vector2(116, 40)
	close.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(close)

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
	bg.color = Color(0.05, 0.04, 0.03, 0.96)
	bg.position = pos
	bg.size = size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var fg = ColorRect.new()
	fg.color = color
	fg.position = pos
	fg.size = Vector2(size.x * clamp(ratio, 0.0, 1.0), size.y)
	fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
			cam_pos = Vector3(-6.4, 4.1, 9.2)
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
			sim.player.x = 21.2
			sim.player.z = 0.2
			sim.enemies[1].x = 27.4
			sim.enemies[1].z = 0.1
			sim.player.energy = 80
			sim.select_target("wolf-b")
			sim.enemies[1].aggro = true
			sim.cast("fire")
			if not sim.fire_fx.is_empty():
				sim.fire_fx.life = 1.0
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
			cam_pos = Vector3(55.4, 4.8, 11.4)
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

func _detect_touch_device() -> bool:
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("web"):
		var coarse = JavaScriptBridge.eval("window.matchMedia('(pointer: coarse)').matches || ('ontouchstart' in window && navigator.maxTouchPoints > 0)", true)
		return bool(coarse)
	return false

func _css_size() -> Vector2:
	if OS.has_feature("web"):
		var w = JavaScriptBridge.eval("window.innerWidth", true)
		var h = JavaScriptBridge.eval("window.innerHeight", true)
		if w != null and h != null:
			return Vector2(float(w), float(h))
	var s = DisplayServer.window_get_size()
	return Vector2(s.x, s.y)

func _fit_display() -> void:
	var css = _css_size()
	if css.x < 320.0 or css.y < 280.0:
		return
	if css == _fit_size:
		return
	_fit_size = css
	var win = get_window()
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_size = Vector2i(int(css.x), int(css.y))

func safe_insets() -> Vector4:
	# x top, y right, z bottom, w left, in viewport pixels.
	if not OS.has_feature("web"):
		return Vector4.ZERO
	var now = Time.get_ticks_msec()
	if _safe_cache.x >= 0.0 and now - _safe_cache_ms < 500:
		return _safe_cache
	var raw = JavaScriptBridge.eval("""
		(function(){
			const probe = document.createElement('div');
			probe.style.cssText = 'position:fixed;visibility:hidden;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';
			document.body.appendChild(probe);
			const cs = getComputedStyle(probe);
			const out = [cs.paddingTop, cs.paddingRight, cs.paddingBottom, cs.paddingLeft].join(',');
			probe.remove();
			return out;
		})()
	""", true)
	if raw == null:
		return Vector4.ZERO
	var parts = str(raw).split(",")
	if parts.size() < 4:
		return Vector4.ZERO
	_safe_cache = Vector4(float(parts[0]), float(parts[1]), float(parts[2]), float(parts[3]))
	_safe_cache_ms = now
	return _safe_cache

func _build_touch() -> void:
	if touch_controls:
		touch_controls.queue_free()
	touch_controls = TouchScript.new()
	add_child(touch_controls)
	touch_controls.setup(self)
	touch_controls.visible = touch_ui

func touch_cast(id: String) -> void:
	_unlock_audio()
	if sim == null or sim.dialogue != "" or skills_open or sim.craft_open:
		return
	if id == "slash" or id == "fire":
		if sim.target_id == "" or sim.enemy_by_id(sim.target_id).is_empty():
			var near = sim.nearest_enemy(12.0 if id == "fire" else 3.2)
			if not near.is_empty():
				sim.select_target(near.id)
				sim.auto = false
	if sim.cast(id):
		var sfx = {"slash": "sword", "fire": "firebrand", "mend": "mend", "dash": "dash"}
		if sfx.has(id):
			_play(sfx[id])

func touch_interact() -> void:
	_unlock_audio()
	if sim == null:
		return
	var n = sim.nearby_interact()
	if not n.is_empty():
		pending_talk = ""
		sim.talk(n.id)
		_play("ui")
		return
	# Phones miss a 2.6 m talk radius easily. Walk to the nearest person, then speak.
	var aim = sim.nearest_interactable(16.0)
	if not aim.is_empty():
		pending_talk = str(aim.id)
		sim.walk_to(float(aim.x), float(aim.z))
		sim.notice("Walking over to %s." % str(aim.name))
		return
	sim.notice("Move closer to talk or rest.")

func _interactable_by_id(id: String) -> Dictionary:
	if sim == null:
		return {}
	if id == "hearth":
		return sim.hearth
	if id == "station":
		return sim.station
	for n in sim.npcs:
		if str(n.id) == id:
			return n
	for node in sim.nodes:
		if str(node.id) == id:
			return node
	return {}

func _finish_pending_talk() -> void:
	if pending_talk == "" or sim == null or sim.dialogue != "" or sim.mode != "playing":
		return
	# Honor the clicked node even if a person stands a little closer.
	var aim = _interactable_by_id(pending_talk)
	if aim.is_empty():
		pending_talk = ""
		return
	if sim.dist(sim.player.x, sim.player.z, float(aim.x), float(aim.z)) <= 2.6:
		var id = pending_talk
		pending_talk = ""
		sim.talk(id)
		_play("ui")

func _revive_player() -> void:
	if sim == null:
		return
	sim.revive()
	pending_talk = ""
	_hud_sig = ""
	overlay_sig = ""
	for key in telegraphs.keys():
		if telegraphs[key]:
			telegraphs[key].visible = false
	if camera and sim:
		_place_camera_now()
	_play("ui")

func touch_orbit(relative: Vector2) -> void:
	cam_yaw -= relative.x * 0.008
	cam_pitch = clamp(cam_pitch + relative.y * 0.006, 0.38, 0.92)

func touch_zoom(delta: float) -> void:
	cam_dist = clamp(cam_dist + delta, 7.0, 18.0)

func _sync_overlay() -> void:
	if sim == null:
		return
	var sig = "%s|%s|%s" % [sim.dialogue, sim.mode, str(get_viewport().get_visible_rect().size)]
	if sig == overlay_sig and overlay != null:
		return
	overlay_sig = sig
	if overlay:
		overlay.queue_free()
		overlay = null
	if sim.dialogue == "" and sim.mode == "playing":
		return
	overlay = CanvasLayer.new()
	overlay.layer = 9
	add_child(overlay)
	var root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(root)
	var vp = get_viewport().get_visible_rect().size
	var safe = safe_insets()
	if sim.dialogue != "" or sim.mode != "playing":
		var dim = ColorRect.new()
		dim.color = Color(0.04, 0.03, 0.03, 0.55)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		# Visual only. A blocking dim can sit above the revive button and eat the tap.
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(dim)
	if sim.dialogue != "":
		var d = sim.dialogue_for(sim.dialogue)
		var w = min(760.0, vp.x - 24.0 - safe.w - safe.y)
		var narrow_dialog = vp.x < 560.0
		var short_dialog = vp.y < 520.0
		var title_h = 54.0 if narrow_dialog else 30.0
		var body_top = 38.0 + title_h
		var body_h = 84.0 if short_dialog else 152.0
		var choices_h = float(d.choices.size()) * 52.0
		var max_h = vp.y - 20.0 - safe.x - safe.z
		var h = body_top + body_h + 14.0 + choices_h + 16.0
		if h > max_h:
			body_h = max(56.0, body_h - (h - max_h))
			h = min(max_h, body_top + body_h + 14.0 + choices_h + 16.0)
		var pos = Vector2((vp.x - w) * 0.5, max(safe.x + 10.0, vp.y - h - 14.0 - safe.z))
		_hud_panel(root, pos, Vector2(w, h))
		root.add_child(_hud_text(d.speaker + "  ·  " + d.get("role", ""), pos + Vector2(16, 10), 14))
		var title = _hud_text(d.title, pos + Vector2(16, 32), 18 if narrow_dialog else 20)
		title.add_theme_font_override("font", load("res://assets/fonts/NotoSerif-Bold.ttf"))
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.custom_minimum_size = Vector2(w - 32, title_h)
		title.size = Vector2(w - 32, title_h)
		root.add_child(title)
		var body = _hud_text(d.text, pos + Vector2(16, body_top), 14 if narrow_dialog else 15)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(w - 32, body_h)
		root.add_child(body)
		var cy = pos.y + h - 14.0 - choices_h
		for ch in d.choices:
			var b = _button(ch.label, func(): sim.choose(ch.id))
			b.position = Vector2(pos.x + 16.0, cy)
			b.custom_minimum_size = Vector2(w - 32.0, 46)
			b.size = Vector2(w - 32.0, 46)
			b.mouse_filter = Control.MOUSE_FILTER_STOP
			root.add_child(b)
			cy += 52
	elif sim.mode == "fallen":
		var w = min(420.0, vp.x - 32.0 - safe.w - safe.y)
		var pos = Vector2((vp.x - w) * 0.5, max(safe.x + 24.0, vp.y * 0.34))
		_hud_panel(root, pos, Vector2(w, 148))
		root.add_child(_hud_text("Ash has fallen.", pos + Vector2(20, 18), 22 if vp.x < 520.0 else 24))
		var b = _button("Return to the hearth", _revive_player)
		b.position = pos + Vector2(20, 76)
		b.custom_minimum_size = Vector2(w - 40, 48)
		b.size = Vector2(w - 40, 48)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		root.add_child(b)
	elif sim.mode == "won":
		var w = min(520.0, vp.x - 32.0 - safe.w - safe.y)
		var pos = Vector2((vp.x - w) * 0.5, max(safe.x + 24.0, vp.y * 0.32))
		_hud_panel(root, pos, Vector2(w, 156))
		var won = _hud_text("The Arbiter falls. The crossing is open.", pos + Vector2(16, 18), 16 if vp.x < 520.0 else 18)
		won.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		won.custom_minimum_size = Vector2(w - 32, 44)
		root.add_child(won)
		var done = _hud_text("Slice complete. Phase 2 carries the campaign onward.", pos + Vector2(16, 72), 14)
		done.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		done.custom_minimum_size = Vector2(w - 32, 48)
		root.add_child(done)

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
