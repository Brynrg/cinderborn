extends CanvasLayer

## On-screen controls for touch play. Hidden when a keyboard or mouse is used.

var host
var joy := Vector2.ZERO
var orbit_drag := false
var _joy_id := -1
var _orbit_id := -1
var _pinch_ids: Array = []
var _pinch_dist := 0.0
var _touches := {}
var _base: Control
var _knob: Control
var _orbit: Button
var _buttons: Array = []
var _cd_labels: Array = []
var _talk: Button
var _built_size := Vector2.ZERO

func setup(owner_node) -> void:
	host = owner_node
	layer = 8
	_rebuild()

func blocks(screen: Vector2) -> bool:
	if not visible:
		return false
	for c in [_base, _orbit, _talk]:
		if c and c.visible and c.get_global_rect().grow(8).has_point(screen):
			return true
	for b in _buttons:
		if b.visible and b.get_global_rect().grow(6).has_point(screen):
			return true
	return false

func refresh() -> void:
	var vp = get_viewport().get_visible_rect().size
	if vp != _built_size:
		_rebuild()
	_refresh_cooldowns()
	_refresh_strike_label()

func _rebuild() -> void:
	for c in get_children():
		c.queue_free()
	_buttons.clear()
	_cd_labels.clear()
	var root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var vp = get_viewport().get_visible_rect().size
	_built_size = vp
	# A resize rebuild must not drop a stick that is still held.
	var held_joy = joy
	var held_id = _joy_id
	var safe = host.safe_insets()
	var portrait = vp.y > vp.x * 1.05
	var wide = vp.x >= 700.0
	var pad_b = 14.0 + safe.z
	var pad_l = 12.0 + safe.w
	var pad_r = 12.0 + safe.y
	var joy_r = 62.0 if wide or not portrait else 54.0
	var joy_c = Vector2(pad_l + joy_r + 8.0, vp.y - pad_b - joy_r - 8.0)
	_base = _disc(root, joy_c, joy_r, Color(0.12, 0.10, 0.08, 0.55), Color(0.78, 0.64, 0.38, 0.9))
	_knob = _disc(root, joy_c, joy_r * 0.42, Color(0.86, 0.72, 0.42, 0.92), Color(0.95, 0.86, 0.62, 1))
	_base.gui_input.connect(_on_joy_input)
	_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var btn = 68.0 if wide else 58.0
	if portrait and not wide:
		btn = 60.0
	var gap = 8.0
	var strike = "Steel"
	if host and host.sim and host.sim.progress.style == "ranged":
		strike = "Shot"
	elif host and host.sim and host.sim.progress.style == "fire":
		strike = "Fire"
	var labels = [strike, "Firebrand", "Mend", "Veilstep", "Draught"]
	var ids = ["slash", "fire", "mend", "dash", "potion"]
	# Phones in portrait need two rows. Tablets have room for one large row.
	var cols = 3 if portrait and not wide else 5
	var rows = int(ceil(labels.size() / float(cols)))
	var grid_w = cols * btn + (cols - 1) * gap
	var grid_h = rows * btn + (rows - 1) * gap
	var origin = Vector2(vp.x - pad_r - grid_w, vp.y - pad_b - grid_h)
	if portrait:
		origin.x = max(joy_c.x + joy_r + 16.0, vp.x - pad_r - grid_w)
		origin.y = vp.y - pad_b - grid_h
	for i in labels.size():
		var col = i % cols
		var row = int(i / cols)
		var b = _ability(labels[i], ids[i], btn)
		b.position = origin + Vector2(col * (btn + gap), row * (btn + gap))
		b.size = Vector2(btn, btn)
		root.add_child(b)
		_buttons.append(b)
		var name_l = Label.new()
		name_l.text = labels[i]
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_l.position = Vector2(2, btn * 0.38)
		name_l.size = Vector2(btn - 4, btn * 0.52)
		name_l.add_theme_font_size_override("font_size", 10 if btn < 64.0 and labels[i].length() > 6 else 12)
		name_l.add_theme_color_override("font_color", Color(0.95, 0.90, 0.80))
		name_l.clip_text = true
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(name_l)
		var cd = Label.new()
		cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd.position = Vector2(2, 3)
		cd.size = Vector2(btn - 4, 16)
		cd.add_theme_font_size_override("font_size", 11)
		cd.add_theme_color_override("font_color", Color(0.98, 0.86, 0.55))
		cd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cd)
		_cd_labels.append(cd)

	_talk = _ability("Talk", "talk", 76.0)
	_talk.size = Vector2(max(btn + 28.0, 96.0), 52.0)
	_talk.position = Vector2(origin.x, origin.y - 60.0)
	root.add_child(_talk)

	_orbit = _ability("Orbit", "orbit", 72.0)
	_orbit.size = Vector2(72, 40)
	_orbit.position = Vector2(joy_c.x + joy_r + 10.0, vp.y - pad_b - 44.0)
	if portrait and not wide:
		_orbit.position = Vector2(pad_l, joy_c.y - joy_r - 52.0)
	_orbit.button_down.connect(func(): orbit_drag = true)
	_orbit.button_up.connect(func(): orbit_drag = false)
	_orbit.gui_input.connect(_on_orbit_input)
	root.add_child(_orbit)
	joy = held_joy
	_joy_id = held_id
	if joy != Vector2.ZERO:
		_place_knob(joy * (_base.size.x * 0.5))

func _disc(root: Control, center: Vector2, radius: float, fill: Color, edge: Color) -> Panel:
	var p = Panel.new()
	p.position = center - Vector2(radius, radius)
	p.size = Vector2(radius * 2.0, radius * 2.0)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb = StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = edge
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(int(radius))
	p.add_theme_stylebox_override("panel", sb)
	root.add_child(p)
	return p

func _ability(text: String, id: String, width: float) -> Button:
	var b = Button.new()
	# Ability names are drawn as labels so Firebrand stays on one line
	# and a cooldown number cannot cover the name.
	b.text = "" if id != "talk" and id != "orbit" else text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.13, 0.09, 0.92)
	sb.border_color = Color(0.74, 0.58, 0.34)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_color_override("font_color", Color(0.95, 0.90, 0.80))
	b.add_theme_font_size_override("font_size", 13 if width >= 72.0 else 12)
	b.autowrap_mode = TextServer.AUTOWRAP_OFF
	b.clip_text = true
	if id == "orbit":
		pass
	elif id == "talk":
		b.pressed.connect(func(): host.touch_interact())
	else:
		b.pressed.connect(func(): host.touch_cast(id))
	return b

func _refresh_strike_label() -> void:
	if _buttons.is_empty() or host == null or host.sim == null:
		return
	var strike = "Steel"
	if host.sim.progress.style == "ranged":
		strike = "Shot"
	elif host.sim.progress.style == "fire":
		strike = "Fire"
	for child in _buttons[0].get_children():
		if child is Label and child.position.y > 10.0:
			child.text = strike

func _refresh_cooldowns() -> void:
	if host == null or host.sim == null:
		return
	var ids = ["slash", "fire", "mend", "dash", "potion"]
	for i in _cd_labels.size():
		var cd = float(host.sim.cooldowns[ids[i]])
		_cd_labels[i].text = "%.1f" % cd if cd > 0.05 else ""
	var near = host.sim.nearby_interact()
	if _talk:
		_talk.visible = host.sim.dialogue == ""
		var verb = "Talk"
		if not near.is_empty():
			if near.id == "hearth":
				verb = "Rest"
			elif str(near.get("kind", "")) == "herb" or str(near.get("kind", "")) == "ore":
				verb = "Gather"
			elif str(near.id) == "station":
				verb = "Craft"
		_talk.text = verb

func _on_orbit_input(event: InputEvent) -> void:
	if not orbit_drag or host == null:
		return
	if event is InputEventScreenDrag:
		host.touch_orbit(event.relative)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		host.touch_orbit(event.relative)

func _gui_screen(event: InputEvent) -> Vector2:
	# gui_input positions are local to the joystick. Movement uses viewport pixels.
	if event is InputEventMouse:
		return event.global_position
	if _base:
		return _base.get_global_transform() * event.position
	return event.position

func _on_joy_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _joy_id == -1:
			_joy_id = event.index
			_set_joy(_gui_screen(event))
		elif not event.pressed and event.index == _joy_id:
			_joy_id = -1
			joy = Vector2.ZERO
			_place_knob(Vector2.ZERO)
	elif event is InputEventScreenDrag and event.index == _joy_id:
		_set_joy(_gui_screen(event))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_joy_id = 0
			_set_joy(_gui_screen(event))
		else:
			_joy_id = -1
			joy = Vector2.ZERO
			_place_knob(Vector2.ZERO)
	elif event is InputEventMouseMotion and _joy_id == 0 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_set_joy(_gui_screen(event))

func _set_joy(screen: Vector2) -> void:
	var center = _base.get_global_rect().get_center()
	var delta = screen - center
	var radius = _base.size.x * 0.5
	if delta.length() > radius:
		delta = delta.normalized() * radius
	joy = delta / radius
	_place_knob(delta)

func _place_knob(delta: Vector2) -> void:
	if _knob == null or _base == null:
		return
	var center = _base.position + _base.size * 0.5
	_knob.position = center + delta - _knob.size * 0.5

func _joy_hit(screen: Vector2) -> bool:
	if _base == null:
		return false
	return _base.get_global_rect().grow(18).has_point(screen)

func handle_screen(event: InputEvent) -> bool:
	# Joystick, two-finger orbit, and pinch. Returns true when the gesture is consumed.
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
			if _touches.size() == 1 and _joy_hit(event.position):
				_joy_id = event.index
				_set_joy(event.position)
				return true
		else:
			_touches.erase(event.index)
			if event.index == _joy_id:
				_joy_id = -1
				joy = Vector2.ZERO
				_place_knob(Vector2.ZERO)
			if event.index == _orbit_id:
				_orbit_id = -1
		_pinch_ids = _touches.keys()
		if _pinch_ids.size() >= 2:
			_pinch_dist = _touches[_pinch_ids[0]].distance_to(_touches[_pinch_ids[1]])
			return true
		return false
	if event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if event.index == _joy_id and _touches.size() < 2:
			_set_joy(event.position)
			return true
		if _touches.size() >= 2:
			var ids = _touches.keys()
			var a: Vector2 = _touches[ids[0]]
			var b: Vector2 = _touches[ids[1]]
			var dist = a.distance_to(b)
			if _pinch_dist > 1.0:
				host.touch_zoom((_pinch_dist - dist) * 0.02)
			_pinch_dist = dist
			host.touch_orbit(event.relative)
			return true
		if orbit_drag:
			host.touch_orbit(event.relative)
			return true
	return false
