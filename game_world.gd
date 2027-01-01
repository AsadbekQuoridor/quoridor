extends "res://game3d.gd"

# Tabiat dunyosi: ko'l ustidagi ko'priklar, tog'lar, o'rmon, odamlar, birinchi shaxs ko'rinishi.
# Rulni burab qo'yib yuborsangiz odam yuradi. Qurilma: tepadan ko'rish va devor qo'yish.
var look := Vector3.ZERO
var hold := 0.0
var seen := 0

func _viewer() -> int:
	if me > 0:
		return me - 1
	return 0 if bot else turn

func _ready() -> void:
	super()
	if use3d:
		go_btn.visible = false

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("87b9e8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cfe0ff")
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 40, 0)
	world.add_child(sun)
	world.add_child(cam)
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.position = Vector3(0, 12, 3)
	cam.current = true
	_mesh(_box(Vector3(60, 0.4, 60)), _mat(Color("4f7a38")), Vector3(0, -1.1, 0), world)
	_mesh(_box(Vector3(11.4, 0.2, 11.4)), _mat(Color(0.16, 0.45, 0.7, 0.85), 0.15), Vector3(0, -0.8, 0), world)
	var deck := _box(Vector3(0.74, 0.14, 0.74))
	var post := _cyl(0.06, 0.06, 0.8)
	var plank_x := _box(Vector3(0.3, 0.08, 0.34))
	var plank_z := _box(Vector3(0.34, 0.08, 0.3))
	var wood := _mat(Color("a9743f"))
	var dark := _mat(Color("6e4a28"))
	for x in 9:
		for y in 9:
			var p := _cell(Vector2i(x, y))
			var top: Material = wood
			if y == 0 or y == 8:
				top = _mat(Color("a9743f").lerp(COLORS[0 if y == 0 else 1], 0.55))
			_mesh(deck, top, p + Vector3(0, -0.07, 0), world)
			_mesh(post, dark, p + Vector3(0, -0.52, 0), world)
			if x < 8:
				_mesh(plank_x, dark, p + Vector3(0.5, -0.08, 0), world)
			if y < 8:
				_mesh(plank_z, dark, p + Vector3(0, -0.08, 0.5), world)
	var trunk := _cyl(0.12, 0.18, 0.9)
	var low := _cyl(0.0, 0.75, 1.3)
	var high := _cyl(0.0, 0.55, 1.0)
	var leaf := _mat(Color("2f6b33"))
	var leaf2 := _mat(Color("3f8a3e"))
	for i in 130:
		var a: float = i * 2.39996
		var r: float = 7.2 + fposmod(i * 1.37, 8.0)
		var p := Vector3(cos(a) * r, -0.9, sin(a) * r)
		_mesh(trunk, dark, p + Vector3(0, 0.45, 0), world)
		_mesh(low, leaf, p + Vector3(0, 1.4, 0), world)
		_mesh(high, leaf2, p + Vector3(0, 2.05, 0), world)
	var rock := _mat(Color("6b7280"))
	var snow := _mat(Color("f4f7ff"))
	for i in 14:
		var a: float = i * TAU / 14.0
		var tall: float = 7.0 + i * 5 % 6
		var p := Vector3(cos(a) * 23.0, -0.9, sin(a) * 23.0)
		_mesh(_cyl(0.0, 6.0, tall), rock, p + Vector3(0, tall / 2.0, 0), world)
		_mesh(_cyl(0.0, 1.85, tall * 0.3), snow, p + Vector3(0, tall * 0.86, 0), world)
	for i in 2:
		var man := _human(COLORS[i])
		world.add_child(man)
		man.position = _cell(pos[i])
		cars.append(man)
		var turret := Node3D.new()
		world.add_child(turret)
		turret.position = Vector3(-5.2 if i == 0 else 5.2, 0.2, 5.2 if i == 0 else -5.2)
		_mesh(_cyl(0.35, 0.5, 1.2), rock, Vector3(0, -0.6, 0), turret)
		_mesh(_ball(0.28), _mat(COLORS[i]), Vector3(0, 0.2, 0), turret)
		_mesh(_box(Vector3(0.18, 0.18, 0.8)), dark, Vector3(0, 0.3, -0.45), turret)
		turrets.append(turret)
	for i in 5:
		marks.append(_mesh(_ring(0.24, 0.32), _mat(Color("fff27a"), 1.0), Vector3.ZERO, world))
	ghost = _mesh(_box(Vector3(1.9, 0.6, 0.16)), _mat(Color(0.3, 1.0, 0.5, 0.55), 0.8), Vector3.ZERO, world)
	laser = _mesh(_box(Vector3(0.04, 0.04, 1.0)), _mat(Color("ff4060"), 2.0), Vector3.ZERO, world)

func _human(shirt: Color) -> Node3D:
	var man := Node3D.new()
	var skin := _mat(Color("e8b48a"))
	var cloth := _mat(shirt)
	var jeans := _mat(Color("2d3a5f"))
	_mesh(_box(Vector3(0.32, 0.36, 0.18)), cloth, Vector3(0, 0.56, 0), man)
	_mesh(_ball(0.14), skin, Vector3(0, 0.89, 0), man)
	_mesh(_ball(0.145), _mat(Color("3b2415")), Vector3(0, 0.93, 0.025), man)
	var limbs: Array[Node3D] = []
	for part in [[-0.09, 0.38, 0.38, jeans], [0.09, 0.38, 0.38, jeans], [-0.22, 0.72, 0.32, skin], [0.22, 0.72, 0.32, skin]]:
		var joint := Node3D.new()
		joint.position = Vector3(part[0], part[1], 0)
		man.add_child(joint)
		_mesh(_box(Vector3(0.11, part[2], 0.12)), part[3], Vector3(0, -part[2] / 2.0, 0), joint)
		limbs.append(joint)
	man.set_meta("limbs", limbs)
	return man

func _choose() -> void:
	super()
	if sel.x >= 0:
		var d: Vector2 = Vector2(sel - pos[turn]) * flip
		if absf(wrapf(atan2(d.x, -d.y) - wheel, -PI, PI)) > 0.9:
			sel = Vector2i(-1, -1)

func _unhandled_input(e: InputEvent) -> void:
	if use3d:
		var p: Vector2 = get_global_mouse_position() - WHEEL
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and p.length() < R + 25.0 and not device:
				steering = true
				wheel = atan2(p.x, -p.y)
				return
			if not e.pressed and steering:
				steering = false
				_choose()
				if p.length() > 45.0 and _my_turn() and sel.x >= 0:
					act(0, sel)
				wheel = 0.0
				return
		if steering:
			if e is InputEventMouseMotion:
				wheel = atan2(p.x, -p.y)
			return
	super(e)

func _process(delta: float) -> void:
	if use3d:
		flip = 1.0 if _viewer() == 0 else -1.0
	var was_device: bool = device
	super(delta)
	if not use3d:
		return
	hold -= delta
	if built.size() > seen:
		seen = built.size()
		if was_device:
			hold = 1.4  # devor tushishini tepadan ko'rib olish
	var above: bool = device or hold > 0.0
	var viewer: int = _viewer()
	for i in 2:
		var man: Node3D = cars[i]
		var d: Vector3 = _cell(pos[i]) - Vector3(man.position.x, 0, man.position.z)
		var walking: bool = d.length() > 0.04
		man.position.y = 0.0
		man.rotation = Vector3(0, atan2(-d.x, -d.z) if walking else (0.0 if i == 0 else PI), 0)
		var swing: float = sin(t * 12.0) * 0.7 if walking else 0.0
		var limbs: Array = man.get_meta("limbs")
		limbs[0].rotation.x = swing
		limbs[1].rotation.x = -swing
		limbs[2].rotation.x = -swing
		limbs[3].rotation.x = swing
		man.visible = above or i != viewer
	var forward := Vector3(sin(wheel), 0, -cos(wheel)) * flip
	var me_at: Vector3 = cars[viewer].position
	var eye: Vector3 = me_at + Vector3(0, 1.25, 0) - forward * 0.45
	var aim_at: Vector3 = me_at + forward * 2.2
	if above:
		eye = Vector3(0, 13, 3.5 * flip)
		aim_at = Vector3(0, 0, 0.3 * flip)
	var k: float = minf(1.0, delta * 6.0)
	cam.position = cam.position.lerp(eye, k)
	look = look.lerp(aim_at, k)
	cam.look_at(look)
	cam.fov = lerpf(cam.fov, 48.0 if above else 72.0, k)
	go_btn.visible = false
