extends "res://admin_ui.gd"

# 3D rejim. Qoidalar, ovozlar, bot va online 2D bilan bir xil, faqat ko'rinish va boshqaruv boshqa.
const WHEEL := Vector2(180, 960)
const R := 120.0
const GOLD := Color("ffcf3f")

static var use3d := false

var world := Node3D.new()
var cam := Camera3D.new()
var cars: Array[Node3D] = []
var turrets: Array[Node3D] = []
var marks: Array[MeshInstance3D] = []
var ghost: MeshInstance3D
var laser: MeshInstance3D
var built := {}
var flip := 1.0
var wheel := 0.0
var steering := false
var device := false
var sel := Vector2i(-1, -1)
var last_turn := -1
var go_btn: Button
var device_btn: Button

func _mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.4
	m.roughness = 0.35
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(c.r, c.g, c.b)
		m.emission_energy_multiplier = glow
	return m

func _mesh(shape: Mesh, mat: Material, p: Vector3, parent: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = shape
	n.material_override = mat
	n.position = p
	parent.add_child(n)
	return n

func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b

func _cyl(top: float, bottom: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	return c

func _ball(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s

func _ring(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	return t

func _cell(c: Vector2i) -> Vector3:
	return Vector3(c.x - 4, 0, c.y - 4)

func _spot(w: Vector2i) -> Vector3:
	return Vector3(w.x - 3.5, 0.3, w.y - 3.5)

func _ready() -> void:
	super()
	if not use3d:
		return
	flip = -1.0 if me == 2 else 1.0
	add_child(world)
	_build_world()
	go_btn = _button(Button.new(), WHEEL - Vector2(50, 50), _drive_car)
	go_btn.size = Vector2(100, 100)
	go_btn.text = "YUR"
	device_btn = _button(Button.new(), Vector2(380, 920), _toggle_device)
	device_btn.size = Vector2(304, 90)
	timer.position.y = -190
	if own_btn:
		own_btn.position.y = -120
		bot_btn.position.y = -120
		spin.position.y = -120
		state_label.position.y = -35

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0a0d20")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8890ff")
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	world.add_child(sun)
	world.add_child(cam)
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 48
	cam.position = Vector3(0, 11, 8.5 * flip)
	cam.look_at(Vector3(0, 0, 0.4 * flip))
	cam.current = true
	_mesh(_box(Vector3(9.5, 0.4, 9.5)), _mat(Color("080b1c")), Vector3(0, -0.3, 0), world)
	for x in 9:
		for y in 9:
			var col := Color("222c5c").lerp(Color("3d2973"), (x + y) / 16.0)
			if y == 0 or y == 8:
				col = col.lerp(COLORS[0 if y == 0 else 1], 0.35)
			_mesh(_box(Vector3(0.86, 0.16, 0.86)), _mat(col, 0.25), _cell(Vector2i(x, y)) + Vector3(0, -0.08, 0), world)
	var star := _ball(0.05)
	var white := _mat(Color.WHITE, 1.5)
	for i in 70:
		_mesh(star, white, Vector3(fposmod(i * 7.3, 30.0) - 15.0, -3.0 - i % 5, fposmod(i * 4.9, 30.0) - 15.0), world)
	for i in 2:
		var car := Node3D.new()
		world.add_child(car)
		var paint := _mat(COLORS[i], 0.3)
		_mesh(_cyl(0.24, 0.34, 0.22), paint, Vector3(0, 0.2, 0), car)
		_mesh(_ball(0.17), _mat(Color(0.7, 0.9, 1.0, 0.75), 0.4), Vector3(0, 0.34, 0), car)
		_mesh(_ring(0.33, 0.42), _mat(Color.WHITE, 0.5), Vector3(0, 0.16, 0), car)
		_mesh(_box(Vector3(0.1, 0.08, 0.2)), _mat(COLORS[i], 2.0), Vector3(0, 0.2, 0.36 if i == 0 else -0.36), car)
		car.position = _cell(pos[i])
		cars.append(car)
		var turret := Node3D.new()
		world.add_child(turret)
		turret.position = Vector3(-4.2 if i == 0 else 4.2, 0.2, 5.3 if i == 0 else -5.3)
		_mesh(_cyl(0.35, 0.5, 0.35), _mat(Color("39406b")), Vector3.ZERO, turret)
		_mesh(_ball(0.28), paint, Vector3(0, 0.25, 0), turret)
		_mesh(_box(Vector3(0.18, 0.18, 0.8)), _mat(Color("c9d2ff")), Vector3(0, 0.3, -0.45), turret)
		turrets.append(turret)
	for i in 5:
		marks.append(_mesh(_ring(0.24, 0.32), _mat(Color.WHITE, 1.0), Vector3.ZERO, world))
	ghost = _mesh(_box(Vector3(1.9, 0.6, 0.16)), _mat(Color(0.3, 1.0, 0.5, 0.55), 0.8), Vector3.ZERO, world)
	laser = _mesh(_box(Vector3(0.04, 0.04, 1.0)), _mat(Color("ff4060"), 2.0), Vector3.ZERO, world)

func _toggle_device() -> void:
	device = not device
	if device and _my_turn() and left[turn] > 0:
		aim = Vector2i(3, 3)
		_update_aim()
	else:
		_cancel()

func _drive_car() -> void:
	if _my_turn() and not device and sel.x >= 0:
		act(0, sel)

# Rul burchagiga eng yaqin mumkin bo'lgan yurish
func _choose() -> void:
	sel = Vector2i(-1, -1)
	var best := 10.0
	for m in moves(turn):
		var d: Vector2 = Vector2(m - pos[turn]) * flip
		var off: float = absf(wrapf(atan2(d.x, -d.y) - wheel, -PI, PI))
		if off < best:
			best = off
			sel = m

func _unhandled_input(e: InputEvent) -> void:
	if not use3d:
		super(e)
		return
	var click: bool = false
	if e is InputEventMouseButton:
		if e.button_index != MOUSE_BUTTON_LEFT:
			return
		if not e.pressed:
			steering = false
			dragging = false
			return
		click = true
	elif not (e is InputEventMouseMotion):
		return
	var p: Vector2 = get_global_mouse_position() - WHEEL
	if click and p.length() < R + 25.0:
		steering = true
	if steering:
		wheel = atan2(p.x, -p.y)
		return
	if click:
		dragging = true
	if not (device and dragging and _my_turn()):
		return
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var from: Vector3 = cam.project_ray_origin(mouse)
	var dir: Vector3 = cam.project_ray_normal(mouse)
	if dir.y >= 0.0:
		return
	var hit: Vector3 = from + dir * (-from.y / dir.y)
	if absf(hit.x) > 4.8 or absf(hit.z) > 4.8:
		return
	aim = Vector2i(clampi(roundi(hit.x + 3.5), 0, 7), clampi(roundi(hit.z + 3.5), 0, 7))
	_update_aim()
	if click:
		_fart_if_bad()

func _launch(w: Vector2i, horizontal: bool) -> void:
	var who: int = 1 - turn
	var target: Vector3 = _spot(w)
	var turret: Node3D = turrets[who]
	turret.look_at(Vector3(target.x, turret.position.y, target.z))
	var shell := _mesh(_ball(0.22), _mat(COLORS[who], 3.0), turret.position + Vector3(0, 0.3, 0), world)
	var size := Vector3(1.9, 0.6, 0.16) if horizontal else Vector3(0.16, 0.6, 1.9)
	var wall := _mesh(_box(size), _mat(GOLD, 0.9), target + Vector3(0, 5, 0), world)
	wall.visible = false
	var fly: Tween = shell.create_tween()
	fly.tween_property(shell, "position", target + Vector3(0, 2.5, 0), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	fly.tween_callback(func():
		shell.queue_free()
		wall.visible = true
		wall.position = target + Vector3(0, 2.5, 0)
		wall.create_tween().tween_property(wall, "position", target, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		var shock := _mesh(_ring(0.8, 0.9), _mat(GOLD, 2.0), target, world)
		var grow: Tween = shock.create_tween()
		grow.tween_property(shock, "scale", Vector3(2.5, 0.2, 2.5), 0.6)
		grow.tween_callback(shock.queue_free))

func _process(delta: float) -> void:
	super(delta)
	if not use3d:
		return
	if turn != last_turn:
		last_turn = turn
		wheel = 0.0
		device = false
		_cancel()
	_choose()
	for i in 2:
		var car: Node3D = cars[i]
		var d: Vector3 = _cell(pos[i]) - Vector3(car.position.x, 0, car.position.z)
		var step: float = minf(1.0, delta * 5.0)
		car.position.x += d.x * step
		car.position.z += d.z * step
		car.position.y = minf(d.length(), 1.0) * 0.9 + 0.06 * sin(t * 4.0 + i * 2.0)
		car.rotation.x = d.z * 0.35
		car.rotation.z = -d.x * 0.35
	for key in [h, v]:
		var horizontal: bool = is_same(key, h)
		for w in key:
			var id := "%s%s" % [horizontal, w]
			if not built.has(id):
				built[id] = true
				_launch(w, horizontal)
	var options: Array = moves(turn) if _my_turn() and not device else []
	for i in marks.size():
		marks[i].visible = i < options.size()
		if i < options.size():
			var chosen: bool = options[i] == sel
			marks[i].position = _cell(options[i]) + Vector3(0, 0.06, 0)
			marks[i].scale = Vector3.ONE * (1.3 + 0.15 * sin(t * 6.0) if chosen else 0.7)
	ghost.visible = aim.x >= 0
	laser.visible = aim.x >= 0
	if aim.x >= 0:
		var ok: bool = left[turn] > 0 and can_wall(aim, aim_kind == 1)
		var target: Vector3 = _spot(aim)
		ghost.position = target
		ghost.rotation.y = 0.0 if aim_kind == 1 else PI / 2.0
		ghost.material_override.albedo_color = Color(0.3, 1.0, 0.5, 0.55) if ok else Color(1.0, 0.2, 0.3, 0.55)
		ghost.material_override.emission = Color(0.3, 1.0, 0.5) if ok else Color(1.0, 0.2, 0.3)
		var turret: Node3D = turrets[turn]
		turret.look_at(Vector3(target.x, turret.position.y, target.z))
		var muzzle: Vector3 = turret.position + Vector3(0, 0.3, 0)
		laser.look_at_from_position((muzzle + target) / 2.0, target)
		laser.scale.z = muzzle.distance_to(target)
	go_btn.disabled = device or not _my_turn()
	device_btn.disabled = not _my_turn() or left[turn] == 0
	device_btn.text = "Qurilmani yig'ish" if device else "Devor qurilmasi"

func _draw() -> void:
	if not use3d:
		super()
		return
	var col: Color = COLORS[turn]
	draw_circle(WHEEL, R + 18, Color(0, 0, 0, 0.45))
	draw_arc(WHEEL, R, 0, TAU, 64, Color("2b3556"), 30.0, true)
	draw_arc(WHEEL, R + 15, 0, TAU, 64, col, 4.0, true)
	for k in 3:
		var a: float = wheel + k * TAU / 3.0 + PI
		draw_line(WHEEL, WHEEL + Vector2(sin(a), -cos(a)) * R, Color("44548a"), 20.0)
	draw_circle(WHEEL + Vector2(sin(wheel), -cos(wheel)) * R, 18, col)
